import SwiftUI
import Foundation

// MARK: - Onboarding Data Models

struct OnboardingStep {
    let id = UUID()
    let title: String
    let description: String
    let icon: String
    let color: Color
    let interactionType: OnboardingInteractionType
    let targetView: String?
    let tips: [String]
}

enum OnboardingInteractionType {
    case welcome
    case overview
    case interaction
    case tutorial
    case completion
}

// MARK: - Onboarding Content

struct OnboardingContent {
    static let steps: [OnboardingStep] = [
        // Willkommen
        OnboardingStep(
            title: "Willkommen bei TrackYourLife",
            description: "Ihre persönliche Zeiterfassungs-App für bessere Produktivität und Projektmanagement.",
            icon: "clock.fill",
            color: .blue,
            interactionType: .welcome,
            targetView: nil,
            tips: [
                "Erfassen Sie Ihre Zeit in Echtzeit",
                "Organisieren Sie Projekte und Kategorien",
                "Analysieren Sie Ihre Produktivität"
            ]
        ),
        
        // Hauptansicht
        OnboardingStep(
            title: "Die Hauptansicht",
            description: "Hier finden Sie alle Ihre Projekte übersichtlich dargestellt. Jede Karte repräsentiert ein Projekt mit seinen Kategorien.",
            icon: "square.grid.2x2.fill",
            color: .green,
            interactionType: .overview,
            targetView: "main",
            tips: [
                "Tippen Sie auf ein Projekt-Cover, um es zu öffnen",
                "Scrollen Sie horizontal und vertikal durch Ihre Projekte",
                "Die Farben helfen bei der schnellen Identifikation"
            ]
        ),
        
        // Projekt-Cover
        OnboardingStep(
            title: "Projekt-Cover & Kategorien",
            description: "Wenn Sie ein Projekt-Cover antippen, öffnet sich die Ansicht mit allen verfügbaren Kategorien für die Zeiterfassung.",
            icon: "folder.fill",
            color: .orange,
            interactionType: .interaction,
            targetView: "project",
            tips: [
                "Tippen Sie auf eine Kategorie, um die Zeiterfassung zu starten",
                "Jede Kategorie hat ihre eigene Farbe und ihren Timer-Typ",
                "Timer, Stoppuhr oder Zeitstempel - je nach Kategorie"
            ]
        ),
        
        // Zeiterfassung
        OnboardingStep(
            title: "Zeiterfassung",
            description: "TrackYourLife bietet drei verschiedene Arten der Zeiterfassung: Timer (Countdown), Stoppuhr (Aufwärts) und Zeitstempel (Ein/Aus).",
            icon: "timer.circle.fill",
            color: .red,
            interactionType: .tutorial,
            targetView: "timer",
            tips: [
                "Timer: Setzen Sie eine gewünschte Arbeitszeit",
                "Stoppuhr: Messen Sie die tatsächlich benötigte Zeit",
                "Zeitstempel: Erfassen Sie Start- und Endzeiten"
            ]
        ),
        
        // Menü & Navigation
        OnboardingStep(
            title: "Menü & Funktionen",
            description: "Über den Menü-Button erreichen Sie alle wichtigen Funktionen: Projektverwaltung, Statistiken und Einstellungen.",
            icon: "line.horizontal.3.circle.fill",
            color: .purple,
            interactionType: .overview,
            targetView: "menu",
            tips: [
                "Projekte verwalten: Neue Projekte und Kategorien erstellen",
                "Statistiken: Detaillierte Auswertungen Ihrer Zeiten",
                "Onboarding: Wiederholen Sie diese Einführung jederzeit"
            ]
        ),
        
        // Statistiken
        OnboardingStep(
            title: "Statistiken & Auswertungen",
            description: "Analysieren Sie Ihre Produktivität mit detaillierten Charts, Radar-Diagrammen und Zeitauswertungen.",
            icon: "chart.bar.fill",
            color: .cyan,
            interactionType: .overview,
            targetView: "statistics",
            tips: [
                "Radar-Chart zeigt Ihre Aktivitätsmuster über den Tag",
                "Timeline-View visualisiert Ihre Arbeitszeiten",
                "Exportieren Sie Berichte als PDF oder Excel"
            ]
        ),
        
        // Projektverwaltung
        OnboardingStep(
            title: "Projekte & Kategorien verwalten",
            description: "Erstellen und organisieren Sie Ihre Projekte und Kategorien. Passen Sie Farben, Timer-Typen und Eigenschaften an.",
            icon: "folder.badge.plus",
            color: .indigo,
            interactionType: .tutorial,
            targetView: "management",
            tips: [
                "Neue Projekte: Definieren Sie Namen und Farben",
                "Kategorien hinzufügen: Wählen Sie Timer-Typ und Eigenschaften",
                "Bearbeiten: Ändern Sie bestehende Einstellungen jederzeit"
            ]
        ),
        
        // Abschluss
        OnboardingStep(
            title: "Bereit zum Starten!",
            description: "Sie kennen jetzt alle wichtigen Funktionen von TrackYourLife. Beginnen Sie mit der Zeiterfassung und steigern Sie Ihre Produktivität!",
            icon: "checkmark.circle.fill",
            color: .green,
            interactionType: .completion,
            targetView: nil,
            tips: [
                "Erstellen Sie Ihr erstes Projekt",
                "Definieren Sie passende Kategorien",
                "Beginnen Sie mit der Zeiterfassung",
                "Analysieren Sie regelmäßig Ihre Produktivität"
            ]
        )
    ]
}

// MARK: - Onboarding Settings

class OnboardingSettings: ObservableObject {
    @Published var hasCompletedOnboarding: Bool {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: "hasCompletedOnboarding")
        }
    }
    
    @Published var shouldShowOnboarding: Bool = false
    
    init() {
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    }
    
    func startOnboarding() {
        shouldShowOnboarding = true
    }
    
    func completeOnboarding() {
        hasCompletedOnboarding = true
        shouldShowOnboarding = false
    }
    
    func resetOnboarding() {
        hasCompletedOnboarding = false
        shouldShowOnboarding = true
    }
}