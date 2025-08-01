//
//  ContentView.swift
//  TrackYourLife
//
//  Created by Enrico Becker on 21.07.25.
//

import SwiftUI

// MARK: - BEISPIEL: ContentView mit adaptiven Farben
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme  // 🔄 AUTO DETECTION
    @State private var showingMenu = false
    @State private var dataManager: DataManager?
    @State private var flippedCoverID: String? = nil
    @StateObject private var onboardingSettings = OnboardingSettings()
    
    // Adaptive Colors basierend auf Color Scheme
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let dataManager = dataManager {
                    // Main Picker Content
                    TwoDimensionalPickerView(flippedCoverID: $flippedCoverID)
                        .environment(\.dataManager, dataManager)
                    
                    // Menu Button Area
                    menuButtonArea
                } else {
                    // Loading State - ADAPTIVE
                    VStack(spacing: 20) {
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(colorScheme == .dark ? .white : Color(red: 0.4, green: 0.5, blue: 0.9))
                        Text("App wird geladen...")
                            .font(.headline)
                            .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(colors.background)  // 🎨 ADAPTIVE
                }
            }
            .background(
                       // ADAPTIVE Haupthintergrund
                       colorScheme == .dark ?
                           Color.black.ignoresSafeArea(.all) :
                           Color(red: 0.97, green: 0.98, blue: 0.99).ignoresSafeArea(.all)
                   )
        }
        .onAppear {
            if dataManager == nil {
                dataManager = DataManager(modelContext: modelContext)
            }
            
            // Prüfe ob Onboarding nötig ist
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                if !onboardingSettings.hasCompletedOnboarding {
                    onboardingSettings.startOnboarding()
                }
            }
        }
        .fullScreenCover(isPresented: $showingMenu) {
            if let dataManager = dataManager {
                MenuView().environment(\.dataManager, dataManager)
            }
        }
        .fullScreenCover(isPresented: $onboardingSettings.shouldShowOnboarding) {
            OnboardingView()
                .environmentObject(onboardingSettings)
        }
    }
    
    private var menuButtonArea: some View {
        HStack {
            Spacer()
            
            Button {
                if flippedCoverID != nil {
                    flippedCoverID = nil
                } else {
                    showingMenu = true
                }
            } label: {
                Text(flippedCoverID != nil ? "Schließen" : "Menü")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE Text
                    .frame(width: 120)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 25)
                            .fill(colors.cardBackground)  // 🎨 ADAPTIVE Button-Hintergrund
                            .stroke(colors.borderColor, lineWidth: 2)  // 🎨 ADAPTIVE Border
                            .shadow(
                                color: colors.shadowColor,
                                radius: 8,
                                x: 0,
                                y: 4
                            )  // 🎨 ADAPTIVE Schatten
                    )
            }
            .buttonStyle(PlainButtonStyle())  // 🔧 PLAIN BUTTON STYLE
            .scaleEffect(showingMenu ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: showingMenu)
            .animation(.easeInOut(duration: 0.3), value: flippedCoverID)
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .background(colors.background)  // 🎨 ADAPTIVE Area-Hintergrund
    }
}

#Preview {
    ContentView()
        .preferredColorScheme(.light)
}
