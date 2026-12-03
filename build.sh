#!/bin/zsh
# Builds a sandboxed, ad-hoc signed Journal.app into build/ for local use, from Journal.xcodeproj.
# App Store builds are archived in Xcode with a distribution certificate instead (see appstore/submission.md).
set -euo pipefail
cd "$(dirname "$0")"

xcodebuild -project Journal.xcodeproj -scheme Journal -configuration Release \
  -derivedDataPath build/DerivedData CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  build -quiet

APP=build/Journal.app
rm -rf "$APP"
cp -R build/DerivedData/Build/Products/Release/Journal.app "$APP"
echo "Built $APP"
