#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DERIVED_DATA="$SCRIPT_DIR/.build/xcode"
APP_NAME="MDView.app"

export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer

echo "Building $APP_NAME (Release)..."
xcodebuild \
  -project "$SCRIPT_DIR/MDView.xcodeproj" \
  -scheme MDView \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  clean build

rm -rf "$SCRIPT_DIR/$APP_NAME"
cp -R "$DERIVED_DATA/Build/Products/Release/$APP_NAME" "$SCRIPT_DIR/$APP_NAME"

echo "Built $SCRIPT_DIR/$APP_NAME"
