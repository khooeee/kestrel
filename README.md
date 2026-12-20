# Kestrel

A Mac menu bar app that moves the cursor to where you look, using your webcam.
Everything runs on your Mac; video never leaves it.

Kestrel is in early development. It can calibrate and show where it thinks
you're looking; it does not move the cursor yet.

## What it does now

- An eye icon in the menu bar. Its menu has **Calibrate…**, **Show Gaze Dot**,
  **Show Debug Window**, a **Camera** submenu listing the built-in, USB and
  iPhone cameras, and **Quit Kestrel**. The camera you pick is remembered.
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
- The **Kestrel Debug** window opens at launch. It shows the camera mirrored,
  like a mirror, with your face box in white, eye outlines in green and pupils
  in red.
- Under the picture: frames per second, head angle (yaw, pitch, roll) and,
  for each eye, where the pupil sits relative to the middle of the eye
  corners (in eye widths, across and up) and how open the eye is.
- The camera runs only while the debug window, calibration or gaze dot is up.

Accuracy is limited for now: Apple's face tracking places pupils roughly, and
moving your head after calibrating shifts the dot. Later steps address both.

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
3. The cursor follows your gaze continuously, held still while you focus.
4. A more precise pupil model.
5. Pause hotkey, multiple screens, and calibration that improves as you click.

## License

MIT. See [LICENSE](LICENSE).
