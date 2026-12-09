//
//  MainTabView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI

struct MainTabView: View {
    @Bindable var appState: AppState
    
    var body: some View {
        TabView(selection: $appState.selectedTab) {
            // Tab 1: Discover Quests
            QuestsView(appState: appState)
                .tabItem {
                    Label(AppTab.quests.title, systemImage: AppTab.quests.iconName)
                }
                .tag(AppTab.quests)
            
            // Tab 2: Interactive City Map
            QuestMapView(appState: appState)
                .tabItem {
                    Label(AppTab.map.title, systemImage: AppTab.map.iconName)
                }
                .tag(AppTab.map)
            
            // Tab 3: Saved & In Progress
            SavedProgressView(appState: appState)
                .tabItem {
                    Label(AppTab.saved.title, systemImage: AppTab.saved.iconName)
                }
                .tag(AppTab.saved)
            
            // Tab 4: Profile & Statistics
            ProfileView(appState: appState)
                .tabItem {
                    Label(AppTab.profile.title, systemImage: AppTab.profile.iconName)
                }
                .tag(AppTab.profile)
        }
        .tint(.orange)
        // Quest Details Sheet
        .sheet(item: $appState.selectedQuestForDetail) { quest in
            NavigationStack {
                QuestDetailView(quest: quest, appState: appState)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") {
                                appState.selectedQuestForDetail = nil
                            }
                            .fontWeight(.semibold)
                        }
                    }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        // Location Testing Switcher Sheet
        .sheet(isPresented: $appState.isShowingLocationPicker) {
            LocationSwitcherView(appState: appState)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        // Account sheet can be opened from any gated online feature.
        .sheet(isPresented: $appState.isShowingAccountManager) {
            AccountManagerView(appState: appState)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        // Quest Completion Celebration Sheet
        .sheet(item: $appState.completedQuestForCelebration) { quest in
            QuestCompletionView(
                quest: quest,
                appState: appState,
                onDismiss: {
                    appState.completedQuestForCelebration = nil
                }
            )
            .presentationDetents([.large])
            .interactiveDismissDisabled(true)
        }
    }
}

#Preview {
    MainTabView(appState: AppState())
}
