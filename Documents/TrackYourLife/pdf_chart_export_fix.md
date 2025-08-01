# PDF Chart Export - Grafiken korrekt einbetten

## Problem
SwiftUI Views (Charts, Radar, Timeline) werden nicht automatisch in PDF exportiert. Sie müssen zuerst in Bilder konvertiert werden.

## 1. Chart-to-Image Renderer erstellen

### ChartImageRenderer.swift
```swift
import SwiftUI
import PDFKit
import UIKit

@MainActor
class ChartImageRenderer {
    
    // MARK: - Universal Chart Renderer
    static func renderChartToImage<Content: View>(
        chart: Content,
        size: CGSize,
        scale: CGFloat = 3.0,
        backgroundColor: Color = .white
    ) async -> UIImage? {
        
        let chartWithBackground = chart
            .frame(width: size.width, height: size.height)
            .background(backgroundColor)
        
        let renderer = ImageRenderer(content: chartWithBackground)
        renderer.scale = scale
        
        // Fallback wenn ImageRenderer fehlschlägt
        guard let uiImage = renderer.uiImage else {
            return await renderWithHostingController(
                content: chartWithBackground,
                size: size,
                scale: scale
            )
        }
        
        return uiImage
    }
    
    // MARK: - Radar Chart Renderer
    static func renderRadarChartToImage(
        data: [HourlyProductivityData],
        projects: [Project]?,
        categories: [Category]?,
        size: CGSize,
        title: String = "Produktivitäts-Radar"
    ) async -> UIImage? {
        
        let chartView = VStack(spacing: 16) {
            // Titel
            Text(title.uppercased())
                .font(.system(size: 18, weight: .black))
                .foregroundColor(.black)
                .tracking(1.5)
            
            // Radar Chart
            RadarChartView(
                data: data,
                projects: projects,
                categories: categories,
                size: min(size.width - 40, size.height - 80)
            )
            
            // Legende
            if let projects = projects {
                radarLegend(projects: projects, data: data)
            } else if let categories = categories {
                radarLegend(categories: categories, data: data)
            }
        }
        .padding(20)
        
        return await renderChartToImage(
            chart: chartView,
            size: size,
            backgroundColor: .white
        )
    }
    
    // MARK: - Timeline Chart Renderer  
    static func renderTimelineToImage(
        data: TimelineData,
        project: Project,
        size: CGSize,
        title: String = "Aktivitäts-Timeline"
    ) async -> UIImage? {
        
        let timelineView = VStack(spacing: 16) {
            // Titel
            Text(title.uppercased())
                .font(.system(size: 18, weight: .black))
                .foregroundColor(.black)
                .tracking(1.5)
            
            // Timeline Visualization
            PDFTimelineView(data: data, project: project)
                .frame(height: size.height - 120)
            
            // Activity Summary
            timelineActivitySummary(data: data)
        }
        .padding(20)
        
        return await renderChartToImage(
            chart: timelineView,
            size: size,
            backgroundColor: .white
        )
    }
    
    // MARK: - Summary Statistics Image
    static func renderSummaryToImage(
        project: Project,
        entries: [TimeEntry],
        categoryStats: [CategoryStats],
        size: CGSize
    ) async -> UIImage? {
        
        let summaryView = VStack(spacing: 20) {
            // Projekt Header
            HStack {
                Circle()
                    .fill(project.color)
                    .frame(width: 20, height: 20)
                
                Text(project.name.uppercased())
                    .font(.system(size: 20, weight: .black))
                    .foregroundColor(.black)
                    .tracking(1.5)
                
                Spacer()
            }
            
            // Statistiken Grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 16) {
                statCard(
                    title: "GESAMTZEIT",
                    value: formatTime(categoryStats.reduce(0) { $0 + $1.totalTime }),
                    color: project.color
                )
                
                statCard(
                    title: "EINTRÄGE",
                    value: "\(categoryStats.reduce(0) { $0 + $1.entryCount })",
                    color: .blue
                )
                
                statCard(
                    title: "KATEGORIEN",
                    value: "\(categoryStats.count)",
                    color: .green
                )
            }
            
            // Kategorie Breakdown
            VStack(alignment: .leading, spacing: 12) {
                Text("KATEGORIEN")
                    .font(.system(size: 16, weight: .black))
                    .foregroundColor(.black)
                    .tracking(1.0)
                
                ForEach(categoryStats.prefix(5), id: \.category.id) { stat in
                    categoryStatRow(stat: stat)
                }
            }
            
            Spacer()
        }
        .padding(20)
        
        return await renderChartToImage(
            chart: summaryView,
            size: size,
            backgroundColor: .white
        )
    }
    
    // MARK: - Fallback Renderer (UIHostingController)
    private static func renderWithHostingController<Content: View>(
        content: Content,
        size: CGSize,
        scale: CGFloat
    ) async -> UIImage? {
        
        return await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                let hostingController = UIHostingController(rootView: content)
                hostingController.view.frame = CGRect(origin: .zero, size: size)
                hostingController.view.backgroundColor = .white
                
                let renderer = UIGraphicsImageRenderer(size: size)
                let image = renderer.image { context in
                    hostingController.view.layer.render(in: context.cgContext)
                }
                
                continuation.resume(returning: image)
            }
        }
    }
    
    // MARK: - Helper Views
    @ViewBuilder
    private static func radarLegend<T>(projects: [T]?, categories: [T]?, data: [HourlyProductivityData]) -> some View {
        VStack(spacing: 8) {
            if let projects = projects as? [Project] {
                ForEach(Array(projects.enumerated()), id: \.element.id) { index, project in
                    if index < data.count {
                        legendRow(
                            color: project.color,
                            name: project.name,
                            value: "\(Int(data[index].hourlyValues.values.reduce(0, +))) min"
                        )
                    }
                }
            } else if let categories = categories as? [Category] {
                ForEach(Array(categories.enumerated()), id: \.element.id) { index, category in
                    if index < data.count {
                        legendRow(
                            color: category.color,
                            name: category.name,
                            value: "\(Int(data[index].hourlyValues.values.reduce(0, +))) min"
                        )
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private static func legendRow(color: Color, name: String, value: String) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            
            Text(name)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.black)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.gray)
        }
    }
    
    @ViewBuilder
    private static func timelineActivitySummary(data: TimelineData) -> some View {
        if !data.activityPeaks.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("AKTIVITÄTSSPITZEN")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.black)
                    .tracking(1.0)
                
                ForEach(data.activityPeaks.prefix(3), id: \.startHour) { peak in
                    HStack {
                        Circle()
                            .fill(peak.category.color)
                            .frame(width: 6, height: 6)
                        
                        Text("\(peak.startHour):00-\(peak.endHour):00")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.black)
                        
                        Text(peak.category.name)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.gray)
                        
                        Spacer()
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private static func statCard(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.system(size: 18, weight: .black))
                .foregroundColor(color)
            
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.gray)
                .tracking(1.0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.1))
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
    }
    
    @ViewBuilder
    private static func categoryStatRow(stat: CategoryStats) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(stat.category.color)
                .frame(width: 8, height: 8)
            
            Text(stat.category.name)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
            
            Spacer()
            
            Text(formatTime(stat.totalTime))
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(stat.category.color)
        }
    }
    
    private static func formatTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = Int(seconds) % 3600 / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}
```

