# RoamQuest

RoamQuest is a native iOS city-exploration app built with SwiftUI. It creates short, AI-powered walking quests around a selected location, validates checkpoints with Apple Maps, and turns exploration into a progression experience with XP, optional challenges, saved quests, and community features.

## Features

- AI quest generation through OpenRouter: creates three quest choices at a time, each with 2–5 checkpoints.
- Apple Maps validation: checkpoints must match real places and have practical walking routes.
- MapKit routes, place search, live location, and location-validated check-ins.
- Saved quests, active-quest progress, XP, achievements, history, and local persistence.
- Optional checkpoint challenges: photo evidence, observation, and quiz bonuses.
- Guest mode and Firebase email/password accounts.
- Account-scoped local progress: guest data and each signed-in account keep separate progress on the device.
- Firebase community catalogue for generated quests, ratings, issue reports, leaderboard, and shared photo evidence.
- Onboarding flow explaining the core experience before the first session.

## Technologies

- Swift and SwiftUI
- MapKit and Core Location
- Firebase Authentication, Cloud Firestore, Cloud Storage, and App Check
- OpenRouter API for quest generation
- OnboardingKit

## Requirements

- Xcode compatible with the project's iOS deployment target (currently iOS 27).
- An iOS Simulator or iPhone/iPad. Camera capture requires a physical device; photo-library upload also works in the Simulator.
- A Firebase project configured with this app's `GoogleService-Info.plist`.
- An OpenRouter API key for AI quest generation.

## Run the project

1. Open `RoamQuest.xcodeproj` in Xcode.
2. Wait for the Swift Package dependencies to resolve.
3. Ensure `GoogleService-Info.plist` is included in the `RoamQuest` target.
4. Select an iOS Simulator or a connected device and run the `RoamQuest` scheme.
5. Accept location permission, or choose a demonstration destination using the location selector.
6. On first launch, complete onboarding and either continue as a guest or create/sign in to an account.

## OpenRouter setup

The OpenRouter key is never included in this repository.

1. Run the app and tap the sparkle button in the quest search bar.
2. When prompted, paste an OpenRouter API key in the in-app setup screen.
3. The key is stored locally on that device through `UserDefaults` for this academic prototype.

Alternatively, add `OPENROUTER_API_KEY` as an environment variable in the Xcode Run scheme.

## Firebase setup

The Firebase project must have the following services enabled:

- **Authentication**: Email/Password and Anonymous sign-in.
- **Cloud Firestore**: use the named database `roam-quest`.
- **Cloud Storage**: required for photo evidence uploads.
- **App Check**: the Debug provider is configured automatically for Debug builds. Register the debug token printed in the Xcode console when required by Firebase.

Firestore and Storage rules are supplied in:

- `firebase/firestore.rules`
- `firebase/storage.rules`

Deploy these rules through Firebase Console or Firebase CLI before demonstrating online features. Do not leave Firestore or Storage in test mode.

## Demonstration flow

1. Open the app and complete onboarding.
2. Continue as guest and generate three nearby quests.
3. Save one quest, open it, and start it on the map.
4. Use the simulator checkpoint demo controls or move through checkpoints with a device location.
5. Sign in to unlock ratings, reports, leaderboard, and bonus photo/quiz/observation challenges.
6. Upload a photo from the library, or take one with the camera on a physical device.

## Notes

- The app deliberately starts without built-in runtime quests. Quests are generated with AI or loaded from the shared Firebase catalogue.
- AI output can occasionally fail validation if a free model returns an unknown place or inconsistent coordinates; the app retries generation and only accepts Apple Maps-verified places with practical walking routes.
- This is an academic project. API keys should not be embedded in source code for a production application.
