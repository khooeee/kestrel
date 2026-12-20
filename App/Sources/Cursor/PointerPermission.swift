import AppKit

/// The Accessibility permission, which macOS requires before an app may move
/// the cursor.
enum PointerPermission {
    static var isGranted: Bool {
        CGPreflightPostEventAccess()
    }

    /// Explains why the permission is needed and offers to open its settings.
    @MainActor
    static func offerSettings() {
        let alert = NSAlert()
        alert.messageText = "Kestrel needs Accessibility permission to move the pointer"
        alert.informativeText = "Turn on Kestrel in System Settings → Privacy & Security → Accessibility, then choose Follow Gaze again."
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        // Adds Kestrel to the Accessibility list so it's there to switch on.
        _ = CGRequestPostEventAccess()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
