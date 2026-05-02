import SwiftUI
import CoreLocation

struct ManualCity {
    let name: String
    let location: CLLocation
}

struct ContentView: View {
    @StateObject private var locationManager = LocationManager()
    @StateObject private var viewModel = WeatherViewModel()
    @State private var showSearch = false
    @State private var manualCity: ManualCity? = nil

    private var displayCityName: String {
        manualCity?.name ?? locationManager.cityName
    }

    private var gradientColors: [Color] {
        weatherGradient(for: viewModel.currentWeather?.weatherCode ?? 0)
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 1.0), value: viewModel.currentWeather?.weatherCode)

            Group {
                if locationManager.authorizationStatus == .denied
                    || locationManager.authorizationStatus == .restricted {
                    LocationDeniedView()
                } else if viewModel.isLoading {
                    LoadingView()
                } else if let message = viewModel.errorMessage {
                    ErrorView(message: message) {
                        reload()
                    }
                } else if let weather = viewModel.currentWeather {
                    MainWeatherView(
                        weather: weather,
                        cityName: displayCityName,
                        isManualLocation: manualCity != nil,
                        forecasts: viewModel.dailyForecasts,
                        onSearchTapped: { showSearch = true },
                        onResetToGPS: resetToGPS,
                        onRefresh: {
                            let loc = manualCity?.location ?? locationManager.location
                            if let loc { await viewModel.refreshWeather(for: loc) }
                        }
                    )
                } else {
                    LoadingView()
                }
            }
        }
        .sheet(isPresented: $showSearch) {
            CitySearchView { name, location in
                manualCity = ManualCity(name: name, location: location)
                viewModel.loadWeather(for: location)
                showSearch = false
            } onDismiss: {
                showSearch = false
            }
        }
        .onAppear {
            guard manualCity == nil, let loc = locationManager.location else { return }
            viewModel.loadWeather(for: loc)
        }
        .onChange(of: locationManager.location) { loc in
            guard manualCity == nil, let loc else { return }
            viewModel.loadWeather(for: loc)
        }
    }

    private func reload() {
        let loc = manualCity?.location ?? locationManager.location
        if let loc { viewModel.loadWeather(for: loc) }
    }

    private func resetToGPS() {
        manualCity = nil
        if let loc = locationManager.location {
            viewModel.loadWeather(for: loc)
        }
    }
}

// MARK: - Main weather content

struct MainWeatherView: View {
    let weather: CurrentWeather
    let cityName: String
    let isManualLocation: Bool
    let forecasts: [DayForecast]
    let onSearchTapped: () -> Void
    let onResetToGPS: () -> Void
    let onRefresh: () async -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                headerSection
                statsSection
                forecastSection
            }
            .padding(.bottom, 48)
        }
        .refreshable { await onRefresh() }
    }

    private var headerSection: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: isManualLocation ? "mappin.and.ellipse" : "location.fill")
                    .font(.subheadline)
                Text(cityName)
                    .font(.title3)
                    .fontWeight(.medium)
                Spacer()
                Button(action: onSearchTapped) {
                    Image(systemName: "magnifyingglass")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.85))
                }
            }
            .foregroundColor(.white.opacity(0.9))
            .padding(.horizontal, 20)
            .padding(.top, 60)

            Text("\(Int(weather.temperature2m))°C")
                .font(.system(size: 88, weight: .ultraLight))
                .foregroundColor(.white)

            Image(systemName: weatherSymbol(for: weather.weatherCode))
                .font(.system(size: 64))
                .symbolRenderingMode(.multicolor)
                .padding(.vertical, 2)

            Text(weatherDescription(for: weather.weatherCode))
                .font(.title2)
                .fontWeight(.medium)
                .foregroundColor(.white)

            Text("Feels like \(Int(weather.apparentTemperature))°C")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.75))

            if isManualLocation {
                Button(action: onResetToGPS) {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.caption2)
                        Text("Use My Location")
                            .font(.caption)
                    }
                    .foregroundColor(.white.opacity(0.75))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.15))
                    .cornerRadius(20)
                }
                .padding(.top, 2)
            }
        }
        .padding(.bottom, 4)
    }

    private var statsSection: some View {
        HStack(spacing: 12) {
            StatTile(icon: "humidity.fill",  label: "Humidity", value: "\(weather.relativeHumidity2m)%")
            StatTile(icon: "wind",           label: "Wind",     value: "\(Int(weather.windSpeed10m)) km/h")
        }
        .padding(.horizontal, 20)
    }

    private var forecastSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                    .font(.caption)
                Text("7-DAY FORECAST")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .tracking(1.5)
            }
            .foregroundColor(.white.opacity(0.7))
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider().background(Color.white.opacity(0.25))

            ForEach(Array(forecasts.enumerated()), id: \.element.id) { index, forecast in
                ForecastRow(forecast: forecast)
                if index < forecasts.count - 1 {
                    Divider()
                        .background(Color.white.opacity(0.15))
                        .padding(.leading, 16)
                }
            }
        }
        .background(Color.white.opacity(0.13))
        .cornerRadius(16)
        .padding(.horizontal, 20)
    }
}

// MARK: - Reusable components

struct StatTile: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundColor(.white)
            Text(label)
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(Color.white.opacity(0.13))
        .cornerRadius(16)
    }
}

struct ForecastRow: View {
    let forecast: DayForecast

    var body: some View {
        HStack(spacing: 12) {
            Text(forecast.dayName)
                .font(.callout)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .frame(width: 52, alignment: .leading)

            Image(systemName: weatherSymbol(for: forecast.weatherCode))
                .font(.title3)
                .symbolRenderingMode(.multicolor)
                .frame(width: 28)

            Text(weatherDescription(for: forecast.weatherCode))
                .font(.callout)
                .foregroundColor(.white.opacity(0.8))
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 1) {
                Text("\(Int(forecast.maxTemp))°")
                    .font(.callout)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                Text("\(Int(forecast.minTemp))°")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

// MARK: - State views

struct LoadingView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .scaleEffect(1.4)
            Text("Loading weather...")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
        }
    }
}

struct ErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 52))
                .foregroundColor(.white.opacity(0.85))
            Text(message)
                .font(.body)
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Try Again", action: onRetry)
                .buttonStyle(.bordered)
                .tint(.white)
                .foregroundColor(.white)
        }
    }
}

struct LocationDeniedView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "location.slash.fill")
                .font(.system(size: 60))
                .foregroundColor(.white.opacity(0.85))
            Text("Location Access Needed")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            Text("Enable location access in Settings to see your local weather forecast.")
                .font(.body)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Open Settings") {
                if let url = URL(string: "app-settings:") {
                    openURL(url)
                }
            }
            .buttonStyle(.bordered)
            .tint(.white)
            .foregroundColor(.white)
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
