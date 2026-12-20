import AppKit

/// A borderless window that covers one whole screen above everything else,
/// including full-screen apps.
///
/// A click-through overlay never takes the mouse or keyboard. Otherwise it can
/// become the key window, so it receives key presses.
final class OverlayWindow: NSWindow {
    init(screen: NSScreen, clickThrough: Bool) {
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        level = .screenSaver
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = clickThrough
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        setFrame(screen.frame, display: false)
    }

    override var canBecomeKey: Bool {
        !ignoresMouseEvents
    }
}
