# Export-Feature Implementierungsanleitung

## 1. Datenmodelle erstellen

### ExportConfiguration.swift
```swift
import Foundation

// MARK: - Export Configuration Models
struct ExportConfiguration {
    let format: ExportFormat
    let dateRange: DateRange
    let includedCategories: Set<UUID>
    let pdfOptions: PDFExportOptions?
}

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
```

## 2. Export-View erstellen

### ExportConfigurationView.swift
```swift
import SwiftUI

struct ExportConfigurationView: View {
    let project: Project
    let availableEntries: [TimeEntry]
    let onExport: (ExportConfiguration) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var selectedFormat: ExportFormat = .excel
    @State private var selectedDateRange: DateRangeType = .month
    @State private var customStartDate = Date()
    @State private var customEndDate = Date()
    @State private var selectedCategories: Set<UUID> = []
    @State private var pdfOptions = PDFExportOptions()
    @State private var showingCustomDatePicker = false
    @State private var isExporting = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Header
                    headerSection
                    
                    // Content
                    ScrollView {
                        VStack(spacing: 24) {
                            formatSelectionSection
                            dateRangeSection
                            categorySelectionSection
                            
                            if selectedFormat == .pdf {
                                pdfOptionsSection
                            }
                            
                            exportPreviewSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 120)
                    }
                    
                    // Bottom Navigation
                    bottomNavigation
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            setupInitialValues()
        }
        .sheet(isPresented: $showingCustomDatePicker) {
            CustomDateRangeView(
                startDate: $customStartDate,
                endDate: $customEndDate,
                onApply: {
                    selectedDateRange = .custom
                }
            )
        }
    }
    
    // MARK: - View Components
    private var headerSection: some View {
        VStack(spacing: 15) {
            Text("EXPORT KONFIGURATION")
                .font(.system(size: 20, weight: .black))
                .foregroundColor(.white)
                .tracking(1.5)
                .padding(.top, 60)
            
            Rectangle()
                .fill(project.color)
                .frame(width: 120, height: 2)
            
            Text(project.name.uppercased())
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.6))
                .tracking(1.0)
        }
        .padding(.bottom, 20)
    }
    
    // Weitere View-Komponenten folgen...
}
```

## 3. Export-Service erstellen

### ExportService.swift
```swift
import Foundation
import PDFKit

class ExportService: ObservableObject {
    @Published var isExporting = false
    @Published var exportProgress: Double = 0.0
    
    func exportData(
        entries: [TimeEntry],
        project: Project,
        configuration: ExportConfiguration
    ) async throws -> URL {
        
        await MainActor.run {
            isExporting = true
            exportProgress = 0.0
        }
        
        switch configuration.format {
        case .excel:
            return try await exportToExcel(entries: entries, project: project, configuration: configuration)
        case .pdf:
            return try await exportToPDF(entries: entries, project: project, configuration: configuration)
        }
    }
    
    // MARK: - Excel Export
    private func exportToExcel(
        entries: [TimeEntry],
        project: Project,
        configuration: ExportConfiguration
    ) async throws -> URL {
        
        await updateProgress(0.2)
        
        // Excel-Export Implementierung
        let filteredEntries = filterEntries(entries, configuration: configuration)
        
        await updateProgress(0.5)
        
        // Erstelle Excel-Datei mit SheetJS
        let excelData = try createExcelData(entries: filteredEntries, project: project)
        
        await updateProgress(0.8)
        
        let fileName = "Export_\(project.name)_\(Date().formatted(.iso8601.year().month().day())).xlsx"
        let fileURL = try saveFile(data: excelData, fileName: fileName)
        
        await updateProgress(1.0)
        await MainActor.run { isExporting = false }
        
        return fileURL
    }
    
    // MARK: - PDF Export
    private func exportToPDF(
        entries: [TimeEntry],
        project: Project,
        configuration: ExportConfiguration
    ) async throws -> URL {
        
        guard let pdfOptions = configuration.pdfOptions else {
            throw ExportError.invalidConfiguration
        }
        
        await updateProgress(0.1)
        
        let filteredEntries = filterEntries(entries, configuration: configuration)
        
        await updateProgress(0.3)
        
        // Erstelle PDF mit SwiftUI Views
        let pdfData = try await createPDFData(
            entries: filteredEntries,
            project: project,
            options: pdfOptions
        )
        
        await updateProgress(0.8)
        
        let fileName = "Export_\(project.name)_\(Date().formatted(.iso8601.year().month().day())).pdf"
        let fileURL = try saveFile(data: pdfData, fileName: fileName)
        
        await updateProgress(1.0)
        await MainActor.run { isExporting = false }
        
        return fileURL
    }
}

enum ExportError: LocalizedError {
    case invalidConfiguration
    case fileCreationFailed
    case insufficientData
    
    var errorDescription: String? {
        switch self {
        case .invalidConfiguration:
            return "Ungültige Export-Konfiguration"
        case .fileCreationFailed:
            return "Datei konnte nicht erstellt werden"
        case .insufficientData:
            return "Nicht genügend Daten für Export"
        }
    }
}
```

## 4. PDF-Rendering mit SwiftUI

