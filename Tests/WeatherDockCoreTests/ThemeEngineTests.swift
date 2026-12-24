import XCTest
@testable import WeatherDockCore

final class ThemeEngineTests: XCTestCase {
    private let utc = TimeZone(secondsFromGMT: 0)!

    private func date(_ value: String) -> Date {
        ISO8601DateFormatter().date(from: value)!
    }

    private func context(_ value: String = "2026-07-10T14:00:00Z", latitude: Double = 40,
                         weather: WeatherKind? = nil) -> ThemeContext {
        ThemeContext(date: date(value), timeZone: utc, latitude: latitude, weather: weather)
    }

    func testEveryClockBoundary() {
        let cases: [(String, DayPhase)] = [
            ("00:00:00", .night), ("04:59:59", .night), ("05:00:00", .morning),
            ("11:59:59", .morning), ("12:00:00", .afternoon), ("16:59:59", .afternoon),
            ("17:00:00", .evening), ("20:59:59", .evening), ("21:00:00", .night),
            ("23:59:59", .night)
        ]
        for (clock, expected) in cases {
            XCTAssertEqual(ThemeEngine.phase(date: date("2026-07-10T\(clock)Z"), timeZone: utc), expected, clock)
        }
    }

    func testUsesChosenTimeZoneInsteadOfDeviceTime() {
        let instant = date("2026-07-10T23:30:00Z")
        XCTAssertEqual(ThemeEngine.phase(date: instant, timeZone: TimeZone(secondsFromGMT: 9 * 3600)!), .morning)
        XCTAssertEqual(ThemeEngine.phase(date: instant, timeZone: TimeZone(secondsFromGMT: -7 * 3600)!), .afternoon)
    }

    func testNorthernAndSouthernMeteorologicalSeasons() {
        let cases: [(String, Season, Season)] = [
            ("2026-02-28T23:59:59Z", .winter, .summer),
            ("2026-03-01T00:00:00Z", .spring, .autumn),
            ("2026-06-01T00:00:00Z", .summer, .winter),
            ("2026-09-01T00:00:00Z", .autumn, .spring),
            ("2026-12-01T00:00:00Z", .winter, .summer)
        ]
        for (instant, north, south) in cases {
            XCTAssertEqual(ThemeEngine.season(date: date(instant), timeZone: utc, latitude: 40), north)
            XCTAssertEqual(ThemeEngine.season(date: date(instant), timeZone: utc, latitude: -40), south)
        }
    }

    func testSeasonUsesLocationCalendarDate() {
        XCTAssertEqual(ThemeEngine.season(date: date("2026-05-31T23:30:00Z"),
            timeZone: TimeZone(secondsFromGMT: 3600)!, latitude: 0), .summer)
    }

    func testWeatherOverridesClockAndSeason() {
        let cases: [(WeatherKind, ThemePreset)] = [(.rain, .rain), (.snow, .snow), (.storm, .storm), (.fog, .fog), (.cloudy, .cloud)]
        for (weather, expected) in cases {
            XCTAssertEqual(ThemeEngine.resolve(context: context("2026-07-10T23:00:00Z", weather: weather)), expected)
        }
    }

    func testManualThemeAlwaysWins() {
        for preset in ThemePreset.allCases {
            XCTAssertEqual(ThemeEngine.resolve(context: context(weather: .storm), manual: preset), preset)
        }
    }

    func testClearWeatherAndOfflineFallbackUseClockAndSeason() {
        XCTAssertEqual(ThemeEngine.resolve(context: context("2026-07-10T06:00:00Z")), .dawn)
        XCTAssertEqual(ThemeEngine.resolve(context: context("2026-07-10T18:00:00Z", weather: .clear)), .sunset)
        XCTAssertEqual(ThemeEngine.resolve(context: context("2026-07-10T23:00:00Z")), .midnight)
        XCTAssertEqual(ThemeEngine.resolve(context: context()), .summer)
        XCTAssertEqual(ThemeEngine.resolve(context: context(latitude: -40)), .winter)
        XCTAssertEqual(ThemeEngine.resolve(context: context("2026-04-10T14:00:00Z")), .spring)
        XCTAssertEqual(ThemeEngine.resolve(context: context("2026-10-10T14:00:00Z")), .autumn)
    }

    func testDocumentedWMOCodes() {
        let cases: [(WeatherKind, [Int])] = [
            (.clear, [0]), (.cloudy, [1, 2, 3]), (.fog, [45, 48]),
            (.rain, [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82]),
            (.snow, [71, 73, 75, 77, 85, 86]), (.storm, [95, 96, 99])
        ]
        for (expected, codes) in cases {
            for code in codes { XCTAssertEqual(ThemeEngine.weather(code: code), expected, "Code \(code)") }
        }
        XCTAssertEqual(ThemeEngine.weather(code: -1), .clear)
        XCTAssertEqual(ThemeEngine.weather(code: 1000), .clear)
    }

    func testAllPresetColorsAreValidSRGBHex() {
        for preset in ThemePreset.allCases {
            XCTAssertEqual(preset.colors.count, 3)
            for color in preset.colors {
                XCTAssertEqual(color.count, 6)
                XCTAssertNotNil(UInt32(color, radix: 16))
            }
            XCTAssertFalse(preset.title.isEmpty)
            XCTAssertFalse(preset.symbol.isEmpty)
        }
    }
}
