import XCTest
@testable import WeatherDock
import WeatherDockCore

final class WeatherResponseTests: XCTestCase {
    func testAutomaticWeatherSequenceFromProviderResponses() throws {
        let date = ISO8601DateFormatter().date(from: "2026-12-25T14:00:00Z")!
        for (code, expected) in [(73, ThemePreset.snow), (3, .cloud), (45, .fog), (0, .daylight)] {
            let data = Data("""
            {"timezone":"UTC","current":{"temperature_2m":4,"weather_code":\(code)}}
            """.utf8)
            let reading = try WeatherService.decode(data)
            let context = ThemeContext(date: date, timeZone: reading.timeZone, latitude: 40, weather: ThemeEngine.weather(code: reading.code))
            XCTAssertEqual(ThemeEngine.resolve(context: context), expected)
            XCTAssertEqual(ThemeEngine.resolve(context: context, manual: .rain), .rain)
        }
    }

    func testMalformedProviderResponseFails() {
        XCTAssertThrowsError(try WeatherService.decode(Data("{}".utf8)))
    }
}
