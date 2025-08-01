# 🔧 Anleitung: Kompilierungsfehler beheben

## Problem
Der Fehler `Ambiguous use of 'fetchTimeEntries(for:)'` entsteht durch doppelte Definitionen von Funktionen in den Card-Files und der neuen MobileStatisticsView.

## Lösung
**Entferne alle `extension MobileStatisticsView` Blöcke aus den folgenden Card-Files:**

## 📂 Zu bearbeitende Dateien:

### 1. AICard.swift
**Entferne ab Zeile 173:**
```swift
// MARK: - Data Calculation
extension MobileStatisticsView {
    func calculateAIData(for timeframe: TimeFrame) -> AIInsightsData {
        // ... gesamte Funktion
    }
    
    private func calculateAIScore(entries: [TimeEntry]) -> Int {
        // ... gesamte Funktion
    }
    
    // ... alle weiteren private Funktionen in dieser Extension
}
```

### 2. CrystalCard.swift
**Entferne die Extension:**
```swift
// MARK: - Data Calculation
extension MobileStatisticsView {
    func calculateCrystalData(for timeframe: TimeFrame) -> CrystalData {
        // ... gesamte Extension entfernen
    }
}
```

### 3. InsightsCard.swift
**Entferne die Extension:**
```swift
// MARK: - Data Calculation
extension MobileStatisticsView {
    func calculateInsightsData(for timeframe: TimeFrame) -> InsightsData {
        // ... gesamte Extension entfernen
    }
    
    private func calculateStreakDays() -> Int {
        // ... alle private Funktionen auch entfernen
    }
    
    // ... weitere private Funktionen
}
```

### 4. OrbitalCard.swift
**Entferne die Extension:**
```swift
// MARK: - Data Calculation
extension MobileStatisticsView {
    func calculateOrbitalData(for timeframe: TimeFrame) -> OrbitalData {
        // ... gesamte Extension entfernen
    }
}
```

### 5. ProgressCard.swift
**Entferne die Extension:**
```swift
// MARK: - Data Calculation
extension MobileStatisticsView {
    func calculateProgressData(for timeframe: TimeFrame) -> ProgressData {
        // ... gesamte Extension entfernen
    }
}
```

### 6. SummaryCard.swift
**Entferne die Extension:**
```swift
// MARK: - Data Calculation
extension MobileStatisticsView {
    func calculateSummaryData(for timeframe: TimeFrame) -> SummaryCardData {
        // ... gesamte Extension entfernen
    }
    
    private func calculatePlannedTime(for timeframe: TimeFrame) -> TimeInterval {
        // ... alle private Funktionen auch entfernen
    }
    
    // ... weitere private Funktionen
}
```

### 7. TimelineCard.swift
**Entferne die Extension:**
```swift
// MARK: - Data Calculation
extension MobileStatisticsView {
    func calculateTimelineData(for timeframe: TimeFrame) -> TimelineData {
        // ... gesamte Extension entfernen
    }
    
    private func identifyActivityPeaks(from slots: [TimeSlot]) -> [ActivityPeak] {
        // ... alle private Funktionen auch entfernen
    }
}
```

## ✅ Was bleibt bestehen:
- **Alle UI-Komponenten** in den Card-Files (SummaryCard, AICard, etc.)
- **Struct Definitionen** für die Cards
- **View-Code** für die Darstellung

## ❌ Was entfernt wird:
- **Nur die Extensions** `extension MobileStatisticsView { ... }`
- **Alle Calculation-Funktionen** in diesen Extensions

## 🎯 Ergebnis:
Nach dem Entfernen der Extensions:
1. **Keine Kompilierungsfehler** mehr
2. **Alle Funktionen sind jetzt in der neuen MobileStatisticsView** konsolidiert
3. **Bessere Code-Organisation** ohne Duplikate

## 🔍 Wie finde ich die Extensions?
1. Öffne jede Card-Datei
2. Suche nach `extension MobileStatisticsView`
3. Lösche den gesamten Extension-Block bis zur schließenden `}`
4. Behalte nur die UI-Components (die View-Structs)

## ⚠️ Wichtiger Hinweis:
- **Ersetze die MobileStatisticsView.swift** komplett durch die neue Version aus dem Artefakt
- **Entferne nur die Extensions**, nicht die Card-Views selbst!

Nach diesen Änderungen sollte das Projekt wieder kompilieren! 🚀