### PDFRenderer.swift
```swift
import SwiftUI
import PDFKit

@MainActor
class PDFRenderer {
    
    static func createPDF(
        entries: [TimeEntry],
        project: Project,
        options: PDFExportOptions
    ) async throws -> Data {
        
        let pdfView = PDFExportContentView(
            entries: entries,
            project: project,
            options: options
        )
        
        let renderer = ImageRenderer(content: pdfView)
        renderer.scale = options.chartOptions.imageQuality.scale
        
        // Konvertiere zu PDF
        let pdfData = try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let pdfDocument = PDFDocument()
                    
                    // Erstelle PDF-Seiten
                    if let cgImage = renderer.cgImage {
                        let pdfPage = PDFPage(image: UIImage(cgImage: cgImage))
                        pdfDocument.insert(pdfPage!, at: 0)
                    }
                    
                    guard let data = pdfDocument.dataRepresentation() else {
                        throw ExportError.fileCreationFailed
                    }
                    
                    continuation.resume(returning: data)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
        
        return pdfData
    }
}

struct PDFExportContentView: View {
    let entries: [TimeEntry]
    let project: Project
    let options: PDFExportOptions
    
    var body: some View {
        VStack(spacing: 30) {
            // Header
            if options.includeSummary {
                pdfHeader
            }
            
            // Charts
            if options.includeCharts {
                chartsSection
            }
            
            // Table
            if options.includeTable {
                tableSection
            }
        }
        .padding(40)
        .background(Color.white)
        .foregroundColor(.black)
    }
    
    // PDF-spezifische View-Komponenten...
}
```

## 5. Integration in StatisticProjectDetailView

### Aktualisierung der StatisticProjectDetailView.swift
```swift
// In StatisticProjectDetailView hinzufügen:

@State private var showingExportConfiguration = false
@StateObject private var exportService = ExportService()

// In bottomNavigation erweitern:
private var bottomNavigation: some View {
    VStack(spacing: 0) {
        Rectangle()
            .fill(Color.white.opacity(0.1))
            .frame(height: 1)
        
        HStack(spacing: 16) {
            Button {
                dismiss()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                    Text("Zurück")
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .padding(.vertical, 16)
                .padding(.horizontal, 24)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.1))
                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                )
            }
            
            // NEU: Export Button
            Button {
                showingExportConfiguration = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .bold))
                    Text("Exportieren")
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .padding(.vertical, 16)
                .padding(.horizontal, 24)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(project.color.opacity(0.2))
                        .stroke(project.color.opacity(0.4), lineWidth: 1)
                )
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .background(Color.black)
    }
}

// Sheet für Export-Konfiguration hinzufügen:
.sheet(isPresented: $showingExportConfiguration) {
    ExportConfigurationView(
        project: project,
        availableEntries: fetchTimeEntries(for: timeframe, projectId: project.id),
        onExport: { configuration in
            Task {
                await handleExport(configuration: configuration)
            }
        }
    )
}

private func handleExport(configuration: ExportConfiguration) async {
    do {
        let fileURL = try await exportService.exportData(
            entries: fetchTimeEntries(for: timeframe, projectId: project.id),
            project: project,
            configuration: configuration
        )
        
        await MainActor.run {
            shareFile(url: fileURL)
        }
    } catch {
        // Handle error
        print("Export failed: \(error)")
    }
}

private func shareFile(url: URL) {
    let activityController = UIActivityViewController(
        activityItems: [url],
        applicationActivities: nil
    )
    
    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
       let window = windowScene.windows.first {
        window.rootViewController?.present(activityController, animated: true)
    }
}
```

## 6. UI-Komponenten im App-Design

### ExportProgressView.swift
```swift
struct ExportProgressView: View {
    let progress: Double
    let isExporting: Bool
    
    var body: some View {
        VStack(spacing: 16) {
            Text("EXPORTIERE DATEN...")
                .font(.system(size: 16, weight: .black))
                .foregroundColor(.white)
                .tracking(1.5)
            
            ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                .scaleEffect(y: 2)
            
            Text("\(Int(progress * 100))%")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(.blue)
        }
        .padding(30)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.black)
                .stroke(Color.blue.opacity(0.3), lineWidth: 1)
        )
        .opacity(isExporting ? 1 : 0)
        .scaleEffect(isExporting ? 1 : 0.8)
        .animation(.easeInOut(duration: 0.3), value: isExporting)
    }
}
```

## 7. Implementierungs-Reihenfolge

1. **Datenmodelle erstellen** (ExportConfiguration.swift)
2. **ExportService implementieren** (grundlegende Struktur)
3. **ExportConfigurationView erstellen** (UI für Konfiguration)
4. **Excel-Export implementieren** (mit SheetJS)
5. **PDF-Renderer entwickeln** (SwiftUI zu PDF)
6. **Integration in StatisticProjectDetailView**
7. **Testing und Optimierung**

## 8. Zusätzliche Überlegungen

### Dependencies
- **SheetJS**: Für Excel-Export
- **PDFKit**: Für PDF-Erstellung
- **ImageRenderer**: Für SwiftUI-Views zu Bildern

### Performance
- Async/Await für alle Export-Operationen
- Progress-Tracking für bessere UX
- Background-Processing für große Datenmengen

### Error Handling
- Detaillierte Fehlermeldungen
- Retry-Mechanismen
- Fallback-Optionen

### Accessibility
- VoiceOver-Unterstützung
- Tastatur-Navigation
- Kontrastreiche Farben für Export-Vorschau

Diese Struktur gewährleistet, dass das Export-Feature nahtlos in dein bestehendes App-Design integriert wird und alle UI-Elemente konsistent gestaltet sind.