//
//  ProfileView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI

struct ProfileView: View {
    @Bindable var appState: AppState
    @State private var isShowingAccountManager = false
    @State private var isShowingProfileEditor = false
    
    private var profile: UserProfile {
        appState.userProfile
    }
    
    private var xpProgressFraction: Double {
        guard profile.nextLevelXP > 0 else { return 1.0 }
        return Double(profile.currentXP) / Double(profile.nextLevelXP)
    }

    private var initials: String {
        let letters = profile.name
            .split(separator: " ")
            .prefix(2)
            .compactMap(\.first)
        return letters.isEmpty ? "RQ" : String(letters).uppercased()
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
                            
                            Text(initials)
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

                    AccountStatusSection(
                        email: appState.accountService.email,
                        isRegisteredUser: appState.accountService.isRegisteredUser,
                        onManageAccount: {
                            isShowingAccountManager = true
                        }
                    )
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

                    AchievementSection(
                        completedQuests: profile.completedQuestsCount,
                        placesDiscovered: profile.placesDiscoveredCount,
                        totalXP: profile.currentXP
                    )
                    .padding(.horizontal)

                    if appState.accountService.isRegisteredUser {
                        LeaderboardSection(
                            entries: appState.leaderboardService.entries,
                            currentUserID: appState.leaderboardService.currentUserID,
                            isLoading: appState.leaderboardService.isLoading,
                            errorMessage: appState.leaderboardService.errorMessage,
                            onRefresh: {
                                Task {
                                    await appState.leaderboardService.refreshLeaderboard()
                                }
                            }
                        )
                        .padding(.horizontal)

                        CommunityActivitySection(photos: appState.leaderboardService.communityPhotos)
                            .padding(.horizontal)

                        CommunityGallerySection(photos: appState.leaderboardService.communityPhotos)
                            .padding(.horizontal)
                    } else {
                        OnlineFeaturesGate {
                            appState.isShowingAccountManager = true
                        }
                        .padding(.horizontal)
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
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        isShowingProfileEditor = true
                    } label: {
                        Image(systemName: "pencil")
                            .foregroundStyle(.orange)
                    }
                    .accessibilityLabel("Edit profile")

                    Button {
                        isShowingAccountManager = true
                    } label: {
                        Image(systemName: "person.crop.circle")
                            .foregroundStyle(.orange)
                    }
                    .accessibilityLabel("Manage account")
                }
            }
            .sheet(isPresented: $isShowingAccountManager) {
                AccountManagerView(appState: appState)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $isShowingProfileEditor) {
                ProfileEditorView(appState: appState)
            }
        }
    }
}

struct ProfileEditorView: View {
    @Bindable var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var username: String
    @State private var title: String

    init(appState: AppState) {
        self.appState = appState
        _name = State(initialValue: appState.userProfile.name)
        _username = State(initialValue: appState.userProfile.username)
        _title = State(initialValue: appState.userProfile.title)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Public profile") {
                    TextField("Name", text: $name)
                    TextField("Username", text: $username)
                        .textInputAutocapitalization(.never)
                    TextField("Explorer title", text: $title)
                }

                Section {
                    Text("Your name and explorer title are used on the leaderboard and community photos.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Edit profile")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        appState.updateProfile(name: name, username: username, title: title)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct AchievementSection: View {
    let completedQuests: Int
    let placesDiscovered: Int
    let totalXP: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Explorer achievements", systemImage: "medal.star.fill")
                    .font(.headline)
                    .fontWeight(.bold)
                Spacer()
                Text("\(unlockedCount) / 3 unlocked")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                AchievementBadge(
                    title: "First steps",
                    icon: "figure.walk",
                    isUnlocked: completedQuests >= 1
                )
                AchievementBadge(
                    title: "Local legend",
                    icon: "map.fill",
                    isUnlocked: placesDiscovered >= 10
                )
                AchievementBadge(
                    title: "XP collector",
                    icon: "bolt.fill",
                    isUnlocked: totalXP >= 1_000
                )
            }
        }
        .padding(16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var unlockedCount: Int {
        [completedQuests >= 1, placesDiscovered >= 10, totalXP >= 1_000]
            .filter { $0 }
            .count
    }
}

struct AchievementBadge: View {
    let title: String
    let icon: String
    let isUnlocked: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(isUnlocked ? .orange : .secondary)
                .frame(width: 38, height: 38)
                .background(isUnlocked ? Color.orange.opacity(0.15) : Color(.tertiarySystemFill), in: Circle())
            Text(title)
                .font(.caption2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .foregroundStyle(isUnlocked ? .primary : .secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .opacity(isUnlocked ? 1 : 0.6)
    }
}

struct AccountStatusSection: View {
    let email: String?
    let isRegisteredUser: Bool
    let onManageAccount: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: isRegisteredUser ? "checkmark.shield.fill" : "person.crop.circle.badge.questionmark")
                .font(.title3)
                .foregroundStyle(isRegisteredUser ? .green : .orange)

