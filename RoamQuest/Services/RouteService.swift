//
//  RouteService.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import Foundation
import MapKit

struct RouteCalculationResult {
    let route: MKRoute
    let distanceMeters: CLLocationDistance
    let expectedTravelTime: TimeInterval
    let polylineCoordinates: [CLLocationCoordinate2D]
    
    var formattedWalkingTime: String {
        let minutes = max(1, Int(ceil(expectedTravelTime / 60.0)))
        return "\(minutes) min walk"
    }
    
    var formattedDistance: String {
        if distanceMeters < 1000 {
            return "\(Int(distanceMeters)) m"
        } else {
            return String(format: "%.1f km", distanceMeters / 1000.0)
        }
    }
}

enum RouteService {
    /// Calculate walking directions between two coordinates
    static func calculateWalkingRoute(
        from source: CLLocationCoordinate2D,
        to destination: CLLocationCoordinate2D
    ) async -> RouteCalculationResult? {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: source))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination))
        request.transportType = .walking
        
        let directions = MKDirections(request: request)
        do {
            let response = try await directions.calculate()
            guard let primaryRoute = response.routes.first else { return nil }
            
            // Extract coordinates from MKPolyline
            let pointCount = primaryRoute.polyline.pointCount
            var coords = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: pointCount)
            primaryRoute.polyline.getCoordinates(&coords, range: NSRange(location: 0, length: pointCount))
            
            return RouteCalculationResult(
                route: primaryRoute,
                distanceMeters: primaryRoute.distance,
                expectedTravelTime: primaryRoute.expectedTravelTime,
                polylineCoordinates: coords
            )
        } catch {
            print("Failed to calculate walking route: \(error.localizedDescription)")
            return nil
        }
    }
}
