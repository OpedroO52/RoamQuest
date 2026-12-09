//
//  RoamQuestOnboardingView.swift
//  RoamQuest
//
//  A first-launch presentation that introduces the project before account entry.
//

import SwiftUI

struct RoamQuestOnboardingView: View {
    let onComplete: () -> Void
    @State private var currentPage = 0

    private let pages = [
        OnboardingPageContent(
            icon: "map.fill",
            tint: .orange,
            eyebrow: "WELCOME TO ROAMQUEST",
            title: "Turn a city walk into an adventure.",
            message: "Discover places around you through guided walking quests with real checkpoints."
        ),
        OnboardingPageContent(
            icon: "sparkles",
            tint: .purple,
            eyebrow: "AI QUESTS",
            title: "Choose your next route.",
            message: "RoamQuest creates three nearby quest options, then validates places and practical walking routes."
        ),
        OnboardingPageContent(
            icon: "mappin.and.ellipse",
            tint: .blue,
            eyebrow: "EXPLORE IN PERSON",
            title: "Reach every checkpoint.",
            message: "Follow the map, check in at real locations and unlock the next part of each route."
        ),
        OnboardingPageContent(
            icon: "camera.fill",
            tint: .pink,
            eyebrow: "EXTRA CHALLENGES",
            title: "Make each discovery count.",
            message: "Take photos, answer short quizzes and complete observation challenges for bonus XP."
        ),
        OnboardingPageContent(
            icon: "trophy.fill",
            tint: .yellow,
            eyebrow: "YOUR EXPLORER STORY",
            title: "Earn, share and compete.",
            message: "Collect badges, rate quests, share discoveries and climb the community leaderboard."
        )
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.09, blue: 0.17),
                    Color(red: 0.10, green: 0.18, blue: 0.29)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            MapGridBackground(spacing: 38, color: .white.opacity(0.06))
                .ignoresSafeArea()

            VStack(spacing: 0) {
                OnboardingTopBar(
                    currentPage: currentPage,
                    totalPages: pages.count,
                    onSkip: onComplete
                )

                TabView(selection: $currentPage) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                        OnboardingPresentationPage(content: page)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                OnboardingPageControl(
                    currentPage: currentPage,
                    totalPages: pages.count
                )

                OnboardingActionButton(
                    isLastPage: currentPage == pages.count - 1,
                    onTap: advance
                )
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .padding(.bottom, 28)
            }
        }
    }

    private func advance() {
        if currentPage == pages.count - 1 {
            onComplete()
        } else {
            withAnimation(.easeInOut(duration: 0.25)) {
                currentPage += 1
            }
        }
    }
}

private struct OnboardingPageContent {
    let icon: String
    let tint: Color
    let eyebrow: String
    let title: String
    let message: String
}

private struct OnboardingTopBar: View {
    let currentPage: Int
    let totalPages: Int
    let onSkip: () -> Void

    var body: some View {
        HStack {
            Text("RoamQuest")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)

            Spacer()

            if currentPage < totalPages - 1 {
                Button("Skip", action: onSkip)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.76))
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 18)
    }
}

private struct OnboardingPresentationPage: View {
    let content: OnboardingPageContent

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            ZStack {
                Circle()
                    .fill(content.tint.opacity(0.18))
                    .frame(width: 210, height: 210)

                Circle()
                    .fill(content.tint.opacity(0.14))
                    .frame(width: 156, height: 156)

                Image(systemName: content.icon)
                    .font(.system(size: 66, weight: .bold))
                    .foregroundStyle(content.tint)
                    .symbolRenderingMode(.hierarchical)
            }

            VStack(spacing: 14) {
                Text(content.eyebrow)
                    .font(.caption.weight(.black))
                    .tracking(1.3)
                    .foregroundStyle(content.tint)

                Text(content.title)
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                Text(content.message)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
            .padding(.horizontal, 30)

            Spacer()
        }
        .padding(.vertical, 12)
    }
}

private struct OnboardingPageControl: View {
    let currentPage: Int
    let totalPages: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<totalPages, id: \.self) { index in
                Capsule()
                    .fill(index == currentPage ? Color.orange : .white.opacity(0.28))
                    .frame(width: index == currentPage ? 26 : 8, height: 8)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: currentPage)
    }
}

private struct OnboardingActionButton: View {
    let isLastPage: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Label(
                isLastPage ? "Start exploring" : "Continue",
                systemImage: isLastPage ? "arrow.right.circle.fill" : "arrow.right"
            )
            .font(.headline.weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.orange, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

#Preview {
    RoamQuestOnboardingView(onComplete: {})
}
