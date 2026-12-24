# WeatherDock implementation plan

## Product goal

Customize the atmosphere around the **existing macOS Dock** according to weather, time of day, and season, with a native studio and highly configurable effects. Retain the real Dock's icons, interactions, placement, magnification, and auto-hide. Publish the source under MIT with reproducible build instructions and an explicit compatibility record.

The product is an experimental Dock effects companion. It is not a replacement launcher. Do not duplicate app icons, implement another app switcher, or build pinned-app features as a substitute for the native Dock.

## Platform boundary

Apple's public `NSDockTile` API customizes an app's own Dock representation. It does not expose whole-Dock background materials or theme injection. WeatherDock therefore uses a click-through companion window below the native Dock, following reliably detected onscreen Dock geometry.

This can add a backdrop behind or around the Dock; it cannot guarantee that effects show through the native material. macOS composition, appearance, translucency settings, and OS versions can obscure the backdrop. No milestone should claim full Dock skinning without a supported API and demonstrated results.

Do not patch Dock resources, inject code, disable system protections, restart the Dock, or change native Dock preferences. In particular, auto-hide belongs to macOS. WeatherDock should mirror the Dock's observed visibility, not implement a second reveal mechanism.

## Current state and verification boundary

The repository contains a Swift package, a macOS Xcode project, a Foundation-only theme resolver, optional Open-Meteo weather, local preferences, JSON profiles, and a native studio. The duplicate launcher has been removed and the application now contains the native-Dock companion implementation described here.

The final revised source passed nine core theme tests and a universal Release build. The ad hoc-signed app was verified and launched, and the revised studio controls were inspected. However, Dock geometry was unavailable in that session; the optional Accessibility permission button was not clicked and access was not granted. Real Dock backdrop placement/compositing and auto-hide tracking remain unverified. The initial remote CI passed, but the native revision still needs a superseding push and CI run. Track exact checks in [VALIDATION.md](VALIDATION.md).

| Area | Foundation available | Completion gate |
| --- | --- | --- |
| Theme resolver | 13 presets, fixed clock phases, weather priority, hemisphere-aware seasons | Keep deterministic tests passing |
| Weather | Explicit opt-in coordinates, current conditions, time zone, refresh/error state | Live and injected-response verification |
| Studio | Native-Dock editor, automatic mode, theme preview, tint/spread/radius/motion controls; launcher removed | Broader accessibility and profile validation |
| Effects | 2D Canvas weather layer, motion control | Native-Dock backdrop integration and energy measurements |
| Dock tracking | Conservative window metadata, optional already-trusted Accessibility geometry fallback; unavailable state observed | Successful real geometry, compositing, click-through, and auto-hide validation |
| Persistence | Validated UserDefaults and location-redacted JSON export | Revised-control compatibility and round-trip tests |
| Release | MIT, contribution guide, public source, build workflow | Superseding push, verified CI, compatibility matrix, signing/notarization |

## Milestone 1 — Correct native-Dock integration

### Detection and geometry

1. Read onscreen window metadata and identify the native Dock using conservative ownership, layer, and geometry checks.
2. Convert coordinate systems correctly for every supported display layout, including negative screen origins and scaled resolutions.
3. Accept only bounds that correspond to a visible, edge-aligned Dock. Reject helper windows, menu surfaces, drag artifacts, tiny triggers, implausible sizes, and ambiguous results.
4. Hide effects whenever no reliable native frame exists. Never draw a guessed replacement strip along the screen edge.
5. Track Dock size and position changes, native auto-hide reveal/conceal, display connection changes, sleep/wake, and Spaces transitions.
6. Avoid screenshots and unrelated window contents. If window metadata is unavailable, an Accessibility-list geometry fallback may be used only when trust already exists. The explicit **Allow Dock geometry access…** button is the only permission-prompt path; never prompt automatically. If neither method gives reliable bounds, show unavailable status and hide.

The implemented tracker samples metadata every 0.75 seconds while effects are enabled. The spread control maps to 8–48 points around the detected frame. Both choices require runtime and energy validation.

Reliable detection is the primary release gate. Validate bottom, left, and right placement independently; unsupported arrangements must hide rather than render incorrectly. Do not advertise an arrangement solely because the geometry code appears to handle it.

