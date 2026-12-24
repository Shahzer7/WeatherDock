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
    var autoHide = true
    var motionEnabled = true

    init() {}

    private enum CodingKeys: String, CodingKey {
        case manualTheme, material, tint, iconSize, radius, gap, position
        case weatherEnabled, latitude, longitude, showTemperature, showShelf, autoHide, motionEnabled
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        manualTheme = try values.decodeIfPresent(ThemePreset.self, forKey: .manualTheme)
        material = try values.decodeIfPresent(ShelfMaterial.self, forKey: .material) ?? .glass
        tint = try values.decodeIfPresent(Double.self, forKey: .tint) ?? 0.35
        iconSize = try values.decodeIfPresent(Double.self, forKey: .iconSize) ?? 42
        radius = try values.decodeIfPresent(Double.self, forKey: .radius) ?? 24
        gap = try values.decodeIfPresent(Double.self, forKey: .gap) ?? 12
        position = try values.decodeIfPresent(ShelfPosition.self, forKey: .position) ?? .bottom
        weatherEnabled = try values.decodeIfPresent(Bool.self, forKey: .weatherEnabled) ?? false
        latitude = try values.decodeIfPresent(Double.self, forKey: .latitude) ?? 0
        longitude = try values.decodeIfPresent(Double.self, forKey: .longitude) ?? 0
        showTemperature = try values.decodeIfPresent(Bool.self, forKey: .showTemperature) ?? true
        showShelf = try values.decodeIfPresent(Bool.self, forKey: .showShelf) ?? false
        autoHide = try values.decodeIfPresent(Bool.self, forKey: .autoHide) ?? true
        motionEnabled = try values.decodeIfPresent(Bool.self, forKey: .motionEnabled) ?? true
    }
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
