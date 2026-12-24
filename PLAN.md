# WeatherDock implementation plan

## Product goal

Create a highly customizable native macOS shelf whose appearance responds to the user's local time, season, and current weather. Make every automatic decision understandable, previewable, and reversible. Publish the source under the MIT license with reproducible build instructions and a small, approachable architecture.

The initial release uses a separate floating shelf above the system Dock. It must not modify Dock resources, inject code, restart the Dock, or change global Dock preferences. Apple's public `NSDockTile` interface is limited to an app's own Dock tiles; it is not a whole-Dock skinning API. This constraint defines the initial architecture.

## Current implementation status

The repository now contains a Swift package, a macOS Xcode application project, a Foundation-only theme library with resolver tests, a SwiftUI studio, and an AppKit floating shelf. This section records code present in the MVP; it does not claim that every manual release check below has passed.

| Area | Present in the MVP | Remaining work |
| --- | --- | --- |
| App shell | Studio, menu bar item, show/hide, quit | Distribution and broader lifecycle validation |
| Theme selection | 13 manual presets; weather precedence; fixed day phases; hemisphere-aware seasonal afternoons | Editable boundaries, solar scheduling, custom rules and palettes |
| Appearance | Glass/frosted/solid, tint, icon size, radius, edge gap, top/bottom, weather detail | More geometry, screen selection, profile migrations |
| Shelf | Up to 10 alphabetically ordered running apps; activation; primary screen; workspace/display observers | Pinned apps, reordering, multi-display behavior, full integration validation |
| Persistence | Local UserDefaults, reset appearance, validated JSON import/export | Versioned portable profile schema and migration tests |
| Weather | Opt-in coordinates, Open-Meteo current conditions/time zone, roughly 15-minute refresh, manual refresh, cancellation and visible status | Injected service tests, richer location choice and cache policy |
| Accessibility | App button labels and solid fallback for Reduce Transparency | Full VoiceOver, keyboard, contrast, and accessibility review |
| Release | MIT license, contribution guide, CI workflow source | Verified remote CI, public repository publication, signing and notarization |

The shelf is not a native Dock skin. The MVP has no pinned apps, particle effects, animated weather, editable palette colors, or custom rule editor. Its primary-screen top/bottom placement is the only implemented display arrangement.

Automatic clock boundaries are 05:00 morning, 12:00 afternoon, 17:00 evening, and 21:00 night. Clear or unavailable weather uses those phases; afternoons select spring, summer, autumn, or winter. Southern latitudes reverse northern meteorological seasons; latitude zero follows the northern calendar. Daylight is a manual-only preset.

Weather is disabled by default. Enabling it sends manually entered coordinates to Open-Meteo. Normal attempts are spaced approximately 15 minutes apart and manual refresh remains available. Without a weather reading the Mac's time zone is used; with a reading, the configured location's returned time zone is used. Failed updates retain a recent reading, clear a reading older than one hour, and report the fallback in status.

JSON import validates numeric bounds and preserves the user's current coordinates, weather opt-in, and shelf visibility. Export writes a copy with zeroed coordinates and weather disabled, preserving the user's live preferences while excluding saved location from shared themes.

## Milestone 1 — Working foundation

The following foundation specification guided the MVP. Use the status table above for implemented scope and the acceptance checklist below for verification still required before release.

### Application shell

1. Create the WeatherDock Swift package with a WeatherDock executable and a WeatherDockCore library.
2. Provide an Xcode macOS application project using the same sources.
3. Target macOS 14 or later and keep dependencies limited to Apple frameworks for the first milestone.
4. Provide an editor window, a menu bar entry, and an explicit control to show or hide the shelf.
5. Keep the shelf removable at any time; quitting the app must remove it without restoring or repairing system settings.

### Theme engine

Use a pure, independently tested resolver. Inputs are a date, time zone, latitude, optional weather, and optional manual preset. Output is a named palette with a symbol and color tokens.

Resolve theme priority in this order:

1. An explicit manual preset.
2. Available non-clear weather such as storm, snow, rain, fog, or cloud.
3. Time-of-day and seasonal choices for clear or unavailable weather.

