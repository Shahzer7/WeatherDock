import SwiftUI
import WeatherDockCore

enum ShelfMaterial: String, CaseIterable, Codable { case glass, frosted, solid }
enum ShelfPosition: String, CaseIterable, Codable { case bottom, top }
struct Preferences: Codable {
    var manualTheme: ThemePreset? = nil
    var material: ShelfMaterial = .glass
    var tint: Double = 0.35
    var iconSize: Double = 42
    var radius: Double = 24
    var gap: Double = 12
    var position: ShelfPosition = .bottom
    var weatherEnabled = false
    var latitude = 0.0
    var longitude = 0.0
    var showTemperature = true
    var showShelf = false
    func validated() throws -> Preferences {
        guard tint.isFinite, iconSize.isFinite, radius.isFinite, gap.isFinite,
              (0...1).contains(tint), (28...64).contains(iconSize), (0...40).contains(radius), (0...100).contains(gap), latitude.isFinite, longitude.isFinite, (-90...90).contains(latitude), (-180...180).contains(longitude) else { throw SettingsError.invalid }
        return self
    }
}
enum SettingsError: LocalizedError {
    case invalid
    var errorDescription: String? { "The theme file contains unsupported settings or coordinates." }
}
extension Color {
    init(hex: String) {
        let value = UInt64(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0x80B9D9
        self.init(red: Double((value >> 16) & 255)/255, green: Double((value >> 8) & 255)/255, blue: Double(value & 255)/255)
    }
}
