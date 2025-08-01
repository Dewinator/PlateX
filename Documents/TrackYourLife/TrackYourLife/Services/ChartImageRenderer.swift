

import SwiftUI
import PDFKit
import UIKit

@MainActor
class ChartImageRenderer {
    
    static func renderChartToImage<Content: View>(
        chart: Content,
        size: CGSize,
        scale: CGFloat = 2.0,
        backgroundColor: Color = .white
    ) async -> UIImage? {
        
        let chartWithBackground = chart
            .frame(width: size.width, height: size.height)
            .background(backgroundColor)
            .clipped()
        
        let renderer = ImageRenderer(content: chartWithBackground)
        renderer.scale = scale
        
        if let cgImage = renderer.cgImage {
            let image = UIImage(cgImage: cgImage, scale: scale, orientation: .up)
            return image
        }
        
        return await renderWithUIGraphicsRenderer(
            content: chartWithBackground,
            size: size,
            scale: scale
        )
    }

    private static func renderWithUIGraphicsRenderer<Content: View>(
        content: Content,
        size: CGSize,
        scale: CGFloat
    ) async -> UIImage? {
        
        return await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                let format = UIGraphicsImageRendererFormat()
                format.scale = scale
                format.opaque = true
                format.preferredRange = .standard
                
                let renderer = UIGraphicsImageRenderer(size: size, format: format)
                
                let image = renderer.image { context in
                    UIColor.white.setFill()
                    context.fill(CGRect(origin: .zero, size: size))
                    
                    let hostingController = UIHostingController(rootView: content)
                    hostingController.view.frame = CGRect(origin: .zero, size: size)
                    hostingController.view.backgroundColor = UIColor.white
                    hostingController.view.layoutIfNeeded()
                    
                    hostingController.view.layer.render(in: context.cgContext)
                }
                
                continuation.resume(returning: image)
            }
        }
    }
    // MARK: - Radar Chart Renderer
    static func renderRadarChartToImage(
        data: [HourlyProductivityData],
        projects: [Project]?,
        categories: [Category]?,
        size: CGSize,
        title: String = "Produktivitäts-Radar"
    ) async -> UIImage? {
        
        let chartData = data.isEmpty ? [] : data
        
        let chartView = VStack(spacing: 20) {
            // Titel
            Text(title.uppercased())
                .font(.system(size: 20, weight: .black))
                .foregroundColor(.black)
                .tracking(1.5)
            
            if chartData.isEmpty {
                noDataRadarView(size: CGSize(width: size.width - 40, height: 300))
            } else {
                // PDF-optimiertes Radar Chart mit durchgängigen Linien
                PDFRadarChartView(
                    data: chartData,
                    projects: projects,
                    categories: categories,
                    size: min(size.width - 80, 350)
                )
                
                // Legende
                enhancedRadarLegend(
                    projects: projects, 
                    categories: categories, 
                    data: chartData
                )
            }
        }
        .padding(30)
        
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
        categoryStats: [CategoryPDFStats],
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
    private static func categoryStatRow(stat: CategoryPDFStats) -> some View {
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
    
    // MARK: - No Data View für Radar
    @ViewBuilder
    private static func noDataRadarView(size: CGSize) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 32))
                .foregroundColor(.gray.opacity(0.6))
            
            Text("Keine Daten verfügbar")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.gray.opacity(0.8))
        }
        .frame(width: size.width, height: size.height)
    }
    
    // MARK: - Enhanced Radar Legend
    @ViewBuilder
    private static func enhancedRadarLegend(
        projects: [Project]?, 
        categories: [Category]?, 
        data: [HourlyProductivityData]
    ) -> some View {
        VStack(spacing: 8) {
            if let projects = projects {
                ForEach(Array(projects.enumerated()), id: \.element.id) { index, project in
                    if index < data.count {
                        legendRow(
                            color: project.color,
                            name: project.name,
                            value: "\(Int(data[index].hourlyValues.values.reduce(0, +))) min"
                        )
                    }
                }
            } else if let categories = categories {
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
}

// MARK: - Supporting Models
struct CategoryPDFStats {
    let category: Category
    let totalTime: TimeInterval
    let entryCount: Int
    let avgSessionLength: TimeInterval
}
