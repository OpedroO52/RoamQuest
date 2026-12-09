//
//  QuestsView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI

private enum QuestDurationFilter: String, CaseIterable, Identifiable {
    case any = "Any length"
    case quick = "Under 30 min"
    case standard = "30–60 min"
    case extended = "Over 60 min"

    var id: Self { self }

    func includes(_ minutes: Int) -> Bool {
        switch self {
        case .any: true
        case .quick: minutes < 30
        case .standard: (30...60).contains(minutes)
        case .extended: minutes > 60
        }
    }
}

struct QuestsView: View {
    @Bindable var appState: AppState
    @State private var searchText: String = ""
    @State private var selectedCategory: QuestCategory = .all
    @State private var selectedDifficulty: QuestDifficulty?
    @State private var selectedDuration: QuestDurationFilter = .any
    
    // Filtered recommended quests
    private var recommendedQuests: [Quest] {
        appState.allQuests.filter { $0.isRecommended && matchesActiveFilters($0) }
    }

    private var questOfTheDay: Quest? {
        let availableQuests = appState.allQuests.filter { !$0.isCompleted }
        guard !availableQuests.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 0
        return availableQuests[day % availableQuests.count]
    }

    private func matchesActiveFilters(_ quest: Quest) -> Bool {
        (selectedCategory == .all || quest.category == selectedCategory) &&
        (selectedDifficulty == nil || quest.difficulty == selectedDifficulty) &&
        selectedDuration.includes(quest.estimatedMinutes) &&
        (searchText.isEmpty || quest.title.localizedCaseInsensitiveContains(searchText) || quest.tagline.localizedCaseInsensitiveContains(searchText))
    }
    
