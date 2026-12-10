//
//  WelcomeView.swift
//  RoamQuest
//

import SwiftUI

struct WelcomeView: View {
    @Bindable var appState: AppState
    @State private var isShowingAccountManager = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.10, blue: 0.18),
                    Color(red: 0.10, green: 0.19, blue: 0.28)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            MapGridBackground(spacing: 36, color: .white.opacity(0.06))
                .ignoresSafeArea()

            Circle()
                .fill(Color.orange.opacity(0.20))
                .frame(width: 300, height: 300)
                .blur(radius: 70)
                .offset(x: -120, y: -260)

            VStack(spacing: 0) {
                Spacer(minLength: 40)
                WelcomeHero()
                Spacer()
                WelcomeEntryActions(
                    isSignedIn: appState.accountService.isRegisteredUser,
                    email: appState.accountService.email,
                    onGuestEntry: {
                        appState.enterAsGuest()
                    },
                    onAccountEntry: {
                        isShowingAccountManager = true
                    },
                    onEnterApp: {
                        appState.enterApp(to: .quests)
                    }
                )
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .sheet(isPresented: $isShowingAccountManager) {
            AccountManagerView(
                appState: appState,
                onAuthenticationSuccess: {
                    appState.enterApp(to: .quests)
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }
}

struct WelcomeHero: View {
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.orange, Color(red: 0.94, green: 0.35, blue: 0.18)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 88, height: 88)
                    .shadow(color: Color.orange.opacity(0.35), radius: 20, x: 0, y: 10)

                Image(systemName: "map.fill")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(spacing: 8) {
                Text("RoamQuest")
                    .font(.system(size: 38, weight: .black, design: .rounded))
                    .foregroundStyle(.white)

                Text("Discover your city, one quest at a time.")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.white.opacity(0.74))
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 14) {
                WelcomeFeature(icon: "sparkles", title: "AI quests")
                WelcomeFeature(icon: "mappin.and.ellipse", title: "Real places")
                WelcomeFeature(icon: "trophy.fill", title: "Earn XP")
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, 28)
    }
}

struct WelcomeFeature: View {
    let icon: String
    let title: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundStyle(.white.opacity(0.82))
    }
}

struct WelcomeEntryActions: View {
    let isSignedIn: Bool
    let email: String?
    let onGuestEntry: () -> Void
    let onAccountEntry: () -> Void
    let onEnterApp: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            if isSignedIn {
                Label(email ?? "Signed in", systemImage: "checkmark.shield.fill")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white.opacity(0.75))

                Button(action: onEnterApp) {
                    Label("Enter RoamQuest", systemImage: "arrow.right.circle.fill")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.orange, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            } else {
                Button(action: onAccountEntry) {
                    Label("Log in or create account", systemImage: "person.crop.circle.fill")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.orange, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                Button(action: onGuestEntry) {
                    Text("Continue as guest")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(.white.opacity(0.18), lineWidth: 1)
                        }
                }

                Text("Guest progress stays on this device. Create an account to keep your public explorer identity.")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)
            }
        }
    }
}

struct MapGridBackground: View {
    let spacing: CGFloat
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            Path { path in
                for x in stride(from: 0, through: proxy.size.width, by: spacing) {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: proxy.size.height))
                }

                for y in stride(from: 0, through: proxy.size.height, by: spacing) {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: proxy.size.width, y: y))
                }
            }
            .stroke(color, lineWidth: 0.75)
        }
        .allowsHitTesting(false)
    }
}

#Preview {
    WelcomeView(appState: AppState())
}
