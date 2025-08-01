import SwiftUI
import Foundation
import SwiftData

// MARK: - Enums für Funktionstypen

/// Definiert die drei verschiedenen Zeiterfassungsarten
enum TimerFunction: String, CaseIterable, Codable {
    case timer = "Timer"           // Countdown-Timer
    case stopwatch = "Stoppuhr"    // Aufwärts zählende Stoppuhr
    case timeStamp = "Stempel"     // Ein/Aus Stempel für Arbeitszeiten
    
    var icon: String {
        switch self {
        case .timer: return "timer"
        case .stopwatch: return "stopwatch"
        case .timeStamp: return "clock.badge.checkmark"
        }
    }
    
    var color: Color {
        switch self {
        case .timer: return .blue
        case .stopwatch: return .green
        case .timeStamp: return .orange
        }
    }
}

/// Wochentage für Zeitkontingente
enum Weekday: String, CaseIterable, Codable {
    case monday = "Montag"
    case tuesday = "Dienstag"
    case wednesday = "Mittwoch"
    case thursday = "Donnerstag"
    case friday = "Freitag"
    case saturday = "Samstag"
    case sunday = "Sonntag"
    
    var shortName: String {
        switch self {
        case .monday: return "Mo"
        case .tuesday: return "Di"
        case .wednesday: return "Mi"
        case .thursday: return "Do"
        case .friday: return "Fr"
        case .saturday: return "Sa"
        case .sunday: return "So"
        }
    }
}

// MARK: - Zeitkontingent Model

/// Repräsentiert ein Zeitkontingent für einen bestimmten Wochentag
@Model
class WeeklyQuota {
    var id: UUID
    var weekday: Weekday
    var minutes: Int  // Kontingent in Minuten
    
    init(weekday: Weekday, minutes: Int = 0) {
        self.id = UUID()
        self.weekday = weekday
        self.minutes = minutes
    }
    
    /// Formatierte Anzeige der Zeit (z.B. "2h 30min")
    var formattedTime: String {
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        
        if hours > 0 && remainingMinutes > 0 {
            return "\(hours)h \(remainingMinutes)min"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(remainingMinutes)min"
        }
    }
}

// MARK: - Erweiterte Category

/// Erweiterte Kategorie mit allen neuen Features
@Model
class Category {
    var id: UUID
    var name: String
    var colorHex: String  // Speichere Color als Hex-String
    var timerFunction: TimerFunction  // NEU: Welche Art der Zeiterfassung
    var weeklyQuotas: [WeeklyQuota]   // NEU: Zeitkontingente pro Wochentag
    var sortIndex: Int                // NEU: Persistenter Sortier-Index
    
    init(name: String, color: Color, timerFunction: TimerFunction = .timer, sortIndex: Int = 0) {
        self.id = UUID()
        self.name = name
        self.colorHex = color.toHex()
        self.timerFunction = timerFunction
        self.sortIndex = sortIndex
        // Initialisiere alle Wochentage mit 0 Minuten
        self.weeklyQuotas = Weekday.allCases.map { WeeklyQuota(weekday: $0) }
    }
    
    // Computed property for Color access
    var color: Color {
        get { Color.fromHex(colorHex) }
        set { colorHex = newValue.toHex() }
    }
    
    /// Hilfsfunktion: Kontingent für einen bestimmten Wochentag abrufen
    func getQuota(for weekday: Weekday) -> WeeklyQuota? {
        return weeklyQuotas.first { $0.weekday == weekday }
    }
    
    /// Hilfsfunktion: Kontingent für einen bestimmten Wochentag setzen
    func setQuota(for weekday: Weekday, minutes: Int) {
        if let index = weeklyQuotas.firstIndex(where: { $0.weekday == weekday }) {
            weeklyQuotas[index] = WeeklyQuota(weekday: weekday, minutes: minutes)
        }
    }
}

// MARK: - Erweiterte Project

/// Erweitertes Projekt mit allen neuen Features
@Model
class Project {
    var id: UUID
    var name: String
    var colorHex: String  // Speichere Color als Hex-String
    var categories: [Category]
    var weeklyQuotas: [WeeklyQuota]   // NEU: Zeitkontingente pro Wochentag
    var sortIndex: Int                // NEU: Persistenter Sortier-Index
    