    // Quests dynamically sorted by live distance from user (closer to farther)
    private var nearbyQuests: [Quest] {
        _ = appState.locationManager.locationRevision
        
        return appState.allQuests
            .filter(matchesActiveFilters)
            .sorted { appState.liveDistanceMeters(to: $0) < appState.liveDistanceMeters(to: $1) }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // Header Bar with Location Selector & Profile Level
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Button {
                                appState.isShowingLocationPicker = true
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "location.fill")
                                        .font(.caption2)
                                    Text(appState.locationManager.currentLocationName)
                                        .font(.caption2)
                                        .fontWeight(.bold)
                                        .lineLimit(1)
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 8, weight: .bold))
                                }
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.orange.opacity(0.12), in: Capsule())
                            }
                            
                            Text(appState.locationManager.currentCityName)
                                .font(.title2)
                                .fontWeight(.bold)
                        }
                        
                        Spacer()
                        
                        // Level badge
                        Button {
                            appState.selectedTab = .profile
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "flame.fill")
                                    .foregroundStyle(.orange)
                                Text("Lvl \(appState.userProfile.level)")
                                    .fontWeight(.bold)
                            }
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.orange.opacity(0.12), in: Capsule())
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 4)
                    
                    // Search Bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                        TextField("Search quests, monuments, food...", text: $searchText)
                            .textInputAutocapitalization(.never)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Menu {
                            Section("Difficulty") {
                                Button("Any difficulty") { selectedDifficulty = nil }
                                ForEach(QuestDifficulty.allCases, id: \.rawValue) { difficulty in
                                    Button(difficulty.rawValue) { selectedDifficulty = difficulty }
                                }
                            }

                            Section("Duration") {
                                ForEach(QuestDurationFilter.allCases) { duration in
                                    Button(duration.rawValue) { selectedDuration = duration }
                                }
                            }

                            if selectedDifficulty != nil || selectedDuration != .any {
                                Button("Clear filters", role: .destructive) {
                                    selectedDifficulty = nil
                                    selectedDuration = .any
                                }
                            }
                        } label: {
                            Image(systemName: selectedDifficulty == nil && selectedDuration == .any ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.orange)
                        }
                        .accessibilityLabel("Filter quests")

                        Button {
                            Task {
                                await appState.generateNearbyQuestsWithAI(category: selectedCategory)
                            }
                        } label: {
                            if appState.isGeneratingQuests {
                                ProgressView()
                                    .tint(.white)
                                    .scaleEffect(0.75)
                                    .frame(width: 30, height: 30)
                            } else {
                                Image(systemName: "sparkles")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                                    .frame(width: 30, height: 30)
                            }
                        }
                        .accessibilityLabel("Generate nearby quests")
                        .disabled(appState.isGeneratingQuests)
                        .background(Color.indigo, in: Circle())
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal)
                    
                    // Category Chips (Horizontal Scroll)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(QuestCategory.allCases) { category in
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        selectedCategory = category
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: category.iconName)
                                            .font(.caption)
                                        Text(category.rawValue)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(
                                        selectedCategory == category ? Color.orange : Color(.secondarySystemBackground),
                                        in: Capsule()
                                    )
                                    .foregroundStyle(selectedCategory == category ? .white : .primary)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    if let questOfTheDay {
                        DailyQuestCard(
                            title: questOfTheDay.title,
                            tagline: questOfTheDay.tagline,
                            rewardXP: questOfTheDay.rewardXP,
                            checkpointCount: questOfTheDay.steps.count,
                            onOpen: {
                                appState.showQuestDetail(questOfTheDay)
                            }
                        )
                        .padding(.horizontal)
                    }

                    // Closer to Farther Section (List)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Near You (Closer to Farther)", systemImage: "arrow.up.and.down.and.arrow.left.and.right")
                                .font(.headline)
                                .fontWeight(.bold)
                            Spacer()
                            Text("\(nearbyQuests.count) found")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal)
                        
                        if nearbyQuests.isEmpty {
                            DiscoveryEmptyState(
                                isCatalogueEmpty: appState.allQuests.isEmpty,
                                catalogueError: appState.questCatalogService.errorMessage,
                                onClearFilters: {
                                    searchText = ""
                                    selectedCategory = .all
                                    selectedDifficulty = nil
                                    selectedDuration = .any
                                },
                                onGenerate: {
                                    Task {
                                        await appState.generateNearbyQuestsWithAI(category: selectedCategory)
                                    }
                                }
                            )
                            .padding(.horizontal)
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(nearbyQuests) { quest in
                                    NearbyQuestRow(
                                        quest: quest,
                                        liveDistance: appState.cardDistanceText(for: quest),
                                        onSelect: {
                                            appState.showQuestDetail(quest)
                                        },
                                        onToggleSave: {
                                            appState.toggleSave(for: quest)
                                        }
                                    )
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Discover Quests")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $appState.isShowingOpenRouterKeySetup) {
                OpenRouterKeySetupView(
                    initialKey: OpenRouterQuestService.configuredAPIKey
                ) { key in
                    OpenRouterQuestService.saveAPIKey(key)
                }
            }
            .alert(
                appState.appAlertTitle,
                isPresented: Binding(
                    get: { appState.aiGenerationMessage != nil },
                    set: { isPresented in
                        if !isPresented {
                            appState.aiGenerationMessage = nil
                        }
                    }
                )
            ) {
                Button("OK", role: .cancel) {
                    appState.aiGenerationMessage = nil
                }
            } message: {
                Text(appState.aiGenerationMessage ?? "")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        appState.isShowingLocationPicker = true
                    } label: {
                        Image(systemName: "location.circle")
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
    }
}