Cover morning, afternoon, evening, and night. Use hemisphere-aware meteorological seasons and document the month boundaries. The first version uses deterministic clock boundaries; sunrise, sunset, twilight, and regional monsoon calendars belong to later milestones. Rain and cloud are weather conditions; do not assume that every location has a universal rainy or cloudy season.

Expose the active preset and the inputs that influenced it. A preview selection must never silently change the saved automatic mode.

### Native material and visual editor

Use SwiftUI for editor controls and AppKit's `NSVisualEffectView` for the shelf's translucent background. Pick materials by their semantic roles and respect system accessibility settings. Layer a restrained theme tint over the material rather than drawing a fake blur.

The initial appearance model should support a focused set of controls:

- Automatic or manual theme mode.
- Material choice.
- Theme tint strength or opacity, bounded to a visible range.
- Shelf or icon scale.
- Corner radius.
- Screen-edge offset or position, constrained within the visible display.

Persist validated values locally. Defaults should look balanced without any weather configuration. Prefer live editing with an immediately visible preview. Include a reset path. The shipping README should list only controls that have been implemented and verified.

### Shelf behavior

Show launchable running applications and an understandable current-weather indicator. Retrieve application information through `NSWorkspace`; use its supported APIs to activate apps. Do not imply complete Dock replacement: pinned apps, Trash, minimized windows, drag-and-drop, Dock magnification, and all native Dock menus are separate features.

Keep the shelf within the selected screen's visible frame. Reposition when display geometry changes. The initial supported arrangement is one shelf on the primary display; validate that arrangement before adding multiple displays.

### Weather service

1. Start with weather disabled and a useful local time-based theme.
2. Let the user enter latitude and longitude explicitly and validate geographic bounds.
3. Request current temperature, WMO weather code, and the response time zone from Open-Meteo.
4. Map WMO codes into the theme engine's clear, cloudy, rain, snow, storm, and fog categories.
5. Refresh no more frequently than every 15 minutes during normal operation, with an explicit refresh action.
6. Cancel obsolete requests when coordinates change or the service is disabled; avoid overlapping polling tasks.
7. Show loading, last update, disabled, and failure states distinctly. On failure, label retained data as a previous reading and fall back to local time once it expires. The MVP retains readings for up to one hour and clears expired readings on failed refresh.
8. Display Open-Meteo attribution in the application and documentation.

Coordinates are sent only when weather is enabled or the user explicitly requests a fetch. Do not include analytics, telemetry, or hidden location lookup. Keep manual coordinates separate from any future system-location permission flow.

## Milestone 2 — Customization and portability

Add these only after the foundation builds and its behavior is verified:

- Editable palette colors and user-defined named presets.
- Add an explicit schema version and migrations to the existing validated JSON import/export. Shared profiles already exclude saved location.
- Ordered rule editing with conditions for time, weather, season, and temperature; show which rule wins.
- Configurable morning/afternoon/evening/night boundaries.
- Per-location time zones and hemisphere handling, with an explicit option to follow the Mac's time zone.
- Choice of screen, edge, alignment, spacing, width, and icon labels.
- Pinned applications, app reordering, and a choice between pinned and running apps.
- Reduced-motion-aware transitions with an animation intensity control.
- Optional temperature units, clock, and compact mode; weather detail visibility already exists.
- Full profile reset and duplication; appearance reset and export without saved location already exist.

Keep profile format migration separate from view code. Validate imported data before replacing the active configuration, and preserve the prior valid profile on failure.

## Milestone 3 — Reliability and accessibility

### Display and workspace behavior

Test secondary monitors, scaled resolutions, display connection and removal, Spaces, Mission Control, fullscreen apps, Stage Manager, Dock auto-hide, and Dock placement on all three supported edges. Define whether a shelf follows the active display or stays on a chosen display. Avoid covering existing Dock icons or essential window controls.

### Energy use

Use event notifications for running-app changes, screen changes, and wake events. A low-frequency timer may update time-based selection; avoid continuously rebuilding windows or polling the process list. Coalesce weather requests, pause unnecessary work while hidden, refresh appropriately after sleep, and cap any animated effects. Measure idle CPU, memory, and energy use before claiming that the app is lightweight.

