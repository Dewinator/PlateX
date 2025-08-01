import SwiftUI

struct InfoPopupView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    let infoType: InfoType
    
    // 🎨 ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    enum InfoType {
        case summary, aiInsights, projectNetwork, productivityRadar
        
        var title: String {
            switch self {
            case .summary:
                return "ÜBERSICHTS-KARTE"
            case .aiInsights:
                return "KI-ANALYSE"
            case .projectNetwork:
                return "PROJEKT-NETZWERK"
            case .productivityRadar:
                return "PRODUKTIVITÄTS-RADAR"
            }
        }
        
        var explanation: InfoContent {
            switch self {
            case .summary:
                return InfoContent(
                    description: "Diese Karte zeigt die wichtigsten Produktivitätskennzahlen auf einen Blick. Sie bietet eine schnelle Einschätzung Ihrer täglichen Leistung.",
                    metrics: [
                        ("Gesamtzeit", "Summe aller Timer-Sessions des gewählten Zeitraums"),
                        ("Effizienz", "4-Faktor-Algorithmus: Qualität, Konsistenz, Zielerreichung, Zeitoptimierung"),
                        ("Ziele", "Anzahl der erreichten Tagesziele basierend auf Ihren Quoten")
                    ],
                    calculation: "Die Effizienz wird durch einen fortschrittlichen Algorithmus berechnet:\n\n• Qualität (25%): Optimale Session-Längen (25-90 Min)\n• Konsistenz (25%): Regelmäßigkeit der Arbeitszeiten\n• Zielerreichung (25%): Erfüllung Ihrer gesetzten Quoten\n• Zeitoptimierung (25%): Arbeit zu produktiven Stunden (9-11, 14-16 Uhr)"
                )
            case .aiInsights:
                return InfoContent(
                    description: "Diese KI-gestützte Analyse erkennt Muster in Ihren Arbeitsgewohnheiten und gibt personalisierte Empfehlungen zur Produktivitätssteigerung.",
                    metrics: [
                        ("KI-Score", "Bewertung von 0-100 basierend auf 4 Hauptfaktoren"),
                        ("Optimale Blöcke", "Empfohlene Session-Länge basierend auf Ihren Daten"),
                        ("Projekt-Performance", "Effizienz-Ranking Ihrer aktiven Projekte")
                    ],
                    calculation: "Der KI-Score berechnet sich aus:\n\n• Konsistenz: Regelmäßigkeit über die Zeit\n• Zielerreichung: Erfüllung gesetzter Ziele\n• Fokusqualität: Bewertung der Session-Längen\n• Work-Life-Balance: Verhältnis Arbeits- zu Ruhezeiten\n\nDie KI lernt aus Ihren Mustern und passt Empfehlungen individuell an."
                )
            case .projectNetwork:
                return InfoContent(
                    description: "Diese Visualisierung zeigt Verbindungen zwischen Ihren Projekten basierend auf zeitlichen Überschneidungen und gemeinsamen Kategorien.",
                    metrics: [
                        ("Knoten", "Jedes Projekt als interaktiver Punkt, Größe = Zeitaufwand"),
                        ("Verbindungen", "Linien zeigen Projektähnlichkeiten, Dicke = Stärke"),
                        ("Netzwerkdichte", "Maß für die Vernetzung Ihrer Projekte (0.0-1.0)")
                    ],
                    calculation: "Verbindungsstärke wird durch Jaccard-Index berechnet:\n\nZeitliche Verbindung:\n• Überschneidung gemeinsamer Arbeitstage\n• Je mehr gemeinsame Tage, desto stärker die Verbindung\n\nKategoriale Verbindung:\n• Ähnlichkeit in verwendeten Kategorien\n• Timer-Funktionen als Ähnlichkeitsmerkmal\n\nDie stärkere Verbindung wird angezeigt."
                )
            case .productivityRadar:
                return InfoContent(
                    description: "Das Produktivitäts-Radar zeigt Ihre aktivsten Arbeitszeiten über 24 Stunden. Jede Linie repräsentiert ein Projekt und visualisiert die stündliche Aktivität.",
                    metrics: [
                        ("24-Stunden-Kreis", "Jede Speiche steht für eine Stunde (12 Uhr oben)"),
                        ("Linien-Dicke", "Zeigt die Intensität der Arbeit zu dieser Zeit"),
                        ("Farben", "Projekt-Farben für einfache Zuordnung"),
                        ("Interaktion", "Tippen auf Segmente für Details")
                    ],
                    calculation: "Berechnung der stündlichen Produktivität:\n\n• Gesamtminuten pro Stunde werden addiert\n• Normalisierung auf höchsten Wert\n• Projekt-Übersicht: Linien mit Datenpunkten\n• Kategorie-Detail: Gefüllte Bereiche\n• Interaktive Auswahl einzelner Stunden\n• Animation beim Laden der Daten"
                )
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 🎨 ADAPTIVE Background statt Color.black
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Content
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            // Header
                            headerSection
                            
                            // Description
                            descriptionSection
                            
                            // Metrics
                            metricsSection
                            
                            // Calculation
                            calculationSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 80)
                        .padding(.bottom, 120)
                    }
                    
                    // Bottom Navigation
                    bottomNavigation
                }
            }
            .navigationBarHidden(true)
        }
    }
    
    // MARK: - ADAPTIVE Header Section
    private var headerSection: some View {
        VStack(spacing: 15) {
            Text(infoType.title)
                .font(.system(size: 24, weight: .black, design: .default))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                .tracking(2.0)
            
            Rectangle()
                .fill(Color.blue)  // Blau bleibt als Akzentfarbe
                .frame(width: 120, height: 2)
            
            Text("ERKLÄRUNG")
                .font(.system(size: 12, weight: .bold, design: .default))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(1.0)
        }
        .padding(.top, 60)
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - ADAPTIVE Description Section
    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("WAS ZEIGT DIESE KARTE?")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            Text(infoType.explanation.description)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.9)
                .lineSpacing(4)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
        )
    }
    
    // MARK: - ADAPTIVE Metrics Section
    private var metricsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("METRIKEN & BEDEUTUNG")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            VStack(spacing: 12) {
                ForEach(Array(infoType.explanation.metrics.enumerated()), id: \.offset) { index, metric in
                    HStack(alignment: .top, spacing: 12) {
                        Circle()
                            .fill(Color.blue)  // Blau bleibt als Akzentfarbe
                            .frame(width: 6, height: 6)
                            .padding(.top, 6)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(metric.0)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.blue)  // Blau als Akzentfarbe
                            
                            Text(metric.1)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                                .lineSpacing(2)
                        }
                        
                        Spacer()
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                .stroke(Color.blue.opacity(0.2), lineWidth: 1)  // Blauer Rahmen
        )
    }
    
    // MARK: - ADAPTIVE Calculation Section
    private var calculationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("BERECHNUNG")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            Text(infoType.explanation.calculation)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.9)
                .lineSpacing(4)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.blue.opacity(colorScheme == .dark ? 0.05 : 0.03))  // 🎨 ADAPTIVE Blauer Hintergrund
                .stroke(Color.blue.opacity(0.3), lineWidth: 1)
        )
    }
    
    // MARK: - ADAPTIVE Bottom Navigation
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            // Subtle separator
            Rectangle()
                .fill(colors.borderColor)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                .frame(height: 1)
            
            // Einzelner zentrierter Button mit fester Breite
            Button {
                dismiss()
            } label: {
                Text("Verstanden")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                    .frame(width: 200) // Feste Breite für zentrierte Buttons
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.green.opacity(colorScheme == .dark ? 0.2 : 0.1))  // 🎨 ADAPTIVE Grün
                            .stroke(Color.green.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)  // 🎨 ADAPTIVE Grün
                    )
            }
            .frame(maxWidth: .infinity) // Zentriert den Button
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.background)  // 🎨 ADAPTIVE statt Color.black
        }
    }
}

struct InfoContent {
    let description: String
    let metrics: [(String, String)]
    let calculation: String
}

#Preview {
    VStack(spacing: 20) {
        Text("Info Popup - Dark Mode")
            .font(.headline)
            .foregroundColor(.white)
        
        InfoPopupView(infoType: .summary)
            .preferredColorScheme(.dark)
            .frame(height: 300)
        
        Text("Info Popup - Light Mode")
            .font(.headline)
            .foregroundColor(.black)
        
        InfoPopupView(infoType: .summary)
            .preferredColorScheme(.light)
            .frame(height: 300)
    }
    .padding()
}