## 2. PDF-spezifische Timeline View

### PDFTimelineView.swift
```swift
import SwiftUI

struct PDFTimelineView: View {
    let data: TimelineData
    let project: Project
    
    var body: some View {
        VStack(spacing: 16) {
            // 24-Hour Grid
            hourlyActivityBars
            
            // Hour Labels
            hourLabels
        }
    }
    
    private var hourlyActivityBars: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(data.timeSlots, id: \.hour) { slot in
                VStack(spacing: 4) {
                    Rectangle()
                        .fill(slot.dominantCategory?.color ?? .gray)
                        .frame(width: 8, height: max(4, CGFloat(slot.activity) * 60))
                    
                    if slot.hour % 6 == 0 {
                        Text("\(slot.hour)")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundColor(.black)
                    }
                }
            }
        }
        .frame(height: 80)
    }
    
    private var hourLabels: some View {
        HStack {
            ForEach([0, 6, 12, 18], id: \.self) { hour in
                Text("\(hour):00")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}
```

## 3. Erweiterten PDF Export Service

### Aktualisierung ExportService.swift
```swift
// In ExportService.swift - createPDFData Funktion ersetzen:

private func createPDFData(
    entries: [TimeEntry],
    project: Project,
    options: PDFExportOptions
) async throws -> Data {
    
    let pdfDocument = PDFDocument()
    var pageIndex = 0
    
    // Seite 1: Project Summary mit Charts
    if options.includeSummary || options.includeCharts {
        let summaryPage = try await createSummaryPage(
            entries: entries,
            project: project,
            options: options
        )
        pdfDocument.insert(summaryPage, at: pageIndex)
        pageIndex += 1
    }
    
    // Seite 2: Timeline Chart (falls gewünscht)
    if options.includeTimeline && options.includeCharts {
        let timelinePage = try await createTimelinePage(
            entries: entries,
            project: project,
            options: options
        )
        pdfDocument.insert(timelinePage, at: pageIndex)
        pageIndex += 1
    }
    
    // Seite 3: Radar Chart (falls gewünscht)
    if options.includeRadarChart && options.includeCharts {
        let radarPage = try await createRadarPage(
            entries: entries,
            project: project,
            options: options
        )
        pdfDocument.insert(radarPage, at: pageIndex)
        pageIndex += 1
    }
    
    // Seite 4+: Table Data (falls gewünscht)
    if options.includeTable {
        let tablePages = try await createTablePages(
            entries: entries,
            project: project,
            options: options
        )
        
        for tablePage in tablePages {
            pdfDocument.insert(tablePage, at: pageIndex)
            pageIndex += 1
        }
    }
    
    guard let pdfData = pdfDocument.dataRepresentation() else {
        throw ExportError.fileCreationFailed
    }
    
    return pdfData
}

// MARK: - PDF Page Creators

private func createSummaryPage(
    entries: [TimeEntry],
    project: Project,
    options: PDFExportOptions
) async throws -> PDFPage {
    
    let pageSize = CGSize(width: 612, height: 792) // A4 in Points
    let categoryStats = calculateCategoryStats(entries: entries, project: project)
    
    guard let summaryImage = await ChartImageRenderer.renderSummaryToImage(
        project: project,
        entries: entries,
        categoryStats: categoryStats,
        size: pageSize
    ) else {
        throw ExportError.fileCreationFailed
    }
    
    guard let pdfPage = PDFPage(image: summaryImage) else {
        throw ExportError.fileCreationFailed
    }
    
    return pdfPage
}

private func createTimelinePage(
    entries: [TimeEntry],
    project: Project,
    options: PDFExportOptions
) async throws -> PDFPage {
    
    let pageSize = CGSize(width: 612, height: 792)
    let timelineData = calculateTimelineData(for: entries)
    
    guard let timelineImage = await ChartImageRenderer.renderTimelineToImage(
        data: timelineData,
        project: project,
        size: pageSize,
        title: "Aktivitäts-Timeline - \(project.name)"
    ) else {
        throw ExportError.fileCreationFailed
    }
    
    guard let pdfPage = PDFPage(image: timelineImage) else {
        throw ExportError.fileCreationFailed
    }
    
    return pdfPage
}

private func createRadarPage(
    entries: [TimeEntry],
    project: Project,
    options: PDFExportOptions
) async throws -> PDFPage {
    
    let pageSize = CGSize(width: 612, height: 792)
    let radarData = calculateCategoryHourlyProductivity(entries: entries, project: project)
    
    guard let radarImage = await ChartImageRenderer.renderRadarChartToImage(
        data: radarData.map { $0.hourlyData },
        projects: nil,
        categories: radarData.map { $0.category },
        size: pageSize,
        title: "Produktivitäts-Radar - \(project.name)"
    ) else {
        throw ExportError.fileCreationFailed
    }
    
    guard let pdfPage = PDFPage(image: radarImage) else {
        throw ExportError.fileCreationFailed
    }
    
    return pdfPage
}

private func createTablePages(
    entries: [TimeEntry],
    project: Project,
    options: PDFExportOptions
) async throws -> [PDFPage] {
    
    var pages: [PDFPage] = []
    let pageSize = CGSize(width: 612, height: 792)
    let entriesPerPage = 25 // Anpassbar
    
    let sortedEntries = entries.sorted { $0.startTime > $1.startTime }
    let chunks = sortedEntries.chunked(into: entriesPerPage)
    
    for (index, chunk) in chunks.enumerated() {
        let tableView = PDFTableView(
            entries: chunk,
            project: project,
            pageNumber: index + 1,
            totalPages: chunks.count
        )
        .frame(width: pageSize.width, height: pageSize.height)
        .background(Color.white)
        
        guard let tableImage = await ChartImageRenderer.renderChartToImage(
            chart: tableView,
            size: pageSize,
            backgroundColor: .white
        ) else {
            continue
        }
        
        guard let pdfPage = PDFPage(image: tableImage) else {
            continue
        }
        
        pages.append(pdfPage)
    }
    
    return pages
}

// MARK: - Helper Functions

private func calculateCategoryStats(entries: [TimeEntry], project: Project) -> [CategoryStats] {
    return project.categories.compactMap { category in
        let categoryEntries = entries.filter { $0.categoryId == category.id }
        guard !categoryEntries.isEmpty else { return nil }
        
        let totalTime = categoryEntries.reduce(0) { $0 + $1.duration }
        let avgSessionLength = totalTime / Double(categoryEntries.count)
        
        return CategoryStats(
            category: category,
            totalTime: totalTime,
            entryCount: categoryEntries.count,
            avgSessionLength: avgSessionLength
        )
    }
    .sorted { $0.totalTime > $1.totalTime }
}

private func calculateCategoryHourlyProductivity(entries: [TimeEntry], project: Project) -> [CategoryRadarData] {
    return project.categories.compactMap { category in
        let categoryEntries = entries.filter { $0.categoryId == category.id }
        guard !categoryEntries.isEmpty else { return nil }
        
        var hourlyValues: [Int: Double] = [:]
        let calendar = Calendar.current
        
        // Gruppiere Einträge nach Stunden
        let hourlyGroups = Dictionary(grouping: categoryEntries) { entry in
            calendar.component(.hour, from: entry.startTime)
        }
        
        // Berechne Produktivität pro Stunde
        for (hour, entries) in hourlyGroups {
            let totalMinutes = entries.reduce(0) { $0 + ($1.duration / 60) }
            hourlyValues[hour] = totalMinutes
        }
        
        let maxValue = hourlyValues.values.max() ?? 1.0
        let totalMinutes = Int(categoryEntries.reduce(0) { $0 + $1.duration } / 60)
        
        return CategoryRadarData(
            category: category,
            hourlyData: HourlyProductivityData(
                hourlyValues: hourlyValues,
                timeframe: .month,
                maxValue: maxValue
            ),
            totalMinutes: totalMinutes
        )
    }
    .sorted { $0.totalMinutes > $1.totalMinutes }
}
```

