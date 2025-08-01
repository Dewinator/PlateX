// MARK: - SCHRITT 1: OnboardingView.swift anpassen
// Ersetzen Sie Ihre bestehende OnboardingView.swift mit diesem Code:

import SwiftUI

struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme // 🔄 HINZUFÜGEN
    @StateObject private var onboardingSettings = OnboardingSettings()
    
    @State private var currentStep = 0
    
    private let steps = OnboardingContent.steps
    
    // 🎨 ADAPTIVE Colors hinzufügen
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        ZStack {
            // 🎨 ADAPTIVE Background (statt Color.black)
            colors.background
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Progress Bar
                progressBar
                
                // Content
                content
                
                // Navigation
                navigationSection
            }
        }
    }
    
    private var progressBar: some View {
        VStack(spacing: 20) {
            // Progress Indicators
            HStack(spacing: 12) {
                ForEach(0..<steps.count, id: \.self) { index in
                    Circle()
                        .fill(index <= currentStep ? steps[currentStep].color : colors.borderColor) // 🎨 ADAPTIVE
                        .frame(width: 12, height: 12)
                        .scaleEffect(index == currentStep ? 1.3 : 1.0)
                        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: currentStep)
                }
            }
            .padding(.top, 20)
            
            // Progress Text - 🎨 ADAPTIVE
            Text("\(currentStep + 1) von \(steps.count)")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE (statt .white)
        }
        .padding(.horizontal, 30)
    }
    
    private var content: some View {
        TabView(selection: $currentStep) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                OnboardingStepView(step: step, isActive: index == currentStep, colorScheme: colorScheme) // 🔄 colorScheme weitergeben
                    .tag(index)
            }
        }
        .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
        .animation(.easeInOut(duration: 0.5), value: currentStep)
    }
    
    private var navigationSection: some View {
        HStack(spacing: 20) {
            // Back Button - 🎨 ADAPTIVE
            Button {
                if currentStep > 0 {
                    currentStep -= 1
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.left")
                    Text("Zurück")
                }
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(currentStep == 0 ? colors.secondaryText : colors.primaryText) // 🎨 ADAPTIVE
                .padding(.vertical, 16)
                .padding(.horizontal, 24)
                .background(
                    RoundedRectangle(cornerRadius: 25)
                        .fill(colors.cardBackground) // 🎨 ADAPTIVE
                        .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                        .shadow(color: colors.shadowColor, radius: 4, x: 0, y: 2) // 🎨 ADAPTIVE
                )
            }
            .disabled(currentStep == 0)
            
            Spacer()
            
            // Next/Finish Button
            Button {
                if currentStep < steps.count - 1 {
                    currentStep += 1
                } else {
                    onboardingSettings.completeOnboarding()
                    dismiss()
                }
            } label: {
                HStack(spacing: 8) {
                    Text(currentStep == steps.count - 1 ? "Fertig" : "Weiter")
                    if currentStep < steps.count - 1 {
                        Image(systemName: "chevron.right")
                    } else {
                        Image(systemName: "checkmark")
                    }
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .padding(.vertical, 16)
                .padding(.horizontal, 32)
                .background(
                    RoundedRectangle(cornerRadius: 25)
                        .fill(steps[currentStep].color)
                        .shadow(color: steps[currentStep].color.opacity(0.3), radius: 8, x: 0, y: 4) // 🎨 Verbesserte Schatten
                )
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 40)
    }
}

// MARK: - OnboardingStepView anpassen
struct OnboardingStepView: View {
    let step: OnboardingStep
    let isActive: Bool
    let colorScheme: ColorScheme // 🔄 HINZUFÜGEN
    
    // 🎨 ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // Icon - 🎨 ADAPTIVE
                iconSection
                
                // Content - 🎨 ADAPTIVE
                contentSection
                
                // Tips - 🎨 ADAPTIVE
                tipsSection
            }
            .padding(.horizontal, 30)
            .padding(.vertical, 20)
            .opacity(isActive ? 1.0 : 0.0)
        }
    }
    
    private var iconSection: some View {
        Image(systemName: step.icon)
            .font(.system(size: 80, weight: .light))
            .foregroundColor(colorScheme == .dark ? step.color : colors.coverColor(for: step.color)) // 🎨 ADAPTIVE
            .padding(.top, 20)
            .shadow(
                color: colorScheme == .light ? Color.clear : step.color.opacity(0.3), // 🎨 Schatten nur im Dark Mode
                radius: colorScheme == .light ? 0 : 15,
                x: 0,
                y: 0
            )
    }
    
    private var contentSection: some View {
        VStack(spacing: 20) {
            Text(step.title)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE (statt .white)
                .multilineTextAlignment(.center)
            
            Text(step.description)
                .font(.system(size: 18, weight: .regular))
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE (statt .white.opacity(0.8))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
    }
    
    private var tipsSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Tipps:")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(colorScheme == .dark ? step.color : colors.coverColor(for: step.color)) // 🎨 ADAPTIVE
                
                Spacer()
            }
            
            VStack(spacing: 12) {
                ForEach(Array(step.tips.enumerated()), id: \.offset) { index, tip in
                    tipRow(tip: tip, index: index)
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(colors.cardBackground) // 🎨 ADAPTIVE (statt Color.white.opacity(0.05))
                .stroke(
                    colorScheme == .dark ?
                        step.color.opacity(0.3) :
                        colors.coverColor(for: step.color).opacity(0.5), // 🎨 ADAPTIVE
                    lineWidth: 1
                )
                .shadow(color: colors.shadowColor, radius: 8, x: 0, y: 4) // 🎨 ADAPTIVE Schatten
        )
    }
    
    private func tipRow(tip: String, index: Int) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(index + 1).")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(colorScheme == .dark ? step.color : colors.coverColor(for: step.color)) // 🎨 ADAPTIVE
                .frame(width: 20, alignment: .leading)
            
            Text(tip)
                .font(.system(size: 16, weight: .regular))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE (statt .white.opacity(0.9))
                .multilineTextAlignment(.leading)
            
            Spacer()
        }
    }
}

#Preview("Onboarding Dark") {
    OnboardingView()
        .preferredColorScheme(.dark)
}

#Preview("Onboarding Light") {
    OnboardingView()
        .preferredColorScheme(.light)
}
