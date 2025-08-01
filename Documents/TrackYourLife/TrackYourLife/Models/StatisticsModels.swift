import Foundation
import SwiftUI

// MARK: - Main Statistics Data Structure
struct StatisticsData {
    let timeframe: TimeFrame
    let totalTime: TimeInterval
    let projects: [ProjectStatistic]
    let dailyGoals: [DailyGoal]
    let insights: ProductivityInsights
    let timeline: [TimelineEntry]
}

// MARK: - Project Statistics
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

// MARK: - Productivity Insights
struct ProductivityInsights {
    let aiScore: Int // 0-100
    let peakHour: Int // 0-23
    let optimalWorkBlocks: TimeInterval
    let streakDays: Int
    let bestDay: Date
    let bestDayTime: TimeInterval
}

// MARK: - Timeline
struct TimelineEntry {
    let timestamp: Date
    let category: Category
    let duration: TimeInterval
    let intensity: Double // 0.0 - 1.0
}

// MARK: - Daily Goals
struct DailyGoal {
    let category: Category
    let project: Project
    let targetMinutes: Int
    let achievedMinutes: Int
    let progress: Double
    let isCompleted: Bool
}

// MARK: - Time Frame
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
    
    var days: Int {
        switch self {
        case .today: return 1
        case .week: return 7
        case .month: return 30
        case .year: return 365
        }
    }
}

// MARK: - Card Specific Data Models

// Summary Card
struct SummaryCardData {
    let totalTime: TimeInterval
    let efficiency: Double
    let completedGoals: Int
    let activeProjects: Int
}

// Orbital View
struct OrbitalData {
    let projects: [OrbitalProject]
    let totalTime: TimeInterval
}

struct OrbitalProject {
    let project: Project
    let timeSpent: TimeInterval
    let percentage: Double
    let orbitRadius: CGFloat
    let icon: String
    let rotationSpeed: Double
}

// Progress Card
struct ProgressData {
    let goals: [GoalProgress]
}

struct GoalProgress {
    let category: Category
    let targetMinutes: Int
    let actualMinutes: Int
    let progress: Double
    let isCompleted: Bool
    let shimmerActive: Bool
}

// Crystal Card
struct CrystalData {
    let crystals: [TimeCrystal]
    let totalEnergy: TimeInterval
}

struct TimeCrystal {
    let category: Category
    let timeSpent: TimeInterval
    let size: CrystalSize
    let energy: Double
    let isGrowing: Bool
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

// Insights Grid
struct InsightsData {
    let streakDays: Int
    let peakHour: String
    let weekTotal: TimeInterval
    let recordDay: TimeInterval
}

// AI Insights
struct AIInsightsData {
    let aiScore: Int
    let optimalBlocks: String
    let efficiency: Double
    let recommendations: [String]
}

// Timeline Data
struct TimelineData {
    let timeSlots: [TimeSlot]
    let activityPeaks: [ActivityPeak]
}

struct TimeSlot {
    let hour: Int
    let activity: Double
    let dominantCategory: Category?
    let totalMinutes: Int
}

struct ActivityPeak {
    let startHour: Int
    let endHour: Int
    let intensity: Double
    let category: Category
}

// MARK: - Statistic Card Types
enum StatisticCardType {
    case summary
    case orbital
    case progress
    case crystals
    case insights
    case ai
    case timeline
}