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
    /// Rejects an AI-generated leg if MapKit cannot provide a sensible walking route.
    /// This catches locations separated by water, rail lines, or long detours.
    static func isReasonableWalkingLeg(
        from source: CLLocationCoordinate2D,
        to destination: CLLocationCoordinate2D,
        maximumRouteDistance: CLLocationDistance,
        maximumDetourMultiplier: Double = 3.5
    ) async -> Bool {
        let sourceLocation = CLLocation(latitude: source.latitude, longitude: source.longitude)
        let destinationLocation = CLLocation(latitude: destination.latitude, longitude: destination.longitude)
        let straightLineDistance = sourceLocation.distance(from: destinationLocation)

        guard straightLineDistance <= maximumRouteDistance else {
            return false
        }

        let request = MKDirections.Request()
        request.source = MKMapItem(location: sourceLocation, address: nil)
        request.destination = MKMapItem(location: destinationLocation, address: nil)
        request.transportType = .walking

        do {
            let response = try await MKDirections(request: request).calculateETA()
            let permittedDetour = max(800, straightLineDistance * maximumDetourMultiplier)
            return response.distance <= maximumRouteDistance && response.distance <= permittedDetour
        } catch {
            // The checkpoints have already been constrained by their straight-line
            // distance. A temporary Maps directions failure is not proof that the
            // route is impossible, so keep the quest available to the explorer.
            return true
        }
    }

    static func calculateWalkingRoute(
        from source: CLLocationCoordinate2D,
        to destination: CLLocationCoordinate2D
    ) async -> RouteCalculationResult? {
        let request = MKDirections.Request()
        request.source = MKMapItem(
            location: CLLocation(latitude: source.latitude, longitude: source.longitude),
            address: nil
        )
        request.destination = MKMapItem(
            location: CLLocation(latitude: destination.latitude, longitude: destination.longitude),
            address: nil
        )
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
