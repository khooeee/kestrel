# Kestrel

A Mac menu bar app that moves the cursor to where you look, using a webcam. Native Swift with AppKit only (no SwiftUI), Swift 6 language mode, macOS 15 or later. Shareable under MIT, so any model or library it ships must allow commercial use, and must be listed in `THIRD_PARTY_NOTICES.md`.

# Checks

Run `make check` before you open or update a PR. It runs KestrelCore's unit tests, then builds the app without signing. It generates the Xcode project when it is missing or stale.

Don't launch the app or take screenshots unless the user asks or you are reproducing a reported bug. The user runs every change with `make run` after checkout. Never build a throwaway harness to drive the app.

When you report the work, say which checks ran and that the change was not tried in a running app.

# Code map

- `App/Sources/App`: launch and wiring, the menu bar icon and its menu, the hidden main menu, the global ⌃⌥⌘G shortcut.
- `App/Sources/Camera`: camera list and chosen camera, permission prompt, capture session, Camera submenu.
- `App/Sources/Tracking`: Vision face detection, the pipeline that carries each analyzed frame from the camera queue to the main thread, and the hub that shares the camera between listeners and runs it only while someone listens.
- `App/Sources/Models`: Model submenu, per-session model selection and inference, the bundled Intel gaze model and installation of optional full-face models.
- `App/Sources/Iris`: the bundled MediaPipe iris model (Core ML) and the code that runs it on each eye to replace Vision's eye outlines and pupils.
- `App/Sources/Calibration`: the full-screen calibration dots and result screen.
- `App/Sources/Cursor`: Follow Gaze. Posting cursor moves, noticing the user's own mouse and trackpad input, the Accessibility permission prompt, and the follower that combines them.
- `App/Sources/GazeDot`: the click-through dot showing where Kestrel thinks you're looking.
- `App/Sources/Screen`: full-screen overlay windows and per-display geometry (frame, physical size, fraction-to-point conversion).
- `App/Sources/Debug`: the debug window, mirrored camera picture, face overlay and readouts.
- `Packages/KestrelCore`: tracking logic with no AppKit, AVFoundation or Vision, with unit tests. Put anything testable without a camera here. It holds the model choice and saved calibrations, face and eye measurements, gaze features, the calibration run and its targets, the polynomial gaze model, the 1€ smoothing filter, the steadier that decides when the cursor holds or moves, and the iris model's eye crop, face normalization, pixel sampling and output decoding.
- `tools/face-models`: installer for the independent ptgaze ETH-XGaze and MPIIFaceGaze weights. The app ships the converter and MIT license. Keep optional model files out of the app and Git. Install into the user's Application Support directory only on request.
- `tools/intel-model`: convert Intel’s OpenVINO gaze model and compare it with Core ML. Separate from the build.
- `tools/iris-model`: Python scripts that convert the iris model from TensorFlow Lite to Core ML and check the result. Not part of the build.

# Conventions

- One type per file, and keep files under 300 lines.
- `project.yml` generates `Kestrel.xcodeproj` with XcodeGen. Never edit or commit the Xcode project. `App/Info.plist` and `App/Kestrel.entitlements` are also generated from `project.yml`; change them there.
- Signing team and bundle ID live in `App/Config/Local.xcconfig`, which git ignores. Without it, builds are signed to run locally only.
- The app isn't sandboxed, because a sandboxed app can't move the cursor for other apps.
- Cursor positions are global Quartz coordinates (origin top-left of the main display); convert from screen fractions with the display's `CGDisplayBounds`.
- Saved calibrations carry a version. Bump `SavedCalibration.currentVersion` when the eye measurements change meaning, so old calibrations are dropped.
- Image coordinates keep Vision's bottom-left origin all the way to the overlay. Screen positions in KestrelCore are fractions of one screen, also bottom-left, matching AppKit.
