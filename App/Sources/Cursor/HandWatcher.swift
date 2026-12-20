import AppKit

/// Notices when you move or click the mouse or trackpad yourself, so gaze can
/// step aside and let your hand finish the job.
@MainActor
final class HandWatcher {
    var onActivity: (() -> Void)?
    /// Tells Kestrel's own cursor moves apart from the user's.
    var isOwn: ((NSEvent) -> Bool)?
    private var monitors: [Any] = []

    private static let events: NSEvent.EventTypeMask = [
        .mouseMoved, .scrollWheel,
        .leftMouseDown, .rightMouseDown, .otherMouseDown,
        .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
    ]

    func start() {
        guard monitors.isEmpty else { return }
        // Events aimed at other apps reach the global monitor; events aimed at
        // Kestrel's own windows reach only the local one.
        if let global = NSEvent.addGlobalMonitorForEvents(matching: Self.events, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
        }) {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: Self.events, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
            return event
        }) {
            monitors.append(local)
        }
    }

    func stop() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
    }

    private func handle(_ event: NSEvent) {
        guard isOwn?(event) != true else { return }
        onActivity?()
    }
}
