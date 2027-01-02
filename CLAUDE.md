# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Gym Log is an offline SwiftUI workout log for iPhone (iOS 26+, Xcode 26+). It has no third-party runtime dependencies, networking or accounts.

## Commands

Run from the repository root.

```sh
# Full preflight, same as CI: model tests, unsigned Release archive, bundled media checks
bash scripts/check-release.sh

# Model tests only (fast, runs on macOS without a simulator)
out=$(mktemp -d); xcrun swiftc GymLog/Sources/Log.swift Tests/main.swift -o "$out/t" && "$out/t"

# Signing safeguards (CI also runs `bash -n scripts/upload-testflight.sh`)
python3 Tests/test_signing.py
python3 Tests/test_signing.py SigningTests.test_export   # single test

# Type-check the app without building
xcrun --sdk iphonesimulator swiftc -typecheck -target arm64-apple-ios26.0-simulator GymLog/Sources/*.swift

# Simulator build
out=$(mktemp -d); xcodebuild -quiet -project GymLog.xcodeproj -target GymLog -sdk iphonesimulator \
  -configuration Debug SYMROOT="$out" OBJROOT="$out/obj" build
# App: $out/Debug-iphonesimulator/GymLog.app
# Leave signing on: with CODE_SIGNING_ALLOWED=NO the App Group is missing and the widgets stay empty.
```

If `-scheme GymLog` builds (including the archive in `check-release.sh`) fail with "iOS … is not installed", the matching iOS platform is missing from Xcode > Settings > Components. The `-target`/`-sdk` build above works without it.

There is no XCTest target or linter. `Tests/main.swift` is a top-level script of `precondition`s, so it stops at the first failure and individual cases cannot be run alone. `Tests/Media.swift` is a separate executable that takes a built `.app` path and checks every exercise's artwork and video. Both compile against `Log.swift` alone.

## Architecture

**Model: `Log.swift`.** Foundation only; keep SwiftUI/UIKit out so the tests still compile. It holds the exercise `library`, `Workout`, `Logbook`, the workout generator (`Plan`) and formatting helpers. Rest-timer methods take the current time as a parameter (`at: now`) for testability.

**UI: one `GymLog` view.** Declared in `GymLog.swift` with all `@State`, theme colors and shared components (`text`, `figure`, `primary`, `quiet`, `circle`, `segment`). `Train.swift` (building a workout), `Workout.swift`, `Rest.swift`, `Stretch.swift`, `Stats.swift` and `Health.swift` add screens and actions as `extension GymLog`.

**Navigation (iOS).** `go("...")` is the only way to move. `page` is the visible destination, `root` the screen under any sheet or alert, and `tab` the selected tab. Native containers are derived from these:
- Tabs (`Train`, `Progress`, `History`, `Library`) are a system `TabView`, each with its own `NavigationStack`. `Library` is the search tab. `Details` is pushed on the current tab.
- `isCover` pages (`Workout`, `Rest`, `Summary`, `Stretch`) share one full-screen cover with a zoom transition. A workout in progress shows in the tab bar's bottom accessory.
- `isModal` pages are sheets, except `Delete` and `Discard`, which are confirmation dialogs. A new one needs entries in `isModal` and `sheetContent`.
- Opening a cover from a sheet over the tabs goes through `pending`, because the sheet has to finish closing first.

**Look.** Black, white and gray, plus one cobalt `accent` used only for the muscle map in Progress > Muscles (with its `MuscleScan` entrance on iOS) and the scale under it. The female figure (`Logbook.female`) is the male paths reshaped by `feminine` in `Anatomy.swift`, plus its own chest and bun. Weights regular and medium only, at most one filled panel per screen. `red` means a new record or a destructive action, nothing else. Records come from `Logbook.isRecord` during a workout and `freshRecords` afterwards, which clears once another workout is saved. `Media.swift` recolors the demo videos at playback so their encoded backdrop matches `base`; change both together.

**Generated workouts.** Train always shows a ready `Plan`, held in `@State` and never saved. A focus is an ordered list of `places`, each a pool of exercise ids; `choose` fills a place with the exercise done longest ago, so the result depends only on the history and `turn` (Shuffle). An item with `mine` was picked by hand and survives Shuffle. `suggestedFocus` compares when push, pull and leg muscles were last trained, not workout names, so older `Full Body A`/`B` sessions still count. The widgets show the same `suggestedPlan`.

**Stretching.** `StretchSession` in `Log.swift` is a fixed list of holds on one clock. It is held in `@State`, never saved, and does not count toward history, the weekly goal or Apple Health. Leaving the screen or the app pauses it. Train offers it only while no workout is in progress. Each `Stretch` id names its media, which shows the right side and is mirrored in the app for the left. The scenes are in `design/stretches.py` and render with `render-loops.sh`. Keep `length` at 600 seconds when you change `steps`; the tests check it.

