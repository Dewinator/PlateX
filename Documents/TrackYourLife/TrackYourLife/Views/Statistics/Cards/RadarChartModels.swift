import SwiftUI

// MARK: - Radar Chart Data Models
struct HourlyProductivityData {
    let hourlyValues: [Int: Double] // Stunde (0-23): Produktivität (0.0-1.0)
    let timeframe: TimeFrame
    let maxValue: Double
}

struct ProjectRadarData {
    let project: Project
    let hourlyData: HourlyProductivityData
    let totalMinutes: Int
}

struct CategoryRadarData {
    let category: Category
    let hourlyData: HourlyProductivityData
    let totalMinutes: Int
}

// MARK: - Radar Point für Visualisierung
struct RadarPoint {
    let hour: Int
    let value: Double
    let position: CGPoint
    let isActive: Bool
}