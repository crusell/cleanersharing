import AppKit
import Sparkle

/// Sparkle updates: checks the GitHub-hosted appcast, verifies the EdDSA signature, installs and relaunches.
final class Updater {
    private let controller = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)

    var automaticallyChecks: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }

    func check() {
        NSApp.activate()   // menu-bar app: bring Sparkle's window to the front
        controller.checkForUpdates(nil)
    }
}
