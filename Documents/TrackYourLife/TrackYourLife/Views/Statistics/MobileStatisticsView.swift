import SwiftUI
import Charts

// MARK: - Enhanced Mobile Statistics View with COMPLETE ADAPTIVE Support
struct MobileStatisticsView: View {
    @Environment(\.dataManager) var dataManager: DataManager?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    
    @State private var selectedTimeframe: TimeFrame = .today
    @State private var isLoading = true
    
    // Core Data States - VERWENDE BESTEHENDE MODELS
    @State private var aiData: AIInsightsData?
    @State private var summaryData: SummaryCardData?
    
    // Info Popup States
    @State private var showingSummaryInfo = false
    @State private var showingAIInfo = false
    @State private var showingNetworkInfo = false
    @State private var showingRadarInfo = false
    
    // 🎨 ADAPTIVE Colors - Verwende das gleiche System wie andere Views
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 🎨 ADAPTIVE Haupthintergrund statt Color.black
                colors.background.ignoresSafeArea(.all)
                
                if isLoading {
                    loadingView
                } else {
                    mainContent
                }
            }
            .navigationBarHidden(true)
            .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            loadStatistics()
        }
        .onChange(of: selectedTimeframe) { _, newTimeframe in
            loadStatistics(for: newTimeframe)
        }
        .sheet(isPresented: $showingSummaryInfo) {
            InfoPopupView(infoType: .summary)
        }
        .sheet(isPresented: $showingAIInfo) {
            InfoPopupView(infoType: .aiInsights)
        }
        .sheet(isPresented: $showingNetworkInfo) {
            InfoPopupView(infoType: .projectNetwork)
        }
        .sheet(isPresented: $showingRadarInfo) {
            InfoPopupView(infoType: .productivityRadar)
        }
    }
    
    private var mainContent: some View {
        VStack(spacing: 0) {
            // Header - ADAPTIVE
            headerSection
            
            // Timeframe Selector - ADAPTIVE
            timeframeSelector
            
            // Statistics Cards
            ScrollView {
                VStack(spacing: 24) {
                    // Compact Summary Card
                    if let summaryData = summaryData {
                        CompactSummaryCard(
                            data: summaryData,
                            onInfoTap: { showingSummaryInfo = true }
                        )
                    }
                    
                    // CORE: Interactive AI Productivity Card
                    if let aiData = aiData {
                        InteractiveAICard(
                            data: aiData,
                            timeframe: selectedTimeframe,
                            onInfoTap: { showingAIInfo = true }
                        )
                    }
                    
                    // NEW: Project Network Visualization
                    ProjectNetworkCard(
                        timeframe: selectedTimeframe,
                        onInfoTap: { showingNetworkInfo = true }
                    )
                    
                    // NEW: Productivity Radar Chart
                    productivityRadarCard
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 100)
            }
            
            // Bottom Navigation - ADAPTIVE
            bottomNavigation
        }
    }
    
    // MARK: - Header Section - ADAPTIVE (statt .white)
    private var headerSection: some View {
        VStack(spacing: 8) {
            Text("STATISTIKEN")
                .font(.system(size: 24, weight: .black, design: .default))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                .tracking(3.0)
                .padding(.top, 60)
            
            Rectangle()
                .fill(colors.primaryText)  // 🎨 ADAPTIVE
                .frame(width: 140, height: 2)
        }
        .padding(.bottom, 20)
    }
    
    // MARK: - Timeframe Selector - ADAPTIVE
    private var timeframeSelector: some View {
        GeometryReader { geometry in
            let availableWidth = geometry.size.width - 40
            let buttonWidth = (availableWidth - 36) / 4
            
            HStack(spacing: 12) {
                ForEach(TimeFrame.allCases, id: \.self) { timeframe in
                    timeframeButton(timeframe, width: buttonWidth)
                }
            }
            .padding(.horizontal, 20)
        }
        .frame(height: 44)
        .padding(.bottom, 20)
    }
    
    private func timeframeButton(_ timeframe: TimeFrame, width: CGFloat) -> some View {
        Button {
            selectedTimeframe = timeframe
        } label: {
            Text(timeframe.displayName)
                .font(.system(size: 11, weight: .bold, design: .default))
                .foregroundColor(
                    selectedTimeframe == timeframe ? colors.background : colors.primaryText  // 🎨 ADAPTIVE
                )
                .tracking(1.2)
                .padding(.vertical, 8)
                .frame(width: width)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(selectedTimeframe == timeframe ? colors.primaryText : colors.cardBackground)  // 🎨 ADAPTIVE
                        .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE
                )
        }
    }
    
    // MARK: - Loading View - ADAPTIVE
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(
                    tint: colorScheme == .dark ? .white : Color(red: 0.4, green: 0.5, blue: 0.9)  // 🎨 ADAPTIVE
                ))
                .scaleEffect(1.5)
            
            Text("LADE STATISTIKEN...")
                .font(.system(size: 14, weight: .bold, design: .default))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                .tracking(2.0)
        }
    }
    
    // MARK: - Bottom Navigation - ADAPTIVE
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(colors.borderColor)  // 🎨 ADAPTIVE
                .frame(height: 1)
            
            Button {
                dismiss()
            } label: {
                Text("Zurück")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE - KORRIGIERT
                    .frame(width: 200)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.red.opacity(colorScheme == .dark ? 0.2 : 0.1))  // 🎨 ADAPTIVE
                            .stroke(Color.red.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)  // 🎨 ADAPTIVE
                    )
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.background)  // 🎨 ADAPTIVE
        }
    }
    
    // MARK: - Productivity Radar Card - ADAPTIVE Support
    private var productivityRadarCard: some View {
        StatCard(
            title: "PRODUKTIVITÄTS-RADAR",
            gradientColors: [.orange, .red],
            onInfoTap: { showingRadarInfo = true }
        ) {
            VStack(spacing: 16) {
                let radarData = calculateHourlyProductivity(for: selectedTimeframe)
                
                if !radarData.isEmpty {
                    RadarChartView(
                        data: radarData.map { $0.hourlyData },
                        projects: radarData.map { $0.project },
                        categories: nil,
                        size: 200,
                        forPDF: false,
                        renderMode: .outlineOnly
                    )
                    
                    // Legend - ADAPTIVE
                    radarLegend(data: radarData)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 24))
                            .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        
                        Text("Keine Daten verfügbar")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                    }
                    .frame(height: 120)
                }
            }
        }
    }
    
    private func radarLegend(data: [ProjectRadarData]) -> some View {
        VStack(spacing: 8) {
            ForEach(data, id: \.project.id) { radarData in
                HStack(spacing: 8) {
                    Circle()
                        .fill(radarData.project.color)
                        .frame(width: 8, height: 8)
                    
                    Text(radarData.project.name)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text("\(radarData.totalMinutes) min")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                }
            }
        }
    }
    
    // MARK: - Data Loading Functions
    private func loadStatistics(for timeframe: TimeFrame = .today) {
        isLoading = true
        
        Task {
            await MainActor.run {
                aiData = calculateAIData(for: timeframe)
                summaryData = calculateSummaryData(for: timeframe)
                isLoading = false
            }
        }
    }
    
    // MARK: - Calculation Functions (verwende bestehende Models)
    func calculateAIData(for timeframe: TimeFrame) -> AIInsightsData {
        let entries = fetchTimeEntries(for: timeframe)
        let aiScore = calculateAIScore(entries: entries)
        let optimalBlocks = calculateOptimalBlocks(entries: entries)
        let efficiency = calculateCurrentEfficiency(entries: entries)
        let recommendations = generateRecommendations(score: aiScore, entries: entries)
        
        return AIInsightsData(
            aiScore: aiScore,
            optimalBlocks: optimalBlocks,
            efficiency: efficiency,
            recommendations: recommendations
        )
    }
    
    func calculateSummaryData(for timeframe: TimeFrame) -> SummaryCardData {
        let entries = fetchTimeEntries(for: timeframe)
        let totalTime = entries.reduce(0) { $0 + $1.duration }
        let efficiency = calculateAdvancedEfficiency(entries: entries, timeframe: timeframe)
        let activeProjects = Set(entries.map { $0.projectId }).count
        let completedGoals = calculateCompletedGoals(for: timeframe)
        
        return SummaryCardData(
            totalTime: totalTime,
            efficiency: efficiency,
            completedGoals: completedGoals,
            activeProjects: activeProjects
        )
    }
    
    func calculateHourlyProductivity(for timeframe: TimeFrame) -> [ProjectRadarData] {
        guard let dataManager = dataManager else { return [] }
        
        let projects = dataManager.fetchProjects()
        let entries = fetchTimeEntries(for: timeframe)
        
        var allProjectData: [(project: Project, hourlyValues: [Int: Double], totalMinutes: Int)] = []
        
        for project in projects {
            let projectEntries = entries.filter { $0.projectId == project.id }
            guard !projectEntries.isEmpty else { continue }
            
            var hourlyValues: [Int: Double] = [:]
            let calendar = Calendar.current
            
            let hourlyGroups = Dictionary(grouping: projectEntries) { entry in
                calendar.component(.hour, from: entry.startTime)
            }
            
            for (hour, entries) in hourlyGroups {
                let totalMinutes = entries.reduce(0) { $0 + ($1.duration / 60) }
                hourlyValues[hour] = totalMinutes
            }
            
            let totalMinutes = Int(projectEntries.reduce(0) { $0 + $1.duration } / 60)
            allProjectData.append((project: project, hourlyValues: hourlyValues, totalMinutes: totalMinutes))
        }
        
        let globalMaxValue = allProjectData.flatMap { $0.hourlyValues.values }.max() ?? 1.0
        
        return allProjectData.map { data in
            ProjectRadarData(
                project: data.project,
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
    
    // MARK: - Helper Functions
    private func fetchTimeEntries(for timeframe: TimeFrame) -> [TimeEntry] {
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
            .filter { $0.startTime >= startDate }
            .sorted { $0.startTime > $1.startTime }
    }
    
    // MARK: - AI Calculation Functions (vereinfacht für Light Mode Support)
    private func calculateAIScore(entries: [TimeEntry]) -> Int {
        guard !entries.isEmpty else { return 0 }
        let consistency = calculateConsistency(entries)
        let goalAchievement = calculateGoalAchievement(entries)
        let focusQuality = calculateFocusQuality(entries)
        let balance = calculateWorkLifeBalance(entries)
        let score = Int((consistency + goalAchievement + focusQuality + balance) * 25)
        return min(100, max(0, score))
    }
    
    private func calculateConsistency(_ entries: [TimeEntry]) -> Double {
        let calendar = Calendar.current
        let daysWithWork = Set(entries.map { calendar.startOfDay(for: $0.startTime) }).count
        let totalDays = 7
        return Double(daysWithWork) / Double(totalDays)
    }
    
    private func calculateGoalAchievement(_ entries: [TimeEntry]) -> Double {
        let totalMinutes = entries.reduce(0) { $0 + $1.duration } / 60
        let targetMinutes: Double = 240
        return min(1.0, totalMinutes / targetMinutes)
    }
    
    private func calculateFocusQuality(_ entries: [TimeEntry]) -> Double {
        let sessionLengths = entries.map { $0.duration / 60 }
        guard !sessionLengths.isEmpty else { return 0 }
        
        let optimalLength: Double = 90
        let scores = sessionLengths.map { length in
            if length < 15 { return 0.2 }
            if length > 240 { return 0.6 }
            let distance = abs(length - optimalLength)
            return max(0.3, 1.0 - (distance / optimalLength))
        }
        
        return scores.reduce(0, +) / Double(scores.count)
    }
    
    private func calculateWorkLifeBalance(_ entries: [TimeEntry]) -> Double {
        let calendar = Calendar.current
        let workHours = entries.reduce(0) { total, entry in
            let hour = calendar.component(.hour, from: entry.startTime)
            return hour >= 9 && hour <= 17 ? total + entry.duration : total
        }
        
        let totalTime = entries.reduce(0) { $0 + $1.duration }
        guard totalTime > 0 else { return 0 }
        
        let workRatio = workHours / totalTime
        return 1.0 - abs(workRatio - 0.7) / 0.3
    }
    
    private func calculateOptimalBlocks(entries: [TimeEntry]) -> String {
        let avgSessionLength = entries.isEmpty ? 0 : entries.reduce(0) { $0 + $1.duration } / Double(entries.count)
        let optimalHours = Int(avgSessionLength / 3600)
        
        if optimalHours >= 2 {
            return "\(optimalHours)h Blöcke"
        } else {
            let optimalMinutes = Int(avgSessionLength / 60)
            return "\(optimalMinutes)min Blöcke"
        }
    }
    
    private func calculateCurrentEfficiency(entries: [TimeEntry]) -> Double {
        return calculateAdvancedEfficiency(entries: entries, timeframe: .week)
    }
    
    private func calculateAdvancedEfficiency(entries: [TimeEntry], timeframe: TimeFrame) -> Double {
        guard !entries.isEmpty else { return 0.0 }
        
        let qualityScore = calculateQualityEfficiency(entries: entries)
        let consistencyScore = calculateConsistencyEfficiency(entries: entries, timeframe: timeframe)
        let goalScore = calculateGoalAchievementEfficiency(entries: entries, timeframe: timeframe)
        let timeOptimizationScore = calculateTimeOptimizationEfficiency(entries: entries)
        
        let totalEfficiency = (qualityScore * 0.25) +
                             (consistencyScore * 0.25) +
                             (goalScore * 0.25) +
                             (timeOptimizationScore * 0.25)
        
        return min(1.0, max(0.0, totalEfficiency))
    }
    
    private func calculateQualityEfficiency(entries: [TimeEntry]) -> Double {
        let sessionScores = entries.map { entry -> Double in
            let durationMinutes = entry.duration / 60
            let optimalRange: ClosedRange<Double> = 25...90
            
            if optimalRange.contains(durationMinutes) {
                return 1.0
            } else if durationMinutes < 15 {
                return 0.3
            } else if durationMinutes > 180 {
                return 0.6
            } else {
                let distance = min(abs(durationMinutes - 25), abs(durationMinutes - 90))
                return max(0.4, 1.0 - (distance / 60.0))
            }
        }
        
        return sessionScores.reduce(0, +) / Double(sessionScores.count)
    }
    
    private func calculateConsistencyEfficiency(entries: [TimeEntry], timeframe: TimeFrame) -> Double {
        let calendar = Calendar.current
        let workDays = Set(entries.map { calendar.startOfDay(for: $0.startTime) })
        
        let totalPossibleDays: Int
        switch timeframe {
        case .today: totalPossibleDays = 1
        case .week: totalPossibleDays = 7
        case .month: totalPossibleDays = 30
        case .year: totalPossibleDays = 365
        }
        
        let workDayRatio = Double(workDays.count) / Double(totalPossibleDays)
        return min(1.0, workDayRatio)
    }
    
    private func calculateGoalAchievementEfficiency(entries: [TimeEntry], timeframe: TimeFrame) -> Double {
        guard let dataManager = dataManager else { return 0.0 }
        
        let projects = dataManager.fetchProjects()
        var totalGoals = 0
        var achievedGoals = 0
        
        let today = getCurrentWeekday()
        let daysInTimeframe = timeframe.days
        
        for project in projects {
            for category in project.categories {
                if let quota = category.getQuota(for: today), quota.minutes > 0 {
                    totalGoals += 1
                    
                    let categoryEntries = entries.filter {
                        $0.projectId == project.id && $0.categoryId == category.id
                    }
                    let actualMinutes = Int(categoryEntries.reduce(0) { $0 + $1.duration } / 60)
                    let targetMinutes = quota.minutes * daysInTimeframe
                    
                    if actualMinutes >= targetMinutes {
                        achievedGoals += 1
                    }
                }
            }
        }
        
        guard totalGoals > 0 else { return 1.0 }
        return Double(achievedGoals) / Double(totalGoals)
    }
    
    private func calculateTimeOptimizationEfficiency(entries: [TimeEntry]) -> Double {
        let calendar = Calendar.current
        var hourlyProductivity: [Int: Double] = [:]
        
        for entry in entries {
            let hour = calendar.component(.hour, from: entry.startTime)
            let durationMinutes = entry.duration / 60
            
            let productivityMultiplier: Double
            switch hour {
            case 9...11, 14...16: productivityMultiplier = 1.0
            case 8, 12, 13, 17: productivityMultiplier = 0.8
            case 7, 18, 19: productivityMultiplier = 0.6
            case 6, 20, 21: productivityMultiplier = 0.4
            default: productivityMultiplier = 0.2
            }
            
            hourlyProductivity[hour, default: 0] += durationMinutes * productivityMultiplier
        }
        
        let totalOptimalTime = hourlyProductivity.values.reduce(0, +)
        let totalRealTime = entries.reduce(0) { $0 + ($1.duration / 60) }
        
        guard totalRealTime > 0 else { return 0.0 }
        
        let timeOptimizationRatio = totalOptimalTime / totalRealTime
        return min(1.0, timeOptimizationRatio)
    }
    
    private func generateRecommendations(score: Int, entries: [TimeEntry]) -> [String] {
        var recommendations: [String] = []
        
        if score < 60 {
            recommendations.append("Versuche konsistentere Arbeitszeiten")
            recommendations.append("Plane längere Fokus-Blöcke")
        }
        
        if entries.filter({ $0.timerFunction == .timer }).count < entries.count / 2 {
            recommendations.append("Nutze häufiger Timer für besseren Fokus")
        }
        
        recommendations.append("Halte regelmäßige Pausen ein")
        return recommendations
    }
    
    private func calculateCompletedGoals(for timeframe: TimeFrame) -> Int {
        guard let dataManager = dataManager else { return 0 }
        
        let projects = dataManager.fetchProjects()
        let entries = fetchTimeEntries(for: timeframe)
        var completedCount = 0
        
        for project in projects {
            for category in project.categories {
                if let quota = category.getQuota(for: getCurrentWeekday()),
                   quota.minutes > 0 {
                    let categoryEntries = entries.filter {
                        $0.projectId == project.id && $0.categoryId == category.id
                    }
                    let actualMinutes = Int(categoryEntries.reduce(0) { $0 + $1.duration } / 60)
                    
                    if actualMinutes >= quota.minutes {
                        completedCount += 1
                    }
                }
            }
        }
        
        return completedCount
    }
    
    private func getCurrentWeekday() -> Weekday {
        let calendar = Calendar.current
        let dayOfWeek = calendar.component(.weekday, from: Date())
        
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

// MARK: - ADAPTIVE Card Components

// ADAPTIVE CompactSummaryCard
struct CompactSummaryCard: View {
    let data: SummaryCardData
    let onInfoTap: () -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        StatCard(
            title: "ÜBERSICHT",
            gradientColors: [.blue, .purple],
            onInfoTap: onInfoTap
        ) {
            HStack(spacing: 20) {
                Spacer()
                VStack(spacing: 4) {
                    Text(formatTime(data.totalTime))
                        .font(.system(size: 20, weight: .black, design: .monospaced))
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                    
                    Text("GESAMTZEIT")
                        .font(.system(size: 8, weight: .bold, design: .default))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                
                Rectangle()
                    .fill(colors.borderColor)  // 🎨 ADAPTIVE
                    .frame(width: 1, height: 40)
                
                VStack(spacing: 4) {
                    Text("\(Int(data.efficiency * 100))%")
                        .font(.system(size: 20, weight: .black, design: .monospaced))
                        .foregroundColor(efficiencyColor(data.efficiency))
                    
                    Text("EFFIZIENZ")
                        .font(.system(size: 8, weight: .bold, design: .default))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                
                Rectangle()
                    .fill(colors.borderColor)  // 🎨 ADAPTIVE
                    .frame(width: 1, height: 40)
                
                VStack(spacing: 4) {
                    Text("\(data.completedGoals)")
                        .font(.system(size: 20, weight: .black, design: .monospaced))
                        .foregroundColor(.green)
                    
                    Text("ZIELE")
                        .font(.system(size: 8, weight: .bold, design: .default))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                Spacer()
            }
        }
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
    
    private func efficiencyColor(_ efficiency: Double) -> Color {
        switch efficiency {
        case 0.8...1.0: return .green
        case 0.5..<0.8: return .orange
        default: return .red
        }
    }
}

// ADAPTIVE InteractiveAICard
struct InteractiveAICard: View {
    let data: AIInsightsData
    let timeframe: TimeFrame
    let onInfoTap: () -> Void
    
    @Environment(\.dataManager) var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedProjectPerformance: [ProjectPerformance] = []
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        StatCard(
            title: "KI-PRODUKTIVITÄTSANALYSE",
            gradientColors: [.pink, .purple],
            onInfoTap: onInfoTap
        ) {
            VStack(spacing: 20) {
                VStack(spacing: 16) {
                    HStack(spacing: 20) {
                        ZStack {
                            Circle()
                                .stroke(colors.borderColor, lineWidth: 5)  // 🎨 ADAPTIVE
                                .frame(width: 70, height: 70)
                            
                            Circle()
                                .trim(from: 0, to: CGFloat(data.aiScore) / 100.0)
                                .stroke(
                                    AngularGradient(
                                        colors: [.pink, .purple, .pink],
                                        center: .center
                                    ),
                                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                                )
                                .frame(width: 70, height: 70)
                                .rotationEffect(.degrees(-90))
                                .animation(.easeOut(duration: 1.5), value: data.aiScore)
                            
                            VStack(spacing: 1) {
                                Text("\(data.aiScore)")
                                    .font(.system(size: 20, weight: .black, design: .monospaced))
                                    .foregroundColor(scoreColor(data.aiScore))
                                
                                Text("KI-SCORE")
                                    .font(.system(size: 7, weight: .bold))
                                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                                    .tracking(1.0)
                            }
                        }
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("OPTIMAL: \(data.optimalBlocks)")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.pink)
                            
                            Text("EFFIZIENZ: \(Int(data.efficiency * 100))%")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.purple)
                        }
                        
                        Spacer()
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("PROJEKT-PERFORMANCE")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                            .tracking(1.0)
                        
                        if selectedProjectPerformance.isEmpty {
                            Text("Keine Daten verfügbar")
                                .font(.system(size: 12))
                                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        } else {
                            ForEach(selectedProjectPerformance, id: \.project.id) { performance in
                                NavigationLink(destination: StatisticProjectDetailView(
                                    project: performance.project,
                                    timeframe: timeframe
                                )) {
                                    ProjectPerformanceRow(performance: performance)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                }
                
                if !data.recommendations.isEmpty {
                    HStack {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("KI-EMPFEHLUNGEN")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                                .tracking(1.0)
                            
                            ForEach(data.recommendations, id: \.self) { recommendation in
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(Color.pink)
                                        .frame(width: 4, height: 4)
                                    
                                    Text(recommendation)
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                                        .lineLimit(2)
                                }
                            }
                        }
                        Spacer()
                    }
                }
            }
        }
        .onAppear {
            loadProjectPerformance()
        }
    }
    
    private func loadProjectPerformance() {
        guard let dataManager = dataManager else { return }
        
        let projects = dataManager.fetchProjects()
        let entries = fetchTimeEntries(for: timeframe)
        
        selectedProjectPerformance = projects.compactMap { project in
            let projectEntries = entries.filter { $0.projectId == project.id }
            guard !projectEntries.isEmpty else { return nil }
            
            let totalTime = projectEntries.reduce(0) { $0 + $1.duration }
            let efficiency = calculateProjectEfficiency(entries: projectEntries)
            let score = Int(efficiency * 100)
            
            return ProjectPerformance(
                project: project,
                score: score,
                totalTime: totalTime,
                efficiency: efficiency
            )
        }
        .sorted { $0.score > $1.score }
    }
    
    private func calculateProjectEfficiency(entries: [TimeEntry]) -> Double {
        let timerEntries = entries.filter { $0.timerFunction == .timer }
        guard !entries.isEmpty else { return 0 }
        return Double(timerEntries.count) / Double(entries.count)
    }
    
    private func scoreColor(_ score: Int) -> Color {
        switch score {
        case 80...100: return .green
        case 60..<80: return .orange
        case 40..<60: return .yellow
        default: return .red
        }
    }
    
    private func fetchTimeEntries(for timeframe: TimeFrame) -> [TimeEntry] {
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
            .filter { $0.startTime >= startDate }
    }
}

// ADAPTIVE ProjectPerformanceRow
struct ProjectPerformanceRow: View {
    let performance: ProjectPerformance
    
    @Environment(\.colorScheme) private var colorScheme
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(performance.project.color)
                .frame(width: 8, height: 8)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(performance.project.name)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                    .lineLimit(1)
                
                Text("\(performance.score)% Effizienz")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(performance.project.color.opacity(0.8))
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 8, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE
                .stroke(performance.project.color.opacity(0.3), lineWidth: 1)
        )
    }
}

// ADAPTIVE ProjectNetworkCard (vollständige Implementierung)
struct ProjectNetworkCard: View {
    let timeframe: TimeFrame
    let onInfoTap: () -> Void
    
    @Environment(\.dataManager) var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme
    @State private var networkData: ProjectNetworkData?
    @State private var selectedNode: NetworkNode?
    @State private var selectedConnection: NetworkConnection?
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        StatCard(
            title: "PROJEKT-NETZWERK",
            gradientColors: [.cyan, .blue],
            onInfoTap: onInfoTap
        ) {
            VStack(spacing: 16) {
                if let networkData = networkData {
                    // Interactive Network Visualization
                    networkVisualization(data: networkData)
                        .frame(height: 200)
                    
                    // Connection Details oder Summary
                    if let selectedConnection = selectedConnection {
                        connectionDetails(connection: selectedConnection)
                    } else if let selectedNode = selectedNode {
                        nodeDetails(node: selectedNode)
                    } else {
                        networkSummary(data: networkData)
                    }
                } else {
                    // Loading placeholder
                    VStack(spacing: 12) {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .cyan))
                        
                        Text("ANALYSIERE PROJEKT-VERBINDUNGEN...")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                            .tracking(1.0)
                    }
                    .frame(height: 120)
                }
            }
        }
        .onAppear {
            loadNetworkData()
        }
    }
    
    private func networkVisualization(data: ProjectNetworkData) -> some View {
        GeometryReader { geometry in
            ZStack {
                // Connection Lines (behind nodes)
                ForEach(data.connections, id: \.id) { connection in
                    networkConnectionLine(
                        connection: connection,
                        nodes: data.nodes,
                        in: geometry.size
                    )
                }
                
                // Project Nodes (on top)
                ForEach(data.nodes, id: \.id) { node in
                    networkNode(
                        node: node,
                        isSelected: selectedNode?.id == node.id,
                        in: geometry.size
                    )
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.background)  // 🎨 ADAPTIVE
                .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE
        )
    }
    
    private func networkConnectionLine(
        connection: NetworkConnection,
        nodes: [NetworkNode],
        in size: CGSize
    ) -> some View {
        let fromNode = nodes.first { $0.id == connection.fromProjectId }
        let toNode = nodes.first { $0.id == connection.toProjectId }
        
        guard let from = fromNode, let to = toNode else {
            return AnyView(EmptyView())
        }
        
        let fromPosition = CGPoint(
            x: from.position.x * size.width,
            y: from.position.y * size.height
        )
        let toPosition = CGPoint(
            x: to.position.x * size.width,
            y: to.position.y * size.height
        )
        
        return AnyView(
            Path { path in
                path.move(to: fromPosition)
                path.addLine(to: toPosition)
            }
            .stroke(
                LinearGradient(
                    colors: [
                        from.project.color.opacity(0.8),
                        to.project.color.opacity(0.8)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                style: StrokeStyle(
                    lineWidth: max(0.8, connection.strength * 2.5),
                    lineCap: .round
                )
            )
            .opacity(selectedConnection?.id == connection.id ? 1.0 : 0.4)
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.3)) {
                    selectedConnection = selectedConnection?.id == connection.id ? nil : connection
                    selectedNode = nil
                }
            }
        )
    }
    
    private func networkNode(
        node: NetworkNode,
        isSelected: Bool,
        in size: CGSize
    ) -> some View {
        let position = CGPoint(
            x: node.position.x * size.width,
            y: node.position.y * size.height
        )
        
        return ZStack {
            Circle()
                .fill(node.project.color.opacity(0.15))
                .frame(width: node.size * 1.3, height: node.size * 1.3)
                .blur(radius: 2)
                .opacity(isSelected ? 1.0 : 0.3)
            
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            node.project.color.opacity(0.9),
                            node.project.color.opacity(0.7)
                        ],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: node.size * 0.4
                    )
                )
                .frame(width: node.size, height: node.size)
                .overlay(
                    Circle()
                        .stroke(colors.primaryText.opacity(0.6), lineWidth: isSelected ? 2 : 0.8)  // 🎨 ADAPTIVE
                )
                .scaleEffect(isSelected ? 1.15 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
            
            Text(String(node.project.name.prefix(1)))
                .font(.system(size: node.size * 0.25, weight: .medium))
                .foregroundColor(colors.primaryText.opacity(0.9))  // 🎨 ADAPTIVE
        }
        .position(position)
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.3)) {
                selectedNode = selectedNode?.id == node.id ? nil : node
                selectedConnection = nil
            }
        }
    }
    
    private func connectionDetails(connection: NetworkConnection) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text("VERBINDUNG ANALYSIEREN")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                    .tracking(1.0)
                
                Spacer()
                
                Button {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        selectedConnection = nil
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                }
            }
            
            VStack(spacing: 6) {
                HStack {
                    Text("STÄRKE: \(Int(connection.strength * 100))%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.cyan)
                    
                    Spacer()
                    
                    Text(connection.type.displayName)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.cyan.opacity(0.2))
                                .stroke(Color.cyan.opacity(0.5), lineWidth: 1)
                        )
                }
                
                Text(connection.description)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                    .multilineTextAlignment(.leading)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE
                .stroke(Color.cyan.opacity(0.3), lineWidth: 1)
        )
    }
    
    private func nodeDetails(node: NetworkNode) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(node.project.name.uppercased())
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                
                Spacer()
                
                Button {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        selectedNode = nil
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                }
            }
            
            HStack(spacing: 16) {
                VStack(spacing: 2) {
                    Text("\(node.connectionCount)")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(node.project.color)
                    
                    Text("VERBINDUNGEN")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                
                VStack(spacing: 2) {
                    Text(formatTime(node.totalTime))
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                    
                    Text("GESAMTZEIT")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                
                VStack(spacing: 2) {
                    Text("\(Int(node.influence * 100))%")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.cyan)
                    
                    Text("EINFLUSS")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE
                .stroke(node.project.color.opacity(0.3), lineWidth: 1)
        )
    }
    
    private func networkSummary(data: ProjectNetworkData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("NETZWERK-ÜBERSICHT")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                .tracking(1.0)
            
            HStack(spacing: 20) {
                VStack(spacing: 2) {
                    Text("\(data.nodes.count)")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                    
                    Text("PROJEKTE")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                
                VStack(spacing: 2) {
                    Text("\(data.connections.count)")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.cyan)
                    
                    Text("VERBINDUNGEN")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                
                VStack(spacing: 2) {
                    Text(String(format: "%.1f", data.networkDensity))
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.blue)
                    
                    Text("DICHTE")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                
                if let mostConnected = data.nodes.max(by: { $0.connectionCount < $1.connectionCount }) {
                    VStack(spacing: 8) {
                        HStack {
                            Circle()
                                .fill(mostConnected.project.color)
                                .frame(width: 8, height: 8)
                            
                            Text(mostConnected.project.name)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                                .lineLimit(1)
                        }
                        Text("ZENTRAL")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                    }
                }
            }
        }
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
    
    private func loadNetworkData() {
        guard let dataManager = dataManager else { return }
        
        Task {
            let data = await calculateNetworkData(dataManager: dataManager, timeframe: timeframe)
            await MainActor.run {
                self.networkData = data
            }
        }
    }
}

// ADAPTIVE StatCard Component
struct StatCard<Content: View>: View {
    let title: String
    let gradientColors: [Color]
    let onInfoTap: (() -> Void)?
    let content: () -> Content
    
    @Environment(\.colorScheme) private var colorScheme
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    init(
        title: String,
        gradientColors: [Color] = [.blue],
        onInfoTap: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.gradientColors = gradientColors
        self.onInfoTap = onInfoTap
        self.content = content
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .black, design: .default))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                    .tracking(1.0)
                
                Spacer()
                
                if let onInfoTap = onInfoTap {
                    Button {
                        onInfoTap()
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.cyan)
                    }
                }
            }
            .padding(.bottom, 35)
            
            content()
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE
                .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE
                .shadow(color: colors.shadowColor, radius: 8, x: 0, y: 4)  // 🎨 ADAPTIVE
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            LinearGradient(
                                colors: gradientColors,
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 3)
                        .mask(
                            VStack {
                                Rectangle().frame(height: 3)
                                Spacer()
                            }
                        )
                )
        )
    }
}

