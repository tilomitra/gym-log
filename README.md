<div align="center">

<picture><source media="(prefers-color-scheme: dark)" srcset="screenshots/readme/icon-dark.png"><img src="screenshots/readme/icon.png" width="112" alt="Gym Log app icon"></picture>

# Gym Log

**A quiet, offline workout log for iPhone.**<br>
Log a set in one tap, rest, and see what you lifted last time.

[![Build](https://img.shields.io/github/actions/workflow/status/tilomitra/gym-log/ios.yml?branch=main&label=build)](https://github.com/tilomitra/gym-log/actions/workflows/ios.yml)
[![iOS 26+](https://img.shields.io/badge/iOS-26%2B-black)](#getting-started)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-no%20dependencies-black)](#architecture)
[![MIT License](https://img.shields.io/badge/license-MIT-black)](LICENSE)

[Features](#features) · [Getting started](#getting-started) · [Architecture](#architecture) · [Contributing](#contributing)

<picture><source media="(prefers-color-scheme: dark)" srcset="screenshots/readme/train-dark.png"><img src="screenshots/readme/train-light.png" width="30%" alt="Train tab with a suggested Lower workout, the focus choices above it and its exercises below"></picture> <picture><source media="(prefers-color-scheme: dark)" srcset="screenshots/readme/workout-dark.png"><img src="screenshots/readme/workout-light.png" width="30%" alt="Logging the third set of back squat, with the previous sets above the weight and rep steppers"></picture> <picture><source media="(prefers-color-scheme: dark)" srcset="screenshots/readme/rest-dark.png"><img src="screenshots/readme/rest-light.png" width="30%" alt="Rest timer after a new max weight, with the next exercise below"></picture>

</div>

## Features

- **Fast logging.** Weight and reps start from the same set last time. Adjust with the steppers or type a value, then log it.
- **Rest timer.** Starts after each set. Pause it, add or remove 15 seconds, or skip it.
- **A workout for any day.** Pick Full body, Upper, Lower, Push or Pull and get a complete workout at once, led by the muscles you rested longest. Change its length, shuffle it, swap any exercise, choose your own muscles, or start from an empty list.
- **Ten minutes of stretching.** A guided, bodyweight session for your hips, legs and full body. Each stretch has a looping 3D demonstration. The timer moves from one stretch to the next and your iPhone vibrates at each change.
- **26 exercises, all animated.** Machines, dumbbells and the main barbell lifts. Each has a looping 3D demonstration, three technique cues and room for your setup notes. Add custom exercises for anything else.
- **Records.** A new max weight turns red as soon as you log it, and again in the workout recap.
- **Fix mistakes later.** Tap any set in a past workout to correct it. Add or delete sets and exercises, and undo the last change.
- **Pounds or kilograms, light or dark.** Switch either at any time.
- **Apple Health, if you want it.** Turn on **Save to Apple Health** in Settings to save the time and length of each finished workout there. Gym Log never reads your health data.
- **Private by design.** No account, network access, analytics or ads. Your sets and weights stay on your iPhone.

### See your progress

Follow max weight and volume over 4, 8 or 12 weeks, or all time. The muscle map shows which groups you trained this week.

<div align="center">

<picture><source media="(prefers-color-scheme: dark)" srcset="screenshots/readme/progress-dark.png"><img src="screenshots/readme/progress-light.png" width="30%" alt="Strength chart for chest press over eight weeks, with personal bests"></picture> <picture><source media="(prefers-color-scheme: dark)" srcset="screenshots/readme/muscles-dark.png"><img src="screenshots/readme/muscles-light.png" width="30%" alt="Muscle map shaded by the sets done this week"></picture>

</div>

### Widgets

**Workout** shows your next workout, or the current exercise and rest timer during a workout. **This week** counts workouts against your weekly goal. Both come in Home Screen and Lock Screen sizes.

<div align="center">

<picture><source media="(prefers-color-scheme: dark)" srcset="screenshots/readme/widgets-dark.png"><img src="screenshots/readme/widgets-light.png" width="70%" alt="This week and Workout widgets on the Home Screen, with a rest timer running"></picture>

</div>

## Getting started

You need a Mac with **Xcode 26** or later. Gym Log runs on **iOS 26** or later and is not on the App Store, so you build it yourself.

```sh
git clone https://github.com/tilomitra/gym-log.git
cd gym-log
open GymLog.xcodeproj
```

**In the simulator:** choose the GymLog scheme and an iPhone, then click Run.

**On your iPhone:**

1. Sign in to Xcode with your Apple Account.
2. Under Signing & Capabilities, choose your team for both the **GymLog** and **GymLogWidgets** targets.
3. If the identifiers are taken, use your own. [TESTFLIGHT.md](TESTFLIGHT.md) lists each place to change.
4. Connect your iPhone, turn on Developer Mode if asked, and click Run.

To send builds to testers from GitHub Actions, follow [TESTFLIGHT.md](TESTFLIGHT.md).

> [!IMPORTANT]
> There is no cloud sync or export. Deleting the app can delete your history.

## Good to know

- Dumbbell weights are per hand, in the log and in volume totals.
- Tap a logged set to correct or delete it. **Undo** on the rest screen takes back the last one.
- After three sets, Gym Log suggests the next unfinished exercise. You can switch or add sets whenever you like.
- Set Auto rest to **Off** in Settings to stop the timer from starting.
- Search understands names, muscles and equipment. Try `RDL` or `machine quads`.
- Each set counts once, toward the exercise’s main muscle group.

## Architecture

Gym Log is plain SwiftUI with no third-party runtime dependencies.

| Path | What it holds |
|---|---|
| [`GymLog/Sources/Log.swift`](GymLog/Sources/Log.swift) | The model: exercises, routines, workouts, records and storage. Foundation only |
| [`GymLog/Sources/`](GymLog/Sources) | The app: one `GymLog` view, extended by a file per area |
| [`GymLog/Widgets/`](GymLog/Widgets) | The WidgetKit extension, which reads a copy of the log through an App Group |
| [`Tests/`](Tests) | Model, bundled media and signing checks |
| [`design/`](design) | Blender scenes and render tools for the demonstrations, plus [design references](design/v3/) |

The same sources also build a WebAssembly preview, which uses vector sketches in place of video. [CLAUDE.md](CLAUDE.md) covers navigation, data rules and how to add an exercise in detail.

## Contributing

[Issues](https://github.com/tilomitra/gym-log/issues) and pull requests are welcome. For a larger change, open an issue first so we can agree on the approach.

Before you open a pull request, run the checks that CI runs:

```sh
bash scripts/check-release.sh
python3 Tests/test_signing.py
```

Two rules protect people’s saved workouts: new stored properties must be optional, and exercise ids and their order never change.

## License

[MIT](LICENSE) © Tilo Mitra. The bundled fonts keep their own [SIL Open Font License](GymLog/Resources/Anton-OFL.txt).
