#!/bin/zsh
# Builds a sandboxed, ad-hoc signed Journal.app into build/ for local use.
# App Store builds are signed with a distribution certificate instead (see README).
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP=build/Journal.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/Journal" "$APP/Contents/MacOS/Journal"
# Same version numbers as the Xcode project (MARKETING_VERSION / CURRENT_PROJECT_VERSION).
PBX=Journal.xcodeproj/project.pbxproj
VERSION=$(grep -m1 "MARKETING_VERSION" $PBX | sed -E "s/.*= (.*);/\1/")
BUILD=$(grep -m1 "CURRENT_PROJECT_VERSION" $PBX | sed -E "s/.*= (.*);/\1/")
sed -e "s/\$(MARKETING_VERSION)/$VERSION/" -e "s/\$(CURRENT_PROJECT_VERSION)/$BUILD/" Resources/Info.plist > "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns Resources/PrivacyInfo.xcprivacy "$APP/Contents/Resources/"

codesign --force --sign - --entitlements Resources/Journal.entitlements "$APP"
echo "Built $APP"