// MARK: - Supporting Models und Network Calculation Functions
struct ProjectPerformance {
    let project: Project
    let score: Int
    let totalTime: TimeInterval
    let efficiency: Double
}

// Network Data Models
struct ProjectNetworkData {
    let nodes: [NetworkNode]
    let connections: [NetworkConnection]
    let networkDensity: Double
}

struct NetworkNode {
    let id: UUID
    let project: Project
    let position: CGPoint
    let size: CGFloat
    let connectionCount: Int
    let totalTime: TimeInterval
    let influence: Double
}

struct NetworkConnection {
    let id: UUID
    let fromProjectId: UUID
    let toProjectId: UUID
    let strength: Double
    let type: ConnectionType
    let description: String
}

enum ConnectionType {
    case temporal, categorical, workflow, resource
    
    var displayName: String {
        switch self {
        case .temporal: return "ZEITLICH"
        case .categorical: return "KATEGORIE"
        case .workflow: return "WORKFLOW"
        case .resource: return "RESSOURCE"
        }
    }
}

// MARK: - Network Calculation Functions
func calculateNetworkData(dataManager: DataManager, timeframe: TimeFrame) async -> ProjectNetworkData {
    let projects = dataManager.fetchProjects()
    let entries = fetchTimeEntries(for: timeframe, dataManager: dataManager)
    
    let nodes = calculateNetworkNodes(projects: projects, entries: entries)
    let connections = calculateNetworkConnections(projects: projects, entries: entries)
    
    let maxConnections = projects.count * (projects.count - 1) / 2
    let networkDensity = maxConnections > 0 ? Double(connections.count) / Double(maxConnections) : 0.0
    
    return ProjectNetworkData(
        nodes: nodes,
        connections: connections,
        networkDensity: networkDensity
    )
}