struct DailyQuestCard: View {
    let title: String
    let tagline: String
    let rewardXP: Int
    let checkpointCount: Int
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.18))
                        .frame(width: 52, height: 52)
                    Image(systemName: "sun.max.fill")
                        .font(.title3)
                        .foregroundStyle(.orange)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("QUEST OF THE DAY")
                        .font(.caption2)
                        .fontWeight(.black)
                        .foregroundStyle(.orange)
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(tagline)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("+\(rewardXP) XP")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(.orange)
                    Label("\(checkpointCount)", systemImage: "mappin.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.orange.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct DiscoveryEmptyState: View {
    let isCatalogueEmpty: Bool
    let catalogueError: String?
    let onClearFilters: () -> Void
    let onGenerate: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "binoculars.fill")
                .font(.system(size: 34))
                .foregroundStyle(.orange)
            Text(catalogueError == nil ? (isCatalogueEmpty ? "No community quests here yet" : "No quests match those filters") : "Community catalogue unavailable")
                .font(.headline)
            Text(catalogueError ?? (isCatalogueEmpty ? "Create three AI walking quests for this location, then choose your favourite." : "Try a different search, category, difficulty or duration."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(isCatalogueEmpty ? "Create 3 AI quests" : "Clear filters", action: isCatalogueEmpty ? onGenerate : onClearFilters)
                .buttonStyle(.bordered)
                .tint(.orange)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Recommended Card View
struct RecommendedQuestCard: View {
    let quest: Quest
    var liveDistance: String = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            colors: quest.isAIGenerated ? [Color.indigo, Color.purple] : [Color.orange.opacity(0.85), Color.pink.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 110)
                    .overlay(
                        VStack(alignment: .leading) {
                            HStack {
                                Image(systemName: quest.category.iconName)
                                    .font(.title2)
                                    .foregroundStyle(.white)
                                Spacer()
                                if quest.isAIGenerated {
                                    Text("✨ AI")
                                        .font(.caption2)
                                        .fontWeight(.black)
                                        .foregroundStyle(.yellow)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(.ultraThinMaterial, in: Capsule())
                                }
                                Text("+\(quest.rewardXP) XP")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(.ultraThinMaterial, in: Capsule())
                            }
                            Spacer()
                            HStack {
                                Text(quest.category.rawValue)
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white.opacity(0.9))
                                Spacer()
                                Text(quest.difficulty.rawValue)
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(12)
                    )
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(quest.title)
                    .font(.headline)
                    .fontWeight(.bold)
                    .lineLimit(1)
                    .foregroundStyle(.primary)
                
                Text(quest.tagline)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                
                HStack(spacing: 12) {
                    Label(quest.durationFormatted, systemImage: "clock.fill")
                    Label(liveDistance.isEmpty ? quest.distanceFormatted : liveDistance, systemImage: "location.fill")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            }
            .padding(.horizontal, 4)
        }
        .padding(10)
        .frame(width: 250)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }
}

// MARK: - Nearby Quest Row
struct NearbyQuestRow: View {
    let quest: Quest
    var liveDistance: String = ""
    let onSelect: () -> Void
    let onToggleSave: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Button(action: onSelect) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(quest.isAIGenerated ? Color.purple.opacity(0.15) : Color.orange.opacity(0.12))
                            .frame(width: 52, height: 52)
                        Image(systemName: quest.category.iconName)
                            .font(.title3)
                            .foregroundStyle(quest.isAIGenerated ? .purple : .orange)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            if quest.isAIGenerated {
                                Text("✨ AI")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(.purple)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.purple.opacity(0.12), in: Capsule())
                            }

                            if quest.isCompleted {
                                Label("Completed", systemImage: "checkmark.seal.fill")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(.green)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.green.opacity(0.14), in: Capsule())
                            }

                            Text(quest.title)
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)

                            Spacer()

                            Text("+\(quest.rewardXP) XP")
                                .font(.caption2)
                                .fontWeight(.semibold)
                                .foregroundStyle(.orange)
                        }

                        Text(quest.tagline)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        HStack(spacing: 10) {
                            Label(liveDistance.isEmpty ? quest.distanceFormatted : liveDistance, systemImage: "figure.walk")
                            Text("•")
                            Label(quest.durationFormatted, systemImage: "clock")
                            Text("•")
                            Text(quest.difficulty.rawValue)
                        }
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(.plain)

            Button(action: onToggleSave) {
                Image(systemName: quest.isSaved ? "bookmark.fill" : "bookmark")
                    .font(.subheadline)
                    .foregroundStyle(quest.isSaved ? .orange : .secondary)
                    .padding(8)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(quest.isSaved ? "Remove saved quest" : "Save quest")
        }
        .padding(12)
        .background(
            quest.isCompleted ? Color.green.opacity(0.08) : Color(.secondarySystemBackground)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(quest.isCompleted ? Color.green.opacity(0.45) : .clear, lineWidth: 1.5)
        )
    }
}

#Preview {
    QuestsView(appState: AppState())
}
