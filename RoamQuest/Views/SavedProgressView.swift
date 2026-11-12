//
//  SavedProgressView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI

enum SavedTabOption: String, CaseIterable, Identifiable {
    case saved = "Saved to Do Later"
    case inProgress = "In Progress"
    
    var id: String { rawValue }
}

struct SavedProgressView: View {
    @Bindable var appState: AppState
    @State private var selectedOption: SavedTabOption = .saved
    
    private var savedQuests: [Quest] {
        appState.allQuests.filter { $0.isSaved }
    }
    
    private var inProgressQuests: [Quest] {
        appState.allQuests.filter { $0.isInProgress }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // Segmented picker
                Picker("Options", selection: $selectedOption) {
                    ForEach(SavedTabOption.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 8)
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 16) {
                        if selectedOption == .saved {
                            // Saved Quests List
                            if savedQuests.isEmpty {
                                EmptyStateView(
                                    icon: "bookmark.slash",
                                    title: "No Saved Quests",
                                    subtitle: "Explore quests and tap the bookmark icon to save them for later."
                                )
                                .padding(.top, 60)
                            } else {
                                ForEach(savedQuests) { quest in
                                    SavedQuestCard(
                                        quest: quest,
                                        onTap: {
                                            appState.showQuestDetail(quest)
                                        },
                                        onStart: {
                                            appState.startQuest(quest)
                                        },
                                        onRemove: {
                                            appState.toggleSave(for: quest)
                                        }
                                    )
                                }
                            }
                        } else {
                            // In Progress Quests List
                            if inProgressQuests.isEmpty {
                                EmptyStateView(
                                    icon: "figure.walk",
                                    title: "No Quests in Progress",
                                    subtitle: "Start a quest from the Discover or Map screen to track your live steps."
                                )
                                .padding(.top, 60)
                            } else {
                                ForEach(inProgressQuests) { quest in
                                    InProgressQuestCard(
                                        quest: quest,
                                        onTap: {
                                            appState.showQuestDetail(quest)
                                        },
                                        onContinue: {
                                            appState.startQuest(quest)
                                        }
                                    )
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Saved & Progress")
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

// MARK: - Saved Quest Card
struct SavedQuestCard: View {
    let quest: Quest
    var onTap: () -> Void
    var onStart: () -> Void
    var onRemove: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.orange.opacity(0.12))
                            .frame(width: 44, height: 44)
                        Image(systemName: quest.category.iconName)
                            .foregroundStyle(.orange)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(quest.title)
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundStyle(.primary)
                        
                        Text(quest.tagline)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                    
                    Button(action: onRemove) {
                        Image(systemName: "bookmark.fill")
                            .foregroundStyle(.orange)
                            .padding(6)
                    }
                    .buttonStyle(.plain)
                }
                
                HStack(spacing: 12) {
                    Label(quest.durationFormatted, systemImage: "clock")
                    Text("•")
                    Label(quest.distanceFormatted, systemImage: "figure.walk")
                    Text("•")
                    Text("+\(quest.rewardXP) XP")
                        .fontWeight(.semibold)
                        .foregroundStyle(.orange)
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                
                Divider()
                
                HStack {
                    Text("Tap to view details")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    Button {
                        onStart()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                                .font(.caption2)
                            Text("Start")
                                .font(.caption)
                                .fontWeight(.bold)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.orange, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - In Progress Quest Card
struct InProgressQuestCard: View {
    let quest: Quest
    var onTap: () -> Void
    var onContinue: () -> Void
    
    private var progressFraction: Double {
        guard !quest.steps.isEmpty else { return 0.0 }
        return Double(quest.completedStepsCount) / Double(quest.steps.count)
    }
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 8, height: 8)
                            Text("ACTIVE EXPEDITION")
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(.green)
                        }
                        
                        Text(quest.title)
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundStyle(.primary)
                    }
                    
                    Spacer()
                    
                    Text("+\(quest.rewardXP) XP")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.12), in: Capsule())
                }
                
                // Progress Bar
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Checkpoint \(quest.completedStepsCount) of \(quest.steps.count)")
                            .font(.caption)
                            .fontWeight(.semibold)
                        Spacer()
                        Text("\(Int(progressFraction * 100))%")
                            .font(.caption)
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
                                        colors: [Color.orange, Color.green],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * progressFraction, height: 8)
                        }
                    }
                    .frame(height: 8)
                }
                
                // Continue Button
                Button {
                    onContinue()
                } label: {
                    HStack {
                        Image(systemName: "location.fill")
                        Text("Continue on Map")
                            .fontWeight(.bold)
                    }
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Empty State View
struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
                .fontWeight(.bold)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }
}

#Preview {
    SavedProgressView(appState: AppState())
}
