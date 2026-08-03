import AppKit

/// Handles macOS app-lifecycle events that SwiftUI scenes don't cover.
final class AppDelegate: NSObject, NSApplicationDelegate {

    /// Re-show the main window when the user clicks the Dock icon (or
    /// re-launches from Spotlight / Finder while the app is already running).
    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        if !flag {
            if let open = AppState.shared.openMainWindow {
                open(id: "main")
            }
        }
        NSApp.activate()
        return true
    }

    /// Keep the menu-bar icon alive when the user closes the main window.
    func applicationShouldTerminateAfterLastWindowClosed(
        _ sender: NSApplication
    ) -> Bool {
        false
    }
}