func calculateNetworkNodes(projects: [Project], entries: [TimeEntry]) -> [NetworkNode] {
    let projectTimes = Dictionary(grouping: entries, by: { $0.projectId })
        .mapValues { entries in entries.reduce(0) { $0 + $1.duration } }
    
    let maxTime = projectTimes.values.max() ?? 1
    
    return projects.enumerated().map { index, project in
        let totalTime = projectTimes[project.id] ?? 0
        let normalizedTime = totalTime / maxTime
        
        let angle = Double(index) * 2 * Double.pi / Double(projects.count)
        let radius = 0.3 + normalizedTime * 0.1
        let position = CGPoint(
            x: 0.5 + radius * cos(angle),
            y: 0.5 + radius * sin(angle)
        )
        
        let size: CGFloat = 16 + CGFloat(normalizedTime * 18)
        let connectionCount = calculateConnectionCount(for: project, in: projects, entries: entries)
        let influence = Double(connectionCount) / Double(max(1, projects.count - 1))
        
        return NetworkNode(
            id: project.id,
            project: project,
            position: position,
            size: size,
            connectionCount: connectionCount,
            totalTime: totalTime,
            influence: influence
        )
    }
}

func calculateNetworkConnections(projects: [Project], entries: [TimeEntry]) -> [NetworkConnection] {
    var connections: [NetworkConnection] = []
    
    for i in 0..<projects.count {
        for j in (i+1)..<projects.count {
            let project1 = projects[i]
            let project2 = projects[j]
            
            let temporalStrength = calculateTemporalConnection(project1: project1, project2: project2, entries: entries)
            let categoricalStrength = calculateCategoricalConnection(project1: project1, project2: project2)
            
            let maxStrength = max(temporalStrength, categoricalStrength)
            
            if maxStrength > 0.2 {
                let connectionType: ConnectionType = temporalStrength > categoricalStrength ? .temporal : .categorical
                let description = generateConnectionDescription(type: connectionType, strength: maxStrength)
                
                let connection = NetworkConnection(
                    id: UUID(),
                    fromProjectId: project1.id,
                    toProjectId: project2.id,
                    strength: maxStrength,
                    type: connectionType,
                    description: description
                )
                
                connections.append(connection)
            }
        }
    }
    
    return connections
}

