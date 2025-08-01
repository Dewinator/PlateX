# Radar Chart - Durchgängige Linie Fix

## Problem
Das Radar Chart zeigt gefüllte Flächen statt durchgängiger Linien. Du möchtest eine klare Umrisslinie wie in deiner Skizze.

## 1. RadarChartView - Linienmodus hinzufügen

### RadarChartView.swift erweitern
```swift
// In RadarChartView.swift hinzufügen:

struct RadarChartView: View {
    let data: [HourlyProductivityData]
    let projects: [Project]?
    let categories: [Category]?
    let size: CGFloat
    let renderMode: RadarRenderMode // NEU
    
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
         renderMode: RadarRenderMode = .outlineOnly) {
        self.data = data
        self.projects = projects
        self.categories = categories
        self.size = size
        self.renderMode = renderMode
    }
    
    var body: some View {
        ZStack {
            // Background Grid
            radarGrid
            
            // Hour Labels
            hourLabels
            
            // Data Lines/Areas basierend auf Modus
            ForEach(Array(data.enumerated()), id: \.offset) { index, hourlyData in
                if let projects = projects, index < projects.count {
                    projectRadarLine(
                        data: hourlyData, 
                        project: projects[index],
                        mode: renderMode
                    )
                } else if let categories = categories, index < categories.count {
                    categoryRadarLine(
                        data: hourlyData, 
                        category: categories[index],
                        mode: renderMode
                    )
                }
            }
        }
        .frame(width: size, height: size)
    }
    
    // MARK: - Project Radar Lines (ÜBERARBEITET)
    private func projectRadarLine(
        data: HourlyProductivityData, 
        project: Project,
        mode: RadarRenderMode
    ) -> some View {
        
        let points = calculateRadarPoints(from: data)
        guard !points.isEmpty else { return AnyView(EmptyView()) }
        
        return AnyView(
            ZStack {
                // Gefüllte Fläche (falls gewünscht)
                if mode == .filledAreas || mode == .both {
                    radarFilledPath(points: points, color: project.color.opacity(0.2))
                }
                
                // Umrisslinie (HAUPTFEATURE)
                radarOutlinePath(points: points, color: project.color, lineWidth: 3)
                
                // Datenpunkte
                radarDataPoints(points: points, color: project.color)
            }
        )
    }
    
    // MARK: - Category Radar Lines (ÜBERARBEITET)
    private func categoryRadarLine(
        data: HourlyProductivityData, 
        category: Category,
        mode: RadarRenderMode
    ) -> some View {
        
        let points = calculateRadarPoints(from: data)
        guard !points.isEmpty else { return AnyView(EmptyView()) }
        
        return AnyView(
            ZStack {
                // Gefüllte Fläche (falls gewünscht)
                if mode == .filledAreas || mode == .both {
                    radarFilledPath(points: points, color: category.color.opacity(0.2))
                }
                
                // Umrisslinie (HAUPTFEATURE)
                radarOutlinePath(points: points, color: category.color, lineWidth: 3)
                
                // Datenpunkte
                radarDataPoints(points: points, color: category.color)
            }
        )
    }
    
    // MARK: - Durchgängige Umrisslinie (KERNFUNKTION)
    @ViewBuilder
    private func radarOutlinePath(points: [RadarPoint], color: Color, lineWidth: CGFloat) -> some View {
        Path { path in
            // Nur aktive Punkte verwenden
            let activePoints = points.filter { $0.isActive }
            
            guard !activePoints.isEmpty else { return }
            
            // Sortiere Punkte nach Stunde für durchgängige Linie
            let sortedPoints = activePoints.sorted { $0.hour < $1.hour }
            
            // Starte bei erstem Punkt
            path.move(to: sortedPoints[0].position)
            
            // Verbinde alle Punkte der Reihe nach
            for point in sortedPoints.dropFirst() {
                path.addLine(to: point.position)
            }
            
            // Schließe den Pfad (zurück zum Anfang)
            if sortedPoints.count > 2 {
                path.closeSubpath()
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
    
    // MARK: - Gefüllte Fläche (optional)
    @ViewBuilder
    private func radarFilledPath(points: [RadarPoint], color: Color) -> some View {
        Path { path in
            let activePoints = points.filter { $0.isActive }.sorted { $0.hour < $1.hour }
            guard !activePoints.isEmpty else { return }
            
            // Starte im Zentrum für gefüllte Fläche
            let center = CGPoint(x: size/2, y: size/2)
            path.move(to: center)
            
            // Gehe zu allen Punkten
            for point in activePoints {
                path.addLine(to: point.position)
            }
            
            // Zurück zum Zentrum
            path.closeSubpath()
        }
        .fill(color)
    }
    
    // MARK: - Datenpunkte (optional)
    @ViewBuilder
    private func radarDataPoints(points: [RadarPoint], color: Color) -> some View {
        ForEach(Array(points.enumerated()), id: \.offset) { index, point in
            if point.isActive {
                Circle()
                    .fill(color)
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: 8, height: 8)
                    .position(point.position)
            }
        }
    }
}
```

## 2. PDF-spezifische Radar View

### PDFRadarChartView.swift (NEU)
```swift
// Neue Datei: PDFRadarChartView.swift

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
                        x: center.x + cos(angle.radians) * size/2,
                        y: center.y + sin(angle.radians) * size/2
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
            x: size/2 + cos(angle.radians) * radius,
            y: size/2 + sin(angle.radians) * radius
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
                x: size/2 + cos(angle.radians) * radius,
                y: size/2 + sin(angle.radians) * radius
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
```

## 3. ChartImageRenderer Update

### ChartImageRenderer.swift anpassen
```swift
// In ChartImageRenderer.swift - renderRadarChartToImage ersetzen:

static func renderRadarChartToImage(
    data: [HourlyProductivityData],
    projects: [Project]?,
    categories: [Category]?,
    size: CGSize,
    title: String = "Produktivitäts-Radar"
) async -> UIImage? {
    
    let chartData = data.isEmpty ? createSampleRadarData(categories: categories) : data
    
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
```

## 4. Usage Update

### In der App verwenden
```swift
// In MobileStatisticsView - productivityRadarCard:

private var productivityRadarCard: some View {
    StatCard(
        title: "PRODUKTIVITÄTS-RADAR",
        gradientColors: [.orange, .red],
        onInfoTap: { showingRadarInfo = true }
    ) {
        VStack(spacing: 16) {
            let radarData = calculateHourlyProductivity(for: selectedTimeframe)
            
            if !radarData.isEmpty {
                // VERWENDE LINIENMODUS
                RadarChartView(
                    data: radarData.map { $0.hourlyData },
                    projects: radarData.map { $0.project },
                    categories: nil,
                    size: 200,
                    renderMode: .outlineOnly // NUR LINIEN!
                )
                
                radarLegend(data: radarData)
            } else {
                // No data view...
            }
        }
    }
}
```

## 5. Ergebnis

Mit diesen Änderungen erhältst du:

✅ **Durchgängige Umrisslinien** (wie in deiner Skizze)  
✅ **Saubere Polygon-Form** die alle Datenpunkte verbindet  
✅ **Geschlossene Form** (Linie kehrt zum Startpunkt zurück)  
✅ **Sichtbares Grid** in PDF  
✅ **Klare Datenpunkte** an den Eckpunkten  
✅ **Konfigurierbare Modi** (Linie, Fläche, oder beides)

Das sollte genau dem entsprechen, was du in deiner Skizze gezeigt hast!