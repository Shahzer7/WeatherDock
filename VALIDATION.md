# Validation record

The revised WeatherDock targets the actual macOS Dock with an experimental click-through backdrop. **The app builds and launches, but real Dock effects remain unverified and native-Dock integration is incomplete.**

## Completed for the revised source

- `swift test`: all nine WeatherDockCore theme tests passed. Coverage includes clock boundaries, time zones, northern/southern seasons, weather/manual precedence, offline fallback, WMO mapping, and palette values.
- Universal Release Xcode build passed.
- The local `outputs/WeatherDock.app` was ad hoc signed, signature-verified, and launched through the running macOS UI. This is not Developer ID signing or notarization.
- The revised native-Dock studio was inspected. The duplicate launcher was removed; automatic mode was on; motion, tint, spread, and corner-softness controls were present.
- The studio reported: **“Dock geometry is unavailable. Reveal the Dock, or optionally grant Dock tracking access.”**
- The optional **Allow Dock geometry access…** button was not clicked. No Accessibility approval was requested or granted during validation.
- Initial source and CI succeeded in the [public repository](https://github.com/Shahzer7/WeatherDock). The final native-Dock revision still needs its superseding push and remote CI check.

The unavailable-geometry status confirms the visible fallback state, not successful Dock tracking. A studio preview does not demonstrate real Dock compositing.

## Native-Dock integration — release-blocking checks

- Reveal the real Dock and establish reliable geometry. If needed, the user may explicitly approve the optional Accessibility geometry fallback in macOS settings; this path has not been exercised.
- Confirm metadata identifies the visible native Dock rather than a helper or trigger window.
- Confirm actual backdrop placement below native Dock content and click-through behavior.
- Confirm native app clicks, menus, dragging, magnification, and auto-hide retain normal behavior.
- Confirm effects disappear when the native Dock hides or geometry becomes uncertain, with no guessed screen-edge strip.
- Test bottom, left, and right placement, display scaling, multiple displays, Spaces, fullscreen, and sleep/wake.
- Observe whether native material obscures effects. Successful geometry alone does not establish visible customization or full Dock skinning.
- Verify enabling, disabling, and quitting remove only companion effects and do not change Dock settings or restart it.

## Other remaining checks

- Live Open-Meteo request with user-chosen coordinates; none were entered for validation.
- Injected networking failures, cancellation, timeout, stale responses, and timed weather expiration.
- Revised preferences, migration compatibility, import/export, and persistence through relaunch.
- Weather motion, toggles, and rendering pause when the native Dock is hidden.
- VoiceOver, keyboard, contrast, Reduce Transparency, and Reduce Motion.
- Idle/animated CPU, memory, metadata polling, network cadence, and energy measurements.
- Full `build-app.sh` flow after integration, final source publication, and final remote CI.
- Developer ID signing, notarization, Gatekeeper verification on another Mac, and packaging.

See [PLAN.md](PLAN.md) for the implementation and acceptance gates.

## Refined weather effects
The installed development-signed build was tested on the main Dock with Snowfall,
Cloud cover, Morning mist and Daylight. Each produced a layer21 effects window
aligned to the native layer20 Dock. In all four capture cycles, both windows
disappeared after auto-hide. Captured animation GIFs are available in the chat
outputs. Sunshine deliberately uses slow illumination changes, with no rays or
glitter. Snow uses small drifting particles, with no symbolic crystals.

Eleven tests pass, including provider JSON decoding through automatic resolution
for snow73, cloud3, fog45 and clear0. Clear afternoons select Daylight even in
winter. This uses simulated provider responses. Live weather polling was not
enabled or verified with the user's location.
