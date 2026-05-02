import Foundation
import CoreLocation

@MainActor
class WeatherViewModel: ObservableObject {
    @Published var weatherResponse: WeatherResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let service = WeatherService()

    var currentWeather: CurrentWeather? { weatherResponse?.current }

    var dailyForecasts: [DayForecast] {
        guard let daily = weatherResponse?.daily else { return [] }
        return daily.time.indices.map { i in
            DayForecast(
                date: daily.time[i],
                weatherCode: daily.weatherCode[i],
                maxTemp: daily.temperature2mMax[i],
                minTemp: daily.temperature2mMin[i]
            )
        }
    }

    func loadWeather(for location: CLLocation) {
        isLoading = true
        errorMessage = nil
        Task { await performFetch(for: location) }
    }

    func refreshWeather(for location: CLLocation) async {
        isLoading = true
        errorMessage = nil
        await performFetch(for: location)
    }

    private func performFetch(for location: CLLocation) async {
        do {
            weatherResponse = try await service.fetchWeather(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
        } catch {
            errorMessage = "Could not load weather. Check your connection and try again."
        }
        isLoading = false
    }
}
