import AppKit
import CoreGraphics
import ApplicationServices
import SwiftUI
import Observation
import WeatherDockCore

@MainActor @Observable final class Store {
    var preferences: Preferences {
        didSet {
            guard (try? preferences.validated()) != nil else {
                preferences = oldValue
                message = SettingsError.invalid.localizedDescription
                return
            }
            persist()
            updateShelf()
        }
    }
    var reading: WeatherReading?
    var status = "Weather is off. Choose coordinates to connect."
    var loading = false
    var message: String?
    var now = Date()
    private var timer: Timer?
    private var dockTimer: Timer?
    private var weatherTask: Task<Void, Never>?
    private var requestGeneration = 0
    private var lastAttempt = Date.distantPast
    private var panel: NSPanel?
    private var dockEffectVisible = false
    private(set) var dockIsVertical = false
    private(set) var dockStatus = "Dock effects are off."
    private var observers: [NSObjectProtocol] = []
    private var locationKey: String { "\(preferences.latitude),\(preferences.longitude)" }
    private var lastLocationKey = ""
    private var ready = false
    var shelfIsVisible: Bool { preferences.showShelf && dockEffectVisible }
    private var activeReading: WeatherReading? {
        guard preferences.weatherEnabled, let reading,
              now.timeIntervalSince(reading.fetchedAt) <= 3600 else { return nil }
        return reading
    }
    var theme: ThemePreset {
        ThemeEngine.resolve(context: ThemeContext(date: now, timeZone: activeReading?.timeZone ?? .current, latitude: preferences.latitude, weather: activeReading.map { ThemeEngine.weather(code: $0.code) }), manual: preferences.manualTheme)
    }
    var colors: [Color] { theme.colors.map(Color.init(hex:)) }
    var weatherLabel: String {
        guard let reading = activeReading else { return "Local time · \(theme.title)" }
        return "\(Int(reading.temperature.rounded()))°C · \(ThemeEngine.weather(code: reading.code).rawValue.capitalized)"
    }
    init() {
        if let data = UserDefaults.standard.data(forKey: "WeatherDock.preferences"), let saved = try? JSONDecoder().decode(Preferences.self, from: data), let valid = try? saved.validated() { preferences = valid } else { preferences = Preferences() }
        lastLocationKey = locationKey
    }
    func start() {
        guard !ready else { return }; ready = true
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.updateShelf() } })
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.stop() } })
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in
            guard let self else { return }
            self.now = Date(); self.expireReading(); self.updateShelf()
            if self.preferences.weatherEnabled { self.refreshWeather() }
        } })
        let timer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in Task { @MainActor in
            guard let self else { return }; self.now = Date(); self.expireReading(); self.updateShelf()
            if self.preferences.weatherEnabled, Date().timeIntervalSince(self.lastAttempt) >= 900 { self.refreshWeather() }
        } }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
        updateShelf()
        if preferences.weatherEnabled { refreshWeather() }
    }
    private func stop() {
        timer?.invalidate(); timer = nil
        dockTimer?.invalidate(); dockTimer = nil
        requestGeneration += 1; weatherTask?.cancel(); weatherTask = nil; loading = false
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        observers.removeAll()
        panel?.orderOut(nil); panel = nil; dockEffectVisible = false; ready = false
    }
    private func expireReading() {
        guard let reading, now.timeIntervalSince(reading.fetchedAt) > 3600 else { return }
        self.reading = nil
        if !loading { status = "Weather reading expired. Using local time until weather reconnects." }
    }
    private func persist() {
        if let data = try? JSONEncoder().encode(preferences) { UserDefaults.standard.set(data, forKey: "WeatherDock.preferences") }
        if !preferences.weatherEnabled { requestGeneration += 1; weatherTask?.cancel(); loading = false; reading = nil; status = "Weather is off. Themes follow this Mac’s clock." }
        if lastLocationKey != locationKey { requestGeneration += 1; weatherTask?.cancel(); loading = false; reading = nil; lastLocationKey = locationKey; status = "Coordinates changed. Refresh weather to apply." }
    }
    func refreshWeather() {
        guard preferences.weatherEnabled, !loading else { return }
        requestGeneration += 1
        let generation = requestGeneration, lat = preferences.latitude, lon = preferences.longitude
        loading = true; status = "Updating weather…"; lastAttempt = Date()
        weatherTask = Task {
            do {
                let value = try await WeatherService.fetch(latitude: lat, longitude: lon)
                guard !Task.isCancelled, generation == requestGeneration, preferences.weatherEnabled else { return }
                reading = value; now = Date(); status = "Updated \(value.fetchedAt.formatted(date: .omitted, time: .shortened)) · \(value.timeZone.identifier)"; updateShelf()
            } catch {
                guard !Task.isCancelled, generation == requestGeneration else { return }
                // Expired observations must not keep controlling the theme indefinitely.
                now = Date(); expireReading(); updateShelf()
                status = "\(error.localizedDescription) \(reading == nil ? "Using local time." : "Using last weather reading.")"
            }
            if generation == requestGeneration { loading = false }
        }
    }
    /// Tracks the system Dock using public window metadata. It never moves or replaces the Dock.
    func updateShelf() {
        guard ready else { return }
        guard preferences.showShelf else {
            dockTimer?.invalidate(); dockTimer = nil
            hideDockEffect(status: "Dock effects are off.")
            return
        }
        if dockTimer == nil {
            let timer = Timer(timeInterval: 0.75, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.synchronizeDockEffect() }
            }
            timer.tolerance = 0.03
            dockTimer = timer
            RunLoop.main.add(timer, forMode: .common)
        }
        synchronizeDockEffect()
    }

    private func synchronizeDockEffect() {
        guard ready, preferences.showShelf else { return }
        guard let geometry = visibleDockGeometry() else {
            hideDockEffect(status: AXIsProcessTrusted()
                ? "Waiting for a visible system Dock. Move the pointer to its screen edge."
                : "Dock geometry is unavailable. Reveal the Dock, or optionally grant Dock tracking access.")
            return
        }
        dockIsVertical = geometry.frame.height > geometry.frame.width
        if panel == nil {
            let effect = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            effect.isOpaque = false
            effect.backgroundColor = .clear
            effect.hasShadow = false
            effect.ignoresMouseEvents = true
            effect.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) - 1)
            effect.hidesOnDeactivate = false
            effect.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            effect.contentView = NSHostingView(rootView: DockEffectView(store: self))
            panel = effect
        }
        guard let panel else { return }
        // Draw only around verified native geometry; screen clipping avoids offscreen spill.
        let spread = 8 + preferences.gap * 0.4
        let effectFrame = geometry.frame.insetBy(dx: -spread, dy: -spread).intersection(geometry.screen)
        guard !effectFrame.isNull, !effectFrame.isEmpty else {
            hideDockEffect(status: "The system Dock is hidden.")
            return
        }
        let rainInForeground = theme == .rain || theme == .storm
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + (rainInForeground ? 1 : -1))
        if panel.frame != effectFrame { panel.setFrame(effectFrame, display: true) }
        panel.alphaValue = 1
        if !panel.isVisible { panel.orderFrontRegardless() }
        dockEffectVisible = true
        dockStatus = "Following the system Dock. Native icons and clicks remain controlled by macOS."
    }

    private func hideDockEffect(status: String) {
        panel?.orderOut(nil)
        dockEffectVisible = false
        dockStatus = status
    }

    /// A missing or ambiguous Dock frame produces no decoration rather than a guessed extra bar.
    private func visibleDockGeometry() -> (frame: NSRect, screen: NSRect)? {
        if AXIsProcessTrusted() { return accessibilityDockGeometry() }
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first,
              let primary = NSScreen.screens.first,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return accessibilityDockGeometry() }
        let dockLevel = Int(CGWindowLevelForKey(.dockWindow))
        var candidates: [(frame: NSRect, screen: NSRect)] = []
        for window in windows {
            guard (window[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == dock.processIdentifier,
                  (window[kCGWindowLayer as String] as? NSNumber)?.intValue == dockLevel,
                  let bounds = window[kCGWindowBounds as String] as? [String: Any],
                  let cgFrame = CGRect(dictionaryRepresentation: bounds as CFDictionary),
                  cgFrame.width.isFinite, cgFrame.height.isFinite,
                  cgFrame.minX.isFinite, cgFrame.minY.isFinite else { continue }
            let frame = NSRect(x: cgFrame.minX, y: primary.frame.maxY - cgFrame.maxY,
                               width: cgFrame.width, height: cgFrame.height)
            if let valid = validatedDockGeometry(frame) { candidates.append(valid) }
        }
        // More than one candidate can occur during Spaces transitions; wait for unambiguous metadata.
        guard candidates.count == 1 else { return accessibilityDockGeometry() }
        return candidates[0]
    }

    private func validatedDockGeometry(_ frame: NSRect) -> (frame: NSRect, screen: NSRect)? {
        guard frame.minX.isFinite, frame.minY.isFinite, frame.width.isFinite, frame.height.isFinite else { return nil }
        let vertical = frame.height > frame.width
        let thickness = vertical ? frame.width : frame.height
        let length = vertical ? frame.height : frame.width
        guard (12...200).contains(thickness), length > 100 else { return nil }
        for screen in NSScreen.screens {
            let display = screen.frame
            let intersection = frame.intersection(display)
            guard !intersection.isNull, !intersection.isEmpty else { continue }
            let visibleThickness = vertical ? intersection.width : intersection.height
            guard visibleThickness >= max(12, thickness * 0.4) else { continue }
            let atDockEdge = vertical
                ? abs(frame.minX - display.minX) <= 80 || abs(frame.maxX - display.maxX) <= 80
                : abs(frame.minY - display.minY) <= 80 && frame.midY < display.midY
            if atDockEdge { return (frame, display) }
        }
        return nil
    }

    /// Existing Accessibility permission enables a geometry-only fallback. This never prompts.
    private func accessibilityDockGeometry() -> (frame: NSRect, screen: NSRect)? {
        guard AXIsProcessTrusted(),
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first,
              let primary = NSScreen.screens.first else { return nil }
        let application = AXUIElementCreateApplication(dock.processIdentifier)
        AXUIElementSetMessagingTimeout(application, 0.05)
        var visited = 0
        var frames: [NSRect] = []
        let deadline = Date().addingTimeInterval(0.2)
        func visit(_ element: AXUIElement, depth: Int) {
            guard depth <= 3, visited < 24, Date() < deadline else { return }
            visited += 1
            AXUIElementSetMessagingTimeout(element, 0.05)
            var role: CFTypeRef?
            AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
            if role as? String == kAXListRole {
                var positionValue: CFTypeRef?, sizeValue: CFTypeRef?
                if AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &positionValue) == .success,
                   AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeValue) == .success,
                   let positionValue, let sizeValue,
                   CFGetTypeID(positionValue) == AXValueGetTypeID(), CFGetTypeID(sizeValue) == AXValueGetTypeID() {
                    var position = CGPoint.zero, size = CGSize.zero
                    let positionAX = unsafeBitCast(positionValue, to: AXValue.self)
                    let sizeAX = unsafeBitCast(sizeValue, to: AXValue.self)
                    if AXValueGetValue(positionAX, .cgPoint, &position), AXValueGetValue(sizeAX, .cgSize, &size) {
                        let frame = NSRect(x: position.x, y: primary.frame.maxY - position.y - size.height,
                                           width: size.width, height: size.height)
                        if validatedDockGeometry(frame) != nil { frames.append(frame) }
                    }
                }
                return // Dock items cannot contribute another list frame.
            }
            guard depth < 3 else { return }
            var children: CFTypeRef?
            if AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children) == .success,
               let children = children as? [AXUIElement] {
                for child in children.prefix(40) { visit(child, depth: depth + 1) }
            }
        }
        visit(application, depth: 0)
        let uniqueFrames = frames.reduce(into: [NSRect]()) { result, frame in
            if !result.contains(frame) { result.append(frame) }
        }
        guard uniqueFrames.count == 1 else { return nil }
        return validatedDockGeometry(uniqueFrames[0])
    }

    /// Only the explicit Studio button invokes the macOS permission prompt.
    func requestDockAccess() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        updateShelf()
    }

    func exportSettings() {
        let dialog = NSSavePanel(); dialog.allowedContentTypes = [.json]; dialog.nameFieldStringValue = "WeatherDock-theme.json"
        guard dialog.runModal() == .OK, let url = dialog.url else { return }
        do {
            var exported = preferences
            exported.latitude = 0; exported.longitude = 0; exported.weatherEnabled = false
            let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(exported).write(to: url, options: .atomic)
            message = "Theme exported without your weather coordinates."
        } catch { message = error.localizedDescription }
    }
    func importSettings() {
        let dialog = NSOpenPanel(); dialog.allowedContentTypes = [.json]; dialog.allowsMultipleSelection = false
        guard dialog.runModal() == .OK, let url = dialog.url else { return }
        do {
            let data = try Data(contentsOf: url); guard data.count < 100_000 else { throw SettingsError.invalid }
            var imported = try JSONDecoder().decode(Preferences.self, from: data).validated()
            // Importing a theme must not enable networking or disclose someone else's saved location.
            imported.weatherEnabled = preferences.weatherEnabled; imported.latitude = preferences.latitude; imported.longitude = preferences.longitude; imported.showShelf = preferences.showShelf
            preferences = imported; message = "Theme imported. Your weather and visibility choices were preserved."
        } catch { message = error.localizedDescription }
    }
}
