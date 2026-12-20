# Kestrel

A Mac menu bar app that moves the cursor to where you look, using your webcam.
Everything runs on your Mac; video never leaves it.

Kestrel is in early development. Today it shows what the tracker sees; it does
not move the cursor yet.

## What it does now

- An eye icon in the menu bar. Its menu has **Show Debug Window**, a
  **Camera** submenu listing the built-in, USB and iPhone cameras, and
  **Quit Kestrel**. The camera you pick is remembered.
- The **Kestrel Debug** window opens at launch. It shows the camera mirrored,
  like a mirror, with your face box in white, eye outlines in green and pupils
  in red.
- Under the picture: frames per second, head angle (yaw, pitch, roll) and,
  for each eye, where the pupil sits in the eye opening (−1 to 1 across and
  up) and how open the eye is.
- The camera runs only while the debug window is open.

## Build and run

Needs macOS 15 or later, Xcode 16 or later, and [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`).

1. Copy `App/Config/Local.xcconfig.example` to `App/Config/Local.xcconfig`
   and set your Apple developer team. Without a team the app still builds,
   but macOS asks for camera access again after every rebuild.
2. Run `make run` to build and open the app, or `make xcodegen` and open
   `Kestrel.xcodeproj` in Xcode.

`make check` runs the unit tests and an unsigned build.

## Roadmap

1. Debug view (done).
2. Calibration: look at dots so Kestrel learns where on screen you're looking.
3. The cursor follows your gaze continuously, held still while you focus.
4. A more precise pupil model.
5. Pause hotkey, multiple screens, and calibration that improves as you click.

## License

MIT. See [LICENSE](LICENSE).