func calculateConnectionCount(for project: Project, in projects: [Project], entries: [TimeEntry]) -> Int {
    var count = 0
    
    for otherProject in projects {
        if otherProject.id != project.id {
            let temporalConnection = calculateTemporalConnection(project1: project, project2: otherProject, entries: entries)
            let categoricalConnection = calculateCategoricalConnection(project1: project, project2: otherProject)
            let maxConnection = max(temporalConnection, categoricalConnection)
            
            if maxConnection > 0.15 {
                count += 1
            }
        }
    }
    
    return count
}

func calculateTemporalConnection(project1: Project, project2: Project, entries: [TimeEntry]) -> Double {
    let entries1 = entries.filter { $0.projectId == project1.id }
    let entries2 = entries.filter { $0.projectId == project2.id }
    
    guard !entries1.isEmpty && !entries2.isEmpty else { return 0.0 }
    
    let calendar = Calendar.current
    
    let dayEntries1 = Dictionary(grouping: entries1) { entry in
        calendar.startOfDay(for: entry.startTime)
    }
    let dayEntries2 = Dictionary(grouping: entries2) { entry in
        calendar.startOfDay(for: entry.startTime)
    }
    
    let days1 = Set(dayEntries1.keys)
    let days2 = Set(dayEntries2.keys)
    let commonDays = days1.intersection(days2)
    let allDays = days1.union(days2)
    
    guard !allDays.isEmpty else { return 0.0 }
    
    let overlapRatio = Double(commonDays.count) / Double(allDays.count)
    return min(1.0, overlapRatio)
}

