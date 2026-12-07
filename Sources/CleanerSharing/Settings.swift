import AppKit
import CleanerSharingCore
import SwiftUI

/// User settings. The zone colour is stored as an sRGB hex string; a missing or invalid value means Aura purple.
@Observable
final class Settings {
    static let shared = Settings()
    static let defaultZoneColor = HexColor(red: 0x8A, green: 0x61, blue: 0xFE)
    private static let zoneColorKey = "zoneColor"

    /// Called after the colour changes, so the zone outline and the rubber band repaint.
    @ObservationIgnored var onZoneColorChange: () -> Void = {}

    private(set) var zoneColor: HexColor

    var zoneNSColor: NSColor {
        NSColor(srgbRed: CGFloat(zoneColor.red) / 255, green: CGFloat(zoneColor.green) / 255,
                blue: CGFloat(zoneColor.blue) / 255, alpha: 1)
    }

    private init() {
        zoneColor = UserDefaults.standard.string(forKey: Self.zoneColorKey).flatMap(HexColor.init) ?? Self.defaultZoneColor
    }

    func setZoneColor(_ color: Color) {
        guard let ns = NSColor(color).usingColorSpace(.sRGB) else { return }
        func byte(_ c: CGFloat) -> UInt8 { UInt8((min(max(c, 0), 1) * 255).rounded()) }
        set(HexColor(red: byte(ns.redComponent), green: byte(ns.greenComponent), blue: byte(ns.blueComponent)))
    }

    func resetZoneColor() { set(Self.defaultZoneColor) }

    private func set(_ color: HexColor) {
        guard color != zoneColor else { return }
        zoneColor = color
        UserDefaults.standard.set(color.hex, forKey: Self.zoneColorKey)
        onZoneColorChange()
    }
}

final class SettingsWindow: NSObject, NSWindowDelegate {
    static let shared = SettingsWindow()
    private var window: NSWindow?
    /// Called after Settings opens or closes, so the owner can put the mirror back behind other windows.
    var onVisibilityChange: () -> Void = {}

    func show(updater: Updater) {
        NSApp.activate()
        defer { onVisibilityChange() }
        if let window { return window.present() }
        let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Settings"
        w.isReleasedWhenClosed = false
        w.delegate = self
        let host = NSHostingView(rootView: SettingsView(updater: updater))
        w.contentView = host
        w.setContentSize(host.fittingSize)   // before centring, which needs the final size
        w.center()
        w.present()
        window = w
    }

    func windowWillClose(_ notification: Notification) {
        // `shared` would create the panel just to close it.
        if NSColorPanel.sharedColorPanelExists { NSColorPanel.shared.close() }
        window = nil
        onVisibilityChange()
    }
}

private struct SettingsView: View {
    let updater: Updater
    private let settings = Settings.shared
    @State private var autoUpdate: Bool
    /// The picker's own colour. Handing it the stored 8-bit sRGB value instead would overwrite
    /// the colour panel's colour (and its colour space) on every change while the user drags.
    @State private var picked = Color(nsColor: Settings.shared.zoneNSColor)

    init(updater: Updater) {
        self.updater = updater
        _autoUpdate = State(initialValue: updater.automaticallyChecks)
    }

    var body: some View {
        Form {
            Section {
                HStack {
                    ColorPicker("Zone color", selection: $picked, supportsOpacity: false)
                        .onChange(of: picked) { _, color in settings.setZoneColor(color) }
                    Button("Reset") {
                        settings.resetZoneColor()
                        picked = Color(nsColor: settings.zoneNSColor)
                    }
                    .disabled(settings.zoneColor == Settings.defaultZoneColor)
                }
            }
            Section {
                Toggle("Check for updates automatically", isOn: $autoUpdate)
                    .onChange(of: autoUpdate) { _, on in updater.automaticallyChecks = on }
            }
        }
        .formStyle(.grouped)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
    }
}
