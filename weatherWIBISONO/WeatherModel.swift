import SwiftUI

struct WeatherResponse: Codable {
    let latitude: Double
    let longitude: Double
    let current: CurrentWeather
    let daily: DailyWeather
}

struct CurrentWeather: Codable {
    let time: String
    let temperature2m: Double
    let relativeHumidity2m: Int
    let apparentTemperature: Double
    let weatherCode: Int
    let windSpeed10m: Double

    enum CodingKeys: String, CodingKey {
        case time
        case temperature2m = "temperature_2m"
        case relativeHumidity2m = "relative_humidity_2m"
        case apparentTemperature = "apparent_temperature"
        case weatherCode = "weather_code"
        case windSpeed10m = "wind_speed_10m"
    }
}

struct DailyWeather: Codable {
    let time: [String]
    let weatherCode: [Int]
    let temperature2mMax: [Double]
    let temperature2mMin: [Double]

    enum CodingKeys: String, CodingKey {
        case time
        case weatherCode = "weather_code"
        case temperature2mMax = "temperature_2m_max"
        case temperature2mMin = "temperature_2m_min"
    }
}

struct DayForecast: Identifiable {
    let id = UUID()
    let date: String
    let weatherCode: Int
    let maxTemp: Double
    let minTemp: Double

    var dayName: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let parsed = formatter.date(from: date) else { return date }
        if Calendar.current.isDateInToday(parsed) { return "Today" }
        let out = DateFormatter()
        out.dateFormat = "EEE"
        return out.string(from: parsed)
    }
}

func weatherDescription(for code: Int) -> String {
    switch code {
    case 0:        return "Clear Sky"
    case 1:        return "Mainly Clear"
    case 2:        return "Partly Cloudy"
    case 3:        return "Overcast"
    case 45, 48:   return "Foggy"
    case 51, 53, 55: return "Drizzle"
    case 61, 63, 65: return "Rain"
    case 71, 73, 75: return "Snow"
    case 80, 81, 82: return "Showers"
    case 95:       return "Thunderstorm"
    case 96, 99:   return "Heavy Storm"
    default:       return "Unknown"
    }
}

func weatherSymbol(for code: Int) -> String {
    switch code {
    case 0, 1:     return "sun.max.fill"
    case 2:        return "cloud.sun.fill"
    case 3:        return "cloud.fill"
    case 45, 48:   return "cloud.fog.fill"
    case 51, 53, 55: return "cloud.drizzle.fill"
    case 61, 63, 65: return "cloud.rain.fill"
    case 71, 73, 75: return "cloud.snow.fill"
    case 80, 81, 82: return "cloud.heavyrain.fill"
    case 95:       return "cloud.bolt.fill"
    case 96, 99:   return "cloud.bolt.rain.fill"
    default:       return "questionmark.circle.fill"
    }
}

func weatherGradient(for code: Int) -> [Color] {
    switch code {
    case 0, 1:
        return [Color(red: 0.22, green: 0.57, blue: 0.90), Color(red: 0.42, green: 0.72, blue: 0.97)]
    case 2, 3:
        return [Color(red: 0.40, green: 0.50, blue: 0.62), Color(red: 0.58, green: 0.67, blue: 0.77)]
    case 45, 48:
        return [Color(red: 0.50, green: 0.52, blue: 0.56), Color(red: 0.68, green: 0.70, blue: 0.72)]
    case 51...65:
        return [Color(red: 0.20, green: 0.38, blue: 0.62), Color(red: 0.35, green: 0.52, blue: 0.72)]
    case 71...75:
        return [Color(red: 0.52, green: 0.65, blue: 0.80), Color(red: 0.72, green: 0.82, blue: 0.93)]
    case 80...82:
        return [Color(red: 0.18, green: 0.32, blue: 0.52), Color(red: 0.30, green: 0.46, blue: 0.65)]
    case 95, 96, 99:
        return [Color(red: 0.12, green: 0.15, blue: 0.25), Color(red: 0.22, green: 0.28, blue: 0.40)]
    default:
        return [Color(red: 0.22, green: 0.57, blue: 0.90), Color(red: 0.42, green: 0.72, blue: 0.97)]
    }
}
