//
//  QuestMapView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI
import MapKit
import PhotosUI
import UIKit

struct QuestMapView: View {
    @Bindable var appState: AppState
    
    // Initial camera position centered over historic Lisbon
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 38.7125, longitude: -9.1330),
            span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025)
        )
    )
    
    @State private var selectedQuest: Quest? = nil
    
    // Route coordinates for all steps in active quest
    private var allQuestStepCoordinates: [CLLocationCoordinate2D] {
        guard let activeQuest = appState.activeQuestOnMap else { return [] }
        return activeQuest.steps.map { $0.coordinate }
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                // Interactive Map View
                Map(position: $cameraPosition) {
                    // 1. User Location Pin (Dedicated marker matching current location)
                    Annotation("You are here", coordinate: appState.locationManager.currentCoordinate) {
                        ZStack {
                            Circle()
                                .fill(Color.blue.opacity(0.2))
                                .frame(width: 38, height: 38)
                            Circle()
                                .fill(Color.blue)
                                .frame(width: 18, height: 18)
                                .overlay(
                                    Circle()
                                        .stroke(Color.white, lineWidth: 3)
                                )
                                .shadow(color: Color.blue.opacity(0.4), radius: 6)
                        }
                    }
                    
                    // 2. Normal Quest Pins (when no quest is active)
                    if appState.activeQuestOnMap == nil {
                        ForEach(appState.allQuests) { quest in
                            Annotation(quest.title, coordinate: quest.startCoordinate) {
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                        selectedQuest = quest
                                    }
                                } label: {
                                    QuestMapPin(
                                        iconName: quest.category.iconName,
                                        isSelected: selectedQuest?.id == quest.id
                                    )
                                }
                            }
                        }
                    } else if let activeQuest = appState.activeQuestOnMap {
                        // 3. Walking Route Polyline
                        if let activeRoute = appState.currentActiveRoute {
                            MapPolyline(coordinates: activeRoute.polylineCoordinates)
                                .stroke(Color.orange, lineWidth: 5)
                        } else if let target = appState.activeTargetCheckpoint {
                            // Direct guiding polyline from user to current target checkpoint
                            MapPolyline(coordinates: [appState.locationManager.currentCoordinate, target.coordinate])
                                .stroke(Color.orange, style: StrokeStyle(lineWidth: 4, dash: [8, 5]))
                        }
                        
                        // Connecting path between all quest checkpoints
                        if activeQuest.steps.count > 1 {
                            MapPolyline(coordinates: allQuestStepCoordinates)
                                .stroke(Color.orange.opacity(0.4), style: StrokeStyle(lineWidth: 3, dash: [6, 4]))
                        }
                        
                        // 4. Checkpoint Markers
                        ForEach(activeQuest.steps) { step in
                            Annotation(step.locationName, coordinate: step.coordinate) {
                                StepMapPin(
                                    step: step,
                                    isCurrentTarget: appState.activeTargetCheckpoint?.id == step.id
                                )
                            }
                        }
                    }
                }
                .mapStyle(.standard(elevation: .realistic))
                .ignoresSafeArea(edges: .top)
                
                // Top Overlay: Status / Active Quest Banner / Permissions
                VStack(spacing: 8) {
                    // Location Permission Request Banner (if needed)
                    if !appState.locationManager.isAuthorized && appState.locationManager.authorizationStatus == .notDetermined {
                        HStack(spacing: 10) {
                            Image(systemName: "location.circle.fill")
                                .foregroundStyle(.orange)
                            Text("Enable location to track your walking exploration")
                                .font(.caption)
                                .fontWeight(.medium)
                            Spacer()
                            Button("Allow") {
                                appState.locationManager.requestPermission()
                            }
                            .font(.caption)
                            .fontWeight(.bold)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.orange, in: Capsule())
                            .foregroundStyle(.white)
                        }
                        .padding(10)
                        .background(.regularMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                        .padding(.top, 4)
                    }
                    
                    // Active Quest Top Banner with Quick Actions
                    if let active = appState.activeQuestOnMap {
                        ActiveQuestTopBanner(
                            quest: active,
                            isCalculating: appState.isCalculatingRoute,
                            onEndQuest: {
                                withAnimation {
                                    appState.endActiveQuest()
                                }
                            }
                        )
                        .padding(.horizontal)
                        .padding(.top, 4)
                    }
                    
                    Spacer()
                }
                
                // Bottom Section: Floating Controls & Cards
                VStack(spacing: 12) {
                    // Floating Map Controls
                    HStack {
                        Spacer()

                        VStack(spacing: 8) {
                            // Focus on Quest Route & Checkpoints
                            if appState.activeQuestOnMap != nil {
                                Button {
                                    focusCameraOnActiveQuest()
                                } label: {
                                    Image(systemName: "flag.fill")
                                        .font(.subheadline)
                                        .foregroundStyle(.orange)
                                        .frame(width: 42, height: 42)
                                        .background(.regularMaterial, in: Circle())
                                        .shadow(color: .black.opacity(0.12), radius: 4)
                                }
                            }
                            
                            // Re-center on User Location
                            Button {
                                withAnimation {
                                    let center = appState.locationManager.currentCoordinate
                                    cameraPosition = .region(
                                        MKCoordinateRegion(
                                            center: center,
                                            span: MKCoordinateSpan(latitudeDelta: 0.015, longitudeDelta: 0.015)
                                        )
                                    )
                                }
                            } label: {
                                Image(systemName: "location.fill")
                                    .font(.subheadline)
                                    .foregroundStyle(.blue)
                                    .frame(width: 42, height: 42)
                                    .background(.regularMaterial, in: Circle())
                                    .shadow(color: .black.opacity(0.12), radius: 4)
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    // Card 1: Active Quest Turn-by-Turn Checkpoint HUD
                    if let active = appState.activeQuestOnMap,
                       let target = appState.activeTargetCheckpoint {
                        ActiveCheckpointHUD(
                            quest: active,
                            targetStep: target,
                            walkingRoute: appState.currentActiveRoute,
                            distanceString: appState.locationManager.formattedDistance(to: target.coordinate),
                            isWithinCheckInRange: appState.locationManager.isNearCheckpoint(target.coordinate),
                            isUploadingPhotoEvidence: appState.isUploadingPhotoEvidence,
                            photoEvidenceError: appState.photoEvidenceError,
                            isOnlineFeaturesUnlocked: appState.accountService.isRegisteredUser,
                            onSignIn: {
                                appState.isShowingAccountManager = true
                            },
                            onMoveToCheckpointForDemo: {
                                appState.moveToActiveCheckpointForDemo()
                            },
                            onCheckIn: {
                                withAnimation(.spring) {
                                    appState.checkInCurrentCheckpoint()
                                }
                            },
                            onPhotoSelected: { imageData in
                                Task {
                                    await appState.submitPhotoEvidence(imageData, for: target)
                                }
                            },
                            onCompleteBonusRequirement: { kind, answer in
                                appState.completeBonusRequirement(kind, for: target, answer: answer)
                            }
                        )
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    // Card 2: Preview Selected Quest (when browsing)
                    else if let quest = selectedQuest, appState.activeQuestOnMap == nil {
                        MapQuestCardPreview(
                            quest: quest,
                            liveDistance: appState.formattedLiveDistance(to: quest),
                            onViewDetail: {
                                appState.showQuestDetail(quest)
                            },
                            onStartQuest: {
                                withAnimation {
                                    appState.startQuest(quest)
                                    selectedQuest = nil
                                }
                            },
                            onClose: {
                                withAnimation {
                                    selectedQuest = nil
                                }
                            }
                        )
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.bottom, 24)
            }
            .navigationTitle("City Map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        appState.isShowingLocationPicker = true
                    } label: {
                        Image(systemName: "location.circle")
                            .foregroundStyle(.orange)
                    }
                }
            }
            .onAppear {
                appState.locationManager.startUpdating()
                if appState.activeQuestOnMap != nil {
                    focusCameraOnActiveQuest()
                }
            }
            .onChange(of: appState.activeQuestOnMap?.id) { _, newId in
                if newId != nil {
                    focusCameraOnActiveQuest()
                }
            }
            .onChange(of: appState.locationManager.locationRevision) { _, _ in
                if appState.activeQuestOnMap != nil {
                    focusCameraOnActiveQuest()
                } else {
                    withAnimation(.easeInOut(duration: 0.8)) {
                        cameraPosition = .region(
                            MKCoordinateRegion(
                                center: appState.locationManager.currentCoordinate,
                                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                            )
                        )
                    }
                }
            }
        }
    }
    
    // MARK: - Camera Helper
    private func focusCameraOnActiveQuest() {
        guard let active = appState.activeQuestOnMap, !active.steps.isEmpty else {
            withAnimation(.easeInOut(duration: 0.8)) {
                cameraPosition = .region(
                    MKCoordinateRegion(
                        center: appState.locationManager.currentCoordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                    )
                )
            }
            return
        }
        
        let coords = [appState.locationManager.currentCoordinate] + active.steps.map { $0.coordinate }
        let lats = coords.map { $0.latitude }
        let lons = coords.map { $0.longitude }
        
        let minLat = lats.min() ?? appState.locationManager.currentCoordinate.latitude
        let maxLat = lats.max() ?? appState.locationManager.currentCoordinate.latitude
        let minLon = lons.min() ?? appState.locationManager.currentCoordinate.longitude
        let maxLon = lons.max() ?? appState.locationManager.currentCoordinate.longitude
        
        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2.0,
            longitude: (minLon + maxLon) / 2.0
        )
        let latDelta = max(0.008, (maxLat - minLat) * 1.6)
        let lonDelta = max(0.008, (maxLon - minLon) * 1.6)
        
        withAnimation(.easeInOut(duration: 0.8)) {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: center,
                    span: MKCoordinateSpan(latitudeDelta: latDelta, longitudeDelta: lonDelta)
                )
            )
        }
    }
}

