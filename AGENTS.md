# Kestrel

A Mac menu bar app that moves the cursor to where you look, using a webcam. Native Swift with AppKit only (no SwiftUI), Swift 6 language mode, macOS 15 or later. Shareable under MIT, so any model or library it ships must allow commercial use.

# Checks

Run `make check` before you open or update a PR. It runs KestrelCore's unit tests, then builds the app without signing. It generates the Xcode project when it is missing or stale.

Don't launch the app or take screenshots unless the user asks or you are reproducing a reported bug. The user runs every change with `make run` after checkout. Never build a throwaway harness to drive the app.

When you report the work, say which checks ran and that the change was not tried in a running app.

# Code map

- `App/Sources/App`: launch, the menu bar icon and its menu, the hidden main menu.
- `App/Sources/Camera`: camera list and chosen camera, permission prompt, capture session, Camera submenu.
- `App/Sources/Tracking`: Vision face detection, the pipeline that carries each analyzed frame from the camera queue to the main thread, and the hub that shares the camera between listeners and runs it only while someone listens.
- `App/Sources/Calibration`: the full-screen calibration dots and result screen, and saving the calibration.
- `App/Sources/GazeDot`: the click-through dot showing where Kestrel thinks you're looking.
- `App/Sources/Screen`: full-screen overlay windows and per-display geometry (frame, physical size, fraction-to-point conversion).
- `App/Sources/Debug`: the debug window, mirrored camera picture, face overlay and readouts.
- `Packages/KestrelCore`: tracking logic with no AppKit, AVFoundation or Vision, with unit tests. Put anything testable without a camera here. It holds the face and eye measurements, gaze features, the calibration run and its targets, the polynomial gaze model, and the 1€ smoothing filter.

# Conventions

- One type per file, and keep files under 300 lines.
- `project.yml` generates `Kestrel.xcodeproj` with XcodeGen. Never edit or commit the Xcode project. `App/Info.plist` and `App/Kestrel.entitlements` are also generated from `project.yml`; change them there.
- Signing team and bundle ID live in `App/Config/Local.xcconfig`, which git ignores. Without it, builds are signed to run locally only.
- The app isn't sandboxed, because a sandboxed app can't move the cursor for other apps.
- Image coordinates keep Vision's bottom-left origin all the way to the overlay. Screen positions in KestrelCore are fractions of one screen, also bottom-left, matching AppKit.
