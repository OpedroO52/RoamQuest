//
//  LocationSwitcherView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI
import MapKit
import CoreLocation

// MARK: - Search Result Model
struct PlaceSearchResult: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let subtitle: String
    let coordinate: CLLocationCoordinate2D
    
    static func == (lhs: PlaceSearchResult, rhs: PlaceSearchResult) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

struct LocationSwitcherView: View {
    @Bindable var appState: AppState
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText: String = ""
    @State private var searchResults: [PlaceSearchResult] = []
    @State private var isSearching: Bool = false
    @State private var searchTask: Task<Void, Never>? = nil
    
    var body: some View {
        NavigationStack {
            List {
                // Section 1: Search Results (if typing)
                if !searchText.isEmpty {
                    Section {
                        if isSearching {
                            HStack {
                                ProgressView()
                                    .padding(.trailing, 8)
                                Text("Searching places...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        } else if searchResults.isEmpty {
                            Text("No locations found for \"\(searchText)\". Try another city or landmark.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(searchResults) { result in
                                Button {
                                    selectSearchedPlace(result)
                                } label: {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(Color.orange.opacity(0.12))
                                                .frame(width: 36, height: 36)
                                            Image(systemName: "mappin.circle.fill")
                                                .foregroundStyle(.orange)
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(result.title)
                                                .font(.subheadline)
                                                .fontWeight(.semibold)
                                                .foregroundStyle(.primary)
                                            if !result.subtitle.isEmpty {
                                                Text(result.subtitle)
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(1)
                                            }
                                        }
                                        
                                        Spacer()
                                        
                                        Image(systemName: "chevron.right")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
                                }
                            }
                        }
                    } header: {
                        Text("Search Results")
                    }
                }
                
                // Section 2: Real Device GPS
                Section {
                    Button {
                        appState.locationManager.useDeviceGPS()
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(Color.blue.opacity(0.12))
                                    .frame(width: 36, height: 36)
                                Image(systemName: "location.fill")
                                    .foregroundStyle(.blue)
                            }
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Real Device GPS")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.primary)
                                Text("Uses real device location or Xcode Simulator GPS")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            if !appState.locationManager.isSimulating {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                } header: {
                    Text("Device Mode")
                }
                
                // Section 3: Featured Cities & Destinations (Project Scope)
                Section {
                    ForEach(TestLocationPreset.popularDestinations) { preset in
                        Button {
                            appState.changeTestLocation(to: preset)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(Color.orange.opacity(0.12))
                                        .frame(width: 36, height: 36)
                                    Image(systemName: "globe.europe.africa.fill")
                                        .foregroundStyle(.orange)
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(preset.name)
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Text(preset.cityName)
                                            .font(.caption2)
                                            .foregroundStyle(.orange)
                                    }
                                    Text(preset.subtitle)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                
                                if appState.locationManager.activePreset?.id == preset.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Featured Destinations")
                } footer: {
                    Text("Selecting any destination moves your location, updates the city map, and synthesizes nearby AI quests tailored to that city.")
                        .font(.caption2)
                }
            }
            .searchable(text: $searchText, prompt: "Search any place, city, or monument (e.g. Paris, Porto, Rome)...")
            .onChange(of: searchText) { _, newValue in
                performSearch(query: newValue)
            }
            .navigationTitle("Choose Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    // MARK: - Search Implementation
    private func performSearch(query: String) {
        searchTask?.cancel()
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
            searchResults = []
            isSearching = false
            return
        }
        
        isSearching = true
        searchTask = Task {
            // Debounce user keystrokes
            try? await Task.sleep(nanoseconds: 300_000_000)
            if Task.isCancelled { return }
            
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = query
            let search = MKLocalSearch(request: request)
            
            do {
                let response = try await search.start()
                if !Task.isCancelled {
                    let items = response.mapItems.map { item in
                        let title = item.name ?? "Unknown Place"
                        var subtitleParts: [String] = []
                        if let locality = item.placemark.locality { subtitleParts.append(locality) }
                        if let country = item.placemark.country { subtitleParts.append(country) }
                        let subtitle = subtitleParts.joined(separator: ", ")
                        return PlaceSearchResult(
                            title: title,
                            subtitle: subtitle,
                            coordinate: item.placemark.coordinate
                        )
                    }
                    self.searchResults = items
                    self.isSearching = false
                }
            } catch {
                if !Task.isCancelled {
                    self.searchResults = []
                    self.isSearching = false
                }
            }
        }
    }
    
    private func selectSearchedPlace(_ result: PlaceSearchResult) {
        appState.selectSearchedLocation(
            title: result.title,
            subtitle: result.subtitle,
            coordinate: result.coordinate
        )
        dismiss()
    }
}

#Preview {
    LocationSwitcherView(appState: AppState())
}