            VStack(alignment: .leading, spacing: 2) {
                Text(isRegisteredUser ? "Signed in" : "Guest explorer")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(isRegisteredUser ? (email ?? "Email account") : "Create an account to keep your explorer identity.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button(isRegisteredUser ? "Manage" : "Sign in", action: onManageAccount)
                .font(.caption)
                .fontWeight(.bold)
                .buttonStyle(.bordered)
                .tint(.orange)
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct AccountManagerView: View {
    @Bindable var appState: AppState
    var onAuthenticationSuccess: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var isCreatingAccount = false
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var username = ""

    private var isRegisteredUser: Bool {
        appState.accountService.isRegisteredUser
    }

    var body: some View {
        NavigationStack {
            Form {
                if isRegisteredUser {
                    SignedInAccountForm(
                        email: appState.accountService.email,
                        name: $name,
                        username: $username,
                        onSaveProfile: {
                            appState.updateProfile(name: name, username: username)
                        },
                        onSignOut: {
                            appState.signOut()
                        }
                    )
                } else {
                    AccountAuthenticationForm(
                        isCreatingAccount: $isCreatingAccount,
                        email: $email,
                        password: $password,
                        name: $name,
                        username: $username,
                        isLoading: appState.accountService.isLoading,
                        onSubmit: {
                            await submitAuthentication()
                        }
                    )
                }

                if let errorMessage = appState.accountService.errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(isRegisteredUser ? "Account" : "Welcome to RoamQuest")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                name = appState.userProfile.name
                username = appState.userProfile.username
            }
        }
    }

    private func submitAuthentication() async {
        let didSucceed: Bool
        if isCreatingAccount {
            didSucceed = await appState.createAccount(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password,
                name: name,
                username: username
            )
        } else {
            didSucceed = await appState.signIn(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )
        }

        if didSucceed {
            onAuthenticationSuccess?()
            dismiss()
        }
    }
}

struct SignedInAccountForm: View {
    let email: String?
    @Binding var name: String
    @Binding var username: String
    let onSaveProfile: () -> Void
    let onSignOut: () -> Void

    var body: some View {
        Section("Signed-in account") {
            LabeledContent("Email", value: email ?? "Unknown")
        }

        Section("Public profile") {
            TextField("Display name", text: $name)
                .textContentType(.name)
            TextField("Username", text: $username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            Button("Save profile", action: onSaveProfile)
                .fontWeight(.semibold)
        }

        Section {
            Button("Log out", role: .destructive, action: onSignOut)
        } footer: {
            Text("After logging out, RoamQuest returns to a guest session on this device.")
        }
    }
}

struct AccountAuthenticationForm: View {
    @Binding var isCreatingAccount: Bool
    @Binding var email: String
    @Binding var password: String
    @Binding var name: String
    @Binding var username: String
    let isLoading: Bool
    let onSubmit: () async -> Void

    var body: some View {
        Section {
            Picker("Account action", selection: $isCreatingAccount) {
                Text("Log in").tag(false)
                Text("Create account").tag(true)
            }
            .pickerStyle(.segmented)
        }

        Section(isCreatingAccount ? "Create account" : "Log in") {
            TextField("Email", text: $email)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()

            SecureField("Password", text: $password)
                .textContentType(isCreatingAccount ? .newPassword : .password)

            if isCreatingAccount {
                TextField("Display name", text: $name)
                    .textContentType(.name)
                TextField("Username", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }

        Section {
            Button {
                Task {
                    await onSubmit()
                }
            } label: {
                HStack {
                    Spacer()
                    if isLoading {
                        ProgressView()
                    } else {
                        Text(isCreatingAccount ? "Create account" : "Log in")
                            .fontWeight(.semibold)
                    }
                    Spacer()
                }
            }
            .disabled(isLoading || email.isEmpty || password.isEmpty)
        } footer: {
            if isCreatingAccount {
                Text("Your password is managed securely by Firebase Authentication and is never stored by RoamQuest.")
            }
        }
    }
}

struct OnlineFeaturesGate: View {
    let onSignIn: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Online explorer features", systemImage: "lock.fill")
                .font(.headline)
                .fontWeight(.bold)
            Text("Log in to access the leaderboard, community photo gallery and bonus challenges.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Log in to unlock", action: onSignIn)
                .font(.subheadline)
                .fontWeight(.semibold)
                .buttonStyle(.borderedProminent)
                .tint(.orange)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct LeaderboardSection: View {
    let entries: [LeaderboardEntry]
    let currentUserID: String?
    let isLoading: Bool
    let errorMessage: String?
    let onRefresh: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Explorer Leaderboard", systemImage: "trophy.fill")
                    .font(.headline)
                    .fontWeight(.bold)

                Spacer()

                Button("Refresh", action: onRefresh)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.orange)
            }

            if isLoading && entries.isEmpty {
                HStack {
                    ProgressView()
                    Text("Loading explorers...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding()
            } else if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding()
            } else if entries.isEmpty {
                Text("Complete a quest to become the first explorer on the board.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding()
            } else {
                ForEach(entries.enumerated(), id: \.element.id) { index, entry in
                    LeaderboardRow(
                        rank: index + 1,
                        displayName: entry.displayName,
                        totalXP: entry.totalXP,
                        completedQuests: entry.completedQuests,
                        isCurrentUser: entry.id == currentUserID
                    )
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct LeaderboardRow: View {
    let rank: Int
    let displayName: String
    let totalXP: Int
    let completedQuests: Int
    let isCurrentUser: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text("#\(rank)")
                .font(.subheadline)
                .fontWeight(.black)
                .foregroundStyle(rank <= 3 ? .orange : .secondary)
                .frame(width: 30, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text(displayName)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text("\(completedQuests) quests completed")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(totalXP) XP")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(.orange)
        }
        .padding(10)
        .background(isCurrentUser ? Color.orange.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct CommunityActivitySection: View {
    let photos: [CommunityPhoto]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Community activity", systemImage: "person.2.wave.2.fill")
                .font(.headline)

            if let latestPhoto = photos.first {
                HStack(spacing: 12) {
                    Image(systemName: "camera.fill")
                        .foregroundStyle(.purple)
                        .frame(width: 36, height: 36)
                        .background(Color.purple.opacity(0.12), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(latestPhoto.displayName) shared a discovery")
                            .font(.subheadline.weight(.semibold))
                        Text(latestPhoto.questTitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(12)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
            } else {
                Text("Community discoveries will appear here when explorers share checkpoint photos.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }
}

struct CommunityGallerySection: View {
    let photos: [CommunityPhoto]

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Community Photo Gallery", systemImage: "photo.on.rectangle.angled")
                .font(.headline)
                .fontWeight(.bold)

            if photos.isEmpty {
                Text("Photo evidence shared by explorers will appear here.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(photos) { photo in
                        CommunityPhotoTile(
                            imageURL: photo.imageURL,
                            displayName: photo.displayName,
                            questTitle: photo.questTitle
                        )
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct CommunityPhotoTile: View {
    let imageURL: URL
    let displayName: String
    let questTitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            AsyncImage(url: imageURL) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(height: 120)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text(questTitle)
                .font(.caption)
                .fontWeight(.semibold)
                .lineLimit(1)

            Text(displayName)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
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
