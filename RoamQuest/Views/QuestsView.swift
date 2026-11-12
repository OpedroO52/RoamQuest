//
//  QuestsView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI

struct QuestsView: View {
    @Bindable var appState: AppState
    @State private var searchText: String = ""
    @State private var selectedCategory: QuestCategory = .all
    
    // Filtered recommended quests
    private var recommendedQuests: [Quest] {
        appState.allQuests.filter { quest in
            quest.isRecommended &&
            (selectedCategory == .all || quest.category == selectedCategory) &&
            (searchText.isEmpty || quest.title.localizedCaseInsensitiveContains(searchText) || quest.tagline.localizedCaseInsensitiveContains(searchText))
        }
    }
    
    // Quests dynamically sorted by live distance from user (closer to farther)
    private var nearbyQuests: [Quest] {
        _ = appState.locationManager.locationRevision
        
        return appState.allQuests
            .filter { quest in
                (selectedCategory == .all || quest.category == selectedCategory) &&
                (searchText.isEmpty || quest.title.localizedCaseInsensitiveContains(searchText) || quest.tagline.localizedCaseInsensitiveContains(searchText))
            }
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
                    
                    // AI Nearby Quest Generator Banner
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkles")
                                        .foregroundStyle(.yellow)
                                    Text("AI TRAVEL COMPANION")
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundStyle(.yellow)
                                }
                                
                                Text("Discover Quests Around You")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                                
                                Text("Tap to analyze landmarks around \(appState.locationManager.currentLocationName) and synthesize tailored exploration quests.")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.85))
                                    .lineLimit(2)
                            }
                            
                            Spacer()
                        }
                        
                        Button {
                            Task {
                                await appState.generateNearbyQuestsWithAI(category: selectedCategory)
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if appState.isGeneratingQuests {
                                    ProgressView()
                                        .tint(.purple)
                                        .scaleEffect(0.8)
                                    Text("Synthesizing Quests with AI...")
                                        .fontWeight(.bold)
                                } else {
                                    Image(systemName: "sparkle.magnifyingglass")
                                    Text("Generate Nearby Quests with AI")
                                        .fontWeight(.bold)
                                }
                            }
                            .font(.subheadline)
                            .foregroundStyle(Color.indigo)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(appState.isGeneratingQuests)
                    }
                    .padding(16)
                    .background(
                        LinearGradient(
                            colors: [Color.indigo, Color.purple, Color.orange.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .shadow(color: Color.indigo.opacity(0.3), radius: 8, x: 0, y: 4)
                    .padding(.horizontal)
                    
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
                    
                    // Top / Recommended Lateral Scroll Section
                    if !recommendedQuests.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("Top Recommended", systemImage: "sparkles")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                Spacer()
                                Text("\(recommendedQuests.count) quests")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(recommendedQuests) { quest in
                                        Button {
                                            appState.showQuestDetail(quest)
                                        } label: {
                                            RecommendedQuestCard(
                                                quest: quest,
                                                liveDistance: appState.formattedLiveDistance(to: quest)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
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
                        
                        LazyVStack(spacing: 12) {
                            ForEach(nearbyQuests) { quest in
                                Button {
                                    appState.showQuestDetail(quest)
                                } label: {
                                    NearbyQuestRow(
                                        quest: quest,
                                        liveDistance: appState.formattedLiveDistance(to: quest)
                                    ) {
                                        appState.toggleSave(for: quest)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Discover Quests")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        appState.returnToInitialScreen()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.left")
                            Text("Welcome")
                                .font(.subheadline)
                        }
                        .foregroundStyle(.orange)
                    }
                }
                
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
    var onToggleSave: () -> Void
    
    var body: some View {
        HStack(spacing: 14) {
            // Category Icon box
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(quest.isAIGenerated ? Color.purple.opacity(0.15) : Color.orange.opacity(0.12))
                    .frame(width: 52, height: 52)
                Image(systemName: quest.category.iconName)
                    .font(.title3)
                    .foregroundStyle(quest.isAIGenerated ? .purple : .orange)
            }
            
            // Quest Info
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
                        .lineLimit(1)
                    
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
            
            // Bookmark / Save button
            Button {
                onToggleSave()
            } label: {
                Image(systemName: quest.isSaved ? "bookmark.fill" : "bookmark")
                    .font(.subheadline)
                    .foregroundStyle(quest.isSaved ? .orange : .secondary)
                    .padding(8)
            }
            .buttonStyle(.plain)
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
