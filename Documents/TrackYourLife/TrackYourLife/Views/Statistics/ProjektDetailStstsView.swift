//
//  StatisticProjectDetailView.swift
//  TrackYourLife
//
//  Created by Enrico Becker on 31.07.25.
//

import Foundation
import SwiftUI

struct CategoryStats {
    let category: Category
    let totalTime: TimeInterval
    let entryCount: Int
    let avgSessionLength: TimeInterval
}

// MARK: - ADAPTIVE Share Sheet - KORRIGIERT
struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: nil
        )
        
        // FIX: Setze den sourceView für iPad-Kompatibilität
        if let popover = controller.popoverPresentationController {
            popover.sourceView = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first?.windows
                .first { $0.isKeyWindow }
            popover.sourceRect = CGRect(x: UIScreen.main.bounds.midX, y: UIScreen.main.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // No update needed
    }
}

// MARK: - ADAPTIVE Interactive Activity Bar
struct InteractiveActivityBar: View {
    let slot: TimeSlot
    let isSelected: Bool
    let onTap: () -> Void
    
    @State private var animatedHeight: CGFloat = 0
    @Environment(\.colorScheme) private var colorScheme
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        Button {
            onTap()
        } label: {
            VStack(spacing: 2) {
                Rectangle()
                    .fill(barColor)
                    .frame(height: animatedHeight) // Keine feste Breite - flexibel
                    .background(
                        Rectangle()
                            .fill(colors.borderColor)
                            .frame(height: 80)
                    )
                    .overlay(
                        Rectangle()
                            .fill(barColor.opacity(0.4))
                            .frame(height: animatedHeight + (isSelected ? 4 : 0))
                            .blur(radius: 1)
                            .opacity(slot.activity > 0.3 ? 1 : 0)
                    )
                    .scaleEffect(isSelected ? 1.05 : 1.0) // Minimale Skalierung
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .onAppear {
            withAnimation(
                .easeOut(duration: 0.8)
                .delay(Double(slot.hour) * 0.02)
            ) {
                animatedHeight = CGFloat(slot.activity) * 80
            }
        }
    }
    
    private var barColor: Color {
        if let category = slot.dominantCategory {
            return category.color
        }
        
        switch slot.activity {
        case 0.8...1.0: return .green
        case 0.5..<0.8: return .orange
        case 0.2..<0.5: return .yellow
        default: return .gray
        }
    }
}

// MARK: - ADAPTIVE Category Stats Row
struct CategoryStatRow: View {
    let stat: CategoryStats
    
    @Environment(\.colorScheme) private var colorScheme  // 🎨 ADAPTIVE
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(stat.category.color)
                .frame(width: 12, height: 12)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(stat.category.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                
                Text("\(stat.entryCount) Einträge • Ø \(formatTime(stat.avgSessionLength))")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
            }
            
            Spacer()
            
            Text(formatTime(stat.totalTime))
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(stat.category.color)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.03)
                .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
        )
    }
    
    private func formatTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = Int(seconds) % 3600 / 60
        
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
}

// MARK: - ADAPTIVE StatisticProjectDetailView
struct StatisticProjectDetailView: View {
    let project: Project
    let timeframe: TimeFrame
    
    @Environment(\.dataManager) var dataManager: DataManager?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme  // 🎨 ADAPTIVE
    @State private var categoryStats: [CategoryStats] = []
    @State private var timelineData: TimelineData?
    @State private var selectedHour: Int? = nil
    @State private var exportedFileURL: URL?
    @State private var showingShareSheet = false
    @StateObject private var exportService = ExportService()
    
    // 🎨 ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        ZStack {
            // 🎨 ADAPTIVE Hintergrund statt Color.black
            colors.background.ignoresSafeArea(.all)
            
