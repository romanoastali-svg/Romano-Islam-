#!/usr/bin/env bash
set -euo pipefail

: "${IOS_DISTRIBUTION_P12:?Missing IOS_DISTRIBUTION_P12}"
: "${IOS_DISTRIBUTION_PASSWORD:?Missing IOS_DISTRIBUTION_PASSWORD}"
: "${IOS_PROVISIONING_PROFILE:?Missing IOS_PROVISIONING_PROFILE}"
: "${ASC_KEY_ID:?Missing ASC_KEY_ID}"
: "${ASC_ISSUER_ID:?Missing ASC_ISSUER_ID}"
: "${ASC_PRIVATE_KEY:?Missing ASC_PRIVATE_KEY}"
[[ "$ASC_KEY_ID" =~ ^[[:alnum:]]+$ ]]

umask 077
build_dir=$(mktemp -d)
keychain="$build_dir/romano.keychain-db"
profile_path=
trap 'security delete-keychain "$keychain" >/dev/null 2>&1 || true; if [[ -n "$profile_path" ]]; then rm -f "$profile_path"; fi; rm -rf "$build_dir"' EXIT
keychain_password=$(openssl rand -hex 24)
printf '%s' "$IOS_DISTRIBUTION_P12" | base64 -D > "$build_dir/distribution.p12"
printf '%s' "$IOS_PROVISIONING_PROFILE" | base64 -D > "$build_dir/distribution.mobileprovision"
security cms -D -i "$build_dir/distribution.mobileprovision" > "$build_dir/profile.plist"
profile_uuid=$(/usr/libexec/PlistBuddy -c 'Print :UUID' "$build_dir/profile.plist")
team_id=$(/usr/libexec/PlistBuddy -c 'Print :TeamIdentifier:0' "$build_dir/profile.plist")
app_id=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:application-identifier' "$build_dir/profile.plist")
[[ "$profile_uuid" =~ ^[0-9A-Fa-f-]{36}$ && "$team_id" =~ ^[A-Z0-9]{10}$ ]]
if [[ "$app_id" != "$team_id.de.romano-islam.app" ]]; then
    echo 'Provisioning profile must be for de.romano-islam.app.'
    exit 1
fi

security create-keychain -p "$keychain_password" "$keychain"
security set-keychain-settings -lut 1800 "$keychain"
security unlock-keychain -p "$keychain_password" "$keychain"
security import "$build_dir/distribution.p12" -k "$keychain" -P "$IOS_DISTRIBUTION_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$keychain_password" "$keychain"
security list-keychains -d user -s "$keychain"

profiles_dir="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles_dir"
profile_path="$profiles_dir/$profile_uuid.mobileprovision"
cp "$build_dir/distribution.mobileprovision" "$profile_path"

xcodebuild -project RomanoIslam.xcodeproj -scheme RomanoIslam \
    -destination 'generic/platform=iOS' -archivePath "$build_dir/RomanoIslam.xcarchive" \
    CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM="$team_id" \
    CODE_SIGN_IDENTITY='Apple Distribution' PROVISIONING_PROFILE_SPECIFIER="$profile_uuid" \
    CURRENT_PROJECT_VERSION="${GITHUB_RUN_NUMBER:-1}.${GITHUB_RUN_ATTEMPT:-1}" archive

cat > "$build_dir/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key><string>app-store-connect</string>
    <key>destination</key><string>export</string>
    <key>signingStyle</key><string>manual</string>
    <key>teamID</key><string>$team_id</string>
    <key>provisioningProfiles</key><dict>
        <key>de.romano-islam.app</key><string>$profile_uuid</string>
    </dict>
    <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST

xcodebuild -exportArchive -archivePath "$build_dir/RomanoIslam.xcarchive" \
    -exportPath "$build_dir/export" -exportOptionsPlist "$build_dir/ExportOptions.plist"
mkdir "$build_dir/private_keys"
printf '%s\n' "$ASC_PRIVATE_KEY" > "$build_dir/private_keys/AuthKey_$ASC_KEY_ID.p8"
cd "$build_dir"
xcrun altool --upload-app --type ios --file export/RomanoIslam.ipa \
    --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID"