### Companion window and layering

- Create one transparent, nonactivating AppKit effects panel.
- Keep it below the native Dock: the current integration targets companion level 19, below Dock level 20.
- Set it to ignore mouse events so native icon clicks, menus, dragging, and magnification retain control.
- Anchor the effects region to the measured native frame; any configurable spill must be bounded and intentional.
- Remove all duplicated application icons and launcher actions from the companion.
- Hide immediately when the Dock is not reliably onscreen, including native auto-hide concealment.
- Keep enable/disable and quit reversible without changing system preferences.

Window-level placement is an implementation choice, not proof of visibility through native material. Record observed results on each tested OS and appearance.

### Studio interface

Use SwiftUI for the editor and native AppKit materials where appropriate for the studio. Provide Overview, Themes, Appearance, and Weather pages, an effects preview, an **Enable Dock effects** control, and a detection status.

The revised interface exposes theme, backdrop tint, corner softness, weather-effect spread, and motion. Launcher icon size, fake placement, second auto-hide, and app hover controls have been removed. Legacy preferences remain decodable for compatibility but do not change the native Dock. Native Dock size, position, magnification, and auto-hide remain macOS settings; do not imply that WeatherDock directly themes or replaces those behaviors.

Make the preview clearly illustrative. It cannot prove how the system Dock will composite the backdrop. Explain that effect visibility may be limited by the native material.

## Milestone 2 — Weather, time, and season customization

### Theme engine

Keep resolution pure and independent of AppKit or networking. Inputs are date, time zone, latitude, optional weather, and optional manual preset. Output is a named palette and symbol.

Priority:

1. Manual preset.
2. Non-clear weather: rain, snow, storm, fog, or cloud.
3. Clock phase and seasonal afternoon palette.

Current clock phases are morning 05:00–11:59, afternoon 12:00–16:59, evening 17:00–20:59, and night 21:00–04:59. Northern meteorological seasons use March–May spring, June–August summer, September–November autumn, and December–February winter. Southern latitudes reverse seasons; latitude zero uses the northern calendar. Daylight is a manual preset. Regional monsoon calendars and astronomical sunrise/sunset are future options, not current behavior.

### Weather service and privacy

- Default weather off and work with local clock themes offline.
- Validate explicitly entered latitude and longitude.
- Send coordinates directly to Open-Meteo only after opt-in.
- Request current temperature, WMO weather code, and time zone.
- Refresh approximately every 15 minutes during normal operation, with manual refresh and wake handling.
- Cancel obsolete requests and prevent overlapping requests or stale responses from winning.
- Display disabled, loading, updated, failed, and expired states distinctly.
- Retain a recent reading on failure for at most one hour; check expiration every 30 seconds and after wake, then fall back to local time.
- Use the Mac's time zone without an active weather reading and the configured location's returned time zone with one.
- Provide Open-Meteo attribution and review service terms before commercial distribution.

Keep coordinates local except for opted-in provider requests. Export profiles with coordinates zeroed and weather disabled; preserve the receiver's location, weather choice, and effects enablement on import. Do not add telemetry or hidden location lookup.

### Customization roadmap

- Editable palette colors and named user presets.
- Configurable effect density, speed, opacity, and bounded spill around the real Dock.
- Separate motion intensity and static backdrop controls.
- Versioned JSON profiles and migrations, preserving existing valid settings on malformed import.
- Ordered rules for time, weather, season, and temperature, with a visible explanation of the winning rule.
- Editable phase boundaries and optional sunrise/sunset scheduling.
- Explicit location time-zone choice and region-specific wet/dry season rules.
- Profile duplication, reset, and location-free sharing.

Customizations must remain inside the supported companion architecture. They must not become a substitute Dock or imply control of the native material.

## Milestone 3 — Motion, accessibility, and efficiency

Use a bounded 2D Canvas layer for rain/storm, snow/winter, cloud/fog, night stars, seasonal leaves, and sunlit particles. The current renderer caps particle counts at 30 and requests no more than 20 frames per second; these are design bounds, not measured energy claims.

