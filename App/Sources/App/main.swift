import AppKit

// Kestrel has no storyboard, so it sets up the app object by hand.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
