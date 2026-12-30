# Gym Log for TestFlight

The shared GymLog scheme archives the Release configuration. Version 1.0 starts at build 1. Automatic signing is enabled. Signing credentials and the team selection stay on your Mac.

## One-time setup

1. Install the current stable Xcode with the iOS 26 SDK or newer on your Mac. Add the Apple Account enrolled in your developer program under Xcode → Settings → Accounts.
2. Open `GymLog.xcodeproj`. Select the blue GymLog project, then the GymLog app target. In Signing & Capabilities, keep automatic signing on and select your paid team for both configurations.
3. Confirm the bundle ID. The project keeps `com.gymlog.carbon` for continuity. If that identifier is unavailable and you have no existing app record, enter an identifier you control. Use the same identifier in Xcode and App Store Connect. Changing identifiers creates a separate app with separate local history.
4. Run on your iPhone once. Xcode can register the App ID with your team. Check the animation, start and resume a workout, save it, and relaunch to confirm the history is still there.
5. In [App Store Connect](https://appstoreconnect.apple.com/apps), use an existing matching record or choose **+ → New App**. Choose iOS, your available app name, English, your registered bundle ID and a unique SKU such as `gym-log-ios-001`. Only create this record once.

## Upload a build

1. If an earlier upload already used this build number, increment Build under the target’s General tab. Keep the same bundle ID. The optional local preflight is `bash scripts/check-release.sh`. It produces an unsigned archive for verification only.
2. Choose the GymLog scheme and **Any iOS Device (arm64)**. Use **Product → Archive**. In Organizer, select the signed archive, choose **Distribute App → App Store Connect → Upload**, and follow the signing and validation prompts.
3. Wait for processing in App Store Connect → TestFlight. The app has no login, external API, analytics SDK or custom encryption. Its Info.plist declares no non-exempt encryption. Reassess that declaration if networking or dependencies change.
4. Under Internal Testing, create a group, add the processed build, and add your App Store Connect user. Install [TestFlight](https://apps.apple.com/app/testflight/id899247664) on the iPhone and accept the invitation. Internal builds expire after 90 days. External testing can require additional beta review and contact details.

## Suggested What to Test

Try both themes. Complete a three-set chest press, change the seat note and pause rest. Background the app and return. Undo a set and correct the weight. Switch to a dumbbell exercise, finish the workout and check your volume and muscle map. Try a heavier set next session and check the record. Confirm saved history survives a relaunch.
