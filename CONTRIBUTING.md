# Contributing to WeatherDock

WeatherDock is an early-stage native macOS project. Read [PLAN.md](PLAN.md) before starting a larger change so the intended scope and platform constraints are clear.

## Development

Use macOS 14 or later with a current Xcode installation. Open `WeatherDock.xcodeproj` to run the app, or use the Swift package from the repository root:

```sh
swift test
swift run WeatherDock
xcodebuild -project WeatherDock.xcodeproj -scheme WeatherDock \
  -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

For a local universal Release application, run `./build-app.sh`, then `open build/WeatherDock.app`. The script uses an ad hoc signature, not Developer ID signing or notarization.

Keep pure theme logic in WeatherDockCore and platform-specific code in the executable. Prefer public Apple APIs and small, focused changes. New dependencies should have a concrete benefit and a compatible license.

## Pull requests

Describe the problem, the resulting behavior, and how you checked the change. Include screenshots from the running native-Dock companion for visible changes, clearly distinguishing illustrative studio previews and mention any manual scenarios that remain unverified. Add focused tests for resolver behavior, persistence, data validation, or networking changes. Avoid tests that merely repeat layout implementation.

Preserve the native-Dock companion architecture and leave system Dock settings untouched. Do not add a replacement launcher or duplicate app icons. Effects must be click-through, below the native Dock, and hidden when reliable visible Dock geometry is unavailable. Treat native geometry, layering, and auto-hide synchronization as release gates. Do not introduce code injection, system resource patches, hidden location lookup, telemetry, or broad permissions. Weather requests must remain an explicit user choice. Respect Reduce Motion and Reduce Transparency when adding effects.

Do not commit signing certificates, credentials, local coordinates, personal profiles, build artifacts, or Xcode user settings. Use synthetic locations and fixtures in tests.

## Issues

Include your macOS version, build or commit, display arrangement, reproduction steps, expected behavior, and observed behavior. Omit sensitive coordinates and personal application data from screenshots and logs.

## License

Contributions are provided under the repository's MIT license.
