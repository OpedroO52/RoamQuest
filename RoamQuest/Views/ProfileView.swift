//
//  ProfileView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI

struct ProfileView: View {
    @Bindable var appState: AppState
    
    private var profile: UserProfile {
        appState.userProfile
    }
    
    private var xpProgressFraction: Double {
        guard profile.nextLevelXP > 0 else { return 1.0 }
        return Double(profile.currentXP) / Double(profile.nextLevelXP)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 24) {
                    // Profile Header Card
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.orange, Color.pink],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 80, height: 80)
                                .shadow(color: Color.orange.opacity(0.3), radius: 8, x: 0, y: 4)
                            
                            Text("PA")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundStyle(.white)
                        }
                        
                        VStack(spacing: 4) {
                            Text(profile.name)
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text(profile.username)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles")
                                    .foregroundStyle(.orange)
                                Text("Level \(profile.level) • \(profile.title)")
                                    .fontWeight(.semibold)
                            }
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.orange.opacity(0.12), in: Capsule())
                            .padding(.top, 4)
                        }
                        
                        // Level Progress Bar
                        VStack(spacing: 6) {
                            HStack {
                                Text("Level \(profile.level)")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(profile.currentXP) / \(profile.nextLevelXP) XP")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(.tertiarySystemFill))
                                        .frame(height: 8)
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.orange, Color.pink],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .frame(width: geo.size.width * xpProgressFraction, height: 8)
                                }
                            }
                            .frame(height: 8)
                        }
                        .padding(.top, 8)
                    }
                    .padding(20)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .padding(.horizontal)
                    
                    // Statistics Grid
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Exploration Statistics")
                            .font(.headline)
                            .fontWeight(.bold)
                            .padding(.horizontal)
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ProfileStatCard(
                                icon: "trophy.fill",
                                color: .orange,
                                value: "\(profile.completedQuestsCount)",
                                label: "Quests Completed"
                            )
                            
                            ProfileStatCard(
                                icon: "figure.walk",
                                color: .blue,
                                value: String(format: "%.1f km", profile.distanceExploredKm),
                                label: "Distance Walked"
                            )
                            
                            ProfileStatCard(
                                icon: "bolt.fill",
                                color: .yellow,
                                value: "\(profile.currentXP)",
                                label: "Total XP Earned"
                            )
                            
                            ProfileStatCard(
                                icon: "mappin.and.ellipse",
                                color: .green,
                                value: "\(profile.placesDiscoveredCount)",
                                label: "Places Discovered"
                            )
                        }
                        .padding(.horizontal)
                    }
                    
                    // Favorite Quests Section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Favorite Quests", systemImage: "heart.fill")
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundStyle(.primary)
                            Spacer()
                            Text("\(profile.favoriteQuests.count) saved")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(profile.favoriteQuests) { quest in
                                    Button {
                                        appState.showQuestDetail(quest)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            HStack {
                                                Image(systemName: quest.category.iconName)
                                                    .foregroundStyle(.orange)
                                                Spacer()
                                                Image(systemName: "heart.fill")
                                                    .foregroundStyle(.red)
                                            }
                                            
                                            Text(quest.title)
                                                .font(.subheadline)
                                                .fontWeight(.bold)
                                                .foregroundStyle(.primary)
                                                .lineLimit(1)
                                            
                                            HStack(spacing: 8) {
                                                Label(quest.durationFormatted, systemImage: "clock")
                                                Text("•")
                                                Text(quest.difficulty.rawValue)
                                            }
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        }
                                        .padding(14)
                                        .frame(width: 200)
                                        .background(Color(.secondarySystemBackground))
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    // History Section
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Recent Quest History", systemImage: "clock.arrow.circlepath")
                            .font(.headline)
                            .fontWeight(.bold)
                            .padding(.horizontal)
                        
                        VStack(spacing: 10) {
                            ForEach(profile.recentHistory) { item in
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.green.opacity(0.12))
                                            .frame(width: 40, height: 40)
                                        Image(systemName: "checkmark.seal.fill")
                                            .foregroundStyle(.green)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.questTitle)
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                        
                                        HStack(spacing: 6) {
                                            Text("Badge: \(item.badgeName)")
                                            Text("•")
                                            Text(item.completionDate)
                                        }
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    Text("+\(item.xpEarned) XP")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundStyle(.orange)
                                }
                                .padding(12)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 32)
                }
                .padding(.top, 8)
            }
            .navigationTitle("Explorer Profile")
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
            }
        }
    }
}

// MARK: - Profile Stat Card
struct ProfileStatCard: View {
    let icon: String
    let color: Color
    let value: String
    let label: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    ProfileView(appState: AppState())
}
