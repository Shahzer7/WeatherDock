import AppKit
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
    var apps: [NSRunningApplication] = []
    private var timer: Timer?
    private var weatherTask: Task<Void, Never>?
    private var requestGeneration = 0
    private var lastAttempt = Date.distantPast
    private var panel: NSPanel?
    private var observers: [NSObjectProtocol] = []
    private var locationKey: String { "\(preferences.latitude),\(preferences.longitude)" }
    private var lastLocationKey = ""
    private var ready = false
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
        refreshApps()
        for event in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            observers.append(NSWorkspace.shared.notificationCenter.addObserver(forName: event, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.refreshApps() } })
        }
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
        requestGeneration += 1; weatherTask?.cancel(); weatherTask = nil; loading = false
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        observers.removeAll()
        panel?.orderOut(nil); panel = nil; ready = false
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
    func refreshApps() {
        apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && $0.bundleIdentifier != Bundle.main.bundleIdentifier }.sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
        updateShelf()
    }
    func launch(_ app: NSRunningApplication) { app.activate(options: [.activateAllWindows]) }
    func updateShelf() {
        guard ready else { return }
        guard preferences.showShelf else { panel?.orderOut(nil); return }
        if panel == nil {
            let created = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            created.isOpaque = false; created.backgroundColor = .clear; created.hasShadow = true
            created.level = .floating; created.hidesOnDeactivate = false
            created.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            created.contentView = NSHostingView(rootView: ShelfView(store: self, preview: false))
            panel = created
        }
        guard let panel, let screen = NSScreen.screens.first else { return }
        let maxWidth = max(280, screen.visibleFrame.width - 40)
        let width = min(maxWidth, CGFloat(min(apps.count, 10)) * (preferences.iconSize + 16) + 240)
        // ShelfView uses 15 points of vertical padding on each side.
        let height = preferences.iconSize + 30
        let visible = screen.visibleFrame
        let y = preferences.position == .bottom ? visible.minY + preferences.gap : visible.maxY - height - preferences.gap
        panel.setFrame(NSRect(x: visible.midX - width/2, y: y, width: width, height: height), display: true)
        panel.orderFrontRegardless()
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
