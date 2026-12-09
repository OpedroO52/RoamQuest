//
//  QuestCompletionView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI

struct QuestCompletionView: View {
    let quest: Quest
    @Bindable var appState: AppState
    var onDismiss: () -> Void
    
    @State private var appearAnimation: Bool = false

    private var submittedPhotoCount: Int {
        quest.steps.filter { $0.photoEvidenceURL != nil }.count
    }
    
    var body: some View {
        ZStack {
            // Background
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                // Trophy & Celebration Animation
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.orange.opacity(0.35), Color.clear],
                                center: .center,
                                startRadius: 20,
                                endRadius: 100
                            )
                        )
                        .frame(width: 180, height: 180)
                        .scaleEffect(appearAnimation ? 1.1 : 0.8)
                    
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.orange, Color.yellow],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 96, height: 96)
                        .shadow(color: Color.orange.opacity(0.5), radius: 16, x: 0, y: 8)
                    
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.white)
                        .scaleEffect(appearAnimation ? 1.0 : 0.5)
                }
                
                // Header Titles
                VStack(spacing: 8) {
                    Text("QUEST COMPLETED!")
                        .font(.system(size: 14, weight: .black))
                        .tracking(2)
                        .foregroundStyle(.orange)
                    
                    Text(quest.title)
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    Text("You explored all checkpoints and unlocked the secret story of this journey.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                
                // Rewards Summary Card
                VStack(spacing: 16) {
                    HStack(spacing: 24) {
                        // XP Earned
                        VStack(spacing: 6) {
                            Text("XP EARNED")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.secondary)
                            Text("+\(quest.rewardXP + quest.completedBonusXP)")
                                .font(.title)
                                .fontWeight(.black)
                                .foregroundStyle(.orange)
                        }
                        
                        Divider()
                            .frame(height: 40)
                        
                        // Checkpoints
                        VStack(spacing: 6) {
                            Text("CHECKPOINTS")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.secondary)
                            Text("\(quest.steps.count) / \(quest.steps.count)")
                                .font(.title)
                                .fontWeight(.black)
                                .foregroundStyle(.green)
                        }
                    }
                    
                    Divider()

                    Label(
                        submittedPhotoCount == 0
                            ? "No photo evidence added"
                            : "\(submittedPhotoCount) checkpoint photo\(submittedPhotoCount == 1 ? "" : "s") shared",
                        systemImage: submittedPhotoCount == 0 ? "camera" : "camera.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(submittedPhotoCount == 0 ? Color.secondary : Color.purple)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    // Badge Unlocked
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.15))
                                .frame(width: 40, height: 40)
                            Image(systemName: "medal.fill")
                                .foregroundStyle(.orange)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("NEW BADGE UNLOCKED")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.orange)
                            Text(quest.badgeReward)
                                .font(.headline)
                                .fontWeight(.bold)
                        }
                        
                        Spacer()
                    }
                }
                .padding(20)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .padding(.horizontal)
                
                Spacer()
                
                // Action Buttons
                VStack(spacing: 12) {
                    Button {
                        onDismiss()
                        appState.selectedTab = .profile
                    } label: {
                        HStack {
                            Image(systemName: "person.crop.circle.fill")
                            Text("View in Explorer Profile")
                                .fontWeight(.bold)
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.orange)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    
                    ShareLink(
                        item: "I completed \(quest.title) on RoamQuest and earned \(quest.rewardXP + quest.completedBonusXP) XP!",
                        subject: Text("RoamQuest achievement"),
                        message: Text("A new city quest has been completed.")
                    ) {
                        Label("Share achievement", systemImage: "square.and.arrow.up")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(.orange)
                            .padding(.vertical, 4)
                    }

                    Button {
                        onDismiss()
                        appState.selectedTab = .quests
                    } label: {
                        Text("Back to Quests")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) {
                appearAnimation = true
            }
        }
    }
}

#Preview {
    QuestCompletionView(
        quest: MockData.sampleQuests[0],
        appState: AppState(),
        onDismiss: {}
    )
}