// MARK: - Map Pin Subviews
struct QuestMapPin: View {
    let iconName: String
    let isSelected: Bool
    
    var body: some View {
        ZStack {
            Circle()
                .fill(isSelected ? Color.orange : Color.white)
                .frame(width: isSelected ? 44 : 36, height: isSelected ? 44 : 36)
                .shadow(color: .black.opacity(0.2), radius: 6, x: 0, y: 3)
            
            Image(systemName: iconName)
                .font(isSelected ? .headline : .subheadline)
                .foregroundStyle(isSelected ? .white : .orange)
        }
    }
}

struct StepMapPin: View {
    let step: QuestStep
    var isCurrentTarget: Bool = false
    
    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                if isCurrentTarget {
                    Circle()
                        .stroke(Color.orange.opacity(0.5), lineWidth: 6)
                        .frame(width: 44, height: 44)
                }
                
                Circle()
                    .fill(step.isCompleted ? Color.green : (isCurrentTarget ? Color.orange : Color.gray))
                    .frame(width: 32, height: 32)
                    .shadow(color: .black.opacity(0.25), radius: 4)
                
                if step.isCompleted {
                    Image(systemName: "checkmark")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                } else {
                    Text("\(step.stepNumber)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                }
            }
            
            Text(step.locationName)
                .font(.system(size: 9, weight: .bold))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.regularMaterial, in: Capsule())
        }
    }
}