            VStack(spacing: 0) {
                // Header
                headerSection
                
                // Content
                ScrollView {
                    VStack(spacing: 24) {
                        // Project Overview
                        projectOverviewSection
                        
                        // Interactive Timeline Card
                        if let timelineData = timelineData {
                            timelineCardSection(data: timelineData)
                        }
                        
                        // Category Radar Chart
                        categoryRadarCard
                        
                        // Time Entries Table
                        timeEntriesTableSection
                        
                        // Category Breakdown
                        categoryBreakdownSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 120)
                }
                
                // Bottom Navigation
                projectDetailBottomNavigation
            }
        }
        .navigationBarHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            loadProjectData()
        }
        .sheet(isPresented: $showingShareSheet) {
            if let fileURL = exportedFileURL {
                ShareSheet(activityItems: [fileURL])
            }
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 15) {
            Text(project.name.uppercased())
                .font(.system(size: 20, weight: .black))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                .tracking(1.5)
                .padding(.top, 80)
            
            Rectangle()
                .fill(project.color)
                .frame(width: 120, height: 2)
            
            Text("PROJEKTDETAILS")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(2.0)
        }
        .padding(.bottom, 20)
    }
    
    private var projectOverviewSection: some View {
        VStack(spacing: 16) {
            Text("PROJEKTÜBERSICHT")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(1.5)
            
            let totalTime = categoryStats.reduce(0) { $0 + $1.totalTime }
            let totalEntries = categoryStats.reduce(0) { $0 + $1.entryCount }
            
            HStack(spacing: 30) {
                VStack(spacing: 4) {
                    Text(formatTime(totalTime))
                        .font(.system(size: 20, weight: .black, design: .monospaced))
                        .foregroundColor(project.color)
                    
                    Text("GESAMTZEIT")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                        .tracking(1.0)
                }
                
                VStack(spacing: 4) {
                    Text("\(totalEntries)")
                        .font(.system(size: 20, weight: .black, design: .monospaced))
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                    
                    Text("EINTRÄGE")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                        .tracking(1.0)
                }
                
                VStack(spacing: 4) {
                    Text("\(categoryStats.count)")
                        .font(.system(size: 20, weight: .black, design: .monospaced))
                        .foregroundColor(colors.primaryText.opacity(0.8))  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                    
                    Text("KATEGORIEN")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                        .tracking(1.0)
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.03)
                .stroke(project.color.opacity(0.3), lineWidth: 1)
        )
    }
    
    private func timelineCardSection(data: TimelineData) -> some View {
        StatCard(
            title: "AKTIVITÄTS-TIMELINE",
            gradientColors: [.teal, .cyan]
        ) {
            VStack(spacing: 16) {
                // Interactive 24-Hour Timeline
                timelineView(data: data)
                    .frame(height: 120)
                
                // Activity Details for Selected Hour
                if let selectedHour = selectedHour,
                   let selectedSlot = data.timeSlots.first(where: { $0.hour == selectedHour }) {
                    selectedHourDetails(for: selectedSlot)
                } else {
                    // Activity Peaks Summary
                    if !data.activityPeaks.isEmpty {
                        peaksView(data: data)
                    }
                }
            }
        }
    }
    
    // MARK: - Erweiterte 24-Stunden Timeline View
    private func timelineView(data: TimelineData) -> some View {
        VStack(spacing: 8) {
            // Hour labels - Nur Hauptstunden: 0:00, 6:00, 12:00, 18:00, 24:00
            HStack {
                ForEach([0, 6, 12, 18], id: \.self) { hour in
                    Text("\(hour):00")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .foregroundColor(colors.secondaryText)
                        .frame(maxWidth: .infinity)
                }
                
                // Zusätzliches 24:00 Label am Ende
                Text("24:00")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundColor(colors.secondaryText)
                    .frame(width: 40) // Kleine feste Breite für das End-Label
            }
            
            // Interactive activity bars - normale HStack ohne ScrollView
            HStack(alignment: .bottom, spacing: 1) {
                ForEach(data.timeSlots, id: \.hour) { slot in
                    InteractiveActivityBar(
                        slot: slot,
                        isSelected: selectedHour == slot.hour,
                        onTap: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                selectedHour = selectedHour == slot.hour ? nil : slot.hour
                            }
                        }
                    )
                }
            }
            .frame(height: 80)
            
            // Zusätzliche Zeitleiste für bessere Orientierung
            timeAxisIndicator
        }
    }

    // MARK: - Zeitleisten-Indikator für bessere 24-Stunden Orientierung
    private var timeAxisIndicator: some View {
        HStack(spacing: 1) { // Normales Spacing wieder
            ForEach(0..<24, id: \.self) { hour in
                Rectangle()
                    .fill(hour % 6 == 0 ? colors.primaryText.opacity(0.4) :
                          hour % 3 == 0 ? colors.secondaryText.opacity(0.3) :
                          colors.borderColor.opacity(0.2))
                    .frame(height: hour % 6 == 0 ? 3 : hour % 3 == 0 ? 2 : 1) // Flexible Breite
                    .frame(maxWidth: .infinity) // Gleichmäßige Verteilung
            }
        }
        .padding(.horizontal, 1)
    }

    // MARK: - Alternative kompakte 24-Stunden View
    private func compactTimelineView(data: TimelineData) -> some View {
        VStack(spacing: 6) {
            // Kompakte Stunden-Anzeige
            HStack {
                Text("00")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(colors.secondaryText)
                
                Spacer()
                
                Text("06")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(colors.secondaryText)
                
                Spacer()
                
                Text("12")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(colors.secondaryText)
                
                Spacer()
                
                Text("18")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(colors.secondaryText)
                
                Spacer()
                
                Text("24")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(colors.secondaryText)
            }
            .padding(.horizontal, 4)
            
            // Activity bars mit verbesserter Sichtbarkeit
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 1) {
                    ForEach(data.timeSlots, id: \.hour) { slot in
                        VStack(spacing: 2) {
                            InteractiveActivityBar(
                                slot: slot,
                                isSelected: selectedHour == slot.hour,
                                onTap: {
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        selectedHour = selectedHour == slot.hour ? nil : slot.hour
                                    }
                                }
                            )
                            
                            // Stunden-Marker für bessere Orientierung
                            if slot.hour % 3 == 0 {
                                Text("\(slot.hour)")
                                    .font(.system(size: 6, weight: .medium))
                                    .foregroundColor(colors.secondaryText.opacity(0.6))
                            }
                        }
                    }
                }
                .padding(.horizontal, 8)
            }
            .frame(height: 100)
        }
    }

    // MARK: - Verbesserte selectedHourDetails für 24-Stunden Kontext
    private func selectedHourDetails(for slot: TimeSlot) -> some View {
        VStack(spacing: 12) {
            HStack {
                // Verbesserte Zeitanzeige mit Tag/Nacht Kontext
                let timeContext = getTimeContext(for: slot.hour)
                
                HStack(spacing: 8) {
                    Image(systemName: timeContext.icon)
                        .font(.system(size: 12))
                        .foregroundColor(timeContext.color)
                    
                    Text("\(slot.hour):00 - \(slot.hour + 1):00 UHR")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(colors.primaryText)
                    
                   
                }
                
                Spacer()
                
                Button {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        selectedHour = nil
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(colors.secondaryText)
                }
            }
            
            if slot.totalMinutes > 0 || slot.activity > 0 {
                VStack(spacing: 8) {
                    HStack {
                        // Verbesserte Aktivitäts-Anzeige
                        let activityText: String = {
                            if slot.totalMinutes > 0 {
                                return "AKTIVITÄT: \(slot.totalMinutes) MIN"
                            } else {
                                let totalSeconds = Int(slot.activity * 3600)
                                return "AKTIVITÄT: \(totalSeconds) SEK"
                            }
                        }()
                        
                        Text(activityText)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.teal)
                        
                        Spacer()
                        
                        if let category = slot.dominantCategory {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(category.color)
                                    .frame(width: 8, height: 8)
                                
                                Text(category.name)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(colors.primaryText)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(category.color.opacity(0.2))
                                    .stroke(category.color.opacity(0.5), lineWidth: 1)
                            )
                        }
                    }
                    
                    // Activity intensity bar
                    GeometryReader { geometry in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(colors.borderColor)
                            .frame(height: 8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(slot.dominantCategory?.color ?? .teal)
                                    .frame(width: geometry.size.width * CGFloat(slot.activity), height: 8)
                                , alignment: .leading
                            )
                    }
                    .frame(height: 8)
                }
            } else {
                Text("Keine Aktivität in dieser Stunde")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(colors.secondaryText)
                    .italic()
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)
                .stroke(colors.borderColor, lineWidth: 1)
        )
    }


    // MARK: - Hilfsfunktion für Zeit-Kontext
    private func getTimeContext(for hour: Int) -> (icon: String, color: Color, description: String) {
        switch hour {
        case 0..<6:
            return ("moon.stars", .indigo, "Nacht")
        case 6..<12:
            return ("sunrise", .orange, "Morgen")
        case 12..<18:
            return ("sun.max", .yellow, "Tag")
        case 18..<22:
            return ("sunset", .orange, "Abend")
        default:
            return ("moon", .purple, "Spät")
        }
    }
    private func peaksView(data: TimelineData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AKTIVITÄTSSPITZEN")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(1.0)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
                ForEach(data.activityPeaks, id: \.startHour) { peak in
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            selectedHour = peak.startHour
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(peak.category.color)
                                .frame(width: 8, height: 8)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(peak.startHour):00-\(peak.endHour):00")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                                
                                Text(peak.category.name.uppercased())
                                    .font(.system(size: 7, weight: .medium))
                                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                                    .tracking(0.5)
                            }
                            
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                                .stroke(peak.category.color.opacity(0.3), lineWidth: 1)
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }
    
    private var categoryBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("KATEGORIEN")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(1.5)
            
            ForEach(categoryStats, id: \.category.id) { stat in
                CategoryStatRow(stat: stat)
            }
        }
    }
    
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(colors.borderColor)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                .frame(height: 1)
            
            HStack {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .bold))
                        Text("Zurück zu Statistiken")
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                    .padding(.vertical, 16)
                    .padding(.horizontal, 24)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                            .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.2)
                    )
                }
                
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.background)  // 🎨 ADAPTIVE statt Color.black
        }
    }
    
    private func loadProjectData() {
        guard let dataManager = dataManager else { return }
        
        let entries = fetchTimeEntries(for: timeframe, projectId: project.id)
        let categories = project.categories
        
        // Debug: Print fetched entries
        print("DEBUG: Loaded \(entries.count) entries for project \(project.name)")
        for entry in entries.prefix(5) {
            print("DEBUG: Entry from \(entry.startTime) duration \(entry.duration)s")
        }
        
        // Load category stats
        categoryStats = categories.compactMap { category in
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
        
        // Load timeline data
        timelineData = calculateTimelineData(for: entries)
    }
    
    private func calculateTimelineData(for entries: [TimeEntry]) -> TimelineData {
        let calendar = Calendar.current
        var timeSlots: [TimeSlot] = []
        
        // Debug: Print entry count
        print("DEBUG: Processing \(entries.count) entries for timeline")
        
        for hour in 0..<24 {
            var totalTimeInHour: TimeInterval = 0
            var categoryTimes: [UUID: TimeInterval] = [:]
            
            // Check all entries to see if they overlap with this hour across all days
            for entry in entries {
                // Calculate the end time of the entry
                let entryEndTime = entry.startTime.addingTimeInterval(entry.duration)
                
                // Get the entry's date
                let entryDate = calendar.startOfDay(for: entry.startTime)
                
                // Create boundaries for the current hour on the entry's date
                guard let hourStart = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: entryDate),
                      let hourEnd = calendar.date(bySettingHour: hour + 1, minute: 0, second: 0, of: entryDate) else {
                    continue
                }
                
                // Calculate overlap between entry and this hour
                let overlapStart = max(entry.startTime, hourStart)
                let overlapEnd = min(entryEndTime, hourEnd)
                
                if overlapStart < overlapEnd {
                    let overlapDuration = overlapEnd.timeIntervalSince(overlapStart)
                    totalTimeInHour += overlapDuration
                    categoryTimes[entry.categoryId, default: 0] += overlapDuration
                }
            }
            
            let activity = min(1.0, totalTimeInHour / 3600.0) // Activity as fraction of hour
            let totalMinutes = Int(totalTimeInHour / 60)
            
            // Adjust totalMinutes if activity is detected but rounds to 0
            let finalTotalMinutes = (activity > 0 && totalMinutes == 0) ? 1 : totalMinutes
            
            let dominantCategoryId = categoryTimes.max { $0.value < $1.value }?.key
            let dominantCategory = dominantCategoryId.flatMap { categoryId in
                project.categories.first { $0.id == categoryId }
            }
            
            // Debug: Print non-zero activities
            if activity > 0 {
                print("DEBUG: Hour \(hour) has \(totalMinutes) minutes activity (\(String(format: "%.2f", activity * 100))%)")
            }
            
            timeSlots.append(TimeSlot(
                hour: hour,
                activity: activity,
                dominantCategory: dominantCategory,
                totalMinutes: finalTotalMinutes
            ))
        }
        
        let activityPeaks = identifyActivityPeaks(from: timeSlots)
        
        return TimelineData(timeSlots: timeSlots, activityPeaks: activityPeaks)
    }
    
    private func identifyActivityPeaks(from slots: [TimeSlot]) -> [ActivityPeak] {
        var peaks: [ActivityPeak] = []
        var currentPeak: (start: Int, end: Int, category: Category?, totalActivity: Double)?
        
        for slot in slots {
            if slot.activity >= 0.3 {
                if let peak = currentPeak {
                    currentPeak = (
                        start: peak.start,
                        end: slot.hour,
                        category: peak.category ?? slot.dominantCategory,
                        totalActivity: peak.totalActivity + slot.activity
                    )
                } else {
                    currentPeak = (
                        start: slot.hour,
                        end: slot.hour,
                        category: slot.dominantCategory,
                        totalActivity: slot.activity
                    )
                }
            } else {
                if let peak = currentPeak,
                   peak.end - peak.start >= 1,
                   let category = peak.category {
                    
                    let duration = peak.end - peak.start + 1
                    let avgIntensity = peak.totalActivity / Double(duration)
                    
                    peaks.append(ActivityPeak(
                        startHour: peak.start,
                        endHour: peak.end + 1,
                        intensity: avgIntensity,
                        category: category
                    ))
                }
                currentPeak = nil
            }
        }
        
        if let peak = currentPeak,
           peak.end - peak.start >= 1,
           let category = peak.category {
            
            let duration = peak.end - peak.start + 1
            let avgIntensity = peak.totalActivity / Double(duration)
            
            peaks.append(ActivityPeak(
                startHour: peak.start,
                endHour: min(24, peak.end + 1),
                intensity: avgIntensity,
                category: category
            ))
        }
        
        return peaks.sorted { $0.intensity > $1.intensity }
    }
    
    private func fetchTimeEntries(for timeframe: TimeFrame, projectId: UUID) -> [TimeEntry] {
        guard let dataManager = dataManager else { return [] }
        
        let calendar = Calendar.current
        let now = Date()
        let startDate: Date
        
        switch timeframe {
        case .today:
            startDate = calendar.startOfDay(for: now)
        case .week:
            startDate = calendar.date(byAdding: .day, value: -7, to: now) ?? now
        case .month:
            startDate = calendar.date(byAdding: .month, value: -1, to: now) ?? now
        case .year:
            startDate = calendar.date(byAdding: .year, value: -1, to: now) ?? now
        }
        
        return dataManager.fetchTimeEntries()
            .filter { $0.startTime >= startDate && $0.projectId == projectId }
    }
    
    private func formatTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = Int(seconds) % 3600 / 60
        
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
    
    // MARK: - ADAPTIVE Category Radar Card
    private var categoryRadarCard: some View {
        StatCard(
            title: "KATEGORIE-RADAR",
            gradientColors: [.green, .teal]
        ) {
            VStack(spacing: 16) {
                let radarData = calculateCategoryHourlyProductivity()
                
                if !radarData.isEmpty {
                    RadarChartView(
                        data: radarData.map { $0.hourlyData },
                        projects: nil,
                        categories: radarData.map { $0.category },
                        size: 200,
                        forPDF: false,
                        renderMode: .outlineOnly  // 🎨 ADAPTIVE für bessere Light Mode Sichtbarkeit
                    )
                    
                    // Legend - ADAPTIVE
                    categoryRadarLegend(data: radarData)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 24))
                            .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                        
                        Text("Keine Daten verfügbar")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                    }
                    .frame(height: 120)
                }
            }
        }
    }
    
    private func categoryRadarLegend(data: [CategoryRadarData]) -> some View {
        VStack(spacing: 8) {
            ForEach(data, id: \.category.id) { radarData in
                HStack(spacing: 8) {
                    Circle()
                        .fill(radarData.category.color)
                        .frame(width: 8, height: 8)
                    
                    Text(radarData.category.name)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text("\(radarData.totalMinutes) min")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.7)
                }
            }
        }
    }
    
    // MARK: - Category Hourly Productivity Calculation
    private func calculateCategoryHourlyProductivity() -> [CategoryRadarData] {
        // Für das Radar-Chart verwenden wir alle verfügbaren Daten, nicht nur den timeframe
        // Das gibt ein besseres Bild der typischen Arbeitszeiten
        guard let dataManager = dataManager else { return [] }
        
        let allEntries = dataManager.fetchTimeEntries()
            .filter { $0.projectId == project.id }
        
        let categories = project.categories
        
        // Erst alle Daten sammeln
        var allCategoryData: [(category: Category, hourlyValues: [Int: Double], totalMinutes: Int)] = []
        
        for category in categories {
            let categoryEntries = allEntries.filter { $0.categoryId == category.id }
            guard !categoryEntries.isEmpty else { continue }
            
            var hourlyValues: [Int: Double] = [:]
            var hourlyCount: [Int: Int] = [:]
            let calendar = Calendar.current
            
            // Gruppiere Einträge nach Stunden und berechne Durchschnitt
            for entry in categoryEntries {
                let hour = calendar.component(.hour, from: entry.startTime)
                let minutes = entry.duration / 60
                
                hourlyValues[hour, default: 0] += minutes
                hourlyCount[hour, default: 0] += 1
            }
            
            // Berechne Durchschnittswerte pro Stunde
            for hour in hourlyValues.keys {
                if let count = hourlyCount[hour], count > 0 {
                    hourlyValues[hour]! /= Double(count)
                }
            }
            
            let totalMinutes = Int(categoryEntries.reduce(0) { $0 + $1.duration } / 60)
            allCategoryData.append((category: category, hourlyValues: hourlyValues, totalMinutes: totalMinutes))
        }
        
        // Finde die globale maxValue über alle Kategorien
        let globalMaxValue = allCategoryData.flatMap { $0.hourlyValues.values }.max() ?? 1.0
        
        // Erstelle CategoryRadarData mit der globalen maxValue
        return allCategoryData.map { data in
            CategoryRadarData(
                category: data.category,
                hourlyData: HourlyProductivityData(
                    hourlyValues: data.hourlyValues,
                    timeframe: timeframe,
                    maxValue: globalMaxValue
                ),
                totalMinutes: data.totalMinutes
            )
        }
        .sorted { $0.totalMinutes > $1.totalMinutes }
    }
    
    // MARK: - Time Entries Table Section
    private var timeEntriesTableSection: some View {
        StatCard(
            title: "ZEITEINTRÄGE",
            gradientColors: [.purple, .indigo]
        ) {
            VStack(spacing: 0) {
                TimeEntryTableView(project: project)
                    .frame(height: 400) // Fixed height for scrollable content
            }
        }
    }
    
    // MARK: - ADAPTIVE Project Detail Bottom Navigation
    private var projectDetailBottomNavigation: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(colors.borderColor)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                .frame(height: 1)
            
            HStack(spacing: 16) {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 8) {
                        Text("Zurück")
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                    .padding(.vertical, 16)
                    .padding(.horizontal, 24)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                            .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.2)
                    )
                }
                Spacer()
                // Export Button - ADAPTIVE
                NavigationLink(destination: ExportConfigurationView(
                    project: project,
                    availableEntries: fetchProjectTimeEntries(for: timeframe, projectId: project.id),
                    onExport: { configuration in
                        Task {
                            await handleExport(configuration: configuration)
                        }
                    }
                )) {
                    HStack(spacing: 8) {
                        Text("Exportieren")
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                    .padding(.vertical, 16)
                    .padding(.horizontal, 24)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(project.color.opacity(colorScheme == .dark ? 0.2 : 0.1))  // 🎨 ADAPTIVE
                            .stroke(project.color.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)  // 🎨 ADAPTIVE
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.background)  // 🎨 ADAPTIVE statt Color.black
        }
    }
    
    // MARK: - Export Helper Functions
    private func fetchProjectTimeEntries(for timeframe: TimeFrame, projectId: UUID) -> [TimeEntry] {
        guard let dataManager = dataManager else { return [] }
        
        let calendar = Calendar.current
        let now = Date()
        let startDate: Date
        
        switch timeframe {
        case .today:
            startDate = calendar.startOfDay(for: now)
        case .week:
            startDate = calendar.date(byAdding: .day, value: -7, to: now) ?? now
        case .month:
            startDate = calendar.date(byAdding: .month, value: -1, to: now) ?? now
        case .year:
            startDate = calendar.date(byAdding: .year, value: -1, to: now) ?? now
        }
        
        return dataManager.fetchTimeEntries()
            .filter { $0.projectId == projectId && $0.startTime >= startDate }
    }
    
    private func handleExport(configuration: ExportConfiguration) async {
        do {
            let fileURL = try await exportService.exportData(
                entries: fetchProjectTimeEntries(for: timeframe, projectId: project.id),
                project: project,
                configuration: configuration
            )
            
            await MainActor.run {
                exportedFileURL = fileURL
                showingShareSheet = true
            }
        } catch {
            // Handle error
            print("Export failed: \(error)")
        }
    }
}
