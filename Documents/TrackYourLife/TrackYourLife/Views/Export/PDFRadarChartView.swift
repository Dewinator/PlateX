import SwiftUI

struct PDFRadarChartView: View {
    let data: [HourlyProductivityData]
    let projects: [Project]?
    let categories: [Category]?
    let size: CGFloat
    
    var body: some View {
        ZStack {
            // PDF-optimiertes Grid
            pdfRadarGrid
            
            // PDF-optimierte Hour Labels  
            pdfHourLabels
            
            // Durchgängige Datenlinien
            ForEach(Array(data.enumerated()), id: \.offset) { index, hourlyData in
                if let projects = projects, index < projects.count {
                    pdfProjectLine(data: hourlyData, project: projects[index])
                } else if let categories = categories, index < categories.count {
                    pdfCategoryLine(data: hourlyData, category: categories[index])
                }
            }
        }
        .frame(width: size, height: size)
    }
    
    // MARK: - PDF Grid (sichtbar)
    private var pdfRadarGrid: some View {
        ZStack {
            // Konzentrische Kreise
            ForEach(1...4, id: \.self) { ring in
                Circle()
                    .stroke(Color.black.opacity(0.15), lineWidth: 1)
                    .frame(
                        width: size * CGFloat(ring) / 4, 
                        height: size * CGFloat(ring) / 4
                    )
            }
            
            // 24-Stunden Speichen
            ForEach(0..<24, id: \.self) { hour in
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
                    Color.black.opacity(hour % 6 == 0 ? 0.3 : 0.1), 
                    lineWidth: hour % 6 == 0 ? 1.5 : 0.8
                )
            }
        }
    }
    
    // MARK: - PDF Hour Labels
    private var pdfHourLabels: some View {
        ZStack {
            ForEach([0, 6, 12, 18], id: \.self) { hour in
                Text("\(hour):00")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.black)
                    .position(hourLabelPosition(for: hour))
            }
        }
    }
    
    private func hourLabelPosition(for hour: Int) -> CGPoint {
        let angle = Angle.degrees(Double(hour) * 15 - 90)
        let radius = size/2 + 20
        return CGPoint(
            x: size/2 + Foundation.cos(angle.radians) * radius,
            y: size/2 + Foundation.sin(angle.radians) * radius
        )
    }
    
    // MARK: - PDF Project Line (durchgängig)
    private func pdfProjectLine(data: HourlyProductivityData, project: Project) -> some View {
        let points = calculateRadarPoints(from: data)
        
        return ZStack {
            // Durchgängige Linie
            continuousRadarLine(points: points, color: project.color, lineWidth: 4)
            
            // Datenpunkte
            dataPointsOverlay(points: points, color: project.color)
        }
    }
    
    // MARK: - PDF Category Line (durchgängig)
    private func pdfCategoryLine(data: HourlyProductivityData, category: Category) -> some View {
        let points = calculateRadarPoints(from: data)
        
        return ZStack {
            // Durchgängige Linie
            continuousRadarLine(points: points, color: category.color, lineWidth: 4)
            
            // Datenpunkte
            dataPointsOverlay(points: points, color: category.color)
        }
    }
    
    // MARK: - Durchgängige Radar-Linie (KERNFUNKTION)
    @ViewBuilder
    private func continuousRadarLine(points: [RadarPoint], color: Color, lineWidth: CGFloat) -> some View {
        Path { path in
            let activePoints = points.filter { $0.isActive }
            guard activePoints.count > 1 else { return }
            
            // Sortiere nach Stunde für korrekte Reihenfolge
            let sortedPoints = activePoints.sorted { $0.hour < $1.hour }
            
            // Beginne bei erstem Punkt
            path.move(to: sortedPoints[0].position)
            
            // Verbinde alle Punkte sequenziell
            for point in sortedPoints.dropFirst() {
                path.addLine(to: point.position)
            }
            
            // Schließe die Form (zurück zum Start)
            if sortedPoints.count > 2 {
                path.addLine(to: sortedPoints[0].position)
            }
        }
        .stroke(
            color,
            style: StrokeStyle(
                lineWidth: lineWidth,
                lineCap: .round,
                lineJoin: .round
            )
        )
    }
    
    // MARK: - Datenpunkte Overlay
    @ViewBuilder
    private func dataPointsOverlay(points: [RadarPoint], color: Color) -> some View {
        ForEach(Array(points.enumerated()), id: \.offset) { index, point in
            if point.isActive {
                Circle()
                    .fill(color)
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: 10, height: 10) // Etwas größer für PDF
                    .position(point.position)
            }
        }
    }
    
    // MARK: - Radar Points Berechnung
    private func calculateRadarPoints(from data: HourlyProductivityData) -> [RadarPoint] {
        var points: [RadarPoint] = []
        
        for hour in 0..<24 {
            let value = data.hourlyValues[hour] ?? 0.0
            let normalizedValue = data.maxValue > 0 ? value / data.maxValue : 0.0
            let angle = Angle.degrees(Double(hour) * 15 - 90) // -90° für 12 Uhr oben
            let radius = (size/2 - 30) * normalizedValue // 30px Abstand zum Rand
            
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
}