// MARK: - Active Quest Top Banner
struct ActiveQuestTopBanner: View {
    let quest: Quest
    var isCalculating: Bool = false
    var onEndQuest: () -> Void
    
    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: "flag.checkered")
                    .foregroundStyle(.orange)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("ACTIVE EXPEDITION")
                        .font(.system(size: 9, weight: .black))
                        .foregroundStyle(.orange)
                    if isCalculating {
                        ProgressView()
                            .scaleEffect(0.6)
                    }
                }
                Text(quest.title)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .lineLimit(1)
            }
            
            Spacer()
            
            Button("Exit", action: onEndQuest)
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color(.tertiarySystemFill), in: Capsule())
        }
        .padding(10)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 3)
    }
}

// MARK: - Active Checkpoint HUD
struct ActiveCheckpointHUD: View {
    let quest: Quest
    let targetStep: QuestStep
    let walkingRoute: RouteCalculationResult?
    let distanceString: String
    let isWithinCheckInRange: Bool
    let isUploadingPhotoEvidence: Bool
    let photoEvidenceError: String?
    let isOnlineFeaturesUnlocked: Bool
    var onSignIn: () -> Void
    var onMoveToCheckpointForDemo: () -> Void
    var onCheckIn: () -> Void
    var onPhotoSelected: (Data) -> Void
    var onCompleteBonusRequirement: (QuestRequirementKind, String?) -> Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Step header & Distance
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("CHECKPOINT \(targetStep.stepNumber) OF \(quest.steps.count)")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(.orange)
                        
