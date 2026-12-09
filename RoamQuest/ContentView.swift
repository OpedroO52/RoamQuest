//
//  ContentView.swift
//  RoamQuest
//
//  Created by Pedro Assunção on 30/10/2026.
//

import SwiftUI

struct ContentView: View {
    @State private var appState = AppState()
    
    var body: some View {
        Group {
            if !appState.hasCompletedOnboarding {
                RoamQuestOnboardingView {
                    appState.completeOnboarding()
                }
                .transition(.opacity)
            } else if !appState.hasDismissedInitialScreen {
                WelcomeView(appState: appState)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            } else {
                MainTabView(appState: appState)
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: appState.hasCompletedOnboarding)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: appState.hasDismissedInitialScreen)
    }
}

#Preview {
    ContentView()
}
