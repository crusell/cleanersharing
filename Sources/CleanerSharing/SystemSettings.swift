import AppKit

enum SystemSettings {
    enum Pane: String {
        case screenRecording = "com.apple.settings.PrivacySecurity.extension?Privacy_ScreenCapture"
        case accessibility = "com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility"
    }

    static func open(_ pane: Pane) {
        if let url = URL(string: "x-apple.systempreferences:\(pane.rawValue)") { NSWorkspace.shared.open(url) }
    }
}