                        if let route = walkingRoute {
                            Text("•")
                                .foregroundStyle(.secondary)
                            Text(route.formattedWalkingTime)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.green)
                        }
                    }
                    
                    Text(targetStep.locationName)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(.primary)
                }
                
                Spacer()
                
                // Walking distance badge
                HStack(spacing: 4) {
                    Image(systemName: "figure.walk")
                        .font(.caption)
                    Text(walkingRoute?.formattedDistance ?? distanceString)
                        .font(.caption)
                        .fontWeight(.bold)
                }
                .foregroundStyle(.orange)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.orange.opacity(0.12), in: Capsule())
            }
            
            // Clue Description
            Text(targetStep.clueDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            if isOnlineFeaturesUnlocked {
                CheckpointBonusChallenges(requirements: targetStep.requirements)

                PhotoEvidenceChallenge(
                    isAvailable: targetStep.requirements.contains(where: { $0.kind == .photo }),
                    isComplete: targetStep.completedBonusRequirements.contains(.photo),
                    isUploading: isUploadingPhotoEvidence,
                    errorMessage: photoEvidenceError,
                    onPhotoSelected: onPhotoSelected
                )

                InteractiveBonusChallenges(
                    requirements: targetStep.requirements,
                    completedRequirementKinds: targetStep.completedBonusRequirements,
                    onComplete: onCompleteBonusRequirement
                )
            } else if targetStep.requirements.contains(where: { !$0.isRequired }) {
                CheckpointSignInGate(onSignIn: onSignIn)
            }
            
            Text(isWithinCheckInRange ? "You are close enough to check in." : "Move within 40 m to check in.")
                .font(.caption)
                .foregroundStyle(isWithinCheckInRange ? .green : .secondary)

            #if targetEnvironment(simulator)
            Button(action: onMoveToCheckpointForDemo) {
                Label("Demo: move to this checkpoint", systemImage: "location.fill")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.blue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityHint("Moves the simulator location to the current checkpoint")
            #endif

            // Action button: Check In
            Button(action: onCheckIn) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text(isWithinCheckInRange ? "Check In • Reached Checkpoint" : "Get Closer to Check In")
                        .fontWeight(.bold)
                }
                .font(.subheadline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: [Color.orange, Color.green],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(color: Color.orange.opacity(0.3), radius: 6, x: 0, y: 3)
            }
            .disabled(!isWithinCheckInRange)
            .opacity(isWithinCheckInRange ? 1 : 0.55)
        }
        .padding(16)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)
        .padding(.horizontal)
    }
}

struct CheckpointSignInGate: View {
    let onSignIn: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill")
                .foregroundStyle(.orange)
            Text("Log in to unlock photo, quiz and observation bonuses.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Button("Log in", action: onSignIn)
                .font(.caption)
                .fontWeight(.bold)
                .buttonStyle(.bordered)
                .tint(.orange)
        }
        .padding(10)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct PhotoEvidenceChallenge: View {
    let isAvailable: Bool
    let isComplete: Bool
    let isUploading: Bool
    let errorMessage: String?
    let onPhotoSelected: (Data) -> Void

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isShowingCamera = false
    @State private var isShowingCameraUnavailableAlert = false

    var body: some View {
        if isAvailable {
            VStack(alignment: .leading, spacing: 8) {
                if isComplete {
                    Label("Photo evidence uploaded", systemImage: "checkmark.seal.fill")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.green)
                } else {
                    HStack(spacing: 12) {
                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            Label(
                                isUploading ? "Uploading photo..." : "Choose from library",
                                systemImage: "photo.on.rectangle"
                            )
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(.purple)
                        }
                        .disabled(isUploading)

                        Button {
                            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                isShowingCamera = true
                            } else {
                                isShowingCameraUnavailableAlert = true
                            }
                        } label: {
                            Label("Take photo", systemImage: "camera.fill")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.purple)
                        }
                        .disabled(isUploading)
                    }

                    #if targetEnvironment(simulator)
                    Text("Simulator demo: drag a JPG or PNG into the Simulator first, then choose it from the library.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    #endif
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
            }
            .onChange(of: selectedPhoto) { _, newItem in
                guard let newItem else { return }

                Task {
                    if let imageData = try? await newItem.loadTransferable(type: Data.self) {
                        onPhotoSelected(imageData)
                    }
                }
            }
            .sheet(isPresented: $isShowingCamera) {
                CameraPhotoPicker { imageData in
                    onPhotoSelected(imageData)
                }
                .ignoresSafeArea()
            }
            .alert("Camera unavailable", isPresented: $isShowingCameraUnavailableAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Camera capture is available on an iPhone or iPad. For this simulator demo, choose an image from the library instead.")
            }
        }
    }
}

