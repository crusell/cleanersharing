import AppKit
import CoreGraphics
import SwiftUI

/// Live state for the guide. Permissions are polled because macOS gives no callback.
@Observable
final class Permissions {
    /// Whether the zone is running, which swaps Later / Start for Done.
    var zoneRunning = false
    private(set) var screen = CGPreflightScreenCaptureAccess()
    private(set) var accessibility = WindowFitter.isTrusted
    /// True once the user has been sent to grant Screen Recording; macOS often needs a relaunch to apply it.
    private(set) var screenRequested = false
    @ObservationIgnored private var timer: Timer?

    func startPolling() {
        guard timer == nil else { return }
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stopPolling() { timer?.invalidate(); timer = nil }

    /// Assigns only on change, so polling doesn't re-render the guide every second.
    func refresh() {
        let s = CGPreflightScreenCaptureAccess(), a = WindowFitter.isTrusted
        if s != screen { screen = s }
        if a != accessibility { accessibility = a }
    }

    func requestScreen() {
        screenRequested = true
        // Adds CleanerSharing to the list and shows the system prompt the first time; afterwards opens Settings.
        if !CGRequestScreenCaptureAccess() { SystemSettings.open(.screenRecording) }
    }

    static func relaunch() {
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: config) { _, error in
            // Quit only once the new instance is up; otherwise the app would just disappear.
            guard error == nil else { return }
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }
}

final class OnboardingWindow: NSObject, NSWindowDelegate {
    static let shared = OnboardingWindow()
    private var window: NSWindow?
    private let permissions = Permissions()
    private static let seenKey = "onboardingSeen"
    /// Called after the guide opens or closes, so the owner can put the mirror back behind other windows.
    var onVisibilityChange: () -> Void = {}
    /// Called after Start has closed the guide.
    var onStart: () -> Void = {}
    var isVisible: Bool { window != nil }
    var zoneRunning: Bool {
        get { permissions.zoneRunning }
        set { permissions.zoneRunning = newValue }
    }

    /// Checked at launch: never finished, or Screen Recording missing.
    var shouldShowAtLaunch: Bool {
        !UserDefaults.standard.bool(forKey: Self.seenKey) || !CGPreflightScreenCaptureAccess()
    }

    func show() {
        NSApp.activate()
        permissions.refresh()
        permissions.startPolling()
        defer { onVisibilityChange() }
        if let window { return window.present() }
        // performClose goes through windowShouldClose, so Done / Later / Start count as finishing the guide.
        let view = OnboardingView(permissions: permissions) { [weak self] startZone in
            self?.window?.performClose(nil)
            if startZone { self?.onStart() }
        }
        let w = NSWindow.guide(view, size: CGSize(width: 500, height: 560), delegate: self)
        (w.contentView as? NSHostingView<OnboardingView>)?.sizingOptions = [.preferredContentSize]   // follows the guide's height
        w.center()   // again, at the fitted height
        w.level = .floating   // stays above System Settings while the user grants permissions
        w.present()
        window = w
    }

    /// Only a close by the user marks the guide as seen; quitting to apply a permission must bring it back.
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        UserDefaults.standard.set(true, forKey: Self.seenKey)
        return true
    }

    func windowWillClose(_ notification: Notification) {
        permissions.stopPolling()
        window = nil
        onVisibilityChange()
    }
}

private struct OnboardingView: View {
    let permissions: Permissions
    /// Closes the guide; true also starts the zone.
    let close: (Bool) -> Void

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }.scrollIndicators(.automatic)
        }
        .frame(width: 500)
        .frame(maxHeight: NSWindow.guideMaxHeight)
    }

    private var content: some View {
        VStack(spacing: 14) {
            header
            GlassEffectContainer(spacing: 10) {
                VStack(spacing: 10) {
                    screenRow
                    PermissionRow(symbol: "rectangle.and.hand.point.up.left", title: "Accessibility",
                                  detail: permissions.accessibility ? "Granted" : "Optional · Fit to Zone, no relaunch needed",
                                  granted: permissions.accessibility, optional: true) { WindowFitter.requestAccess() }
                }
            }
            steps
            footer
        }
        .padding(.horizontal, 24)
        .padding(.top, 30)
        .padding(.bottom, 18)
        .frame(width: 500)
        .animation(.snappy, value: permissions.screen)
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image(nsImage: NSApp.applicationIconImage).resizable().interpolation(.high).frame(width: 64, height: 64)
                .accessibilityHidden(true)
            Text("Welcome to CleanerSharing").font(.title.bold())
            Text(permissions.screen
                 ? "You're all set. CleanerSharing lives in your menu bar."
                 : "One permission and you're ready to share.")
                .foregroundStyle(.secondary)
                .contentTransition(.opacity)
        }
    }

    @ViewBuilder
    private var screenRow: some View {
        PermissionRow(symbol: "rectangle.dashed.badge.record", title: "Screen & System Audio Recording",
                      detail: permissions.screen ? "Granted" : "Required to mirror the zone",
                      granted: permissions.screen, optional: false, highlight: !permissions.screen,
                      settings: permissions.screenRequested) { permissions.requestScreen() }
        if permissions.screenRequested && !permissions.screen {
            HStack(spacing: 10) {
                Image(systemName: "info.circle").foregroundStyle(.secondary)
                Text("Turned it on in System Settings? macOS applies it after CleanerSharing restarts.")
                    .font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Relaunch") { Permissions.relaunch() }.buttonStyle(.glassProminent)
            }
            .padding(12)
            .glassEffect(.regular, in: .rect(cornerRadius: 14))
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How to share in Teams").font(.headline)
            ForEach(Array(Self.stepTexts.enumerated()), id: \.offset) { index, text in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(index + 1).").monospacedDigit().foregroundStyle(.secondary)
                    Text(text)
                }
                .font(.callout)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private static let stepTexts = [
        "Place the zone: drag its orange outline, drag a corner to resize, or choose Draw Zone… in the menu.",
        "In Teams, share the window named CleanerSharing.",
        "Work inside the zone. Leave the CleanerSharing window behind your other windows; don't minimise it.",
    ]

    private var footer: some View {
        HStack {
            Spacer()
            if permissions.zoneRunning {
                Button("Done") { close(false) }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Later") { close(false) }
                    .buttonStyle(.glass)
                Button("Start") { close(true) }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!permissions.screen)
            }
        }
    }
}

private struct PermissionRow: View {
    let symbol: String
    let title: String
    let detail: String
    let granted: Bool
    let optional: Bool
    var highlight = false
    /// True once the request was made, so the button opens System Settings.
    var settings = false
    let action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: 28)
                .foregroundStyle(granted ? .green : (highlight ? Color.accentColor : .secondary))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold))
                Text(detail).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if granted {
                Label("Granted", systemImage: "checkmark.circle.fill")
                    .labelStyle(.iconOnly).font(.title3).foregroundStyle(.green)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityLabel("\(title) granted")
            } else if settings {
                Button("Open Settings", action: action).buttonStyle(.glass)
            } else if highlight {
                Button("Grant Access", action: action).buttonStyle(.glassProminent)
            } else {
                Button(optional ? "Allow" : "Grant Access", action: action).buttonStyle(.glass)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .glassEffect(highlight ? .regular.tint(.accentColor.opacity(0.12)) : .regular, in: .rect(cornerRadius: 16))
    }
}