func calculateCategoricalConnection(project1: Project, project2: Project) -> Double {
    let categories1 = Set(project1.categories.map { $0.timerFunction })
    let categories2 = Set(project2.categories.map { $0.timerFunction })
    
    let overlap = categories1.intersection(categories2).count
    let union = categories1.union(categories2).count
    
    return union > 0 ? Double(overlap) / Double(union) : 0.0
}

func generateConnectionDescription(type: ConnectionType, strength: Double) -> String {
    let strengthText = strength > 0.7 ? "Starke" : strength > 0.4 ? "Mittlere" : "Schwache"
    
    switch type {
    case .temporal:
        return "\(strengthText) zeitliche Überschneidung in der Bearbeitung"
    case .categorical:
        return "\(strengthText) Ähnlichkeit in Kategorien und Arbeitsweise"
    case .workflow:
        return "\(strengthText) Abhängigkeit im Arbeitsablauf"
    case .resource:
        return "\(strengthText) Verbindung durch geteilte Ressourcen"
    }
}

func fetchTimeEntries(for timeframe: TimeFrame, dataManager: DataManager) -> [TimeEntry] {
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
        .filter { $0.startTime >= startDate }
}

#Preview {
    MobileStatisticsView()
        .preferredColorScheme(.light)  // Test Light Mode
}
