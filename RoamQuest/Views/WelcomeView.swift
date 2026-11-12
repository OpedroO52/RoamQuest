//
//  WelcomeView.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import SwiftUI

struct WelcomeView: View {
    @Bindable var appState: AppState
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.15, blue: 0.28),
                    Color(red: 0.04, green: 0.08, blue: 0.16)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            MapGridBackground(spacing: 34, color: .white.opacity(0.08))
                .ignoresSafeArea()
            
            // Decorative background glow
            Circle()
                .fill(Color.orange.opacity(0.12))
                .frame(width: 340, height: 340)
                .blur(radius: 60)
                .offset(x: -120, y: -200)
            
            Circle()
                .fill(Color.blue.opacity(0.15))
                .frame(width: 300, height: 300)
                .blur(radius: 60)
                .offset(x: 140, y: 180)
            
            VStack(spacing: 0) {
                Spacer()
                
                // Logo & Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.orange, Color.pink],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 104, height: 104)
                        .shadow(color: Color.orange.opacity(0.4), radius: 24, x: 0, y: 12)

                    MapGridBackground(spacing: 15, color: .white.opacity(0.34))
                        .frame(width: 104, height: 104)
                        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                    
                    Image(systemName: "location.north.circle.fill")
                        .font(.system(size: 54, weight: .bold))
                        .foregroundStyle(.white)
                }
                .padding(.bottom, 24)
                
                // App Title & Subtitle
                Text("RoamQuest")
                    .font(.system(size: 38, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.bottom, 8)
                
                Text("AI-Powered Travel Discovery &\nGamified City Quests")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
                    .padding(.bottom, 16)
                
                // Destination Badge
                HStack(spacing: 6) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text("Lisbon, Portugal")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
                
                Spacer()
                
                // 2 Navigation Action Buttons
                VStack(spacing: 16) {
                    // Button 1: Explore Quests
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            appState.enterApp(to: .quests)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "compass.drawing")
                                .font(.headline)
                            Text("Explore Quests")
                                .font(.headline)
                                .fontWeight(.bold)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .frame(height: 56)
                        .background(
                            LinearGradient(
                                colors: [Color.orange, Color(red: 0.95, green: 0.45, blue: 0.15)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: Color.orange.opacity(0.35), radius: 12, x: 0, y: 6)
                    }
                    
                    // Button 2: Direct Map Access
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            appState.enterApp(to: .map)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "map.fill")
                                .font(.headline)
                            Text("Open City Map")
                                .font(.headline)
                                .fontWeight(.bold)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .frame(height: 56)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                        )
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 48)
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
