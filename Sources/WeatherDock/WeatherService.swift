import Foundation

struct WeatherReading: Sendable {
    let temperature: Double
    let code: Int
    let timeZone: TimeZone
    let fetchedAt: Date
}

/// Fetches only after the user opts in. Coordinates are sent directly to Open-Meteo.
struct WeatherService {
    static func fetch(latitude: Double, longitude: Double) async throws -> WeatherReading {
        guard latitude.isFinite, longitude.isFinite,
              (-90...90).contains(latitude), (-180...180).contains(longitude) else {
            throw WeatherServiceError.invalidCoordinates
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.open-meteo.com"
        components.path = "/v1/forecast"
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        guard let url = components.url else { throw WeatherServiceError.invalidRequest }
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: request)
        try Task.checkCancellation()
        guard let response = response as? HTTPURLResponse else {
            throw WeatherServiceError.invalidResponse
        }
        guard (200...299).contains(response.statusCode) else {
            throw WeatherServiceError.http(response.statusCode)
        }
        return try decode(data)
    }

    static func decode(_ data: Data) throws -> WeatherReading {
        let payload: Payload
        do {
            payload = try JSONDecoder().decode(Payload.self, from: data)
        } catch {
            throw WeatherServiceError.invalidResponse
        }
        guard let timeZone = TimeZone(identifier: payload.timezone),
              payload.current.temperature_2m.isFinite else {
            throw WeatherServiceError.invalidResponse
        }
        return WeatherReading(
            temperature: payload.current.temperature_2m,
            code: payload.current.weather_code,
            timeZone: timeZone,
            fetchedAt: Date()
        )
    }

    private struct Payload: Decodable {
        let timezone: String
        let current: Current
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
        }
    }
}

enum WeatherServiceError: LocalizedError {
    case invalidCoordinates
    case invalidRequest
    case invalidResponse
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .invalidCoordinates:
            return "Enter a latitude between −90 and 90 and a longitude between −180 and 180."
        case .invalidRequest:
            return "The weather request could not be created."
        case .invalidResponse:
            return "The weather provider returned an unreadable response. Try again later."
        case .http(let status):
            return "The weather provider returned HTTP \(status). Try again later."
        }
    }
}