**Editing past workouts.** Workout details has no edit mode. Tapping a set opens the workout’s own steppers and keypad under it. These read and write `working`, which is the set in `past` (a finished workout) or else `draft` (the next set to log). Changes are saved at once. `undo` keeps the lifts and sets from before the last change until you leave Details, and restores only those.

**Persistence.** The whole `Logbook`, including the workout in progress, is one JSON value in `UserDefaults` under `gym-log.book.1`, saved on any change to `book`. If decoding fails, `load()` starts an empty `Logbook`, but first copies the raw data to `gym-log.book.1.unread`. Every later launch tries the copies again and merges a readable one back with `restore(_:)`, so extend that when you add a property to `Logbook`. This is a safety net: an incompatible model change still hides the user's history until a fixed version ships. New stored properties must be optional (a default value alone does not make synthesized `Codable` tolerate a missing key); `Tests/main.swift` has a legacy-data check to extend.

**Widgets: `GymLog/Widgets/`.** A second target, `GymLogWidgets` (`com.gymlog.carbon.widgets`), compiles `Widgets.swift` with `Log.swift` and bundles `Thumbnails`. It is read-only. `Logbook.save()` also writes a copy to the App Group `group.com.gymlog.carbon`, which the widgets read with `Logbook.shared()`; the app itself only ever loads from its own defaults. `GymLog.swift` reloads the widgets when `active`, `history` or `goal` changes, so extend that check if a widget starts to show something else. Taps arrive as `gymlog://workout` or `gymlog://week` in `open(_:)`. Entries cover the end of the rest and each midnight. Views must also read when the system tints them one color, so show state with shape or opacity.

**Apple Health: `Health.swift`.** iOS only and write only, off until `book.health` is true. `Logbook.finish` gives a workout a `healthID` while the setting is on, and `delete` queues that id in `healthRemovals`. `syncHealth()` sends both after a save, after a deletion and whenever the app becomes active, so failed items retry. Always add and remove finished workouts through `finish` and `delete`. Edits to sets need no update in Health, but a change to a workout's name, start or end would. HealthKit has no fields for sets, reps or weights, so only the start, end and name are saved, with no calorie estimate.

**Data conventions.**
- Weights are always stored in pounds. Convert only at display/input through `Logbook.scale`, `show` and `weight`. Use `beatsRecord` for records, since it ignores kg rounding differences.
- Only append to `library`. Exercise ids are persisted and also name the media files, so don't rename them.
- Custom exercises have ids `custom<N>`, muscle `Other` and no cues. Empty `cues` is what marks an exercise as custom and without media.
- Dumbbell weights are per hand.

**Two platforms from the same sources.** `#if os(iOS)` is the real app (system tab bar, sheets and Liquid Glass, AVFoundation video loops, haptics). The `#else` branches serve a WebAssembly preview that swaps full pages in `content` and uses vector sketches and `Poses.swift` instead. Its build tooling is not in this repo, so keep both branches in step when editing. `Poses.swift` is generated by `design/preview-poses.py`; don't edit it by hand.

## Adding an exercise

1. Append the `Lift` in `Log.swift` with three cues. Update `equipment` if it isn't a machine and `group` if its muscle is new. Add its id to the pools above `places` so that generated workouts use it.
2. Model it in the Blender scenes (`design/guides.py`), add the id to its `guides` list and the default list in `design/v3/render-loops.sh`, then run `bash design/v3/render-loops.sh <id>` (Blender 4.3, FFmpeg; `GYM_METAL=1` for GPU). This writes `<id>.png`, `<id>.mp4`, `<id>Light.mp4` and `Thumbnails/<id>.png` to `GymLog/Resources`; intermediates go to `../scratch`.
3. Add the PNG and both MP4s to `GymLog.xcodeproj/project.pbxproj`. It lists files explicitly, as it does for new Swift files. `Thumbnails` is a folder reference and needs no entry.
4. Regenerate `Poses.swift` with `blender -b -P design/preview-poses.py` and extend `Tests/main.swift`.

`design/v3/` holds the current design references and render tools; the files directly in `design/` are mostly the earlier study, though `guides.py`, `press.py`, `cover.py` and `preview-poses.py` are still used. Scripts load each other with `exec` on source split at marker strings such as `args=sys.argv`, so don't change those lines casually. See `design/v3/README.md`.

## Release

Every push to `main` runs the checks and, when the `TESTFLIGHT_ENABLED` Actions variable is `true`, uploads a signed build to TestFlight. Pull requests only run the checks. `scripts/upload-testflight.sh` runs only in GitHub Actions. CI sets the build number from the run number and attempt. `scripts/signing.py` requires exactly the app's bundle identifier and the same one with `.widgets`, each with its own profile that includes the App Group. The app's profile must also include HealthKit. The profiles reach the targets as the build settings `APP_PROFILE` and `WIDGET_PROFILE`, which are empty in local builds. Setup and credential rotation are in `TESTFLIGHT.md`.