Pause rendering when effects are disabled, hidden with the native Dock, offscreen, or otherwise not needed. Respect Reduce Motion and Reduce Transparency with appropriate still or solid treatments. Ensure decorative views are hidden from accessibility and never intercept input. Check theme legibility and use text or symbols rather than color alone in the studio.

Measure the cost of window-metadata sampling and tune its cadence. Coalesce geometry updates and avoid rebuilding windows continuously. Separate low-frequency weather/time updates from rendering. Record idle and animated CPU, memory, network cadence, and energy measurements before describing the app as lightweight.

Test VoiceOver, keyboard navigation, focus, larger text, light/dark appearance, Increase Contrast, Reduce Motion, and Reduce Transparency. Review whether the studio explains unavailable tracking without encouraging unnecessary permissions.

## Milestone 4 — Compatibility and release

### Native Dock matrix

Check each supported combination and record pass/fail:

- Bottom, left, and right native Dock placement.
- Native auto-hide on and off, reveal, conceal, magnification, contextual menus, dragging, and application launch.
- Dock size changes and recent applications/minimized windows affecting width.
- Light/dark mode, transparent/opaque native material behavior, and accessibility display settings.
- Retina/scaled resolutions, multiple displays, negative display coordinates, and display attach/detach.
- Spaces, Mission Control, fullscreen apps, Stage Manager, sleep/wake, and Dock process relaunch performed by the user/system.

If metadata cannot reliably distinguish a visible Dock on a configuration, hide effects and mark that configuration unsupported. Do not ship a guessed geometry fallback.

### Automated validation

- Maintain tests for every clock boundary, midnight time zones, northern/southern season transitions, WMO mapping, weather priority, manual priority, and palette values.
- Add geometry tests for coordinate conversion and rejection of helper/ambiguous frames using synthetic metadata fixtures.
- Test malformed/partial preferences, range validation, JSON round trips, migrations, and location-redacted exports.
- Inject weather responses for success, malformed payloads, HTTP failures, timeout, cancellation, and stale-response ordering.
- Run package tests and the Xcode build in GitHub Actions.

### Open-source and binary release

Publish the corrected native-Dock implementation over the earlier prototype. Keep MIT, setup instructions, contribution guidance, known limitations, a changelog, and observed compatibility results current. Screenshots must come from the running implementation and must not imply that an illustrative preview is the real Dock.

`build-app.sh` creates a universal local Release application and applies an ad hoc signature to its framework and app. It does not provide Developer ID trust or notarization. Configure signing, notarization, Gatekeeper checks on another Mac, and release packaging before distributing a trusted binary. Keep certificates, credentials, local coordinates, build products, and Xcode user data out of source control.

## Architecture

| Component | Responsibility |
| --- | --- |
| WeatherDockCore | Codable theme types, WMO mapping, pure phase/season resolution |
| App state | Validated settings, active theme, weather lifecycle, effects lifecycle |
| Weather service | HTTP request, decoding, cancellation, refresh cadence |
| Dock tracker | Native onscreen metadata, conservative frame validation, coordinate conversion, visibility |
| Effects controller | Below-Dock click-through panel, measured frame updates, hide-on-uncertainty |
| Studio and renderer | Native editor, illustrative preview, bounded decorative Canvas |
| Profile storage | Local preferences, validated import/export, future migrations |

Keep networking out of view bodies and AppKit windows on the main actor. Do not entangle the pure resolver with global wall-clock reads. Prefer small testable geometry functions over broad integration mocks.

## Acceptance gate

A first native-Dock release requires passing core tests and builds, verified geometry/layering/click-through behavior on explicitly supported configurations, correct native auto-hide synchronization, removable effects without changed system settings, useful offline mode, graceful weather errors, safe profile sharing, and documented limitations. Unexercised scenarios remain unverified.

## Primary references

- [Apple: NSDockTile](https://developer.apple.com/documentation/appkit/nsdocktile)
- [Apple: NSVisualEffectView](https://developer.apple.com/documentation/appkit/nsvisualeffectview)
- [Apple: CGWindowListCopyWindowInfo](https://developer.apple.com/documentation/coregraphics/cgwindowlistcopywindowinfo(_:_:))
- [Open-Meteo Forecast API](https://open-meteo.com/en/docs)