struct CameraPhotoPicker: UIViewControllerRepresentable {
    let onImageCaptured: (Data) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator {
        Coordinator(onImageCaptured: onImageCaptured, dismiss: dismiss)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let onImageCaptured: (Data) -> Void
        private let dismiss: DismissAction

        init(onImageCaptured: @escaping (Data) -> Void, dismiss: DismissAction) {
            self.onImageCaptured = onImageCaptured
            self.dismiss = dismiss
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage,
               let imageData = image.jpegData(compressionQuality: 0.85) {
                onImageCaptured(imageData)
            }
            dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            dismiss()
        }
    }
}

struct InteractiveBonusChallenges: View {
    let requirements: [QuestRequirement]
    let completedRequirementKinds: Set<QuestRequirementKind>
    let onComplete: (QuestRequirementKind, String?) -> Bool

    @State private var quizAnswer = ""
    @State private var isQuizAnswerIncorrect = false

    var body: some View {
        ForEach(requirements.filter { $0.kind == .observation || $0.kind == .quiz }) { requirement in
            if completedRequirementKinds.contains(requirement.kind) {
                Label("\(requirement.title) completed", systemImage: "checkmark.seal.fill")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.green)
            } else if requirement.kind == .observation {
                Button {
                    _ = onComplete(.observation, nil)
                } label: {
                    Label("Confirm observation • +\(requirement.bonusXP) XP", systemImage: "eye.fill")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.purple)
                }
            } else if requirement.kind == .quiz {
                VStack(alignment: .leading, spacing: 6) {
                    if let quizPrompt = requirement.quizPrompt {
                        Text(quizPrompt)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 8) {
                        TextField("Your answer", text: $quizAnswer)
                            .textInputAutocapitalization(.words)
                            .textFieldStyle(.roundedBorder)

                        Button("Submit") {
                            isQuizAnswerIncorrect = !onComplete(.quiz, quizAnswer)
                        }
                        .font(.caption)
                        .fontWeight(.bold)
                        .buttonStyle(.borderedProminent)
                        .tint(.purple)
                    }

                    if isQuizAnswerIncorrect {
                        Text("That answer is not quite right. Try again.")
                            .font(.caption2)
                            .foregroundStyle(.red)
                    }
                }
            }
        }
    }
}

struct CheckpointBonusChallenges: View {
    let requirements: [QuestRequirement]

    private var bonusRequirements: [QuestRequirement] {
        requirements.filter { !$0.isRequired }
    }

    var body: some View {
        if !bonusRequirements.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("BONUS CHALLENGES")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(.purple)

                ForEach(bonusRequirements) { requirement in
                    HStack(spacing: 8) {
                        Image(systemName: requirement.kind.iconName)
                            .foregroundStyle(.purple)
                        Text(requirement.title)
                            .font(.caption)
                            .fontWeight(.semibold)
                        Spacer()
                        Text("+\(requirement.bonusXP) XP")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundStyle(.purple)
                    }
                }
            }
            .padding(10)
            .background(Color.purple.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: - Map Quest Card Preview
struct MapQuestCardPreview: View {
    let quest: Quest
    var liveDistance: String
    var onViewDetail: () -> Void
    var onStartQuest: () -> Void
    var onClose: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(quest.category.rawValue)
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundStyle(.orange)
                        Text("•")
                            .foregroundStyle(.secondary)
                        Text("+\(quest.rewardXP) XP")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundStyle(.green)
                    }
                    Text(quest.title)
                        .font(.headline)
                        .fontWeight(.bold)
                    Text(quest.tagline)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            
            HStack(spacing: 12) {
                Label(quest.durationFormatted, systemImage: "clock")
                Text("•")
                Label(liveDistance, systemImage: "figure.walk")
                Text("•")
                Text(quest.difficulty.rawValue)
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            
            HStack(spacing: 10) {
                Button(action: onViewDetail) {
                    Text("View Details")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                Button(action: onStartQuest) {
                    Text("Start Quest")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.orange)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(16)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)
        .padding(.horizontal)
    }
}

#Preview {
    QuestMapView(appState: AppState())
}
