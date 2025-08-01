// MARK: - Verbesserte OnboardingQuickView mit kompakterem Layout
import SwiftUI

struct OnboardingQuickView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedCategory: OnboardingCategory = .basics
    
    // ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    enum OnboardingCategory: String, CaseIterable {
        case basics = "Grundlagen"
        case timeTracking = "Zeiterfassung"
        case projects = "Projekte"
        case statistics = "Statistiken"
        case tips = "Tipps & Tricks"
        
        var icon: String {
            switch self {
            case .basics: return "house.fill"
            case .timeTracking: return "timer.circle.fill"
            case .projects: return "folder.fill"
            case .statistics: return "chart.bar.fill"
            case .tips: return "lightbulb.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .basics: return .blue
            case .timeTracking: return .green
            case .projects: return .orange
            case .statistics: return .purple
            case .tips: return .yellow
            }
        }
        
        var quickTips: [String] {
            switch self {
            case .basics:
                return [
                    "Tippen Sie auf ein Projekt-Cover zum Öffnen",
                    "Verwenden Sie das Menü für erweiterte Funktionen",
                    "Scrollen Sie durch Ihre Projekte"
                ]
            case .timeTracking:
                return [
                    "Timer: Countdown für geplante Arbeitszeit",
                    "Stoppuhr: Messen der tatsächlichen Zeit",
                    "Zeitstempel: Ein/Aus für Arbeitszeiten"
                ]
            case .projects:
                return [
                    "Organisieren Sie Arbeit in Projekten",
                    "Erstellen Sie passende Kategorien",
                    "Wählen Sie Farben zur Identifikation"
                ]
            case .statistics:
                return [
                    "Radar-Chart zeigt Ihre Aktivitätsmuster",
                    "Exportieren Sie Berichte als PDF/Excel",
                    "Analysieren Sie Ihre Produktivität"
                ]
            case .tips:
                return [
                    "Nutzen Sie konsistente Kategorien",
                    "Planen Sie regelmäßige Auswertungen",
                    "Experimentieren Sie mit verschiedenen Timer-Arten"
                ]
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // ADAPTIVE Background
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Kompakter Header - OHNE dismiss Button
                    compactHeaderSection
                    
                    // Category Picker - ADAPTIVE
                    categoryPicker
                    
                    // Content - ADAPTIVE
                    contentSection
                    
                    // Kompakte Actions nebeneinander - ADAPTIVE
                    compactActionSection
                }
            }
        }
    }
    
    // 🔄 KOMPAKTER Header ohne dismiss Button
    private var compactHeaderSection: some View {
        VStack(spacing: 8) { // Reduziert von 16 auf 8
            Text("Schnell-Hilfe")
                .font(.system(size: 24, weight: .bold)) // Leicht größer für bessere Proportion
                .foregroundColor(colors.primaryText)
            
            Text("Lernen Sie TrackYourLife kennen")
                .font(.system(size: 15, weight: .medium)) // Leicht kleiner
                .foregroundColor(colors.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.top, 20) // Reduziert von 60 auf 20
        .padding(.bottom, 12) // Reduziert von 20 auf 12
        .background(colors.cardBackground)
    }
    
    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(OnboardingCategory.allCases, id: \.self) { category in
                    categoryButton(category)
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 16) // Reduziert von 20 auf 16
        .background(colors.cardBackground)
    }
    
    private func categoryButton(_ category: OnboardingCategory) -> some View {
        Button {
            selectedCategory = category
        } label: {
            VStack(spacing: 6) { // Reduziert von 8 auf 6
                Image(systemName: category.icon)
                    .font(.system(size: 20, weight: .medium)) // Reduziert von 24 auf 20
                    .foregroundColor(
                        selectedCategory == category ?
                            .white :
                            (colorScheme == .dark ? category.color : colors.coverColor(for: category.color))
                    )
                
                Text(category.rawValue)
                    .font(.system(size: 11, weight: .semibold)) // Reduziert von 12 auf 11
                    .foregroundColor(
                        selectedCategory == category ?
                            .white :
                            (colorScheme == .dark ? colors.primaryText : colors.secondaryText)
                    )
            }
            .padding(.vertical, 12) // Reduziert von 16 auf 12
            .padding(.horizontal, 16) // Reduziert von 20 auf 16
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        selectedCategory == category ?
                            (colorScheme == .dark ? category.color : colors.coverColor(for: category.color)) :
                            colors.cardBackground
                    )
                    .stroke(
                        selectedCategory == category ?
                            Color.clear :
                            colors.borderColor,
                        lineWidth: 1
                    )
                    .shadow(
                        color: selectedCategory == category ? colors.shadowColor : Color.clear,
                        radius: selectedCategory == category ? 6 : 0,
                        x: 0,
                        y: selectedCategory == category ? 3 : 0
                    )
            )
        }
    }
    
    private var contentSection: some View {
        ScrollView {
            VStack(spacing: 16) { // Reduziert von 20 auf 16
                // Icon und Titel - ADAPTIVE - kompakter
                VStack(spacing: 12) { // Reduziert von 16 auf 12
                    Image(systemName: selectedCategory.icon)
                        .font(.system(size: 40, weight: .light)) // Reduziert von 50 auf 40
                        .foregroundColor(colorScheme == .dark ? selectedCategory.color : colors.coverColor(for: selectedCategory.color))
                        .shadow(
                            color: colorScheme == .light ? Color.clear : selectedCategory.color.opacity(0.3),
                            radius: colorScheme == .light ? 0 : 10,
                            x: 0,
                            y: 0
                        )
                    
                    Text(selectedCategory.rawValue)
                        .font(.system(size: 20, weight: .bold)) // Reduziert von 24 auf 20
                        .foregroundColor(colors.primaryText)
                }
                
                // Quick Tips - ADAPTIVE - kompakter
                VStack(spacing: 12) { // Reduziert von 16 auf 12
                    ForEach(Array(selectedCategory.quickTips.enumerated()), id: \.offset) { index, tip in
                        quickTipRow(tip: tip, index: index)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16) // Reduziert von 20 auf 16
        }
        .background(colors.background)
    }
    
    private func quickTipRow(tip: String, index: Int) -> some View {
        HStack(alignment: .top, spacing: 12) { // Reduziert von 16 auf 12
            ZStack {
                Circle()
                    .fill(colorScheme == .dark ? selectedCategory.color : colors.coverColor(for: selectedCategory.color))
                    .frame(width: 24, height: 24) // Reduziert von 28 auf 24
                
                Text("\(index + 1)")
                    .font(.system(size: 12, weight: .bold)) // Reduziert von 14 auf 12
                    .foregroundColor(.white)
            }
            
            Text(tip)
                .font(.system(size: 15, weight: .medium)) // Reduziert von 16 auf 15
                .foregroundColor(colors.primaryText)
                .multilineTextAlignment(.leading)
            
            Spacer()
        }
        .padding(14) // Reduziert von 16 auf 14
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)
                .stroke(
                    colorScheme == .dark ?
                        selectedCategory.color.opacity(0.2) :
                        colors.coverColor(for: selectedCategory.color).opacity(0.3),
                    lineWidth: 1
                )
                .shadow(color: colors.shadowColor, radius: 4, x: 0, y: 2)
        )
    }
    
    // 🔄 KOMPAKTE Actions - Buttons nebeneinander mit gleichen Proportionen
    private var compactActionSection: some View {
        HStack(spacing: 16) { // Buttons nebeneinander mit 16pt Abstand
            // Tutorial Button - ohne Icon, gleiche Proportionen
            Button {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    // Hier könnte man das vollständige Onboarding triggern
                }
            } label: {
                Text("Vollständiges Tutorial")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity) // Gleiche Breite wie der andere Button
                    .padding(.vertical, 14)
                    .padding(.horizontal, 20)
                    .background(
                        RoundedRectangle(cornerRadius: 25)
                            .fill(
                                LinearGradient(
                                    colors: [selectedCategory.color, selectedCategory.color.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(color: selectedCategory.color.opacity(0.3), radius: 8, x: 0, y: 4)
                    )
            }
            
            // Schließen Button - gleiche Proportionen
            Button {
                dismiss()
            } label: {
                Text("Schließen")
                    .font(.system(size: 15, weight: .semibold)) // Gleiche Schriftdicke
                    .foregroundColor(colors.secondaryText)
                    .frame(maxWidth: .infinity) // Gleiche Breite wie der andere Button
                    .padding(.vertical, 14)
                    .padding(.horizontal, 20) // Gleiche horizontale Padding
                    .background(
                        RoundedRectangle(cornerRadius: 25)
                            .fill(colors.cardBackground)
                            .stroke(colors.borderColor, lineWidth: 1)
                            .shadow(color: colors.shadowColor, radius: 4, x: 0, y: 2)
                    )
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 30)
        .padding(.top, 16)
        .background(colors.cardBackground)
    }
}

#Preview("Quick Help Dark Compact") {
    OnboardingQuickView()
        .preferredColorScheme(.dark)
}

#Preview("Quick Help Light Compact") {
    OnboardingQuickView()
        .preferredColorScheme(.light)
}
