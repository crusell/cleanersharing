import AppKit
import CleanerSharingCore
import ScreenCaptureKit

/// Streams a screen region, leaving out this app's own windows so the mirror never shows itself.
final class CaptureEngine: NSObject {
    private struct Target {
        let region: CGRect
        let displayFrame: CGRect
        let displayID: CGDirectDisplayID
    }

    var onFrame: ((IOSurface) -> Void)?
    var onStop: ((Error) -> Void)?

    private var session: Task<Void, Never>?
    private var targets: AsyncStream<Target>.Continuation?

    /// Starts capturing, or retargets the running capture.
    func capture(_ region: CGRect, on screen: NSScreen) {
        guard let displayID = screen.cgDirectDisplayID else { return }
        if session == nil {
            // Keep only the newest target, so dragging doesn't flood ScreenCaptureKit with updates.
            let (stream, continuation) = AsyncStream.makeStream(of: Target.self, bufferingPolicy: .bufferingNewest(1))
            targets = continuation
            session = Task { await run(stream) }
        }
        targets?.yield(Target(region: region, displayFrame: screen.frame, displayID: displayID))
    }

    func stop() {
        session?.cancel()
        session = nil
        targets = nil
    }

    private func run(_ targets: AsyncStream<Target>) async {
        var stream: SCStream?
        var filter: SCContentFilter?
        var displayID: CGDirectDisplayID?
        var failure: Error?
        do {
            for await target in targets {
                if filter == nil || displayID != target.displayID {
                    let newFilter = try await makeFilter(displayID: target.displayID)
                    try await stream?.updateContentFilter(newFilter)
                    filter = newFilter
                    displayID = target.displayID
                }
                guard let filter else { continue }
                let configuration = makeConfiguration(for: target, scale: CGFloat(filter.pointPixelScale))
                if let stream {
                    try await stream.updateConfiguration(configuration)
                } else {
                    let newStream = SCStream(filter: filter, configuration: configuration, delegate: self)
                    try newStream.addStreamOutput(self, type: .screen, sampleHandlerQueue: .main)
                    try await newStream.startCapture()
                    stream = newStream
                }
            }
        } catch {
            failure = error
        }
        // Stop first: onStop shows a modal alert, and the stream would keep capturing behind it.
        try? await stream?.stopCapture()
        if let failure, !Task.isCancelled { onStop?(failure) }
    }

    private func makeFilter(displayID: CGDirectDisplayID) async throws -> SCContentFilter {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let display = content.displays.first(where: { $0.displayID == displayID }),
              let ownApp = content.applications.first(where: { $0.processID == getpid() })
        else { throw CaptureError.sourceNotFound }
        return SCContentFilter(display: display, excludingApplications: [ownApp], exceptingWindows: [])
    }

    private func makeConfiguration(for target: Target, scale: CGFloat) -> SCStreamConfiguration {
        let configuration = SCStreamConfiguration()
        configuration.sourceRect = RegionGeometry.displayLocalRect(target.region, in: target.displayFrame)
        configuration.width = Int(target.region.width * scale)
        configuration.height = Int(target.region.height * scale)
        configuration.pixelFormat = kCVPixelFormatType_32BGRA
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        configuration.showsCursor = true
        return configuration
    }
}

private enum CaptureError: LocalizedError {
    case sourceNotFound
    var errorDescription: String? { "The display could not be found." }
}

extension CaptureEngine: SCStreamOutput, SCStreamDelegate {
    nonisolated func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        // Idle frames carry no image buffer, so the last complete frame stays up.
        guard let surface = sampleBuffer.imageBuffer.flatMap(CVPixelBufferGetIOSurface)?.takeUnretainedValue() else { return }
        let frame = unsafeBitCast(surface, to: IOSurface.self)
        // Safe: the stream output is registered on the main queue. Frames still in flight after stop() are dropped.
        MainActor.assumeIsolated { if session != nil { onFrame?(frame) } }
    }

    nonisolated func stream(_ stream: SCStream, didStopWithError error: Error) {
        Task { @MainActor in
            if session != nil { onStop?(error) }
        }
    }
}
