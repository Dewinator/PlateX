import SwiftUI
import Foundation

struct RadarChartView: View {
    let data: [HourlyProductivityData]
    let projects: [Project]?
    let categories: [Category]?
    let size: CGFloat
    var forPDF: Bool = false
    let renderMode: RadarRenderMode
    
    @State private var selectedHour: Int?
    @State private var animationProgress: Double = 0
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    
    // 🎨 ADAPTIVE Colors - Verwende das gleiche System wie andere Views
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    // NEU: Render Modi
    enum RadarRenderMode {
        case filledAreas    // Gefüllte Flächen (aktuell)
        case outlineOnly    // Nur Umrisslinien (gewünscht)
        case both           // Fläche + Umriss
    }
    
    // Standard Constructor mit Linienmodus
    init(data: [HourlyProductivityData],
         projects: [Project]?,
         categories: [Category]?,
         size: CGFloat,
         forPDF: Bool = false,
         renderMode: RadarRenderMode = .outlineOnly) {
        self.data = data
        self.projects = projects
        self.categories = categories
        self.size = size
        self.forPDF = forPDF
        self.renderMode = renderMode
    }
    
    var body: some View {
        ZStack {
            // Background Grid - ADAPTIVE
            radarGrid
            
            // Hour Labels - ADAPTIVE
            hourLabels
            
            // Data Lines/Areas
            ForEach(Array(data.enumerated()), id: \.offset) { index, hourlyData in
                if let projects = projects, index < projects.count {
                    projectRadarLine(data: hourlyData, project: projects[index])
                } else if let categories = categories, index < categories.count {
                    categoryRadarArea(data: hourlyData, category: categories[index])
                }
            }
            
            // Interactive Overlay - ADAPTIVE
            interactiveOverlay
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.easeOut(duration: 1.5)) {
                animationProgress = 1.0
            }
        }
    }
    
    // MARK: - ADAPTIVE Radar Grid
    private var radarGrid: some View {
        ZStack {
            // Konzentrische Kreise (Werte-Ringe) - ADAPTIVE
            ForEach(1...4, id: \.self) { ring in
                Circle()
                    .stroke(
                        forPDF ?
                            Color.gray.opacity(0.3) :
                            colors.borderColor.opacity(0.6),  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                        lineWidth: 1
                    )
                    .frame(width: size * CGFloat(ring) / 4, height: size * CGFloat(ring) / 4)
            }
            
            // Stunden-Linien (24 Speichen) - ADAPTIVE
            ForEach(0..<24, id: \.self) { hour in
                Path { path in
                    let angle = Angle.degrees(Double(hour) * 15 - 90) // 15° pro Stunde
                    let center = CGPoint(x: size/2, y: size/2)
                    let outer = CGPoint(
                        x: center.x + Foundation.cos(angle.radians) * size/2,
                        y: center.y + Foundation.sin(angle.radians) * size/2
                    )
                    path.move(to: center)
                    path.addLine(to: outer)
                }
                .stroke(
                    forPDF ?
                        Color.gray.opacity(hour % 6 == 0 ? 0.4 : 0.2) :
                        colors.borderColor.opacity(hour % 6 == 0 ? 0.8 : 0.4),  // 🎨 ADAPTIVE statt Color.white.opacity
                    lineWidth: hour % 6 == 0 ? 2 : 1
                )
            }
        }
    }
    
    // MARK: - ADAPTIVE Hour Labels
    private var hourLabels: some View {
        ZStack {
            ForEach([0, 6, 12, 18], id: \.self) { hour in
                Text("\(hour):00")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(
                        forPDF ?
                            Color.black.opacity(0.8) :
                            colors.primaryText.opacity(0.8)  // 🎨 ADAPTIVE statt Color.white.opacity(0.7)
                    )
                    .position(hourLabelPosition(for: hour))
            }
        }
    }
    
    private func hourLabelPosition(for hour: Int) -> CGPoint {
        let angle = Angle.degrees(Double(hour) * 15 - 90)
        let radius = size/2 + 20 // Originaler Abstand wiederhergestellt
        return CGPoint(
            x: size/2 + Foundation.cos(angle.radians) * radius,
            y: size/2 + Foundation.sin(angle.radians) * radius
        )
    }
    
    // MARK: - Project Radar Lines
    private func projectRadarLine(data: HourlyProductivityData, project: Project) -> some View {
        ZStack {
            // Durchgehende Linie für alle 24 Stunden
            Path { path in
                let points = calculateRadarPoints(from: data)
                guard points.count == 24 else { return }
                
                // Starte beim ersten Punkt (0 Uhr)
                path.move(to: points[0].position)
                
                // Verbinde alle 24 Punkte
                for i in 1..<24 {
                    path.addLine(to: points[i].position)
                }
                
                // Schließe den Pfad (zurück zu 0 Uhr)
                path.closeSubpath()
            }
            .trim(from: 0, to: animationProgress)
            .stroke(
                colorScheme == .dark ? project.color : colors.coverColor(for: project.color),  // 🎨 ADAPTIVE Projekt-Farbe
                style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
            )
            
            // Füllung mit Gradient - ADAPTIVE
            Path { path in
                let points = calculateRadarPoints(from: data)
                guard points.count == 24 else { return }
                
                path.move(to: points[0].position)
                for i in 1..<24 {
                    path.addLine(to: points[i].position)
                }
                path.closeSubpath()
            }
            .fill(
                RadialGradient(
                    colors: [
                        (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)).opacity(0.3),  // 🎨 ADAPTIVE
                        (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)).opacity(0.1)   // 🎨 ADAPTIVE
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: size/2
                )
            )
            .scaleEffect(animationProgress)
        }
    }
    
    // MARK: - Category Radar Areas
    private func categoryRadarArea(data: HourlyProductivityData, category: Category) -> some View {
        ZStack {
            // Durchgehende Linie für alle 24 Stunden
            Path { path in
                let points = calculateRadarPoints(from: data)
                guard points.count == 24 else { return }
                
                // Starte beim ersten Punkt (0 Uhr)
                path.move(to: points[0].position)
                
                // Verbinde alle 24 Punkte
                for i in 1..<24 {
                    path.addLine(to: points[i].position)
                }
                
                // Schließe den Pfad (zurück zu 0 Uhr)
                path.closeSubpath()
            }
            .trim(from: 0, to: animationProgress)
            .stroke(
                colorScheme == .dark ? category.color : colors.coverColor(for: category.color),  // 🎨 ADAPTIVE Kategorie-Farbe
                style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
            )
            
            // Füllung mit Gradient - ADAPTIVE
            Path { path in
                let points = calculateRadarPoints(from: data)
                guard points.count == 24 else { return }
                
                path.move(to: points[0].position)
                for i in 1..<24 {
                    path.addLine(to: points[i].position)
                }
                path.closeSubpath()
            }
            .fill(
                RadialGradient(
                    colors: [
                        (colorScheme == .dark ? category.color : colors.coverColor(for: category.color)).opacity(0.3),  // 🎨 ADAPTIVE
                        (colorScheme == .dark ? category.color : colors.coverColor(for: category.color)).opacity(0.1)   // 🎨 ADAPTIVE
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: size/2
                )
            )
            .scaleEffect(animationProgress)
        }
    }
    
    // MARK: - Radar Points Berechnung
    private func calculateRadarPoints(from data: HourlyProductivityData) -> [RadarPoint] {
        var points: [RadarPoint] = []
        
        for hour in 0..<24 {
            let value = data.hourlyValues[hour] ?? 0.0
            let normalizedValue = data.maxValue > 0 ? value / data.maxValue : 0.0
            let angle = Angle.degrees(Double(hour) * 15 - 90) // -90° für 12 Uhr oben
            let radius = (size/2 - 20) * normalizedValue // 20px Abstand zum Rand
            
            let position = CGPoint(
                x: size/2 + Foundation.cos(angle.radians) * radius,
                y: size/2 + Foundation.sin(angle.radians) * radius
            )
            
            points.append(RadarPoint(
                hour: hour,
                value: value,
                position: position,
                isActive: value > 0
            ))
        }
        
        return points
    }
    
    // MARK: - ADAPTIVE Interactive Overlay
    private var interactiveOverlay: some View {
        ZStack {
            ForEach(0..<24, id: \.self) { hour in
                // Unsichtbare Tap-Bereiche
                Path { path in
                    let center = CGPoint(x: size/2, y: size/2)
                    path.move(to: center)
                    path.addArc(
                        center: center,
                        radius: size/2,
                        startAngle: Angle.degrees(Double(hour) * 15 - 97.5),
                        endAngle: Angle.degrees(Double(hour) * 15 - 82.5),
                        clockwise: false
                    )
                    path.closeSubpath()
                }
                .fill(Color.clear)
                .contentShape(Path { path in
                    let center = CGPoint(x: size/2, y: size/2)
                    path.move(to: center)
                    path.addArc(
                        center: center,
                        radius: size/2,
                        startAngle: Angle.degrees(Double(hour) * 15 - 97.5),
                        endAngle: Angle.degrees(Double(hour) * 15 - 82.5),
                        clockwise: false
                    )
                    path.closeSubpath()
                })
                .onTapGesture {
                    withAnimation(.spring(response: 0.3)) {
                        selectedHour = selectedHour == hour ? nil : hour
                    }
                }
            }
            
            // Selected Hour Highlight - ADAPTIVE
            if let selectedHour = selectedHour {
                selectedHourIndicator(hour: selectedHour)
            }
        }
    }
    
    // MARK: - ADAPTIVE Selected Hour Indicator
    private func selectedHourIndicator(hour: Int) -> some View {
        Path { path in
            let angle = Angle.degrees(Double(hour) * 15 - 90)
            let center = CGPoint(x: size/2, y: size/2)
            let outer = CGPoint(
                x: center.x + Foundation.cos(angle.radians) * size/2,
                y: center.y + Foundation.sin(angle.radians) * size/2
            )
            path.move(to: center)
            path.addLine(to: outer)
        }
        .stroke(
            colors.primaryText.opacity(0.9),  // 🎨 ADAPTIVE statt Color.white.opacity(0.8)
            style: StrokeStyle(lineWidth: 3, lineCap: .round)
        )
        .overlay(
            // Hour indicator text - ADAPTIVE
            Text("\(hour):00")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(colors.cardBackground.opacity(0.95))  // 🎨 ADAPTIVE statt Color.black.opacity(0.8)
                        .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.3)
                )
                .position(hourIndicatorTextPosition(for: hour))
        )
    }
    
    private func hourIndicatorTextPosition(for hour: Int) -> CGPoint {
        let angle = Angle.degrees(Double(hour) * 15 - 90)
        let radius = size/2 + 40 // Originaler Abstand wiederhergestellt
        return CGPoint(
            x: size/2 + Foundation.cos(angle.radians) * radius,
            y: size/2 + Foundation.sin(angle.radians) * radius
        )
    }
}

#Preview {
    VStack(spacing: 30) {
        // Dark Mode Preview
        RadarChartView(
            data: [
                HourlyProductivityData(
                    hourlyValues: [9: 60, 10: 90, 11: 45, 14: 75, 15: 30, 16: 60],
                    timeframe: .today,
                    maxValue: 90
                )
            ],
            projects: [
                Project(name: "Test Project", color: .blue, categories: [])
            ],
            categories: nil,
            size: 200
        )
        .preferredColorScheme(.dark)
        .padding()
        .background(Color.black)
        
        // Light Mode Preview
        RadarChartView(
            data: [
                HourlyProductivityData(
                    hourlyValues: [9: 60, 10: 90, 11: 45, 14: 75, 15: 30, 16: 60],
                    timeframe: .today,
                    maxValue: 90
                )
            ],
            projects: [
                Project(name: "Test Project", color: .blue, categories: [])
            ],
            categories: nil,
            size: 200
        )
        .preferredColorScheme(.light)
        .padding()
        .background(Color(red: 0.97, green: 0.98, blue: 0.99))
    }
}