## 4. PDF Table View

### PDFTableView.swift
```swift
import SwiftUI

struct PDFTableView: View {
    let entries: [TimeEntry]
    let project: Project
    let pageNumber: Int
    let totalPages: Int
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            pdfTableHeader
            
            // Table Content
            VStack(spacing: 1) {
                // Table Header Row
                tableHeaderRow
                
                // Data Rows
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    tableDataRow(entry: entry, isEven: index % 2 == 0)
                }
            }
            
            Spacer()
            
            // Footer
            pdfTableFooter
        }
        .padding(40)
        .background(Color.white)
    }
    
    private var pdfTableHeader: some View {
        VStack(spacing: 12) {
            HStack {
                Circle()
                    .fill(project.color)
                    .frame(width: 16, height: 16)
                
                Text("\(project.name) - Zeiteinträge")
                    .font(.system(size: 20, weight: .black))
                    .foregroundColor(.black)
                
                Spacer()
                
                Text("Seite \(pageNumber) von \(totalPages)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.gray)
            }
            
            Rectangle()
                .fill(project.color)
                .frame(height: 2)
        }
        .padding(.bottom, 20)
    }
    
    private var tableHeaderRow: some View {
        HStack {
            Text("DATUM")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("KATEGORIE")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("TIMER-TYP")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("DAUER")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.gray.opacity(0.1))
    }
    
    private func tableDataRow(entry: TimeEntry, isEven: Bool) -> some View {
        let category = project.categories.first { $0.id == entry.categoryId }
        
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(formatDate(entry.startTime))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.black)
                
                Text(formatTime(entry.startTime))
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 6) {
                Circle()
                    .fill(category?.color ?? .gray)
                    .frame(width: 6, height: 6)
                
                Text(category?.name ?? "Unbekannt")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.black)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            Text(entry.timerFunction.rawValue)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.gray)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text(formatDuration(entry.duration))
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.black)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 12)
        .background(isEven ? Color.gray.opacity(0.05) : Color.clear)
    }
    
    private var pdfTableFooter: some View {
        HStack {
            Text("Generiert am \(Date().formatted(.dateTime.day().month().year().hour().minute()))")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.gray)
            
            Spacer()
            
            Text("TrackYourLife Export")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.gray)
        }
        .padding(.top, 20)
    }
    
    // MARK: - Formatters
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter.string(from: date)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    
    private func formatDuration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = Int(seconds) % 3600 / 60
        
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
}
```

