#!/bin/bash
# Run only in the protected deployment job on a fresh GitHub-hosted Mac.
set -euo pipefail
set +x
umask 077
cd "$(dirname "$0")/.."
[[ ${GITHUB_ACTIONS:-} == true && ${GITHUB_REF:-} == refs/heads/main ]] || exit 1
for name in IOS_DISTRIBUTION_P12 IOS_P12_PASSWORD IOS_APP_STORE_PROFILE IOS_WIDGET_PROFILE ASC_KEY_ID ASC_ISSUER_ID ASC_PRIVATE_KEY; do
    if [[ -z ${!name:-} ]]; then
        echo "::error::Missing testflight environment secret $name. Run the Mac setup again."
        exit 1
    fi
done
[[ "$ASC_KEY_ID" =~ ^[A-Z0-9]{10}$ && "$ASC_ISSUER_ID" =~ ^[A-Fa-f0-9-]{36}$ ]] || exit 1
work=$(mktemp -d "$RUNNER_TEMP/gym-log.XXXXXX")
keychain="$work/signing.keychain-db"
profile_paths=()
security list-keychains -d user | sed -E 's/^ *"//;s/" *$//' > "$work/original"
cleanup() {
    if [[ -s "$work/original" ]]; then
        tr '\n' '\0' < "$work/original" | xargs -0 security list-keychains -d user -s || true
    fi
    security delete-keychain "$keychain" >/dev/null 2>&1 || true
    if (( ${#profile_paths[@]} )); then rm -f "${profile_paths[@]}"; fi
    rm -rf "$work"
}
trap cleanup EXIT

printf '%s' "$IOS_DISTRIBUTION_P12" | base64 -D > "$work/dist.p12"
printf '%s' "$IOS_APP_STORE_PROFILE" | base64 -D > "$work/app.mobileprovision"
printf '%s' "$IOS_WIDGET_PROFILE" | base64 -D > "$work/widget.mobileprovision"
key="$work/AuthKey_$ASC_KEY_ID.p8"
printf '%s' "$ASC_PRIVATE_KEY" | base64 -D > "$key"
unset IOS_DISTRIBUTION_P12 IOS_APP_STORE_PROFILE IOS_WIDGET_PROFILE ASC_PRIVATE_KEY
password=$(openssl rand -hex 24)
security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$password" "$keychain"
security import "$work/dist.p12" -P "$IOS_P12_PASSWORD" -k "$keychain" -T /usr/bin/codesign -T /usr/bin/security
unset IOS_P12_PASSWORD
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" >/dev/null
security list-keychains -d user -s "$keychain"
security find-identity -v -p codesigning "$keychain" | grep 'Apple Distribution:' >/dev/null || {
    echo "::error::The .p12 must include a valid Apple Distribution identity and private key."
    exit 1
}

python3 scripts/signing.py "$work/app.mobileprovision" "$work/widget.mobileprovision" "$work/export.plist" > "$work/signing"
read -r team uuid widget_uuid bundle < "$work/signing"
profiles="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles"
profile_paths=("$profiles/$uuid.mobileprovision" "$profiles/$widget_uuid.mobileprovision")
cp "$work/app.mobileprovision" "${profile_paths[0]}"
cp "$work/widget.mobileprovision" "${profile_paths[1]}"

build="$GITHUB_RUN_NUMBER.$GITHUB_RUN_ATTEMPT"
archive="$work/GymLog.xcarchive"
xcodebuild -quiet -project GymLog.xcodeproj -scheme GymLog -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$archive" \
    "DEVELOPMENT_TEAM=$team" CODE_SIGN_STYLE=Manual 'CODE_SIGN_IDENTITY=Apple Distribution' \
    "APP_PROFILE=$uuid" "WIDGET_PROFILE=$widget_uuid" "CURRENT_PROJECT_VERSION=$build" archive

app="$archive/Products/Applications/GymLog.app"
codesign --verify --deep --strict "$app"
[[ $(plutil -extract CFBundleIdentifier raw "$app/Info.plist") == "$bundle" ]]
[[ $(plutil -extract CFBundleVersion raw "$app/Info.plist") == "$build" ]]
xcodebuild -exportArchive -archivePath "$archive" -exportPath "$work/export" \
    -exportOptionsPlist "$work/export.plist" -allowProvisioningUpdates \
    -authenticationKeyPath "$key" -authenticationKeyID "$ASC_KEY_ID" \
    -authenticationKeyIssuerID "$ASC_ISSUER_ID"
echo "Uploaded Gym Log build $build. [Check processing in App Store Connect](https://appstoreconnect.apple.com/apps)." >> "$GITHUB_STEP_SUMMARY"
