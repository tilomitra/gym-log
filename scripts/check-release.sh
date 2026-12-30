#!/bin/bash
# Local preflight or CI. No developer identity or App Store credentials needed.
set -euo pipefail
cd "$(dirname "$0")/.."
out=$(mktemp -d "${TMPDIR:-/tmp}/gymlog.XXXXXX")
xcodebuild -version
xcrun swiftc GymLog/Sources/Log.swift Tests/main.swift -o "$out/workout-tests"
"$out/workout-tests"
xcodebuild -quiet -project GymLog.xcodeproj -scheme GymLog -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$out/GymLog.xcarchive" \
    CODE_SIGNING_ALLOWED=NO archive
app="$out/GymLog.xcarchive/Products/Applications/GymLog.app"
test -x "$app/GymLog"
plutil -lint "$app/Info.plist" "$app/PrivacyInfo.xcprivacy"
widgets="$app/PlugIns/GymLogWidgets.appex"
test -x "$widgets/GymLogWidgets"
test -s "$widgets/Thumbnails/chest.png"
plutil -lint "$widgets/Info.plist" "$widgets/PrivacyInfo.xcprivacy"
for file in GymLog/Resources/*.{mp4,png} GymLog/Resources/Anton-Regular.ttf; do
    test -s "$app/$(basename "$file")" || { echo "Missing $file"; exit 1; }
done
xcrun swiftc GymLog/Sources/Log.swift Tests/Media.swift -o "$out/media-tests"
"$out/media-tests" "$app"
echo "Unsigned archive verified at $out/GymLog.xcarchive"
