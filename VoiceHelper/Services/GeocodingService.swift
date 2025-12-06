//
//  GeocodingService.swift
//  VoiceHelper
//
//  Created by Марія on 26.11.2025.
//

import Foundation
import CoreLocation

final class GeocodingService {

    private let geocoder = CLGeocoder()

    /// Геокодуємо назву міста в координати
    func geocodeCityName(_ city: String, completion: @escaping (CLLocationCoordinate2D?) -> Void) {
        geocoder.geocodeAddressString(city) { placemarks, error in
            if let location = placemarks?.first?.location {
                completion(location.coordinate)
            } else {
                print("Geocoding error for city \(city): \(error?.localizedDescription ?? "unknown")")
                completion(nil)
            }
        }
    }
}
