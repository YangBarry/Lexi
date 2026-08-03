import SwiftUI

/// Bridges the ``AppDelegate`` and SwiftUI scene worlds so the delegate can
/// programmatically reopen the main window without holding a SwiftUI
/// environment reference.
@MainActor
final class AppState {
    static let shared = AppState()

    /// Captured once from the always-alive ``MenuBarLabel`` view.
    var openMainWindow: OpenWindowAction?
}