### Accessibility

Give controls descriptive labels and meaningful values. Support keyboard navigation and standard focus behavior. Ensure app launch buttons expose app names to VoiceOver. Test Reduce Transparency, Increase Contrast, Reduce Motion, light/dark appearance, larger text, and keyboard-only use. Offer a solid background when material translucency reduces legibility. Do not use color alone to communicate weather or selection.

### Lifecycle and errors

Verify settings survive relaunch, malformed settings recover to safe defaults, windows do not duplicate, and disabling the shelf cancels related activity. Weather failure must remain nonfatal. Handle unavailable applications and failed activation visibly. Avoid requesting Accessibility or Screen Recording permission for the foundation.

## Milestone 4 — Open-source release

1. Confirm the public repository owner and publish only the intended WeatherDock source tree.
2. Include MIT license, setup instructions, architecture notes, contribution guidance, known limitations, and screenshots captured from the running app.
3. Run `swift test` and an unsigned Xcode build in GitHub Actions.
4. Keep signing identities, API credentials, local weather settings, build products, and Xcode user data out of version control.
5. Tag releases and attach a signed, notarized application only after configuring Developer ID signing and validating Gatekeeper behavior on another Mac.
6. Maintain a changelog and a clear distinction between nightly source builds and tested releases.
7. Evaluate launch-at-login, automatic updates, Homebrew distribution, and localization after the first reliable release.

Publishing source is separate from distributing a trusted binary. Do not label an unsigned local build as notarized or App Store-ready.

## Architecture

| Area | Responsibility | Validation |
| --- | --- | --- |
| WeatherDockCore | Codable theme types, WMO mapping, time and season resolver | Fast deterministic unit tests |
| Application state | User settings, active mode, weather and shelf lifecycle | Persistence and transition checks |
| Weather client | HTTP request, decoding, cancellation, refresh cadence | Injected responses and failure cases |
| Shelf controller | AppKit panel lifetime, geometry, workspace observation | Manual macOS integration checks |
| Shelf and editor views | Material, preview, controls, app actions, accessibility | Build checks and visual inspection |
| Profile storage | Validated local settings and future migrations | Round-trip and corrupted-input tests |

Keep networking out of view bodies. Keep AppKit windows on the main actor. Make theme resolution independent of the wall clock by passing dates and time zones explicitly.

## Verification and acceptance criteria

### Automated

- Theme tests cover every time boundary, time zones around midnight, northern and southern seasons, WMO category mapping, missing weather, and manual precedence.
- Settings tests cover round trips, out-of-range input, malformed data, and profile versioning as those features are introduced.
- Weather tests cover successful decoding, malformed payloads, HTTP errors, timeout/cancellation, stale responses, and requests disabled by user choice.
- CI runs both package tests and the Xcode application build.

### Manual before a first release

- Launch from Xcode and from the built app; show, hide, and quit without leaving a shelf behind.
- Activate at least two running apps from the shelf and confirm menu bar controls work.
- Preview every preset and inspect legibility on both light and dark wallpapers.
- Change each implemented setting, relaunch, and confirm the saved state.
- Enable weather with valid coordinates, then test offline mode and invalid input.
- Move between day phases with controlled test dates; check a southern-hemisphere location.
- Check sleep/wake and attach/detach an external display.
- Test keyboard navigation, VoiceOver labels, Reduce Motion, and Reduce Transparency.
- Measure idle resource usage and inspect the app for repeated or overlapping weather requests.

The initial milestone is complete when the project builds, deterministic core tests pass, the removable shelf and editor work, settings persist, and optional weather fails gracefully. Any acceptance item not exercised should be recorded as unverified rather than assumed to pass.

## Primary references

- [Apple: NSDockTile](https://developer.apple.com/documentation/appkit/nsdocktile)
- [Apple: NSVisualEffectView](https://developer.apple.com/documentation/appkit/nsvisualeffectview)
- [Apple: NSWorkspace](https://developer.apple.com/documentation/appkit/nsworkspace)
- [Open-Meteo Forecast API](https://open-meteo.com/en/docs)
