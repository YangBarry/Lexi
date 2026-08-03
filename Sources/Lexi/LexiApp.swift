import SwiftUI

@main
struct LexiApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Window("Lexi", id: "main") {
            ContentView(isMenuBarMode: false)
        }
        .defaultSize(width: 420, height: 520)
        .windowResizability(.contentMinSize)

        MenuBarExtra {
            ContentView(isMenuBarMode: true)
        } label: {
            MenuBarLabel()
        }
        .menuBarExtraStyle(.window)
    }
}

/// The menu-bar icon. Because the label is always alive we piggyback on it to
/// capture the ``openWindow`` action so the ``AppDelegate`` can reopen the main
/// window after the user closes it and later clicks the Dock icon.
private struct MenuBarLabel: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Image(nsImage: MenuIcon.image)
            .onAppear { AppState.shared.openMainWindow = openWindow }
    }
}
