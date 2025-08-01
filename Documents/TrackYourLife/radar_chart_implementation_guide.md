# 📊 Anleitung: Produktivitäts-Radar Chart implementieren

## 🎯 Ziel
Ein interaktives 24-Stunden Radar Chart zur Visualisierung produktiver Arbeitszeiten. In der Statistik-Übersicht werden Projekte angezeigt, in der Projekt-Detailansicht die Kategorien.

## 📝 Schritt-für-Schritt Implementierung

### 1. **Datenmodelle erstellen**

Erstellen Sie eine neue Datei `RadarChartModels.swift`:

```swift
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
```

### 2. **RadarChartView erstellen**

Erstellen Sie `RadarChartView.swift`:

```swift
import SwiftUI

struct RadarChartView: View {
    let data: [HourlyProductivityData]
    let projects: [Project]?
    let categories: [Category]?
    let size: CGFloat
    
    @State private var selectedHour: Int?
    @State private var animationProgress: Double = 0
    
    var body: some View {
        ZStack {
            // Background Grid
            radarGrid
            
            // Hour Labels
            hourLabels
            
            // Data Lines/Areas
            ForEach(Array(data.enumerated()), id: \.offset) { index, hourlyData in
                if let projects = projects, index < projects.count {
                    projectRadarLine(data: hourlyData, project: projects[index])
                } else if let categories = categories, index < categories.count {
                    categoryRadarArea(data: hourlyData, category: categories[index])
                }
            }
            
            // Interactive Overlay
            interactiveOverlay
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.easeOut(duration: 1.5)) {
                animationProgress = 1.0
            }
        }
    }
}
```

### 3. **Radar Grid implementieren**

```swift
// In RadarChartView
private var radarGrid: some View {
    ZStack {
        // Konzentrische Kreise (Werte-Ringe)
        ForEach(1...4, id: \.self) { ring in
            Circle()
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                .frame(width: size * CGFloat(ring) / 4, height: size * CGFloat(ring) / 4)
        }
        
        // Stunden-Linien (24 Speichen)
        ForEach(0..<24, id: \.self) { hour in
            Path { path in
                let angle = Angle.degrees(Double(hour) * 15 - 90) // 15° pro Stunde
                let center = CGPoint(x: size/2, y: size/2)
                let outer = CGPoint(
                    x: center.x + cos(angle.radians) * size/2,
                    y: center.y + sin(angle.radians) * size/2
                )
                path.move(to: center)
                path.addLine(to: outer)
            }
            .stroke(Color.white.opacity(hour % 6 == 0 ? 0.3 : 0.1), lineWidth: hour % 6 == 0 ? 2 : 1)
        }
    }
}
```

### 4. **Stunden-Labels hinzufügen**

```swift
// In RadarChartView
private var hourLabels: some View {
    ZStack {
        ForEach([0, 6, 12, 18], id: \.self) { hour in
            Text("\(hour):00")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.7))
                .position(hourLabelPosition(for: hour))
        }
    }
}

private func hourLabelPosition(for hour: Int) -> CGPoint {
    let angle = Angle.degrees(Double(hour) * 15 - 90)
    let radius = size/2 + 20 // Außerhalb des Kreises
    return CGPoint(
        x: size/2 + cos(angle.radians) * radius,
        y: size/2 + sin(angle.radians) * radius
    )
}
```

### 5. **Projekt Radar Lines (Übersicht)**

```swift
// In RadarChartView
private func projectRadarLine(data: HourlyProductivityData, project: Project) -> some View {
    Path { path in
        let points = calculateRadarPoints(from: data)
        guard !points.isEmpty else { return }
        
        path.move(to: points[0].position)
        for point in points.dropFirst() {
            path.addLine(to: point.position)
        }
        path.closeSubpath()
    }
    .trim(from: 0, to: animationProgress)
    .stroke(project.color, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
    .overlay(
        // Data Points
        ForEach(Array(calculateRadarPoints(from: data).enumerated()), id: \.offset) { index, point in
            Circle()
                .fill(project.color)
                .frame(width: 6, height: 6)
                .position(point.position)
                .scaleEffect(selectedHour == point.hour ? 1.5 : 1.0)
                .animation(.spring(response: 0.3), value: selectedHour)
        }
    )
}
```

### 6. **Kategorie Radar Areas (Detailansicht)**

```swift
// In RadarChartView
private func categoryRadarArea(data: HourlyProductivityData, category: Category) -> some View {
    Path { path in
        let points = calculateRadarPoints(from: data)
        guard !points.isEmpty else { return }
        
        path.move(to: CGPoint(x: size/2, y: size/2)) // Start im Zentrum
        for point in points {
            path.addLine(to: point.position)
        }
        path.closeSubpath()
    }
    .fill(
        RadialGradient(
            colors: [
                category.color.opacity(0.4),
                category.color.opacity(0.1)
            ],
            center: .center,
            startRadius: 0,
            endRadius: size/2
        )
    )
    .scaleEffect(animationProgress)
}
```

### 7. **Radar Points Berechnung**

```swift
// In RadarChartView
private func calculateRadarPoints(from data: HourlyProductivityData) -> [RadarPoint] {
    var points: [RadarPoint] = []
    
    for hour in 0..<24 {
        let value = data.hourlyValues[hour] ?? 0.0
        let normalizedValue = value / data.maxValue
        let angle = Angle.degrees(Double(hour) * 15 - 90) // -90° für 12 Uhr oben
        let radius = (size/2 - 20) * normalizedValue // 20px Abstand zum Rand
        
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
```

### 8. **Interaktive Overlay**

