#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
app_path="$project_root/build/WeatherDock.app"

xcodebuild \
  -project "$project_root/WeatherDock.xcodeproj" \
  -scheme WeatherDock \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -derivedDataPath "$project_root/build/DerivedData" \
  CONFIGURATION_BUILD_DIR="$project_root/build" \
  'ARCHS=arm64 x86_64' \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=NO \
  build

# Sign nested code first, then the application. This is a local ad hoc signature,
# not a Developer ID signature or notarization for distribution.
codesign --force --sign - "$app_path/Contents/Frameworks/WeatherDockCore.framework"
codesign --force --sign "${WEATHERDOCK_SIGN_IDENTITY:--}" "$app_path"
codesign --verify --deep --strict "$app_path"

printf '\nBuilt local application: %s\n' "$app_path"
printf 'Launch with: open "%s"\n' "$app_path"