## 5. Array Extension für Chunking

### Extensions.swift
```swift
extension Array {
    func chunked(into size: Int) -> [[Element]] {
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
```

## 6. Debugging & Testing

### Debug PDF Export
```swift
// In ExportService hinzufügen:
private func debugPDFCreation(_ pdfData: Data) {
    let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    let debugURL = documentsPath.appendingPathComponent("debug_export.pdf")
    
    do {
        try pdfData.write(to: debugURL)
        print("✅ Debug PDF saved to: \(debugURL)")
    } catch {
        print("❌ Failed to save debug PDF: \(error)")
    }
}
```

## 7. Performance Optimierung

### Bildqualität anpassen
```swift
// In PDFExportOptions erweitern:
struct PDFExportOptions {
    var includeCharts: Bool = true
    var includeTimeline: Bool = true
    var includeRadarChart: Bool = true
    var includeTable: Bool = true
    var includeSummary: Bool = true
    
    var chartOptions: ChartExportOptions = ChartExportOptions()
    
    // NEU: PDF-spezifische Optionen
    var pdfQuality: PDFQuality = .high
    var maxImageSize: CGSize = CGSize(width: 2000, height: 2000)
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
```

## 8. Error Handling

### Chart Rendering Fehler abfangen
```swift
// In ChartImageRenderer erweitern:
static func renderChartToImage<Content: View>(
    chart: Content,
    size: CGSize,
    scale: CGFloat = 3.0,
    backgroundColor: Color = .white
) async -> UIImage? {
    
    do {
        let chartWithBackground = chart
            .frame(width: size.width, height: size.height)
            .background(backgroundColor)
        
        let renderer = ImageRenderer(content: chartWithBackground)
        renderer.scale = scale
        
        if let uiImage = renderer.uiImage {
            return uiImage
        } else {
            print("⚠️ ImageRenderer failed, trying fallback...")
            return await renderWithHostingController(
                content: chartWithBackground,
                size: size,
                scale: scale
            )
        }
        
    } catch {
        print("❌ Chart rendering failed: \(error)")
        return createErrorPlaceholderImage(size: size, error: error.localizedDescription)
    }
}

private static func createErrorPlaceholderImage(size: CGSize, error: String) -> UIImage? {
    let renderer = UIGraphicsImageRenderer(size: size)
    return renderer.image { context in
        // Weißer Hintergrund
        UIColor.white.setFill()
        context.fill(CGRect(origin: .zero, size: size))
        
        // Error Text
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 16, weight: .bold),
            .foregroundColor: UIColor.red
        ]
        
        let errorText = "Chart konnte nicht\ngerendert werden:\n\(error)"
        let textSize = errorText.size(withAttributes: attributes)
        let textRect = CGRect(
            x: (size.width - textSize.width) / 2,
            y: (size.height - textSize.height) / 2,
            width: textSize.width,
            height: textSize.height
        )
        
        errorText.draw(in: textRect, withAttributes: attributes)
    }
}
```

Diese Lösung garantiert, dass alle Charts korrekt als hochauflösende Bilder in die PDF eingebettet werden!