//
//  LocationManager.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import Foundation
import CoreLocation
import MapKit
import Observation

// MARK: - Test Location Preset
struct TestLocationPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let cityName: String
    let coordinate: CLLocationCoordinate2D
    
    static func == (lhs: TestLocationPreset, rhs: TestLocationPreset) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static let popularDestinations: [TestLocationPreset] = [
        TestLocationPreset(
            id: "leiria-castelo",
            name: "Castelo de Leiria",
            subtitle: "Royal Palace, Gothic Ruins & Praça Rodrigues Lobo",
            cityName: "Leiria, Portugal",
            coordinate: CLLocationCoordinate2D(latitude: 39.7461, longitude: -8.8076)
        ),
        TestLocationPreset(
            id: "lisbon-baixa",
            name: "Praça do Comércio",
            subtitle: "Waterfront & Pombaline Grid",
            cityName: "Lisbon, Portugal",
            coordinate: CLLocationCoordinate2D(latitude: 38.7077, longitude: -9.1365)
        ),
        TestLocationPreset(
            id: "porto-ribeira",
            name: "Ribeira & Dom Luís I Bridge",
            subtitle: "Douro riverfront, colorful houses & wine cellars",
            cityName: "Porto, Portugal",
            coordinate: CLLocationCoordinate2D(latitude: 41.1408, longitude: -8.6133)
        ),
        TestLocationPreset(
            id: "coimbra-uni",
            name: "Universidade de Coimbra",
            subtitle: "Joanina Library, Baroque clock tower & Mondego river",
            cityName: "Coimbra, Portugal",
            coordinate: CLLocationCoordinate2D(latitude: 40.2075, longitude: -8.4261)
        ),
        TestLocationPreset(
            id: "sintra-pena",
            name: "Palácio Nacional da Pena",
            subtitle: "Romanticist castle in the mist & Moorish ramparts",
            cityName: "Sintra, Portugal",
            coordinate: CLLocationCoordinate2D(latitude: 38.7876, longitude: -9.3906)
        ),
        TestLocationPreset(
            id: "paris-eiffel",
            name: "Eiffel Tower & Champ de Mars",
            subtitle: "Iron Lady, romantic avenues & Seine views",
            cityName: "Paris, France",
            coordinate: CLLocationCoordinate2D(latitude: 48.8584, longitude: 2.2945)
        ),
        TestLocationPreset(
            id: "rome-colosseum",
            name: "Colosseum & Roman Forum",
            subtitle: "Ancient empire, gladiators & cobblestones",
            cityName: "Rome, Italy",
            coordinate: CLLocationCoordinate2D(latitude: 41.8902, longitude: 12.4922)
        ),
        TestLocationPreset(
            id: "barcelona-gothic",
            name: "Gothic Quarter & Sagrada Família",
            subtitle: "Gaudí architecture, medieval alleys & tapas bars",
            cityName: "Barcelona, Spain",
            coordinate: CLLocationCoordinate2D(latitude: 41.4036, longitude: 2.1744)
        ),
        TestLocationPreset(
            id: "london-bridge",
            name: "Tower Bridge & River Thames",
            subtitle: "Victorian towers, royal ravens & waterfront walks",
            cityName: "London, UK",
            coordinate: CLLocationCoordinate2D(latitude: 51.5055, longitude: -0.0754)
        )
    ]
}

