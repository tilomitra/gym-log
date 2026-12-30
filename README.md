# Gym Log

An offline SwiftUI workout log for iPhone running iOS 26 or later. Start Full Body A or B, or make an open workout. Choose **Open workout** or **Add exercise** to search the 19 built-in exercises by name, muscle or equipment. Try `RDL` for Romanian deadlift or `quads` for hack squat and leg extension. Each exercise includes a silent 3D demonstration, technique cues and personal setup notes.

[Install and distribute with TestFlight](TESTFLIGHT.md) · [Release checks](https://github.com/tilomitra/gym-log/actions/workflows/ios.yml) · [Design references](design/v3/)

## Run on iPhone

Open `GymLog.xcodeproj` in Xcode 26 or later. Choose the GymLog scheme and an iPhone simulator, then click Run. For a device, sign into Xcode with your Apple Account, select the GymLog target and choose your team under Signing & Capabilities, then do the same for GymLogWidgets. Connect and select your iPhone, enable Developer Mode if prompted and click Run. Use the same team and bundle identifier for updates.

## Use the app

- Switch routines with the arrows next to Start workout. Use the sun or moon to switch themes, or select System in Settings. Settings also controls pounds or kilograms, weekly goals and rest duration.
- Tap the exercise animation to see instructions or save a seat setting. Tap the arrows beside the exercise name to switch exercises or add one. Tap a weight or rep count to enter a value directly. Dumbbell weights are per hand.
- The logger suggests values from the corresponding set last time. Tap a completed set to correct or remove it. After three sets, the next unfinished exercise is suggested. You can switch exercises or log extra sets at any time.
- Tap the timer to pause and resume, adjust by 15 seconds, or skip rest. Undo takes the last set back to the editor. The down arrow minimizes a workout. Resume returns to the active session. Set rest to zero to turn the timer off.
- Finish and save to review the recap. Only logged sets count. Progress shows per-session max weights, volume and weekly muscle coverage. The chart plots workouts in order. The change compares the first and most recent sessions in the selected period. Volume sums logged weight times reps. Each set counts once toward its primary group. Custom exercises count in totals and are listed separately.
- History shows each saved workout. Deleting one recalculates records. Workouts and settings stay on the phone. There is no cloud sync. Deleting the app can remove your history.
- Two widgets are available for the Home Screen and Lock Screen. **Workout** shows your next routine, or the current set and rest timer during a workout. **This week** counts workouts against your weekly goal. Tap either one to open that part of the app.

## Development

Run `bash scripts/check-release.sh` on macOS for model tests and an unsigned Release archive. GitHub Actions runs the same check. After [one-time setup](TESTFLIGHT.md), each successful push to main also uploads a signed build to TestFlight. No third-party runtime dependencies are required. The native app uses AVFoundation and a bundled Anton font. The WebAssembly preview uses the same Swift sources with simplified vector artwork, system fonts and projected poses in place of native video. Preview data is temporary.

The original design boards are references with sample data. The iPhone app starts empty. The Blender scenes and render tools under `design/` are optional for development.
