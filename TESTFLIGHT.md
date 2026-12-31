# Gym Log for TestFlight

After setup, every push to `main` runs the tests and the unsigned iPhone Release archive check. A separate macOS job signs and uploads the build to App Store Connect. Pull requests only run the checks. The pipeline queues pushes and uses the GitHub run number and attempt as the build number, for example `12.1`. It never submits the app for public release.

## One-time setup on your Mac

You need an active Apple Developer Program membership, Xcode 26 or later, Python 3 and GitHub admin access to [tilomitra/gym-log](https://github.com/tilomitra/gym-log). Keep signing files outside the repository.

1. **Confirm the app record.** Under [Identifiers](https://developer.apple.com/account/resources/identifiers/list), register the App Group `group.com.gymlog.carbon`, then the App IDs `com.gymlog.carbon` and `com.gymlog.carbon.widgets` if needed. Enable App Groups on both App IDs and assign that group. The widgets read workouts through it. Enable HealthKit on `com.gymlog.carbon` only. In [App Store Connect](https://appstoreconnect.apple.com/apps), select the matching app or choose **+ → New App**. Choose iOS, an available name, your bundle ID and a unique SKU. If the identifier is unavailable or you already use another ID, change the bundle identifier of both targets for both configurations in Xcode, keeping `.widgets` at the end of the second. Change the group too, in both `.entitlements` files, `Log.swift` and `scripts/signing.py`. Push that change first. Keep the same ID for future updates.
2. **Export an Apple Distribution identity.** In Xcode → Settings → Accounts, select your team and open Manage Certificates. Create an Apple Distribution certificate if you do not have a usable one. In Keychain Access → My Certificates, find the Apple Distribution entry with its private key. Export the identity as a password-protected `.p12`. Keep that password for the setup command.
3. **Download two App Store Connect profiles.** In [Profiles](https://developer.apple.com/account/resources/profiles/list), create an iOS App Store Connect distribution profile for each of the two App IDs. Select the certificate from step 2 for both. Download the `.mobileprovision` files. Recreate a profile if you change its App Groups or HealthKit later.
4. **Create a team API key.** In [App Store Connect → Users and Access → Integrations](https://appstoreconnect.apple.com/access/integrations/api), request API access if necessary. Under Team Keys create a dedicated key with the Developer role for uploading builds. Copy the Issuer ID and download `AuthKey_XXXXXXXXXX.p8`. Apple only offers the private key download once.
5. **Run the helper.** In Terminal, from your local gym-log checkout, run the following commands. Install [GitHub CLI](https://cli.github.com/) first if needed. Skip login if already authenticated as a repo admin.

```sh
git switch main
git pull --ff-only
gh auth login
python3 scripts/setup-testflight.py
```

Drag each requested file into Terminal and press Return. Enter the export password at the hidden prompt. The helper reads the key ID from its filename, verifies that the profiles match the project and configures the GitHub environment. It sends secrets directly to GitHub using `gh` and starts the first upload from the current remote `main`. Keep all private files and passwords out of chat, Git, issues and Actions logs.

## Install and receive updates

- Watch [iOS release and TestFlight](https://github.com/tilomitra/gym-log/actions/workflows/ios.yml). A skipped upload means checks alone ran. A successful upload still needs Apple processing.
- Under your app’s TestFlight tab, create an internal testing group and select **Enable automatic distribution**. Add your App Store Connect user. Assign the first build manually if it processed before you created the group.
- Accept the invitation in [TestFlight](https://apps.apple.com/app/testflight/id899247664) on your iPhone. Turn on Automatic Updates for Gym Log if desired. Builds expire after 90 days. External testing may require beta review.

## Controls and troubleshooting

- **Pause uploads** by setting the repository Actions variable `TESTFLIGHT_ENABLED` to `false`. Use `true` to resume. For a fresh build without a push, run the workflow manually on `main`. For a build-number conflict, start a new workflow run rather than rerunning a much older build.
- **Rotate signing material** by rerunning the helper with the current files. It updates seven [testflight environment](https://github.com/tilomitra/gym-log/settings/environments) secrets. The .p12, .mobileprovision and .p8 files are Base64 encoded as `IOS_DISTRIBUTION_P12`, `IOS_APP_STORE_PROFILE`, `IOS_WIDGET_PROFILE` and `ASC_PRIVATE_KEY`. The other values are `IOS_P12_PASSWORD`, `ASC_KEY_ID` and `ASC_ISSUER_ID`.
- **Check access** if setup stops. The environment must permit only the branch `main`. The helper creates this rule on a new environment and refuses broader existing rules. Required reviewers on the environment will pause automatic deployment. Review who can merge or push to `main` since that code can use the signing credentials. Consider a branch ruleset requiring review.
- **If signing fails**, verify that the exported identity contains the private key and both profiles include that same certificate. Renew expired profiles and certificates. For an upload rejection, check team permissions, Apple agreements, bundle ID and version in App Store Connect.

## Manual upload from Xcode

1. If an earlier upload already used this build number, increment Build under the target’s General tab. Keep the same bundle ID. The optional local preflight is `bash scripts/check-release.sh`. It produces an unsigned archive for verification only.
2. Choose the GymLog scheme and **Any iOS Device (arm64)**. Use **Product → Archive**. In Organizer, select the signed archive, choose **Distribute App → App Store Connect → Upload**, and follow the signing and validation prompts.
3. Wait for processing in App Store Connect → TestFlight. The app has no login, external API, analytics SDK or custom encryption. Its Info.plist declares no non-exempt encryption. Reassess that declaration if networking or dependencies change.
4. Under Internal Testing, create a group, add the processed build, and add your App Store Connect user. Install [TestFlight](https://apps.apple.com/app/testflight/id899247664) on the iPhone and accept the invitation. Internal builds expire after 90 days. External testing can require additional beta review and contact details.

## Suggested What to Test

Try both themes. Complete a three-set chest press, change the seat note and pause rest. Background the app and return. Undo a set and correct the weight. Switch to a dumbbell exercise, finish the workout and check your volume and muscle map. Try a heavier set next session and check the record. Confirm saved history survives a relaunch. Turn on Save to Apple Health in Settings, finish a workout and check it in the Health app, then delete it in Gym Log and check that it is gone. Add both widgets to the Home Screen and Lock Screen, log a set and check that they update.