@Observable
final class LocationManager: NSObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    
    // Default coordinate in Lisbon
    static let defaultLisbonCoordinate = CLLocationCoordinate2D(latitude: 38.7077, longitude: -9.1365)
    
    var userLocation: CLLocation?
    var simulatedCoordinate: CLLocationCoordinate2D? = nil
    var activePreset: TestLocationPreset? = nil
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    var customLocationTitle: String? = nil
    var currentCityName: String = "Lisbon, Portugal"
    /// Full place context sent to the quest generator to disambiguate small localities.
    var currentLocationContext: String = "Lisbon, Portugal"
    
    /// Incremented on every location change to trigger reactive SwiftUI updates
    var locationRevision: Int = 0
    
    /// Optional closure called when location updates
    var onLocationChanged: ((CLLocationCoordinate2D) -> Void)?
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 5.0
        authorizationStatus = locationManager.authorizationStatus
    }
    
    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func startUpdating() {
        locationManager.startUpdatingLocation()
    }
    
    func stopUpdating() {
        locationManager.stopUpdatingLocation()
    }
    
    // MARK: - Current Location & Name
    var currentCoordinate: CLLocationCoordinate2D {
        if let sim = simulatedCoordinate {
            return sim
        }
        if let loc = userLocation {
            return loc.coordinate
        }
        return Self.defaultLisbonCoordinate
    }
    
    var currentLocationName: String {
        if let title = customLocationTitle {
            return title
        }
        if let preset = activePreset {
            return preset.name
        }
        if userLocation != nil {
            return "Current Device GPS"
        }
        return "Praça do Comércio"
    }
    
    var isSimulating: Bool {
        simulatedCoordinate != nil || activePreset != nil
    }
    
    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }
    
    // MARK: - Preset & Location Switching
    func setPreset(_ preset: TestLocationPreset) {
        activePreset = preset
        customLocationTitle = preset.name
        currentCityName = preset.cityName
        currentLocationContext = "\(preset.name), \(preset.cityName)"
        simulatedCoordinate = preset.coordinate
        locationRevision += 1
        onLocationChanged?(preset.coordinate)
    }
    
    func setSearchedLocation(title: String, subtitle: String, coordinate: CLLocationCoordinate2D) {
        activePreset = nil
        customLocationTitle = title
        
        // Immediately update the context so generation never waits for reverse geocoding.
        currentCityName = subtitle.isEmpty ? title : subtitle
        currentLocationContext = [title, subtitle]
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .joined(separator: ", ")
        simulatedCoordinate = coordinate
        locationRevision += 1
        onLocationChanged?(coordinate)
        
        reverseGeocode(coordinate: coordinate, fallbackSubtitle: subtitle)
    }
    
    func useDeviceGPS() {
        activePreset = nil
        customLocationTitle = nil
        simulatedCoordinate = nil
        locationRevision += 1
        locationManager.startUpdatingLocation()
        
        if let loc = userLocation {
            reverseGeocode(coordinate: loc.coordinate, fallbackSubtitle: "Current Location")
            onLocationChanged?(loc.coordinate)
        } else {
            onLocationChanged?(currentCoordinate)
        }
    }
    
    private func reverseGeocode(coordinate: CLLocationCoordinate2D, fallbackSubtitle: String) {
        // Fast-path for Leiria to prevent incorrect geocoder results in simulator
        if coordinate.latitude > 39.70 && coordinate.latitude < 39.80 && coordinate.longitude > -8.85 && coordinate.longitude < -8.75 {
            self.currentCityName = "Leiria, Portugal"
            let locality = self.currentLocationName
            self.currentLocationContext = "\(locality), Leiria, Portugal"
            return
        }
        
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard let request = MKReverseGeocodingRequest(location: location) else {
            currentCityName = fallbackSubtitle
            currentLocationContext = fallbackSubtitle
            return
        }

        request.getMapItems { [weak self] mapItems, _ in
            guard let self = self else { return }
            if let address = mapItems?.first?.addressRepresentations {
                if let city = address.cityWithContext ?? address.cityName, !city.isEmpty {
                    self.currentCityName = city
                }
                if let fullAddress = address.fullAddress(includingRegion: true, singleLine: true),
                   !fullAddress.isEmpty {
                    self.currentLocationContext = fullAddress
                    return
                }
            }

            if !fallbackSubtitle.isEmpty {
                self.currentCityName = fallbackSubtitle
                self.currentLocationContext = fallbackSubtitle
            }
        }
    }
    
    // MARK: - Distance Calculations
    func distance(to target: CLLocationCoordinate2D) -> CLLocationDistance {
        let from = CLLocation(latitude: currentCoordinate.latitude, longitude: currentCoordinate.longitude)
        let to = CLLocation(latitude: target.latitude, longitude: target.longitude)
        return from.distance(from: to)
    }
    
    func formattedDistance(to target: CLLocationCoordinate2D) -> String {
        let dist = distance(to: target)
        if dist < 1000 {
            return "\(Int(dist)) m"
        } else {
            return String(format: "%.1f km", dist / 1000.0)
        }
    }
    
    func isNearCheckpoint(_ coordinate: CLLocationCoordinate2D, thresholdMeters: CLLocationDistance = 40) -> Bool {
        return distance(to: coordinate) <= thresholdMeters
    }
    
    // MARK: - CLLocationManagerDelegate
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if isAuthorized {
            locationManager.startUpdatingLocation()
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        userLocation = latest
        
        if simulatedCoordinate == nil {
            locationRevision += 1
            reverseGeocode(coordinate: latest.coordinate, fallbackSubtitle: "Current Location")
            onLocationChanged?(latest.coordinate)
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location manager error: \(error.localizedDescription)")
    }
}
