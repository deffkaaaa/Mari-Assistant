//
//  WeatherService.swift
//  VoiceHelper
//
//  Created by Марія on 24.11.2025.
//


import Foundation
import CoreLocation

final class WeatherService {

    private let geocodingService: GeocodingService
    private let deviceService: DeviceControlService

    init(
        geocodingService: GeocodingService = GeocodingService(),
        deviceService: DeviceControlService = DeviceControlService()
    ) {
        self.geocodingService = geocodingService
        self.deviceService = deviceService
    }

    enum Result {
        case openedCity(String)        // вдалося відкрити погоду для конкретного міста
        case openedDefault             // відкрили дефолтну погоду (без міста)
        case cityNotFound(String)      // місто не знайшли, відкрили дефолт
    }

    /// Відкрити погоду для міста (якщо є) або дефолтну
    func openWeather(for city: String?, completion: @escaping (Result) -> Void) {
        // Якщо місто не передали — просто відкриваємо додаток
        guard let city = city, !city.isEmpty else {
            deviceService.openWeatherApp()
            completion(.openedDefault)
            return
        }

        // Якщо місто є — геокодуємо
        geocodingService.geocodeCityName(city) { [weak self] coordinate in
            guard let self else { return }

            DispatchQueue.main.async {
                if let coordinate = coordinate {
                    self.deviceService.openWeatherApp(
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude
                    )
                    completion(.openedCity(city))
                } else {
                    self.deviceService.openWeatherApp()
                    completion(.cityNotFound(city))
                }
            }
        }
    }
}
