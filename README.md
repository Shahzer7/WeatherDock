# WeatherDock

A native macOS weather shelf with translucent materials, automatic palettes, and a visual customization studio. Built with SwiftUI and AppKit for macOS 14 and later. Source is licensed under MIT.

[GitHub repository](https://github.com/Shahzer7/WeatherDock)

WeatherDock adds an independent shelf above the system Dock, or at the top of the primary screen. It does not patch or recolor Apple's Dock. Apple's public [`NSDockTile`](https://developer.apple.com/documentation/appkit/nsdocktile) API customizes an application's own Dock representation rather than the entire Dock.

## Implemented MVP

- A studio window with a live preview and Overview, Themes, Appearance, and Weather pages.
- A removable floating shelf and menu bar controls to show, hide, refresh, open the studio, or quit.
- Launch buttons for up to 10 running applications, ordered by name.
- Thirteen manual presets covering time of day, seasons, rain, cloud, snow, storm, and fog.
- Automatic theme selection with manual override, weather priority, and hemisphere-aware seasonal afternoons.
- Glass and frosted native materials, plus a solid background. Reduce Transparency uses the solid background.
- Controls for tint strength, icon size, corner radius, distance from the screen edge, top/bottom placement, and weather details.
- Locally saved preferences, appearance reset, and validated JSON import/export.
- Optional current weather from Open-Meteo using explicitly entered coordinates.
- A separate Foundation-only theme library and deterministic resolver tests.

This is an early implementation. The [implementation plan](PLAN.md) separates the current code from unimplemented roadmap features and release checks.

## Build and run

Requires a Mac running macOS 14 or later and Xcode with a compatible macOS SDK. The package uses Swift tools 5.9.

```sh
swift test
swift run WeatherDock
```

For Xcode, open `WeatherDock.xcodeproj`, select the WeatherDock scheme, choose My Mac, and run. To validate the application build without distribution signing:

```sh
xcodebuild -project WeatherDock.xcodeproj -scheme WeatherDock \
  -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

The app is not represented as signed, notarized, or App Store-ready. A source build is distinct from a distributable release.

## First use

1. Run the app and choose an atmosphere in Themes, or leave automatic mode enabled.
2. Adjust the material and dimensions in Appearance. The preview updates immediately.
3. Enable **Show shelf** to display the launcher. Shelf app buttons activate running apps; the studio preview does not launch apps.
4. For live weather, enter your chosen latitude and longitude in Weather, then enable **Enable live weather**. Weather is disabled by default.
5. Use the menu bar item to hide the shelf, reopen the studio, or quit.

## Automatic themes

Manual selection takes precedence. In automatic mode, rain, snow, storm, fog, and cloud conditions select their corresponding preset. Clear or unavailable weather falls back to local clock and season:

| Local time | Automatic theme |
| --- | --- |
| 05:00–11:59 | First light |
| 12:00–16:59 | Current season |
| 17:00–20:59 | Golden hour |
| 21:00–04:59 | After dark |

Northern meteorological seasons are March–May spring, June–August summer, September–November autumn, and December–February winter. Southern latitudes reverse the seasons. The equator uses the northern calendar. These are fixed clock boundaries, not astronomical sunrise/sunset calculations. Rain and cloud represent current weather, not region-specific wet-season calendars. Daylight is available as a manual preset.

Without a weather reading, the Mac's time zone is used. With weather, the configured location's returned time zone is used. The configured latitude determines hemisphere in both cases.

## Weather and privacy

Weather access is optional and off by default. When enabled, configured coordinates are sent directly to the [Open-Meteo Forecast API](https://open-meteo.com/en/docs) while WeatherDock runs. Normal refreshes occur approximately every 15 minutes; Refresh weather requests an update immediately. No account, system location permission, or WeatherDock-operated server is needed.

The studio shows request status and the most recent update. After a failed request, a reading may remain active for up to one hour; an older reading is cleared on a failed refresh and local time-based themes take over. Disabling weather clears the active reading. Preferences, including coordinates, are saved locally in the app's UserDefaults.

Importing a JSON theme preserves your current location, weather opt-in, and shelf visibility. Export writes a copy with coordinates reset to zero and weather disabled, so the shared file does not disclose your saved location. Export does not change your live preferences.

Weather data: [Open-Meteo](https://open-meteo.com/). Review the provider's current terms before commercial distribution.

## Current limits

The shelf displays at most 10 running apps on the primary screen, with top or bottom placement. There are no pinned apps, per-monitor shelves, editable palette colors, custom rule editor, particle effects, animations, sunrise-based scheduling, or native Dock skinning. The app does not replicate Dock features such as Trash, minimized windows, or drag-and-drop.

Core tests and build checks do not substitute for the manual accessibility, display, sleep/wake, and energy checks listed in [PLAN.md](PLAN.md). GitHub publishing and signed binary distribution are separate release steps.

## Contributing and license

See [CONTRIBUTING.md](CONTRIBUTING.md) and [PLAN.md](PLAN.md). Contributions should use public macOS APIs and keep system Dock settings unchanged.

MIT. See [LICENSE](LICENSE).
