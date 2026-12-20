# Kestrel

A Mac menu bar app that moves the cursor to where you look, using your webcam.
Everything runs on your Mac; video never leaves it.

Kestrel is in early development. After a short calibration, the cursor follows
your gaze; you click with the trackpad as usual.

## What it does now

- An eye icon in the menu bar. Its menu has **Follow Gaze** (⌃⌥⌘G),
  **Calibrate…**, **Show Gaze Dot**, **Show Debug Window**, a **Model** submenu, a **Camera**
  submenu listing the built-in, USB and iPhone cameras, and **Quit Kestrel**.
  The camera you pick is remembered. The icon fills in while Follow Gaze is on.
- **Follow Gaze** moves the real cursor to where you look on the calibrated
  screen, so hover effects work. ⌃⌥⌘G turns it on and off from any app.
  The cursor holds still while you look around one spot, and moves once you
  look clearly elsewhere (about 70 points away). Moving, scrolling or clicking
  the trackpad pauses gaze for a second, and gaze then picks up from where
  your hand left the cursor. Gaze leaves the cursor alone while a button is
  held or while it's on another screen. The first time, macOS asks for
  Accessibility permission, which lets Kestrel move the cursor. Follow Gaze
  comes back on at the next launch if it was on.
- **Calibrate…** dims the screen the pointer is on and shows 9 dots, then 4
  check dots. Look at each until it shrinks away, keeping your head still.
  It takes about 20 seconds. The result shows each check dot as a ring, a red
  dot where Kestrel thought you looked, and the average error in centimeters.
  Press Return to save, R to try again, or Esc to cancel. If your eyes drop
  out of view, the dot waits and a hint appears.
- After saving, **Show Gaze Dot** turns on: a red dot over that screen follows
  where Kestrel thinks you're looking. It ignores the mouse, so you can keep
  working. It holds still through blinks and hides when your eyes are out of
  view. The calibration is kept between launches.
- The **Kestrel Debug** window opens at launch until you've calibrated; after
  that, Kestrel starts quietly in the menu bar. It shows the camera mirrored,
  like a mirror, with your face box in white, eye outlines in green and pupils
  in red.
- **Model** switches between **Apple Vision** (the default), **MediaPipe Iris** and **Intel**.
  Each remembers its own calibration and average check-dot error. Lower is better.
  Pick an uncalibrated model to start calibration. Follow Gaze stays off until
  you turn it back on. An existing Iris calibration is kept. Recalibrate to add
  a score if you see “Calibrated” in the menu.
- Intel estimates gaze from both eyes and your head angle. It skips frames
  when either eye is closed. The debug picture still shows Vision's landmarks.
  Rebuild and verify the bundled model with `uv run tools/intel-model/convert.py`.
- The readouts show frames per second, the selected model, head angle (yaw, pitch, roll) and,
  for each eye, where the pupil sits relative to the middle of the eye
  corners (in eye widths, across and up) and how open the eye is.
- The camera runs only while Follow Gaze, the debug window, calibration or the
  gaze dot is on.

Moving your head after calibrating still shifts the estimate; a later step
addresses that. Compare scores using the same camera, screen and seating position.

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
2. Calibration and gaze dot (done).
3. The cursor follows your gaze continuously, held still while you focus (done).
4. Compare pupil models (done).
5. Pause hotkey, multiple screens, and calibration that improves as you click.

## License

MIT. See [LICENSE](LICENSE). The bundled MediaPipe Iris and Intel models use
Apache 2.0. See [third-party notices](THIRD_PARTY_NOTICES.md).
