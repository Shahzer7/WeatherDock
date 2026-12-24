import Foundation

public enum DayPhase: String, CaseIterable, Codable, Identifiable, Sendable {
    case morning, afternoon, evening, night
    public var id: String { rawValue }
}

public enum WeatherKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case clear, cloudy, rain, snow, storm, fog
    public var id: String { rawValue }
}

public enum Season: String, CaseIterable, Codable, Identifiable, Sendable {
    case spring, summer, autumn, winter
    public var id: String { rawValue }
}

public enum ThemePreset: String, CaseIterable, Codable, Identifiable, Sendable {
    case dawn, daylight, sunset, midnight, winter, summer, rain, cloud
    case spring, autumn, snow, storm, fog

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dawn: return "First light"
        case .daylight: return "Daylight"
        case .sunset: return "Golden hour"
        case .midnight: return "After dark"
        case .winter: return "Winter frost"
        case .summer: return "Summer glow"
        case .rain: return "Rainfall"
        case .cloud: return "Cloud cover"
        case .spring: return "Spring bloom"
        case .autumn: return "Autumn amber"
        case .snow: return "Snowfall"
        case .storm: return "Thunderstorm"
        case .fog: return "Morning mist"
        }
    }

    public var symbol: String {
        switch self {
        case .dawn: return "sunrise.fill"
        case .daylight, .summer: return "sun.max.fill"
        case .sunset: return "sunset.fill"
        case .midnight: return "moon.stars.fill"
        case .winter, .snow: return "snowflake"
        case .rain: return "cloud.rain.fill"
        case .cloud: return "cloud.fill"
        case .spring: return "leaf.fill"
        case .autumn: return "leaf"
        case .storm: return "cloud.bolt.rain.fill"
        case .fog: return "cloud.fog.fill"
        }
    }

    /// Three sRGB hex colors, ordered from the leading edge to the trailing edge.
    public var colors: [String] {
        switch self {
        case .dawn: return ["F6B6A5", "D7A9DC", "9BADE9"]
        case .daylight: return ["8FD9F2", "A1B9F7", "C6D8FA"]
        case .sunset: return ["F3AE70", "DA7892", "8E79C6"]
        case .midnight: return ["26345C", "444879", "756999"]
        case .winter: return ["B7D9E8", "D6E4ED", "A8BFD8"]
        case .summer: return ["F7CE79", "EFB18E", "E7CC9A"]
        case .rain: return ["568797", "758CAE", "A1ADC5"]
        case .cloud: return ["9BA8BD", "BEC8D8", "8C9BB1"]
        case .spring: return ["AED7BA", "C5CFA6", "E4BBD0"]
        case .autumn: return ["D1A06C", "C47B68", "BDA182"]
        case .snow: return ["DFEAF4", "BFD3EE", "BBC4E1"]
        case .storm: return ["485273", "6F6698", "9991C2"]
        case .fog: return ["A6B7BC", "C4CECA", "B9C0CC"]
        }
    }
}

public struct ThemeContext: Sendable {
    public var date: Date
    public var timeZone: TimeZone
    public var latitude: Double
    public var weather: WeatherKind?

    public init(date: Date, timeZone: TimeZone, latitude: Double, weather: WeatherKind?) {
        self.date = date
        self.timeZone = timeZone
        self.latitude = latitude
        self.weather = weather
    }
}

/// A deterministic resolver. No network, location access, or system settings are changed.
public enum ThemeEngine {
    /// Manual selection wins, followed by weather, then local time and meteorological season.
    public static func resolve(context: ThemeContext, manual: ThemePreset? = nil) -> ThemePreset {
        if let manual { return manual }
        switch context.weather {
        case .rain: return .rain
        case .snow: return .snow
        case .storm: return .storm
        case .fog: return .fog
        case .cloudy: return .cloud
        case .clear:
            if phase(date: context.date, timeZone: context.timeZone) == .afternoon { return .daylight }
        case .none: break
        }

        switch phase(date: context.date, timeZone: context.timeZone) {
        case .morning: return .dawn
        case .evening: return .sunset
        case .night: return .midnight
        case .afternoon:
            switch season(date: context.date, timeZone: context.timeZone, latitude: context.latitude) {
            case .spring: return .spring
            case .summer: return .summer
            case .autumn: return .autumn
            case .winter: return .winter
            }
        }
    }

    /// Fixed local clock boundaries: morning 05–12, afternoon 12–17, evening 17–21.
    /// Solar sunrise and sunset are intentionally separate from these editable-clock defaults.
    public static func phase(date: Date, timeZone: TimeZone) -> DayPhase {
        let hour = calendar(timeZone: timeZone).component(.hour, from: date)
        switch hour {
        case 5..<12: return .morning
        case 12..<17: return .afternoon
        case 17..<21: return .evening
        default: return .night
        }
    }

    /// Meteorological seasons; southern latitude reverses the northern season by six months.
    /// Equatorial locations use the northern calendar. Wet/dry seasons require regional rules.
    public static func season(date: Date, timeZone: TimeZone, latitude: Double) -> Season {
        let month = calendar(timeZone: timeZone).component(.month, from: date)
        let northern: Season
        switch month {
        case 3...5: northern = .spring
        case 6...8: northern = .summer
        case 9...11: northern = .autumn
        default: northern = .winter
        }
        guard latitude < 0 else { return northern }
        switch northern {
        case .spring: return .autumn
        case .summer: return .winter
        case .autumn: return .spring
        case .winter: return .summer
        }
    }

    /// Maps documented WMO weather interpretation codes used by Open-Meteo.
    /// Unknown future codes safely fall back to clear, rather than inventing severe weather.
    public static func weather(code: Int) -> WeatherKind {
        switch code {
        case 1, 2, 3: return .cloudy
        case 45, 48: return .fog
        case 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82: return .rain
        case 71, 73, 75, 77, 85, 86: return .snow
        case 95, 96, 99: return .storm
        default: return .clear
        }
    }

    private static func calendar(timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