    init(name: String, color: Color, categories: [Category] = [], sortIndex: Int = 0) {
        self.id = UUID()
        self.name = name
        self.colorHex = color.toHex()
        self.categories = categories
        self.sortIndex = sortIndex
        // Initialisiere alle Wochentage mit 0 Minuten
        self.weeklyQuotas = Weekday.allCases.map { WeeklyQuota(weekday: $0) }
    }
    
    // Computed property for Color access
    var color: Color {
        get { Color.fromHex(colorHex) }
        set { colorHex = newValue.toHex() }
    }
    
    /// Hilfsfunktion: Kontingent für einen bestimmten Wochentag abrufen
    func getQuota(for weekday: Weekday) -> WeeklyQuota? {
        return weeklyQuotas.first { $0.weekday == weekday }
    }
    
    /// Hilfsfunktion: Kontingent für einen bestimmten Wochentag setzen
    func setQuota(for weekday: Weekday, minutes: Int) {
        if let index = weeklyQuotas.firstIndex(where: { $0.weekday == weekday }) {
            weeklyQuotas[index] = WeeklyQuota(weekday: weekday, minutes: minutes)
        }
    }
    
    /// Hilfsfunktion: Neue Kategorie hinzufügen
    func addCategory(_ category: Category) {
        categories.append(category)
    }
    
    /// Hilfsfunktion: Kategorie entfernen
    func removeCategory(at index: Int) {
        guard index < categories.count else { return }
        categories.remove(at: index)
    }
}

// MARK: - Zeiterfassung Model

/// Repräsentiert einen einzelnen Zeiteintrag
@Model
class TimeEntry {
    var id: UUID
    var projectId: UUID
    var categoryId: UUID
    var startTime: Date
    var endTime: Date?
    var duration: TimeInterval  // in Sekunden
    var timerFunction: TimerFunction
    var notes: String?
    
    init(projectId: UUID, categoryId: UUID, startTime: Date = Date(), timerFunction: TimerFunction) {
        self.id = UUID()
        self.projectId = projectId
        self.categoryId = categoryId
        self.startTime = startTime
        self.timerFunction = timerFunction
        self.duration = 0
        self.notes = nil
    }
    
    /// Berechnet die Dauer automatisch basierend auf Start- und Endzeit
    func calculateDuration() {
        if let endTime = endTime {
            duration = endTime.timeIntervalSince(startTime)
        }
    }
    
    /// Formatierte Anzeige der Dauer
    var formattedDuration: String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        let seconds = Int(duration) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    /// Prüft ob der Eintrag heute erstellt wurde
    var isToday: Bool {
        Calendar.current.isDate(startTime, inSameDayAs: Date())
    }
    
    /// Gibt den Wochentag zurück
    var weekday: Weekday {
        let calendar = Calendar.current
        let dayOfWeek = calendar.component(.weekday, from: startTime)
        
        // Swift's weekday: 1 = Sonntag, 2 = Montag, etc.
        // Unsere Enum: Montag = 0, Dienstag = 1, etc.
        switch dayOfWeek {
        case 2: return .monday
        case 3: return .tuesday
        case 4: return .wednesday
        case 5: return .thursday
        case 6: return .friday
        case 7: return .saturday
        case 1: return .sunday
        default: return .monday
        }
    }
}

// MARK: - Color Extensions für Hex-Konvertierung

import UIKit

extension Color {
    func toHex() -> String {
        let uiColor = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        
        uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        
        let r = Int(red * 255)
        let g = Int(green * 255)
        let b = Int(blue * 255)
        
        return String(format: "#%02X%02X%02X", r, g, b)
    }
    
    static func fromHex(_ hex: String) -> Color {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        
        var rgb: UInt64 = 0
        
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else {
            return Color.blue // Default fallback
        }
        
        let red = Double((rgb & 0xFF0000) >> 16) / 255.0
        let green = Double((rgb & 0x00FF00) >> 8) / 255.0
        let blue = Double(rgb & 0x0000FF) / 255.0
        
        return Color(.sRGB, red: red, green: green, blue: blue, opacity: 1.0)
    }
}