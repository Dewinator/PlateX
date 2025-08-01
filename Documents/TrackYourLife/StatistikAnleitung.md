# TrackYourLife - Mobile Statistik View Implementation Guide

## Inhaltsverzeichnis
1. [Datenstruktur & Requirements](#datenstruktur--requirements)
2. [View-Architektur](#view-architektur)
3. [Einzelne Karten-Implementierung](#einzelne-karten-implementierung)
4. [Datenberechnungen](#datenberechnungen)
5. [Performance & Optimierung](#performance--optimierung)
6. [Accessibility & UX](#accessibility--ux)

---

## Datenstruktur & Requirements

### Benötigte Datenmodelle

```swift
// Erweiterte Statistik-Datenmodelle
struct StatisticsData {
    let timeframe: TimeFrame
    let totalTime: TimeInterval
    let projects: [ProjectStatistic]
    let dailyGoals: [DailyGoal]
    let insights: ProductivityInsights
    let timeline: [TimelineEntry]
}

struct ProjectStatistic {
    let project: Project
    let totalTime: TimeInterval
    let categories: [CategoryStatistic]
    let efficiency: Double // 0.0 - 1.0
    let goalProgress: Double // 0.0 - 1.0
}

struct CategoryStatistic {
    let category: Category
    let timeSpent: TimeInterval
    let sessionCount: Int
    let averageSessionLength: TimeInterval
    let efficiency: Double
}

struct ProductivityInsights {
    let aiScore: Int // 0-100
    let peakHour: Int // 0-23
    let optimalWorkBlocks: TimeInterval
    let streakDays: Int
    let bestDay: Date
    let bestDayTime: TimeInterval
}

struct TimelineEntry {
    let timestamp: Date
    let category: Category
    let duration: TimeInterval
    let intensity: Double // 0.0 - 1.0
}

enum TimeFrame: CaseIterable {
    case today, week, month, year
    
    var displayName: String {
        switch self {
        case .today: return "HEUTE"
        case .week: return "WOCHE"
        case .month: return "MONAT"
        case .year: return "JAHR"
        }
    }
}
```

---

## View-Architektur

### Haupt-SwiftUI View Struktur

```swift
struct MobileStatisticsView: View {
    @Environment(\.dataManager) private var dataManager
    @State private var selectedTimeframe: TimeFrame = .today
    @State private var statisticsData: StatisticsData?
    @State private var showingDetailSheet = false
    @State private var selectedCard: StatisticCard?
    @State private var isLoading = true
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea(.all)
                
                if isLoading {
                    loadingView
                } else {
                    mainContent
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            loadStatistics()
        }
        .onChange(of: selectedTimeframe) { _, newTimeframe in
            loadStatistics(for: newTimeframe)
        }
    }
    
    private var mainContent: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                headerSection
                timeframeSelector
                statisticsCards
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 100)
        }
    }
}
```

---

## Einzelne Karten-Implementierung

### 1. Summary Card

**Icon:** `chart.bar.fill`

**Benötigte Daten:**
```swift
struct SummaryCardData {
    let totalTime: TimeInterval        // Aus: TimeEntry.duration (heute summiert)
    let efficiency: Double             // Berechnet: productive_time / total_time
    let completedGoals: Int           // Aus: WeeklyQuota vs tatsächliche Zeit
    let activeProjects: Int           // Anzahl Projekte mit Zeit > 0 heute
}
```

**Datenquelle & Berechnung:**
```swift
func calculateSummaryData(for timeframe: TimeFrame) -> SummaryCardData {
    let entries = fetchTimeEntries(for: timeframe)
    
    let totalTime = entries.reduce(0) { $0 + $1.duration }
    
    // Effizienz basierend auf Timer vs. tatsächlich genutzte Zeit
    let plannedTime = calculatePlannedTime(for: timeframe)
    let efficiency = min(1.0, totalTime / plannedTime)
    
    let activeProjects = Set(entries.map { $0.projectId }).count
    
    return SummaryCardData(
        totalTime: totalTime,
        efficiency: efficiency,
        completedGoals: calculateGoalCompletion(for: timeframe),
        activeProjects: activeProjects
    )
}
```

**SwiftUI Implementation:**
```swift
struct SummaryCard: View {
    let data: SummaryCardData
    
    var body: some View {
        StatCard(
            title: "HEUTE", 
            icon: "chart.bar.fill",
            gradientColors: [.blue, .purple]
        ) {
            HStack(spacing: 30) {
                SummaryMetric(
                    value: formatTime(data.totalTime),
                    label: "Gesamtzeit"
                )
                
                SummaryMetric(
                    value: "\(Int(data.efficiency * 100))%",
                    label: "Effizienz"
                )
            }
        }
    }
}
```

### 2. Orbital Time Distribution

**Icon:** `globe`

**Benötigte Daten:**
```swift
struct OrbitalData {
    let projects: [OrbitalProject]
    let totalTime: TimeInterval
}

struct OrbitalProject {
    let project: Project
    let timeSpent: TimeInterval       // Aus: TimeEntry.duration (pro Projekt)
    let percentage: Double            // timeSpent / totalTime
    let orbitRadius: CGFloat          // Berechnet basierend auf percentage
    let icon: String                  // Projekt-spezifisches SF Symbol
    let rotationSpeed: Double         // Animationsgeschwindigkeit
}
```

**Datenberechnung:**
```swift
func calculateOrbitalData(for timeframe: TimeFrame) -> OrbitalData {
    let projects = dataManager?.fetchProjects() ?? []
    let entries = fetchTimeEntries(for: timeframe)
    
    let projectTimes = Dictionary(grouping: entries, by: { $0.projectId })
        .mapValues { entries in
            entries.reduce(0) { $0 + $1.duration }
        }
    
    let totalTime = projectTimes.values.reduce(0, +)
    
    let orbitalProjects = projects.compactMap { project -> OrbitalProject? in
        guard let timeSpent = projectTimes[project.id], timeSpent > 0 else { return nil }
        
        let percentage = timeSpent / totalTime
        // Je mehr Zeit, desto näher zur Mitte (kleinerer Radius)
        let orbitRadius = CGFloat(120 - (percentage * 60)) // 60-120px Radius
        
        return OrbitalProject(
            project: project,
            timeSpent: timeSpent,
            percentage: percentage,
            orbitRadius: orbitRadius,
            icon: getProjectIcon(project), // SF Symbol
            rotationSpeed: 15.0 + (percentage * 10) // 15-25s Rotation
        )
    }
    .sorted { $0.timeSpent > $1.timeSpent } // Größte zuerst
    
    return OrbitalData(projects: orbitalProjects, totalTime: totalTime)
}

func getProjectIcon(_ project: Project) -> String {
    // Projekt-spezifische SF Symbols basierend auf Namen oder Typ
    switch project.name.lowercased() {
    case let name where name.contains("mobile") || name.contains("app"):
        return "iphone"
    case let name where name.contains("website") || name.contains("web"):
        return "globe"
    case let name where name.contains("design"):
        return "paintbrush.fill"
    case let name where name.contains("marketing"):
        return "megaphone.fill"
    case let name where name.contains("backend") || name.contains("api"):
        return "server.rack"
    default:
        return "folder.fill"
    }
}
```

**SwiftUI Implementation:**
```swift
struct OrbitalCard: View {
    let data: OrbitalData
    
    var body: some View {
        StatCard(title: "ZEITVERTEILUNG", icon: "globe") {
            ZStack {
                // Zentraler Timer
                Circle()
                    .fill(RadialGradient(
                        colors: [Color.blue.opacity(0.3), Color.blue.opacity(0.1)],
                        center: .center,
                        startRadius: 5,
                        endRadius: 30
                    ))
                    .frame(width: 60, height: 60)
                    .overlay(
                        Image(systemName: "timer")
                            .font(.title2)
                            .foregroundColor(.blue)
                    )
                
                // Orbital Ringe und Planeten
                ForEach(Array(data.projects.enumerated()), id: \.element.project.id) { index, orbitalProject in
                    OrbitalRing(
                        project: orbitalProject,
                        index: index
                    )
                }
            }
            .frame(height: 200)
        }
    }
}

struct OrbitalRing: View {
    let project: OrbitalProject
    let index: Int
    @State private var rotationAngle: Double = 0
    
    var body: some View {
        Circle()
            .stroke(project.project.color.opacity(0.3), lineWidth: 1)
            .frame(width: project.orbitRadius * 2, height: project.orbitRadius * 2)
            .overlay(
                // Rotierender Planet
                ZStack {
                    Circle()
                        .fill(project.project.color)
                        .frame(width: 16, height: 16)
                    
                    Image(systemName: project.icon)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.white)
                }
                .offset(y: -project.orbitRadius)
                .rotationEffect(.degrees(rotationAngle))
                .onTapGesture {
                    showProjectDetail(project.project)
                }
            )
            .onAppear {
                withAnimation(
                    .linear(duration: project.rotationSpeed)
                    .repeatForever(autoreverses: false)
                ) {
                    rotationAngle = 360
                }
            }
    }
}
```

### 3. Daily Goals Progress

**Icon:** `target`

**Benötigte Daten:**
```swift
struct ProgressData {
    let goals: [GoalProgress]
}

struct GoalProgress {
    let category: Category
    let targetMinutes: Int           // Aus: WeeklyQuota.minutes (für heute)
    let actualMinutes: Int           // Aus: TimeEntry.duration summiert
    let progress: Double             // actualMinutes / targetMinutes
    let isCompleted: Bool           // progress >= 1.0
    let shimmerActive: Bool         // Läuft heute noch ein Timer?
}
```

**Datenberechnung:**
```swift
func calculateProgressData(for timeframe: TimeFrame) -> ProgressData {
    let projects = dataManager?.fetchProjects() ?? []
    let today = getCurrentWeekday()
    let entries = fetchTimeEntries(for: timeframe)
    
    var goals: [GoalProgress] = []
    
    for project in projects {
        for category in project.categories {
            // Hole Tagesziel für heute
            guard let quota = category.getQuota(for: today),
                  quota.minutes > 0 else { continue }
            
            // Berechne tatsächlich verbrachte Zeit
            let categoryEntries = entries.filter { 
                $0.projectId == project.id && $0.categoryId == category.id 
            }
            let actualMinutes = Int(categoryEntries.reduce(0) { $0 + $1.duration } / 60)
            
            // Prüfe ob Timer läuft
            let shimmerActive = isTimerRunning(for: category.id)
            
            goals.append(GoalProgress(
                category: category,
                targetMinutes: quota.minutes,
                actualMinutes: actualMinutes,
                progress: Double(actualMinutes) / Double(quota.minutes),
                isCompleted: actualMinutes >= quota.minutes,
                shimmerActive: shimmerActive
            ))
        }
    }
    
    return ProgressData(goals: goals.sorted { $0.progress > $1.progress })
}
```

### 4. Zeit-Kristalle

**Icon:** `diamond.fill`

**Benötigte Daten:**
```swift
struct CrystalData {
    let crystals: [TimeCrystal]
    let totalEnergy: TimeInterval    // Summe aller Kristall-Zeiten
}

struct TimeCrystal {
    let category: Category
    let timeSpent: TimeInterval      // Aus: TimeEntry.duration summiert
    let size: CrystalSize           // Berechnet basierend auf timeSpent
    let energy: Double              // 0.0 - 1.0 basierend auf Aktivität
    let isGrowing: Bool             // Timer läuft gerade?
}

enum CrystalSize: CaseIterable {
    case small, medium, large, huge
    
    var dimension: CGFloat {
        switch self {
        case .small: return 35
        case .medium: return 45  
        case .large: return 55
        case .huge: return 65
        }
    }
    
    var minMinutes: Int {
        switch self {
        case .small: return 0
        case .medium: return 60    // 1h
        case .large: return 180    // 3h  
        case .huge: return 300     // 5h
        }
    }
}
```

**Datenberechnung:**
```swift
func calculateCrystalData(for timeframe: TimeFrame) -> CrystalData {
    let entries = fetchTimeEntries(for: timeframe)
    let categoryTimes = Dictionary(grouping: entries, by: { $0.categoryId })
        .mapValues { entries in
            entries.reduce(0) { $0 + $1.duration }
        }
    
    let crystals = categoryTimes.compactMap { (categoryId, timeSpent) -> TimeCrystal? in
        guard let category = findCategory(by: categoryId),
              timeSpent > 0 else { return nil }
        
        let minutes = Int(timeSpent / 60)
        let size = CrystalSize.allCases.last { $0.minMinutes <= minutes } ?? .small
        
        // Energy basierend auf Recent Activity
        let recentEntries = entries.filter { 
            $0.categoryId == categoryId && 
            $0.startTime > Date().addingTimeInterval(-3600) // Letzte Stunde
        }
        let energy = recentEntries.isEmpty ? 0.3 : 1.0
        
        return TimeCrystal(
            category: category,
            timeSpent: timeSpent,
            size: size,
            energy: energy,
            isGrowing: isTimerRunning(for: categoryId)
        )
    }
    .sorted { $0.timeSpent > $1.timeSpent }
    .prefix(3) // Nur Top 3 anzeigen
    
    let totalEnergy = crystals.reduce(0) { $0 + $1.timeSpent }
    
    return CrystalData(crystals: Array(crystals), totalEnergy: totalEnergy)
}
```

**SwiftUI Implementation:**
```swift
struct CrystalCard: View {
    let data: CrystalData
    
    var body: some View {
        StatCard(title: "ZEIT-KRISTALLE", icon: "diamond.fill") {
            VStack(spacing: 15) {
                HStack(spacing: 20) {
                    ForEach(data.crystals, id: \.category.id) { crystal in
                        CrystalView(crystal: crystal)
                    }
                }
                
                Text("Kristall-Energie: \(formatTime(data.totalEnergy))")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }
}

struct CrystalView: View {
    let crystal: TimeCrystal
    @State private var floatOffset: CGFloat = 0
    
    var body: some View {
        VStack(spacing: 8) {
            // Kristall-Shape
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: [crystal.category.color, crystal.category.color.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: crystal.size.dimension, height: crystal.size.dimension)
                .rotationEffect(.degrees(45))
                .shadow(
                    color: crystal.category.color.opacity(0.5),
                    radius: crystal.isGrowing ? 8 : 4,
                    x: 0,
                    y: 4
                )
                .offset(y: floatOffset)
                .onAppear {
                    withAnimation(
                        .easeInOut(duration: 3)
                        .repeatForever(autoreverses: true)
                    ) {
                        floatOffset = -8
                    }
                }
            
            // Zeit-Label
            Text(formatTime(crystal.timeSpent))
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(crystal.category.color)
        }
    }
}
```

### 5. Insights Grid

**Icon:** `bolt.fill`

**Benötigte Daten:**
```swift
struct InsightsData {
    let streakDays: Int              // Berechnet: Aufeinanderfolgende Tage mit Aktivität
    let peakHour: String            // Produktivste Stunde (z.B. "9:30")
    let weekTotal: TimeInterval     // Gesamtzeit diese Woche
    let recordDay: TimeInterval     // Beste Tageszeit ever
}
```

**Datenberechnung:**
```swift
func calculateInsights(for timeframe: TimeFrame) -> InsightsData {
    // 1. Streak Berechnung
    let streakDays = calculateStreakDays()
    
    // 2. Peak Hour Analyse
    let peakHour = calculatePeakHour()
    
    // 3. Wochensumme
    let weekEntries = fetchTimeEntries(for: .week)
    let weekTotal = weekEntries.reduce(0) { $0 + $1.duration }
    
    // 4. Rekord Tag
    let recordDay = calculateRecordDay()
    
    return InsightsData(
        streakDays: streakDays,
        peakHour: peakHour,
        weekTotal: weekTotal,
        recordDay: recordDay
    )
}

private func calculateStreakDays() -> Int {
    let calendar = Calendar.current
    var streak = 0
    var currentDate = Date()
    
    while true {
        let entries = fetchTimeEntries(for: currentDate)
        let dayTotal = entries.reduce(0) { $0 + $1.duration }
        
        // Mindestens 30 Minuten für einen "produktiven Tag"
        if dayTotal >= 1800 { // 30 * 60 Sekunden
            streak += 1
            currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate)!
        } else {
            break
        }
    }
    
    return streak
}

private func calculatePeakHour() -> String {
    let entries = fetchTimeEntries(for: .week)
    let hourlyData = Dictionary(grouping: entries) { entry in
        Calendar.current.component(.hour, from: entry.startTime)
    }
    
    let peakHour = hourlyData.max { first, second in
        let firstTotal = first.value.reduce(0) { $0 + $1.duration }
        let secondTotal = second.value.reduce(0) { $0 + $1.duration }
        return firstTotal < secondTotal
    }?.key ?? 9
    
    return String(format: "%d:00", peakHour)
}
```

### 6. Produktivitäts-KI

**Icon:** `brain.head.profile`

**Benötigte Daten:**
```swift
struct AIInsightsData {
    let aiScore: Int                 // 0-100 Produktivitätsscore
    let optimalBlocks: String       // "2h Blöcke"
    let efficiency: Double          // Aktuelle Effizienz
    let recommendations: [String]   // KI-Empfehlungen
}
```

**KI-Score Berechnung:**
```swift
func calculateAIScore(for timeframe: TimeFrame) -> Int {
    let entries = fetchTimeEntries(for: timeframe)
    
    var score = 0
    
    // 1. Zeitkonsistenz (25 Punkte)
    let consistency = calculateConsistency(entries)
    score += Int(consistency * 25)
    
    // 2. Zielerreichung (25 Punkte)  
    let goalAchievement = calculateGoalAchievement(entries)
    score += Int(goalAchievement * 25)
    
    // 3. Focus-Time (25 Punkte)
    let focusQuality = calculateFocusQuality(entries)
    score += Int(focusQuality * 25)
    
    // 4. Work-Life Balance (25 Punkte)
    let balance = calculateWorkLifeBalance(entries)
    score += Int(balance * 25)
    
    return min(100, max(0, score))
}

private func calculateFocusQuality(_ entries: [TimeEntry]) -> Double {
    // Bewerte Sessions: Länger = besser, aber nicht zu lang
    let sessionLengths = entries.map { $0.duration / 60 } // in Minuten
    
    let optimalLength: Double = 90 // 1.5 Stunden optimal
    let scores = sessionLengths.map { length in
        if length < 15 { return 0.2 } // Zu kurz
        if length > 240 { return 0.6 } // Zu lang (Burnout-Gefahr)
        
        // Nähe zu optimal bewerten
        let distance = abs(length - optimalLength)
        return max(0.3, 1.0 - (distance / optimalLength))
    }
    
    return scores.isEmpty ? 0 : scores.reduce(0, +) / Double(scores.count)
}
```

**SwiftUI Implementation:**
```swift
struct NeuralNetworkCard: View {
    let data: AIInsightsData
    
    var body: some View {
        StatCard(title: "PRODUKTIVITÄTS-KI", icon: "brain.head.profile") {
            VStack(spacing: 15) {
                // Neural Network Visualization
                neuralNetworkView
                
                // KI Metrics
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("KI-Score: \(data.aiScore)/100")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                        
                        Text("Optimal: \(data.optimalBlocks)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    
                    Spacer()
                }
            }
        }
    }
    
    private var neuralNetworkView: some View {
        ZStack {
            // Neural Nodes
            neuralNode(at: CGPoint(x: 20, y: 20), color: .blue, delay: 0)
            neuralNode(at: CGPoint(x: 120, y: 20), color: .green, delay: 0.5)
            neuralNode(at: CGPoint(x: 20, y: 80), color: .orange, delay: 1.0)
            neuralNode(at: CGPoint(x: 120, y: 80), color: .purple, delay: 1.5)
            neuralNode(at: CGPoint(x: 70, y: 50), color: .pink, delay: 2.0)
            
            // Neural Connections
            neuralConnection(from: CGPoint(x: 30, y: 20), to: CGPoint(x: 110, y: 20))
            neuralConnection(from: CGPoint(x: 30, y: 80), to: CGPoint(x: 110, y: 80))
        }
        .frame(height: 100)
    }
    
    private func neuralNode(at position: CGPoint, color: Color, delay: Double) -> some View {
        Circle()
            .fill(color)
            .frame(width: 10, height: 10)
            .position(position)
            .overlay(
                Circle()
                    .stroke(color.opacity(0.5), lineWidth: 2)
                    .frame(width: 14, height: 14)
                    .position(position)
                    .scaleEffect(1.0)
                    .animation(
                        .easeInOut(duration: 2)
                        .repeatForever(autoreverses: true)
                        .delay(delay),
                        value: 1.0
                    )
            )
    }
    
    private func neuralConnection(from start: CGPoint, to end: CGPoint) -> some View {
        Path { path in
            path.move(to: start)
            path.addLine(to: end)
        }
        .stroke(
            LinearGradient(
                colors: [Color.clear, Color.orange.opacity(0.5), Color.clear],
                startPoint: .leading,
                endPoint: .trailing
            ),
            lineWidth: 1
        )
    }
}
```

### 7. Aktivitäts-Timeline

**Icon:** `waveform.path.ecg`

**Benötigte Daten:**
```swift
struct TimelineData {
    let timeSlots: [TimeSlot]       // 24 Stunden aufgeteilt
    let activityPeaks: [ActivityPeak] // Haupt-Aktivitätsphasen
}

struct TimeSlot {
    let hour: Int                   // 0-23
    let activity: Double           // 0.0 - 1.0 Aktivitätslevel
    let dominantCategory: Category? // Hauptkategorie in dieser Stunde
    let totalMinutes: Int          // Gesamtminuten in dieser Stunde
}

struct ActivityPeak {
    let startHour: Int
    let endHour: Int
    let intensity: Double          // 0.0 - 1.0
    let category: Category
}
```

**Timeline Berechnung:**
```swift
func calculateTimelineData(for timeframe: TimeFrame) -> TimelineData {
    let entries = fetchTimeEntries(for: timeframe)
    let calendar = Calendar.current
    
    // Erstelle 24-Stunden Slots
    var timeSlots: [TimeSlot] = []
    
    for hour in 0..<24 {
        let hourEntries = entries.filter { entry in
            calendar.component(.hour, from: entry.startTime) == hour
        }
        
        let totalMinutes = Int(hourEntries.reduce(0) { $0 + $1.duration } / 60)
        let activity = min(1.0, Double(totalMinutes) / 60.0) // Max 1 Stunde = 100%
        
        // Finde dominante Kategorie
        let categoryTimes = Dictionary(grouping: hourEntries, by: { $0.categoryId })
            .mapValues { entries in entries.reduce(0) { $0 + $1.duration } }
        
        let dominantCategoryId = categoryTimes.max { $0.value < $1.value }?.key
        let dominantCategory = dominantCategoryId.flatMap { findCategory(by: $0) }
        
        timeSlots.append(TimeSlot(
            hour: hour,
            activity: activity,
            dominantCategory: dominantCategory,
            totalMinutes: totalMinutes
        ))
    }
    
    // Erkenne Activity Peaks (3+ aufeinanderfolgende aktive Stunden)
    let activityPeaks = identifyActivityPeaks(from: timeSlots)
    
    return TimelineData(timeSlots: timeSlots, activityPeaks: activityPeaks)
}
```

---

## Datenberechnungen & Formeln

### Effizienz-Berechnung
```swift
func calculateEfficiency(entries: [TimeEntry], quotas: [WeeklyQuota]) -> Double {
    let actualTime = entries.reduce(0) { $0 + $1.duration }
    let plannedTime = quotas.reduce(0) { $0 + Double($1.minutes * 60) }
    
    guard plannedTime > 0 else { return 0 }
    
    // Effizienz = min(1.0, actual/planned)
    // Über 100% ist nicht effizienter, sondern evtl. Überarbeitung
    return min(1.0, actualTime / plannedTime)
}
```

### Streak-Berechnung
```swift
func calculateProductivityStreak() -> Int {
    let calendar = Calendar.current
    var streak = 0
    var date = Date()
    
    let minimumDailyMinutes = 30 // Mindestens 30min für produktiven Tag
    
    while true {
        let dayEntries = fetchTimeEntries(for: date)
        let dayMinutes = dayEntries.reduce(0) { $0 + $1.duration } / 60
        
        if dayMinutes >= minimumDailyMinutes {
            streak += 1
            date = calendar.date(byAdding: .day, value: -1, to: date)!
        } else {
            break
        }
    }
    
    return streak
}
```

### Peak-Hour Analyse
```swift
func findPeakProductivityHour() -> (hour: Int, productivity: Double) {
    let entries = fetchTimeEntries(for: .week)
    let calendar = Calendar.current
    
    var hourlyProductivity: [Int: [Double]] = [:]
    
    // Sammle Produktivitätswerte pro Stunde über die Woche
    for entry in entries {
        let hour = calendar.component(.hour, from: entry.startTime)
        let productivity = calculateSessionProductivity(entry)
        
        hourlyProductivity[hour, default: []].append(productivity)
    }
    
    // Finde Stunde mit höchster durchschnittlicher Produktivität
    let averages = hourlyProductivity.mapValues { values in
        values.reduce(0, +) / Double(values.count)
    }
    
    let peak = averages.max { $0.value < $1.value }
    return (hour: peak?.key ?? 9, productivity: peak?.value ?? 0)
}

private func calculateSessionProductivity(_ entry: TimeEntry) -> Double {
    // Faktoren für Produktivität:
    // 1. Session-Länge (optimal: 60-120 min)
    // 2. Timer-Typ (Timer > Stopwatch > Timestamp)
    // 3. Tageszeit (9-17 Uhr = höher)
    
    let sessionMinutes = entry.duration / 60
    let lengthScore = calculateLengthScore(sessionMinutes)
    let typeScore = calculateTypeScore(entry.timerFunction)
    let timeScore = calculateTimeScore(entry.startTime)
    
    return (lengthScore + typeScore + timeScore) / 3.0
}
```

---

## Performance & Optimierung

### Daten-Caching
```swift
class StatisticsDataManager: ObservableObject {
    @Published var cachedData: [TimeFrame: StatisticsData] = [:]
    private let cacheTimeout: TimeInterval = 300 // 5 Minuten
    private var lastUpdate: [TimeFrame: Date] = [:]
    
    func getStatistics(for timeframe: TimeFrame) async -> StatisticsData {
        // Prüfe Cache
        if let cached = cachedData[timeframe],
           let lastUpdate = lastUpdate[timeframe],
           Date().timeIntervalSince(lastUpdate) < cacheTimeout {
            return cached
        }
        
        // Lade neue Daten
        let data = await calculateStatistics(for: timeframe)
        
        DispatchQueue.main.async {
            self.cachedData[timeframe] = data
            self.lastUpdate[timeframe] = Date()
        }
        
        return data
    }
}
```

### Lazy Loading
```swift
struct StatisticsCard: View {
    let cardType: StatisticCardType
    @State private var data: StatisticCardData?
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if isLoading {
                SkeletonCard()
            } else if let data = data {
                renderCard(with: data)
            }
        }
        .task {
            await loadData()
        }
    }
    
    private func loadData() async {
        defer { isLoading = false }
        
        switch cardType {
        case .orbital:
            data = await calculateOrbitalData()
        case .progress:
            data = await calculateProgressData()
        // ... weitere Cases
        }
    }
}
```

### Basis StatCard Component
```swift
struct StatCard<Content: View>: View {
    let title: String
    let icon: String
    let gradientColors: [Color]
    let content: () -> Content
    
    init(
        title: String,
        icon: String,
        gradientColors: [Color] = [.blue],
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.gradientColors = gradientColors
        self.content = content
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Card Header
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .black, design: .default))
                    .foregroundColor(.white)
                    .tracking(1.0)
                
                Spacer()
                
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(gradientColors.first ?? .blue)
            }
            .padding(.bottom, 20)
            
            // Card Content
            content()
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.03))
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                .overlay(
                    // Top Border Gradient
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
                                Rectangle()
                                    .frame(height: 3)
                                Spacer()
                            }
                        )
                )
        )
    }
}
```

---

## Accessibility & UX

### VoiceOver Support
```swift
extension OrbitalCard {
    var accessibilityDescription: String {
        let projects = data.projects.map { project in
            "\(project.project.name): \(formatTime(project.timeSpent))"
        }.joined(separator: ", ")
        
        return "Zeitverteilung. Gesamtzeit: \(formatTime(data.totalTime)). Projekte: \(projects)"
    }
}
```

### Haptic Feedback
```swift
private func provideFeedback(for interaction: InteractionType) {
    switch interaction {
    case .cardTap:
        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.impactOccurred()
        
    case .dataUpdate:
        let notification = UINotificationFeedbackGenerator()
        notification.notificationOccurred(.success)
        
    case .error:
        let notification = UINotificationFeedbackGenerator()
        notification.notificationOccurred(.error)
    }
}
```

### Reduced Motion Support
```swift
@Environment(\.accessibilityReduceMotion) var reduceMotion

private var animationDuration: Double {
    reduceMotion ? 0.0 : 1.0
}

private var shouldAnimate: Bool {
    !reduceMotion
}
```

---

## Implementierungs-Reihenfolge

1. **Phase 1: Datenmodelle** (Tag 1-2)
   - StatisticsData Strukturen erstellen
   - Datenberechnung-Funktionen implementieren
   - Basis-Tests schreiben

2. **Phase 2: UI-Grundgerüst** (Tag 3-4)
   - StatCard Basis-Component
   - Navigation & Timeframe-Selector
   - Loading States

3. **Phase 3: Einfache Karten** (Tag 5-7)
   - Summary Card
   - Progress Bars
   - Insights Grid

4. **Phase 4: Komplexe Visualisierungen** (Tag 8-12)
   - Orbital View mit Animationen
   - Zeit-Kristalle
   - Timeline

5. **Phase 5: KI & Optimierung** (Tag 13-15)
   - AI-Score Berechnung
   - Performance-Optimierung
   - Accessibility-Features

6. **Phase 6: Polish & Testing** (Tag 16-18)
   - Animationen verfeinern
   - Edge Cases behandeln
   - User Testing

---

## Icon-Mapping für Projekte

### Standard SF Symbols für Projekt-Typen:
```swift
func getProjectIcon(_ project: Project) -> String {
    let name = project.name.lowercased()
    
    switch true {
    case name.contains("mobile") || name.contains("app") || name.contains("ios"):
        return "iphone"
    case name.contains("website") || name.contains("web") || name.contains("frontend"):
        return "globe"
    case name.contains("design") || name.contains("ui") || name.contains("ux"):
        return "paintbrush.fill"
    case name.contains("marketing") || name.contains("social"):
        return "megaphone.fill"
    case name.contains("backend") || name.contains("api") || name.contains("server"):
        return "server.rack"
    case name.contains("database") || name.contains("data"):
        return "externaldrive.fill"
    case name.contains("research") || name.contains("analysis"):
        return "chart.bar.xaxis"
    case name.contains("meeting") || name.contains("client"):
        return "person.2.fill"
    case name.contains("documentation") || name.contains("docs"):
        return "doc.text.fill"
    default:
        return "folder.fill"
    }
}
```

---

Diese Implementierungsanleitung gibt dir eine vollständige Roadmap für die Umsetzung der innovativen Statistik View ohne Emojis, mit professionellen SF Symbols und klaren Datenstrukturen!