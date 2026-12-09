//
//  QuestDetailView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI

struct QuestDetailView: View {
    let quest: Quest
    @Bindable var appState: AppState
    @Environment(\.dismiss) private var dismiss

    private var currentQuest: Quest {
        appState.allQuests.first(where: { $0.id == quest.id }) ?? quest
    }

    private var isQuestSaved: Bool {
        currentQuest.isSaved
    }

    private var ratingLabel: String {
        guard currentQuest.ratingCount > 0 else { return "New" }
        return String(format: "%.1f ★", currentQuest.averageRating)
    }
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Hero Banner
                ZStack(alignment: .top) {
                    // Header gradient background
                    LinearGradient(
                        colors: [
                            Color.orange.opacity(0.9),
                            Color(red: 0.9, green: 0.35, blue: 0.2)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    
                    VStack(alignment: .leading, spacing: 12) {
                        // Top bar inside hero
                        HStack {
                            // Category Pill
                            HStack(spacing: 6) {
                                Image(systemName: quest.category.iconName)
                                Text(quest.category.rawValue)
                                    .fontWeight(.bold)
                            }
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial, in: Capsule())
                            .foregroundStyle(.white)
                            
                            Spacer()
                            
                            // Save button
                            Button {
                                appState.toggleSave(for: quest)
                            } label: {
                                Image(systemName: isQuestSaved ? "bookmark.fill" : "bookmark")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .accessibilityLabel(isQuestSaved ? "Remove saved quest" : "Save quest")
                        }
                        
                        Spacer()
                        
                        // Title & Location
                        Text(quest.title)
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        
                        Text(quest.tagline)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .padding(20)
                    .frame(height: 220)
                }
                
                // Key Stats Row
                HStack(spacing: 12) {
                    StatPill(icon: "clock.fill", title: "Duration", value: quest.durationFormatted)
                    StatPill(icon: "figure.walk", title: "Distance", value: quest.distanceFormatted)
                    StatPill(icon: "gauge.with.needle.fill", title: "Difficulty", value: quest.difficulty.rawValue)
                    StatPill(icon: "star.fill", title: "Rating", value: ratingLabel)
                }
                
                // About Quest
                VStack(alignment: .leading, spacing: 8) {
                    Text("About This Quest")
                        .font(.headline)
                        .fontWeight(.bold)
                    
                    Text(quest.summary)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                }
                
                QuestRatingSection(
                    quest: currentQuest,
                    personalRating: appState.personalQuestRatings[currentQuest.id],
                    appState: appState
                )

                QuestReportMenu(quest: currentQuest, appState: appState)

                // Rewards Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Quest Rewards")
                        .font(.headline)
                        .fontWeight(.bold)
                    
                    HStack(spacing: 14) {
                        // XP Reward
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(Color.orange.opacity(0.15))
                                    .frame(width: 44, height: 44)
                                Image(systemName: "bolt.fill")
                                    .foregroundStyle(.orange)
                                    .font(.headline)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("+\(quest.rewardXP) XP")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                Text("Experience")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
                        
                        // Badge Reward
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(Color.purple.opacity(0.15))
                                    .frame(width: 44, height: 44)
                                Image(systemName: "medal.fill")
                                    .foregroundStyle(.purple)
                                    .font(.headline)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(quest.badgeReward)
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .lineLimit(1)
                                Text("Collector Badge")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                
                // Places Visited & Steps
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Places Visited & Steps")
                            .font(.headline)
                            .fontWeight(.bold)
                        Spacer()
                        Text("\(quest.steps.count) Checkpoints")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    VStack(spacing: 12) {
                        ForEach(quest.steps) { step in
                            HStack(alignment: .top, spacing: 14) {
                                // Step number indicator
                                ZStack {
                                    Circle()
                                        .fill(step.isCompleted ? Color.green : Color.orange.opacity(0.15))
                                        .frame(width: 32, height: 32)
                                    if step.isCompleted {
                                        Image(systemName: "checkmark")
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundStyle(.white)
                                    } else {
                                        Text("\(step.stepNumber)")
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundStyle(.orange)
                                    }
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(step.locationName)
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                    
                                    Text(step.title)
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.orange)
                                    
                                    Text(step.clueDescription)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)

                                    QuestRequirementsSummary(requirements: step.requirements)
                                }
                                
                                Spacer()
                            }
                            .padding(14)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                }
                
                // Action Button: Start Quest
                Button {
                    appState.startQuest(quest)
                    dismiss()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "flag.fill")
                            .font(.headline)
                        Text("Start Quest")
                            .font(.headline)
                            .fontWeight(.bold)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(
                        LinearGradient(
                            colors: [Color.orange, Color.red],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.orange.opacity(0.35), radius: 10, x: 0, y: 5)
                }
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
            .padding(.horizontal)
            .padding(.top, 16)
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct QuestRatingSection: View {
    let quest: Quest
    let personalRating: Int?
    @Bindable var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Community rating")
                        .font(.headline)
                    Text(personalRating == nil
                        ? (quest.ratingCount == 0 ? "Be the first to rate this quest." : "Based on \(quest.ratingCount) community rating\(quest.ratingCount == 1 ? "" : "s").")
                        : "Your rating: \(personalRating ?? 0) out of 5 stars.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if quest.ratingCount > 0 {
                    Text(String(format: "%.1f", quest.averageRating))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.orange)
                }
            }

            HStack(spacing: 8) {
                ForEach(1...5, id: \.self) { value in
                    Button {
                        Task {
                            await appState.rateQuest(quest, rating: value)
                        }
                    } label: {
                        Image(systemName: value <= (personalRating ?? Int(quest.averageRating.rounded())) ? "star.fill" : "star")
                            .font(.title3)
                            .foregroundStyle(.orange)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Rate \(value) out of 5 stars")
                }
                Spacer()
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct QuestReportMenu: View {
    let quest: Quest
    @Bindable var appState: AppState

    var body: some View {
        Menu {
            Button("Incorrect location") { submit("Incorrect location") }
            Button("Unsafe or impractical route") { submit("Unsafe or impractical route") }
            Button("Inappropriate content") { submit("Inappropriate content") }
        } label: {
            Label("Report an issue with this quest", systemImage: "exclamationmark.bubble")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func submit(_ reason: String) {
        Task {
            await appState.reportQuest(quest, reason: reason)
        }
    }
}

struct QuestRequirementsSummary: View {
    let requirements: [QuestRequirement]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Checkpoint Challenges")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(.primary)

            ForEach(requirements) { requirement in
                QuestRequirementRow(requirement: requirement)
            }
        }
        .padding(.top, 6)
    }
}

struct QuestRequirementRow: View {
    let requirement: QuestRequirement

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: requirement.kind.iconName)
                .font(.caption)
                .foregroundStyle(requirement.isRequired ? .orange : .purple)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 2) {
                Text(requirement.title)
                    .font(.caption)
                    .fontWeight(.semibold)

                Text(requirement.detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            Text(requirement.isRequired ? "Required" : "+\(requirement.bonusXP) XP")
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundStyle(requirement.isRequired ? .orange : .purple)
        }
        .padding(8)
        .background(
            requirement.isRequired ? Color.orange.opacity(0.08) : Color.purple.opacity(0.08),
            in: RoundedRectangle(cornerRadius: 10)
        )
    }
}

// MARK: - Subcomponent StatPill
struct StatPill: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.orange)
            Text(value)
                .font(.caption)
                .fontWeight(.bold)
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    QuestDetailView(quest: MockData.sampleQuests[0], appState: AppState())
}
