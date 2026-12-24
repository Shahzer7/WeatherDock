import SwiftUI
import WeatherDockCore

struct StudioView: View {
    @Bindable var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var section = "Overview"
    private let sections = ["Overview", "Themes", "Appearance", "Weather"]
    var body: some View {
        NavigationSplitView {
            VStack(alignment: .leading, spacing: 24) {
                Label("WeatherDock", systemImage: "sun.horizon.fill").font(.title3.bold()).padding(.top, 18)
                Text("A little atmosphere.\nA more personal Mac.").font(.callout).foregroundStyle(.secondary)
                ForEach(sections, id: \.self) { item in
                    Button { section = item } label: {
                        HStack { Image(systemName: symbol(item)).frame(width: 22); Text(item); Spacer() }.padding(10).background(section == item ? Color.accentColor.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 9))
                    }.buttonStyle(.plain)
                }
                Spacer()
                Text("OPEN SOURCE · NATIVE MACOS").font(.system(size: 9, weight: .semibold, design: .monospaced)).foregroundStyle(.secondary)
                HStack { Button("Import", action: store.importSettings); Button("Export", action: store.exportSettings) }.controlSize(.small)
            }.padding(20).navigationSplitViewColumnWidth(220)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(section == "Overview" ? "Your Dock, in season." : section).font(.system(size: 32, weight: .semibold, design: .rounded))
                            Text("Shaped by the sky. Made yours.").foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle("Enable Dock effects", isOn: $store.preferences.showShelf).toggleStyle(.switch).fixedSize()
                    }
                    preview
                    switch section {
                    case "Themes": themeGrid
                    case "Appearance": appearance
                    case "Weather": weather
                    default: overview
                    }
                    Text("Effects follow the real macOS Dock. Its icons, internal material and auto-hide remain controlled by macOS.").font(.caption).foregroundStyle(.secondary)
                }.padding(32)
            }.background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(minWidth: 980, minHeight: 730)
        .alert("WeatherDock", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) { Button("OK") { store.message = nil } } message: { Text(store.message ?? "") }
    }
    private var preview: some View {
        VStack(alignment: .leading, spacing: 36) {
            HStack {
                Label("LIVE PREVIEW", systemImage: "circle.fill").font(.system(size: 10, weight: .bold, design: .monospaced))
                Spacer()
                Text(store.preferences.manualTheme == nil ? "Automatic" : "Manual theme").font(.caption)
            }.foregroundStyle(.white.opacity(0.8))
            HStack { Spacer(); Image(systemName: store.theme.symbol).font(.system(size: 60, weight: .ultraLight)).foregroundStyle(.white.opacity(0.85)); Spacer() }
            DockPreviewView(store: store).frame(maxWidth: .infinity).environment(\.colorScheme, .dark)
            Text("EFFECT ILLUSTRATION · YOUR SYSTEM DOCK STAYS IN PLACE").font(.system(size: 9, weight: .medium, design: .monospaced)).foregroundStyle(.white.opacity(0.8))
        }
        .padding(24)
        .animation(reduceMotion || !store.preferences.motionEnabled ? nil : .easeInOut(duration: 0.8), value: store.theme)
        .background {
            if store.preferences.motionEnabled { WeatherMotion(theme: store.theme).clipShape(RoundedRectangle(cornerRadius: 22)) }
        }
        .background(LinearGradient(colors: store.colors, startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 22))
    }
    private var overview: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 16) {
                infoCard("ACTIVE ATMOSPHERE", value: store.theme.title, symbol: store.theme.symbol)
                infoCard("WEATHER SOURCE", value: store.preferences.weatherEnabled ? (store.reading == nil ? "Waiting for weather" : "Open-Meteo") : "Local clock", symbol: "location.circle")
            }
            VStack(alignment: .leading, spacing: 8) {
                Label(store.dockStatus, systemImage: "dock.rectangle").font(.callout)
                Text("This experimental companion draws behind and around the actual Dock. macOS may obscure the backdrop; it cannot change the Dock’s internal material using public APIs.").font(.caption).foregroundStyle(.secondary)
                Button("Allow Dock geometry access…", action: store.requestDockAccess)
                    .help("Optionally opens the macOS Accessibility permission prompt for reading Dock geometry. No clicks or keystrokes are automated.")
            }
            HStack { Text("Choose an atmosphere").font(.title3.bold()); Spacer(); Button("All themes") { section = "Themes" } }
            themeGrid
        }
    }
    private func infoCard(_ title: String, value: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 12) { Text(title).font(.system(size: 9, weight: .semibold, design: .monospaced)).foregroundStyle(.secondary); Label(value, systemImage: symbol).font(.headline) }.frame(maxWidth: .infinity, alignment: .leading).padding(20).background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 14))
    }
    private var themeGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            Toggle("Follow weather, season and time", isOn: Binding(get: { store.preferences.manualTheme == nil }, set: { store.preferences.manualTheme = $0 ? nil : store.theme }))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 135))], spacing: 14) {
                ForEach(ThemePreset.allCases) { theme in
                    Button { store.preferences.manualTheme = theme } label: {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack { Image(systemName: theme.symbol).font(.title2); Spacer(); if store.preferences.manualTheme == theme { Image(systemName: "checkmark.circle.fill") } }
                            Text(theme.title).font(.callout.weight(.semibold))
                        }.foregroundStyle(.white).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(LinearGradient(colors: theme.colors.map(Color.init(hex:)), startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 14))
                    }.buttonStyle(.plain).accessibilityLabel("Use \(theme.title) theme")
                }
            }
        }
    }
    private var appearance: some View {
        Form {
            slider("Backdrop tint", value: $store.preferences.tint, range: 0...1)
            slider("Effect corner softness", value: $store.preferences.radius, range: 0...40)
            slider("Weather effect spread", value: $store.preferences.gap, range: 0...100)
            Toggle("2D weather motion", isOn: $store.preferences.motionEnabled)
            Text("Effects track the actual Dock and disappear when it hides. Change Dock size, position and auto-hide in macOS System Settings. Motion follows your Mac’s Reduce Motion setting.").font(.caption).foregroundStyle(.secondary)
            Button("Reset appearance") {
                let defaults = Preferences(); store.preferences.material = defaults.material; store.preferences.tint = defaults.tint; store.preferences.iconSize = defaults.iconSize; store.preferences.radius = defaults.radius; store.preferences.gap = defaults.gap; store.preferences.position = defaults.position
            }
        }.formStyle(.grouped)
    }
    private func slider(_ name: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        LabeledContent(name) { Slider(value: value, in: range).frame(maxWidth: 220); Text(value.wrappedValue.formatted(.number.precision(.fractionLength(1)))).monospacedDigit().frame(width: 40) }
    }
    private var weather: some View {
        Form {
            Section("Weather connection") {
                Toggle("Enable live weather", isOn: $store.preferences.weatherEnabled).onChange(of: store.preferences.weatherEnabled) { _, enabled in if enabled { store.refreshWeather() } }
                Text("When enabled, the coordinates below are sent to Open-Meteo every 15 minutes while WeatherDock runs. No location permission or account is required. Enter your chosen location before enabling.").font(.caption).foregroundStyle(.secondary)
                TextField("Latitude (−90 to 90)", value: $store.preferences.latitude, format: .number)
                TextField("Longitude (−180 to 180)", value: $store.preferences.longitude, format: .number)
                HStack { Button(store.loading ? "Updating…" : "Refresh weather", action: store.refreshWeather).disabled(!store.preferences.weatherEnabled || store.loading); if store.loading { ProgressView().controlSize(.small) } }
                Text(store.status).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                Link("Weather data by Open-Meteo · CC BY 4.0", destination: URL(string: "https://open-meteo.com/")!)
            }
            Section("How automatic themes work") {
                Text("Manual choices override everything. Rain, snow, storms, fog and clouds take priority in automatic mode. Clear conditions follow morning, afternoon, evening and night; afternoons reflect the local season and hemisphere.")
                Text("Without weather, the Mac’s clock is used. With weather, the selected location’s timezone is used.").foregroundStyle(.secondary)
            }
        }.formStyle(.grouped)
    }
    private func symbol(_ item: String) -> String { switch item { case "Themes": return "square.grid.2x2"; case "Appearance": return "slider.horizontal.3"; case "Weather": return "cloud.sun"; default: return "rectangle.bottomthird.inset.filled" } }
}
