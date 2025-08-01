import SwiftUI

struct WelcomeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showingOnboarding = false
    
    var body: some View {
        ZStack {
            // Background
            Color.black.ignoresSafeArea(.all)
            
            VStack(spacing: 40) {
                Spacer()
                
                // App Icon/Logo
                logoSection
                
                // Welcome Text
                welcomeText
                
                Spacer()
                
                // Action Buttons
                actionButtons
            }
            .padding(.horizontal, 30)
            .padding(.bottom, 50)
        }
        .fullScreenCover(isPresented: $showingOnboarding) {
            OnboardingView()
        }
    }
    
    private var logoSection: some View {
        VStack(spacing: 20) {
            ZStack {
                // Background Circle
                Circle()
                    .fill(Color.blue.opacity(0.3))
                    .frame(width: 120, height: 120)
                
                // Clock Icon
                Image(systemName: "clock.fill")
                    .font(.system(size: 50, weight: .light))
                    .foregroundColor(.white)
            }
            
            Text("TrackYourLife")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.white)
        }
    }
    
    private var welcomeText: some View {
        VStack(spacing: 16) {
            Text("Willkommen!")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)
            
            Text("Steigern Sie Ihre Produktivität mit professioneller Zeiterfassung und detaillierten Analysen.")
                .font(.system(size: 18, weight: .regular))
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
    }
    
    private var actionButtons: some View {
        VStack(spacing: 16) {
            // Tutorial starten
            Button {
                showingOnboarding = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 20))
                    
                    Text("Tutorial starten")
                        .font(.system(size: 18, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 30)
                        .fill(.blue)
                )
                .cornerRadius(30)
            }
            
            // Direkt starten
            Button {
                dismiss()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.right.circle")
                        .font(.system(size: 20))
                    
                    Text("Direkt loslegen")
                        .font(.system(size: 18, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(Color.white.opacity(0.4), lineWidth: 2)
                        .background(
                            RoundedRectangle(cornerRadius: 30)
                                .fill(Color.white.opacity(0.1))
                        )
                )
            }
            
            // Skip Text
            Button {
                dismiss()
            } label: {
                Text("Tutorial später anzeigen")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
                    .underline()
            }
            .padding(.top, 10)
        }
    }
    
}

#Preview {
    WelcomeView()
        .preferredColorScheme(.dark)
}