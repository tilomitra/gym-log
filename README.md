# Gym Log

A SwiftUI workout log for iPhone running iOS 17 or later. It includes two seven-exercise routines, an open workout builder and thirteen bundled, silent technique loops. The first launch starts with an empty history. No account or network connection is required on iPhone.

## Run on iPhone

1. Open `GymLog.xcodeproj` on a Mac with Xcode 16 or later. Choose the GymLog scheme and an iPhone simulator, then click Run.
2. To use your own iPhone, sign into Xcode with your Apple ID, select the GymLog target, and choose your team in Signing & Capabilities. Use a unique bundle identifier if the included identifier is unavailable.
3. Connect and select your iPhone, enable Developer Mode if prompted and click Run. Keep the same team and bundle identifier for subsequent installs to preserve local data.

## Use the app

- The sliders on Train open Settings. Choose System, Light or Dark, pounds or kilograms, a Monday-to-Sunday workout goal and a rest interval. A zero interval disables auto rest.
- Choose Full Body A, Full Body B or Open. The plus next to Exercises adds a movement mid-workout. Select any exercise in the workout to switch to it.
- Tap the weight or rep count to enter a number directly, or use the adjacent buttons. Enter the weight of one dumbbell for dumbbell exercises. A set can have zero added weight.
- The next set suggests values from the corresponding set last time. Tap a logged row to edit or delete it. Changes to a draft only count when logged. The down arrow minimizes the session. Resume workout reopens the active exercise.
- Open How to for a looping demo, short cues and a personal setup note. Custom exercises have notes. The models are simplified and actual machines vary.
- Choose Finish, then Save workout. Only logged sets count. The Progress chart shows the heaviest set in each selected session, in workout order. Personal bests are all-time highs. Changing units converts the display without overwriting weights.
- History lets you review or delete a completed session. Deletion recalculates records. Data stays in the app's local storage. There is no cloud sync. Deleting the app can remove its history.

## Build notes

The Xcode target includes the source in GymLog/Sources, the icon, Barlow Condensed with its OFL license, a privacy manifest and media. The web preview compiles the same Swift sources with a SwiftUI subset. It draws projected Blender poses in place of AVFoundation video and uses a vector cover. Reloading that temporary preview resets preview data. The native code uses AVPlayerLooper, local UserDefaults storage and bundled media.

Design source files and render tools are in design. They are not needed to run the Xcode project.
