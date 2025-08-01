import Foundation

// MARK: - Export Configuration Models
struct ExportConfiguration {
    let format: ExportFormat
    let dateRange: DateRange
    let includedCategories: Set<UUID>
    let pdfOptions: PDFExportOptions?
    let excelOptions: ExcelExportOptions? // NEU hinzugefügt
}

// MARK: - Excel Export Options (NEU)
struct ExcelExportOptions {
    var selectedColumns: Set<ExcelColumn> = Set(ExcelColumn.allCases)
    var includeHeaders: Bool = true
    var dateFormat: ExcelDateFormat = .german
    var timeFormat: ExcelTimeFormat = .twentyFourHour
    var separateDateTime: Bool = true
}

// MARK: - Excel Column Enum (NEU)
enum ExcelColumn: String, CaseIterable, Identifiable {
    case date = "Datum"
    case time = "Uhrzeit"
    case category = "Kategorie"
    case duration = "Dauer"
    case timerType = "Timer-Typ"
    case notes = "Notizen"
    case startTime = "Startzeit (komplett)"
    case endTime = "Endzeit"
    
    var id: String { self.rawValue }
    
    var icon: String {
        switch self {
        case .date: return "calendar"
        case .time: return "clock"
        case .category: return "folder"
        case .duration: return "timer"
        case .timerType: return "stopwatch"
        case .notes: return "note.text"
        case .startTime: return "clock.badge.checkmark"
        case .endTime: return "clock.badge.xmark"
        }
    }
    
    var description: String {
        switch self {
        case .date: return "Datum der Zeitaufzeichnung"
        case .time: return "Startzeit der Aufzeichnung"
        case .category: return "Name der Kategorie"
        case .duration: return "Dauer in Minuten"
        case .timerType: return "Art des Timers"
        case .notes: return "Zusätzliche Notizen"
        case .startTime: return "Vollständige Startzeit"
        case .endTime: return "Berechnete Endzeit"
        }
    }
}

// MARK: - Excel Format Enums (NEU)
enum ExcelDateFormat: String, CaseIterable {
    case german = "DD.MM.YYYY"
    case iso = "YYYY-MM-DD"
    case us = "MM/DD/YYYY"
    
    var displayName: String {
        switch self {
        case .german: return "31.12.2023"
        case .iso: return "2023-12-31"
        case .us: return "12/31/2023"
        }
    }
}

enum ExcelTimeFormat: String, CaseIterable {
    case twentyFourHour = "HH:mm"
    case twelveHour = "h:mm a"
    
    var displayName: String {
        switch self {
        case .twentyFourHour: return "14:30"
        case .twelveHour: return "2:30 PM"
        }
    }
}

// MARK: - Bestehende Enums und Structs bleiben unverändert
enum ExportFormat: String, CaseIterable {
    case excel = "Excel (.xlsx)"
    case pdf = "PDF (.pdf)"
    
    var fileExtension: String {
        switch self {
        case .excel: return "xlsx"
        case .pdf: return "pdf"
        }
    }
    
    var icon: String {
        switch self {
        case .excel: return "tablecells"
        case .pdf: return "doc.text"
        }
    }
}

struct DateRange {
    let startDate: Date
    let endDate: Date
    let type: DateRangeType
}

enum DateRangeType: String, CaseIterable {
    case today = "Heute"
    case week = "Diese Woche"
    case month = "Dieser Monat"
    case custom = "Zeitraum wählen"
    
    var icon: String {
        switch self {
        case .today: return "calendar.day.timeline.left"
        case .week: return "calendar.weekofyear"
        case .month: return "calendar.month"
        case .custom: return "calendar.badge.clock"
        }
    }
}

struct PDFExportOptions {
    var includeCharts: Bool = true
    var includeTimeline: Bool = true
    var includeRadarChart: Bool = true
    var includeTable: Bool = true
    var includeSummary: Bool = true
    
    var chartOptions: ChartExportOptions = ChartExportOptions()
    
    var pdfQuality: PDFQuality = .high
    var maxImageSize: CGSize = CGSize(width: 2000, height: 2000)
}

struct ChartExportOptions {
    var timelineHeight: CGFloat = 200
    var radarSize: CGFloat = 250
    var imageQuality: ImageQuality = .high
}

enum ImageQuality: String, CaseIterable {
    case low = "Niedrig"
    case medium = "Mittel"
    case high = "Hoch"
    
    var scale: CGFloat {
        switch self {
        case .low: return 1.0
        case .medium: return 2.0
        case .high: return 3.0
        }
    }
}

enum PDFQuality: String, CaseIterable {
    case low = "Niedrig (schnell)"
    case medium = "Mittel (ausgewogen)"
    case high = "Hoch (beste Qualität)"
    
    var imageScale: CGFloat {
        switch self {
        case .low: return 1.0
        case .medium: return 2.0
        case .high: return 3.0
        }
    }
}
