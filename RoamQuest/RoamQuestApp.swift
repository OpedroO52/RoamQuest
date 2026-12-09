//
//  RoamQuestApp.swift
//  RoamQuest
//
//  Created by Pedro Assunção on 30/10/2026.
//

import SwiftUI
#if DEBUG
import FirebaseAppCheck
#endif
import FirebaseCore
import OnboardingKit

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        #if DEBUG
        // Allows simulator development without an Apple Developer Team ID.
        AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
        #endif
        FirebaseApp.configure()
        return true
    }
}
    
@main
struct RoamQuestApp: App {
    
    //Firebase setup
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onboardingKitLicense(
                    .gumroad(licenseKey: "29F0C50F-3FCB4A4D-ADAD0E3A-E3E53871")
                ) { _ in }
        }
    }
}
