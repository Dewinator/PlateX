import SwiftUI

struct MenuView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) private var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme // 🔄 AUTO DETECTION
    @State private var showingProjectManagement = false
    @State private var showingStatistics = false
    @State private var showingOnboarding = false
    @State private var showingQuickHelp = false
    
    // Adaptive Colors basierend auf Color Scheme
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // ADAPTIVE Background
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 30) {
                    // Header
                    headerSection
                    
                    Spacer()
                    
                    // Menu Items
                    menuItems
                    
                    Spacer()
                    
                    // Close Button
                    closeButton
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
                .padding(.bottom, 40)
            }
        }
        .fullScreenCover(isPresented: $showingProjectManagement) {
            ProjectManagementView()
        }
        .fullScreenCover(isPresented: $showingStatistics) {
            MobileStatisticsView()
        }
        .fullScreenCover(isPresented: $showingOnboarding) {
            OnboardingView()
        }
        .fullScreenCover(isPresented: $showingQuickHelp) {
            OnboardingQuickView()
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 15) {
            //TODO: Hier das App Logo einfügen
            Text("TrackYourLife")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
            
            Text("Zeiterfassung & Projektmanagement")
                .font(.subheadline)
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                .multilineTextAlignment(.center)
        }
    }
    
    private var menuItems: some View {
        VStack(spacing: 25) {
            menuButton(
                title: "Projekte verwalten",
                subtitle: "Projekte und Kategorien bearbeiten",
                icon: "folder.fill",
                color: colors.coverColor(for: .blue) // 🎨 ADAPTIVE Pastell/Original
            ) {
                showingProjectManagement = true
            }
            
            menuButton(
                title: "Statistiken",
                subtitle: "Zeitauswertung und Reports",
                icon: "chart.bar.fill",
                color: colors.coverColor(for: .orange) // 🎨 ADAPTIVE
            ) {
                showingStatistics = true
            }
            
            menuButton(
                title: "App-Tutorial",
                subtitle: "Vollständige Einführung in alle Funktionen",
                icon: "play.circle.fill",
                color: colors.coverColor(for: .cyan) // 🎨 ADAPTIVE
            ) {
                showingOnboarding = true
            }
            
            menuButton(
                title: "Schnell-Hilfe",
                subtitle: "Kompakte Übersicht und Tipps",
                icon: "questionmark.circle.fill",
                color: colors.coverColor(for: .green) // 🎨 ADAPTIVE
            ) {
                showingQuickHelp = true
            }
            
         /*   menuButton(
                title: "Einstellungen",
                subtitle: "App-Konfiguration",
                icon: "gear.circle.fill",
                color: colors.coverColor(for: .purple) // 🎨 ADAPTIVE
            ) {
                // TODO: Implement Settings view
                dismiss()
            }*/
        }
    }
    
    private func menuButton(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
        } label: {
            HStack(spacing: 20) {
                // Icon mit ADAPTIVE Styling
                Image(systemName: icon)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .frame(width: 50, height: 50)
                    .background(
                        Circle()
                            .fill(colors.cardBackground) // 🎨 ADAPTIVE
                            .stroke(colors.borderColor, lineWidth: 2) // 🎨 ADAPTIVE
                            .shadow(color: colors.shadowColor, radius: 4, x: 0, y: 2) // 🎨 ADAPTIVE
                    )
                
                // Text Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                        .multilineTextAlignment(.leading)
                }
                
               Spacer()
                
             
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(color) // ADAPTIVE Pastell/Original Farbe
                    .stroke(colors.borderColor, lineWidth: 2) // 🎨 ADAPTIVE Border
                    .shadow(color: colors.shadowColor, radius: 8, x: 0, y: 4) // 🎨 ADAPTIVE Schatten
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var closeButton: some View {
        HStack {
            
            
            Button {
                dismiss()
            } label: {
                Text("Schließen")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .frame(width: 120)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 25)
                            .fill(colors.cardBackground) // 🎨 ADAPTIVE
                            .stroke(colors.borderColor, lineWidth: 2) // 🎨 ADAPTIVE
                            .shadow(color: colors.shadowColor, radius: 8, x: 0, y: 4) // 🎨 ADAPTIVE
                    )
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
}

#Preview {
    MenuView()
}