```swift
// In RadarChartView
private var interactiveOverlay: some View {
    ZStack {
        ForEach(0..<24, id: \.self) { hour in
            let angle = Angle.degrees(Double(hour) * 15 - 90)
            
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
        
        // Selected Hour Highlight
        if let selectedHour = selectedHour {
            selectedHourIndicator(hour: selectedHour)
        }
    }
}
```

### 9. **Daten-Berechnung implementieren**

```swift
// Extension für MobileStatisticsView
extension MobileStatisticsView {
    func calculateHourlyProductivity(for timeframe: TimeFrame) -> [ProjectRadarData] {
        guard let dataManager = dataManager else { return [] }
        
        let projects = dataManager.fetchProjects()
        let entries = fetchTimeEntries(for: timeframe)
        
        return projects.compactMap { project in
            let projectEntries = entries.filter { $0.projectId == project.id }
            guard !projectEntries.isEmpty else { return nil }
            
            var hourlyValues: [Int: Double] = [:]
            let calendar = Calendar.current
            
            // Gruppiere Einträge nach Stunden
            let hourlyGroups = Dictionary(grouping: projectEntries) { entry in
                calendar.component(.hour, from: entry.startTime)
            }
            
            // Berechne Produktivität pro Stunde
            for (hour, entries) in hourlyGroups {
                let totalMinutes = entries.reduce(0) { $0 + ($1.duration / 60) }
                hourlyValues[hour] = totalMinutes
            }
            
            let maxValue = hourlyValues.values.max() ?? 1.0
            let totalMinutes = Int(projectEntries.reduce(0) { $0 + $1.duration } / 60)
            
            return ProjectRadarData(
                project: project,
                hourlyData: HourlyProductivityData(
                    hourlyValues: hourlyValues,
                    timeframe: timeframe,
                    maxValue: maxValue
                ),
                totalMinutes: totalMinutes
            )
        }
        .sorted { $0.totalMinutes > $1.totalMinutes }
    }
}
```

### 10. **Integration in StatCard**

```swift
// Neue Radar Card für MobileStatisticsView
private var productivityRadarCard: some View {
    StatCard(
        title: "PRODUKTIVITÄTS-RADAR",
        gradientColors: [.blue, .purple],
        onInfoTap: { showingRadarInfo = true }
    ) {
        VStack(spacing: 16) {
            let radarData = calculateHourlyProductivity(for: selectedTimeframe)
            
            if !radarData.isEmpty {
                RadarChartView(
                    data: radarData.map { $0.hourlyData },
                    projects: radarData.map { $0.project },
                    categories: nil,
                    size: 200
                )
                
                // Legend
                radarLegend(data: radarData)
            } else {
                Text("Keine Daten verfügbar")
                    .foregroundColor(.white.opacity(0.6))
            }
        }
    }
}

private func radarLegend(data: [ProjectRadarData]) -> some View {
    VStack(spacing: 8) {
        ForEach(data.prefix(3), id: \.project.id) { radarData in
            HStack(spacing: 8) {
                Circle()
                    .fill(radarData.project.color)
                    .frame(width: 8, height: 8)
                
                Text(radarData.project.name)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(radarData.totalMinutes) min")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }
}
```

### 11. **Info-Content für Radar Chart**

```swift
// In InfoPopupView.InfoType
case productivityRadar:
    return InfoContent(
        description: "Das Produktivitäts-Radar zeigt Ihre aktivsten Arbeitszeiten über 24 Stunden. Jede Linie/Fläche repräsentiert ein Projekt oder eine Kategorie.",
        metrics: [
            ("24-Stunden-Kreis", "Jede Speiche steht für eine Stunde (12 Uhr oben)"),
            ("Linien-Dicke", "Zeigt die Intensität der Arbeit zu dieser Zeit"),
            ("Farben", "Projekt-/Kategoriefarben für einfache Zuordnung"),
            ("Interaktion", "Tippen auf Segmente für Details")
        ],
        calculation: "Berechnung der stündlichen Produktivität:\n• Gesamtminuten pro Stunde werden addiert\n• Normalisierung auf höchsten Wert\n• Glättung für bessere Visualisierung\n• Projekt-Übersicht: Linien\n• Kategorie-Detail: Gefüllte Bereiche"
    )
```

## 🎨 Design-Tipps

### **Farben & Kontraste:**
- Projekt-Linien: Kräftige Projekt-Farben
- Kategorie-Flächen: Semi-transparente Füllungen
- Grid: Subtiles Weiß (0.1-0.3 Opacity)
- Labels: Monospace-Font für Uhrzeiten

### **Animationen:**
- **Entrance**: Smooth Trim-Animation für Linien
- **Interaction**: Spring-Animation für Selection
- **Scale**: Radar-Bereiche wachsen von innen

### **Responsive Design:**
- **Mobile**: 200x200pt Radar
- **Tablet**: 300x300pt Radar
- **Auto-Skalierung** basierend auf verfügbarem Platz

## 🚀 Erweiterte Features

1. **Zoom-Modus**: Detailansicht für einzelne Stunden
2. **Vergleich**: Heute vs. Durchschnitt
3. **Export**: Radar als PNG speichern
4. **Insights**: "Peak-Zeit: 10:00 Uhr"
5. **Live-Update**: Realzeit-Daten während des Arbeitens

## ✅ Testing-Checklist

- [ ] Radar rendert korrekt mit Test-Daten
- [ ] 24 Stunden-Segmente sind interaktiv
- [ ] Farben entsprechen Projekt-/Kategorie-Farben
- [ ] Animationen laufen smooth
- [ ] Touch-Bereiche sind ausreichend groß
- [ ] Legend zeigt korrekte Informationen
- [ ] Info-Button funktioniert
- [ ] Performance bei vielen Datenpunkten

Diese Radar-Implementierung wird Ihre App visuell hervorheben und den Nutzern wertvolle Insights liefern! 📊✨