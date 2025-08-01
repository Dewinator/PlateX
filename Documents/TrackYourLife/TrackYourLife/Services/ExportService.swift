import Foundation
import SwiftUI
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
        
        let filteredEntries = filterEntries(entries, configuration: configuration)
        
        await updateProgress(0.5)
        
        // Verwende neue CSV-Erstellung mit Spaltenauswahl
        let csvData: Data
        if let excelOptions = configuration.excelOptions {
            csvData = try createCSVDataWithColumnSelection(
                entries: filteredEntries,
                project: project,
                excelOptions: excelOptions
            )
        } else {
            // Fallback zur alten Methode
            csvData = try createCSVData(entries: filteredEntries, project: project)
        }
        
        await updateProgress(0.8)
        
        let fileName = "Export_\(project.name)_\(Date().formatted(.iso8601.year().month().day())).csv"
        let fileURL = try saveFile(data: csvData, fileName: fileName)
        
        await updateProgress(1.0)
        await MainActor.run { isExporting = false }
        
        return fileURL
    }

    private func createCSVDataWithColumnSelection(
        entries: [TimeEntry],
        project: Project,
        excelOptions: ExcelExportOptions
    ) throws -> Data {
        
        let selectedColumns = excelOptions.selectedColumns
        var csvString = ""
        
        // Headers (wenn aktiviert)
        if excelOptions.includeHeaders {
            let headers = selectedColumns.sorted { $0.rawValue < $1.rawValue }
                .map { $0.rawValue }
                .joined(separator: ",")
            csvString += headers + "\n"
        }
        
        // Date/Time Formatters
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = excelOptions.dateFormat == .german ? "dd.MM.yyyy" :
                                   excelOptions.dateFormat == .iso ? "yyyy-MM-dd" : "MM/dd/yyyy"
        
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = excelOptions.timeFormat == .twentyFourHour ? "HH:mm" : "h:mm a"
        
        let fullDateTimeFormatter = DateFormatter()
        fullDateTimeFormatter.dateFormat = "dd.MM.yyyy HH:mm:ss"
        
        // Data Rows
        for entry in entries {
            var rowData: [String] = []
            let category = project.categories.first { $0.id == entry.categoryId }
            
            // Spalten in alphabetischer Reihenfolge hinzufügen
            let sortedColumns = selectedColumns.sorted { $0.rawValue < $1.rawValue }
            
            for column in sortedColumns {
                switch column {
                case .date:
                    rowData.append(dateFormatter.string(from: entry.startTime))
                case .time:
                    rowData.append(timeFormatter.string(from: entry.startTime))
                case .category:
                    rowData.append(category?.name ?? "Unbekannt")
                case .duration:
                    rowData.append("\(Int(entry.duration / 60))")
                case .timerType:
                    rowData.append(entry.timerFunction.rawValue)
                case .notes:
                    rowData.append(entry.notes ?? "")
                case .startTime:
                    rowData.append(fullDateTimeFormatter.string(from: entry.startTime))
                case .endTime:
                    let endTime = entry.endTime ?? Date(timeInterval: entry.duration, since: entry.startTime)
                    rowData.append(fullDateTimeFormatter.string(from: endTime))
                }
            }
            
            // Escape CSV values (quotes around values with commas)
            let escapedRowData = rowData.map { value in
                if value.contains(",") || value.contains("\"") || value.contains("\n") {
                    return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
                }
                return value
            }
            
            csvString += escapedRowData.joined(separator: ",") + "\n"
        }
        
        guard let data = csvString.data(using: .utf8) else {
            throw ExportError.fileCreationFailed
        }
        
        return data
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
    
    // MARK: - Helper Methods
    private func filterEntries(_ entries: [TimeEntry], configuration: ExportConfiguration) -> [TimeEntry] {
        return entries.filter { entry in
            // Filter by date range
            let isInDateRange = entry.startTime >= configuration.dateRange.startDate &&
                               entry.startTime <= configuration.dateRange.endDate
            
            // Filter by selected categories
            let isInSelectedCategories = configuration.includedCategories.isEmpty ||
                                       configuration.includedCategories.contains(entry.categoryId)
            
            return isInDateRange && isInSelectedCategories
        }
    }
    
    private func createCSVData(entries: [TimeEntry], project: Project) throws -> Data {
        var csvString = "Datum,Uhrzeit,Kategorie,Dauer (Minuten),Timer-Typ\n"
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd.MM.yyyy"
        
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        
        for entry in entries {
            let category = project.categories.first { $0.id == entry.categoryId }
            let categoryName = category?.name ?? "Unbekannt"
            let duration = Int(entry.duration / 60)
            
            let line = "\(dateFormatter.string(from: entry.startTime)),\(timeFormatter.string(from: entry.startTime)),\(categoryName),\(duration),\(entry.timerFunction.rawValue)\n"
            csvString += line
        }
        
        guard let data = csvString.data(using: .utf8) else {
            throw ExportError.fileCreationFailed
        }
        
        return data
    }
    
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
        let timelineData = calculateTimelineData(for: entries, project: project)
        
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
    
    private func calculateCategoryStats(entries: [TimeEntry], project: Project) -> [CategoryPDFStats] {
        return project.categories.compactMap { category in
            let categoryEntries = entries.filter { $0.categoryId == category.id }
            guard !categoryEntries.isEmpty else { return nil }
            
            let totalTime = categoryEntries.reduce(0) { $0 + $1.duration }
            let avgSessionLength = totalTime / Double(categoryEntries.count)
            
            return CategoryPDFStats(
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
    
    private func calculateTimelineData(for entries: [TimeEntry], project: Project) -> TimelineData {
        var timeSlots: [TimeSlot] = []
        var hourlyData: [Int: (totalMinutes: Int, categories: [UUID: Int])] = [:]
        
        // Initialisiere alle 24 Stunden
        for hour in 0..<24 {
            hourlyData[hour] = (totalMinutes: 0, categories: [:])
        }
        
        // Gruppiere Einträge nach Stunden
        let calendar = Calendar.current
        for entry in entries {
            let hour = calendar.component(.hour, from: entry.startTime)
            let minutes = Int(entry.duration / 60)
            
            if var data = hourlyData[hour] {
                data.totalMinutes += minutes
                data.categories[entry.categoryId] = (data.categories[entry.categoryId] ?? 0) + minutes
                hourlyData[hour] = data
            }
        }
        
        // Erstelle TimeSlots
        for hour in 0..<24 {
            let data = hourlyData[hour]!
            let dominantCategoryId = data.categories.max(by: { $0.value < $1.value })?.key
            
            // Finde die dominante Kategorie
            var dominantCategory: Category?
            if let categoryId = dominantCategoryId {
                dominantCategory = project.categories.first { $0.id == categoryId }
            }
            
            timeSlots.append(TimeSlot(
                hour: hour,
                activity: Double(data.totalMinutes) / 60.0, // Normalisiert auf 0-1
                dominantCategory: dominantCategory,
                totalMinutes: data.totalMinutes
            ))
        }
        
        // Berechne Activity Peaks (vereinfacht)
        let activityPeaks: [ActivityPeak] = []
        
        return TimelineData(timeSlots: timeSlots, activityPeaks: activityPeaks)
    }
    
    private func saveFile(data: Data, fileName: String) throws -> URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = documentsPath.appendingPathComponent(fileName)
        
        try data.write(to: fileURL)
        return fileURL
    }
    
    @MainActor
    private func updateProgress(_ progress: Double) async {
        exportProgress = progress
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
