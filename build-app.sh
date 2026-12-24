#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
app_path="$project_root/build/WeatherDock.app"
signing_identity="${WEATHERDOCK_SIGN_IDENTITY:-}"
# Reuse the installed development identity so rebuilds keep the same macOS permission identity.
if [[ -z "$signing_identity" && -d "$project_root/../WeatherDock.app" ]]; then
  signing_identity="$(codesign -dvv "$project_root/../WeatherDock.app" 2>&1 | sed -n 's/^Authority=//p' | head -1 || true)"
fi
signing_identity="${signing_identity:--}"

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

# Sign nested code first, then the application with the same identity.
codesign --force --sign "$signing_identity" "$app_path/Contents/Frameworks/WeatherDockCore.framework"
codesign --force --sign "$signing_identity" "$app_path"
codesign --verify --deep --strict "$app_path"

printf '\nBuilt local application: %s\n' "$app_path"
printf 'Launch with: open "%s"\n' "$app_path"
