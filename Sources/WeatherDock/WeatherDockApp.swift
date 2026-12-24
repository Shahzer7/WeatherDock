import SwiftUI

@main struct WeatherDockApp: App {
    @State private var store = Store()
    var body: some Scene {
        WindowGroup("WeatherDock", id: "studio") {
            StudioView(store: store).task { store.start() }
        }.defaultSize(width: 1080, height: 820)
        MenuBarExtra("WeatherDock", systemImage: "cloud.sun.fill") {
            MenuContent(store: store)
        }
    }
}
private struct MenuContent: View {
    @Bindable var store: Store
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Text(store.theme.title)
        Text(store.weatherLabel)
        Divider()
        Toggle("Enable Dock effects", isOn: $store.preferences.showShelf)
        Toggle("Weather motion", isOn: $store.preferences.motionEnabled)
        Button("Open WeatherDock Studio") { openWindow(id: "studio"); NSApplication.shared.activate(ignoringOtherApps: true) }
        Button("Refresh weather", action: store.refreshWeather).disabled(!store.preferences.weatherEnabled || store.loading)
        Divider()
        Button("Quit WeatherDock") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q")
    }
}
