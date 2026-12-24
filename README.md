# WeatherDock

An experimental weather-effects companion for the **actual macOS Dock**, with a native SwiftUI studio, time- and season-aware palettes, and optional live weather.

[GitHub repository](https://github.com/Shahzer7/WeatherDock) · [Implementation plan](PLAN.md) · [Validation record](VALIDATION.md)

## Scope and platform limit

WeatherDock targets the existing system Dock. It does not create a replacement launcher, duplicate application icons, or take over Dock clicks. Weather effects draw a click-through layer just above the native Dock so its material cannot obscure the animation. Both follow the Dock's detected onscreen bounds. If reliable bounds are unavailable, it hides the effects instead of guessing a position.

This is **experimental backdrop rendering, not full Dock skinning**. Apple's public [`NSDockTile`](https://developer.apple.com/documentation/appkit/nsdocktile) API controls an app's own Dock representation; it does not expose the entire Dock's internal materials. macOS still controls the Dock background, icons, magnification, placement, and auto-hide. Its material may obscure WeatherDock's backdrop, so visibility beneath or around the Dock is not guaranteed on every system.

WeatherDock does not patch Dock resources, inject code, restart the Dock, or change its auto-hide preference. The companion is intended to hide when the native Dock is auto-hidden and reappear only when its actual onscreen geometry can be identified. That geometry and visibility behavior is a release gate, not a claim of universal compatibility.

## Studio and effects

- Thirteen manual presets for time of day, seasons, rain, cloud, snow, storm, and fog.
- Automatic selection with manual override, weather priority, and hemisphere-aware seasonal afternoons.
- Decorative 2D rain, snow, cloud/fog, stars, leaves, and sunlight treatments.
- A native studio with **Enable Dock effects**, backdrop tint, corner softness, weather-effect spread, motion, and theme controls.
- Motion control and accessibility-aware still rendering.
- Local preferences and validated JSON theme import/export.
- Optional current weather using explicitly entered coordinates.

The duplicate launcher has been removed. The revised app builds and launches, but actual Dock effects have not been verified: the tested session reported unavailable Dock geometry. See [VALIDATION.md](VALIDATION.md).

## Build and run

Requires macOS 14 or later and Xcode with a compatible macOS SDK. The package uses Swift tools 5.9.

```sh
swift test
swift run WeatherDock
```

For Xcode, open `WeatherDock.xcodeproj`, select the WeatherDock scheme, choose My Mac, and run. To build without distribution signing:

```sh
xcodebuild -project WeatherDock.xcodeproj -scheme WeatherDock \
  -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

To build a local universal Release app for Apple silicon and Intel:

```sh
./build-app.sh
open build/WeatherDock.app
```

The script builds into `build/`, ad hoc signs the embedded framework and app, and verifies the signature. This is a local development signature, not Developer ID signing or notarization. The app is not represented as notarized or App Store-ready.

## First use

1. Open WeatherDock Studio and select a theme or leave automatic mode enabled.
2. Preview and adjust the effect appearance.
3. Enable Dock effects. Use the native Dock normally; its icons, clicks, magnification, and auto-hide remain controlled by macOS.
4. If geometry is unavailable, reveal the native Dock and check detection status. You may optionally choose **Allow Dock geometry access…** and approve WeatherDock in macOS Accessibility settings. That enables an accessibility-metadata fallback; approval does not guarantee that native material will reveal the effects. A hidden companion is the intended fallback when geometry is uncertain.
5. For live weather, enter your chosen latitude and longitude before enabling the weather connection. It is off by default.

Effects can be disabled from WeatherDock without changing system Dock settings. Quit removes the companion window.

## Automatic themes

Manual selection wins. In automatic mode, rain, snow, storm, fog, and cloud conditions select their corresponding preset. Clear or unavailable weather follows clock and season:

| Local time | Automatic theme |
| --- | --- |
| 05:00–11:59 | First light |
| 12:00–16:59 | Sunshine for clear weather, current season when weather is unavailable |
| 17:00–20:59 | Golden hour |
| 21:00–04:59 | After dark |

Northern meteorological seasons are March–May spring, June–August summer, September–November autumn, and December–February winter. Southern latitudes reverse the seasons. The equator uses the northern calendar. These are fixed clock boundaries, not astronomical sunrise/sunset calculations. Rain and cloud represent current weather rather than region-specific wet-season calendars. Daylight is a manual preset.

Without a weather reading, the Mac's time zone is used. With weather, the configured location's returned time zone is used. The configured latitude determines hemisphere in both cases.

## Weather and privacy

Weather is optional and disabled by default. Enabling it sends the entered coordinates directly to the [Open-Meteo Forecast API](https://open-meteo.com/en/docs) while WeatherDock runs. Normal updates occur approximately every 15 minutes; manual refresh is available. No account, system location permission, or WeatherDock-operated server is needed.

A recent reading can remain active after a failed update for up to one hour. Expiration is checked on the 30-second update timer and after wake; expired readings no longer control the theme. Disabling weather clears the active reading. Preferences, including coordinates, are stored locally in UserDefaults.

Theme import preserves the receiving user's coordinates, weather opt-in, and effects visibility. Export writes a copy with coordinates reset to zero and weather disabled, preserving live preferences without sharing the saved location.

The companion first reads window metadata to locate the Dock without capturing screenshots. If Accessibility access has already been granted, it may read Dock accessibility-list geometry as a fallback. It does not request permission automatically. Only the explicit **Allow Dock geometry access…** button starts the optional permission prompt; no automated clicks or keystrokes are used. Tracking remains unavailable when neither method returns reliable bounds.

Weather data: [Open-Meteo](https://open-meteo.com/). Review the provider's current terms before commercial distribution.

## Development status

The source is public under MIT. The revised version passed nine theme tests and a universal Release build, and its ad hoc-signed app was verified and launched. The native-Dock studio was inspected with automatic mode enabled. Its reported status was **“Dock geometry is unavailable. Reveal the Dock, or optionally grant Dock tracking access.”** No Accessibility approval was requested or granted during validation, and no real Dock effects or visual compositing were verified. Integration remains incomplete pending reliable geometry and runtime testing. Initial remote CI passed; the final native revision still needs its superseding push and CI check.

Contributions should follow [CONTRIBUTING.md](CONTRIBUTING.md), use public APIs, and preserve the real Dock's behavior. See [LICENSE](LICENSE).
