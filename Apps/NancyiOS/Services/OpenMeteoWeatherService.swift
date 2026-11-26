import CoreLocation
import Foundation
import NancyCore

@MainActor
final class OneShotLocationHelper: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation?, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    var authorizationState: PermissionState {
        switch manager.authorizationStatus {
        case .notDetermined: .notDetermined
        case .authorizedWhenInUse, .authorizedAlways: .authorized
        case .denied, .restricted: .denied
        @unknown default: .denied
        }
    }

    func requestAccess() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }

    func fetchLocation() async -> CLLocation? {
        guard authorizationState == .authorized else { return nil }
        if let cached = manager.location,
           abs(cached.timestamp.timeIntervalSinceNow) < 1800
        {
            return cached
        }
        return await withCheckedContinuation { cont in
            self.continuation = cont
            manager.requestLocation()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let loc = locations.first
        Task { @MainActor in
            continuation?.resume(returning: loc)
            continuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            continuation?.resume(returning: nil)
            continuation = nil
        }
    }
}

/// Lightweight, zero-API-key real weather adapter powered by Open-Meteo.
/// Keeps the `NancyWeatherService` boundary clean so Apple WeatherKit can be
/// swapped in later with zero UI changes.
final class OpenMeteoWeatherService: NancyWeatherService, @unchecked Sendable {
    private let locationHelper: OneShotLocationHelper
    private let session: URLSession

    @MainActor
    init(
        locationHelper: OneShotLocationHelper = OneShotLocationHelper(),
        session: URLSession = .shared
    ) {
        self.locationHelper = locationHelper
        self.session = session
    }

    @MainActor
    func authorizationState() -> PermissionState {
        locationHelper.authorizationState
    }

    @MainActor
    func requestLocationAccess() {
        locationHelper.requestAccess()
    }

    func fetchCurrentWeather() async throws -> WeatherSnapshot? {
        let location = await MainActor.run { locationHelper }
        guard let coords = await location.fetchLocation()?.coordinate else {
            return nil
        }

        let urlString = "https://api.open-meteo.com/v1/forecast?latitude=\(coords.latitude)&longitude=\(coords.longitude)&current=temperature_2m,weather_code&hourly=precipitation_probability&forecast_days=1&timezone=auto"
        guard let url = URL(string: urlString) else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            return nil
        }

        let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        let rainSummary = Self.findNextRainWindow(
            times: decoded.hourly.time,
            probabilities: decoded.hourly.precipitationProbability
        )

        return WeatherSnapshot(
            temperatureCelsius: decoded.current.temperature2m,
            conditionSummary: Self.describeWMO(decoded.current.weatherCode),
            rainWindowSummary: rainSummary,
            fetchedAt: Date()
        )
    }

    private static func findNextRainWindow(times: [String], probabilities: [Int]) -> String? {
        let nowHour = Calendar.current.component(.hour, from: Date())
        for (timeStr, prob) in zip(times, probabilities) {
            guard prob >= 50,
                  let tIndex = timeStr.firstIndex(of: "T")
            else { continue }
            let hhmm = String(timeStr[timeStr.index(after: tIndex)...])
            let hour = Int(hhmm.prefix(2)) ?? -1
            if hour >= nowHour {
                return "\(hhmm) 后有雨"
            }
        }
        return nil
    }

    private static func describeWMO(_ code: Int) -> String {
        switch code {
        case 0: "晴"
        case 1, 2: "多云"
        case 3: "阴"
        case 45, 48: "有雾"
        case 51...57: "毛毛雨"
        case 61...67, 80...82: "有雨"
        case 71...77: "有雪"
        case 95...99: "雷阵雨"
        default: "微风"
        }
    }
}

private struct OpenMeteoResponse: Decodable {
    struct Current: Decodable {
        let temperature2m: Double
        let weatherCode: Int
        enum CodingKeys: String, CodingKey {
            case temperature2m = "temperature_2m"
            case weatherCode = "weather_code"
        }
    }
    struct Hourly: Decodable {
        let time: [String]
        let precipitationProbability: [Int]
        enum CodingKeys: String, CodingKey {
            case time
            case precipitationProbability = "precipitation_probability"
        }
    }
    let current: Current
    let hourly: Hourly
}
