# 📋 Anleitung: Info-Buttons für Statistik-Karten implementieren

## 🎯 Ziel
Jede Statistik-Karte soll einen Info-Button erhalten, der dem Nutzer erklärt, was die Grafik zeigt und wie die Werte berechnet werden.

## 📝 Schritt-für-Schritt Anleitung

### 1. **State-Variablen hinzufügen**
In der `MobileStatisticsView` fügen Sie neue State-Variablen für die Info-Popups hinzu:

```swift
// In MobileStatisticsView
@State private var showingSummaryInfo = false
@State private var showingAIInfo = false
@State private var showingNetworkInfo = false
```

### 2. **Sheet-Presentations hinzufügen**
Am Ende des `body` der `MobileStatisticsView` fügen Sie die Sheet-Presentations hinzu:

```swift
.sheet(isPresented: $showingSummaryInfo) {
    InfoPopupView(infoType: .summary)
}
.sheet(isPresented: $showingAIInfo) {
    InfoPopupView(infoType: .aiInsights)
}
.sheet(isPresented: $showingNetworkInfo) {
    InfoPopupView(infoType: .projectNetwork)
}
```

### 3. **InfoPopupView erstellen**
Erstellen Sie eine neue Swift-Datei `InfoPopupView.swift` mit:

```swift
struct InfoPopupView: View {
    @Environment(\.dismiss) private var dismiss
    let infoType: InfoType
    
    enum InfoType {
        case summary, aiInsights, projectNetwork
        
        var title: String { /* Titel für jeden Typ */ }
        var explanation: InfoContent { /* Erklärungsinhalt */ }
    }
    
    var body: some View {
        // Popup-UI mit Scrollview, Header, Erklärungen
    }
}

struct InfoContent {
    let description: String
    let metrics: [(String, String)]
    let calculation: String
}
```

### 4. **StatCard-Komponente erweitern**
Erweitern Sie die bestehende `StatCard` um einen optionalen Info-Button:

**Vorher:**
```swift
struct StatCard<Content: View>: View {
    let title: String
    let icon: String
    let gradientColors: [Color]
    // ...
}
```

**Nachher:**
```swift
struct StatCard<Content: View>: View {
    let title: String
    let gradientColors: [Color]
    let onInfoTap: (() -> Void)?  // NEU: Optional callback
    
    // Header mit Info-Button statt Icon
    HStack {
        Text(title)
        Spacer()
        
        if let onInfoTap = onInfoTap {
            Button {
                onInfoTap()
            } label: {
                Image(systemName: "info.circle")
                    .foregroundColor(gradientColors.first ?? .blue)
            }
        }
    }
}
```

### 5. **Karten-Aufrufe anpassen**
Aktualisieren Sie alle Karten-Aufrufe um die Info-Callbacks:

**CompactSummaryCard:**
```swift
CompactSummaryCard(
    data: summaryData,
    onInfoTap: { showingSummaryInfo = true }  // NEU
)
```

**InteractiveAICard:**
```swift
InteractiveAICard(
    data: aiData,
    timeframe: selectedTimeframe,
    onInfoTap: { showingAIInfo = true }  // NEU
)
```

**ProjectNetworkCard:**
```swift
ProjectNetworkCard(
    timeframe: selectedTimeframe,
    onInfoTap: { showingNetworkInfo = true }  // NEU
)
```

### 6. **Karten-Implementierungen erweitern**
Jede Karte muss den `onInfoTap` Parameter entgegennehmen und an `StatCard` weiterleiten:

```swift
struct CompactSummaryCard: View {
    let data: SummaryCardData
    let onInfoTap: () -> Void  // NEU
    
    var body: some View {
        StatCard(
            title: "ÜBERSICHT",
            onInfoTap: onInfoTap  // NEU: Weiterleitung
        ) {
            // Bestehender Inhalt
        }
    }
}
```

## 📖 Erklärungsinhalte definieren

### Für jede Karte sollten Sie folgende Informationen bereitstellen:

**1. Übersicht-Karte:**
- Was zeigt sie: Wichtigste Produktivitätskennzahlen
- Metriken: Gesamtzeit, Effizienz (Multi-Faktor), Ziele
- Berechnung: 4-Faktor-Effizienz-Algorithmus

**2. KI-Analyse-Karte:**
- Was zeigt sie: KI-basierte Arbeitsgewohnheiten-Analyse
- Metriken: KI-Score, Optimale Blöcke, Projekt-Performance
- Berechnung: Konsistenz + Zielerreichung + Fokusqualität + Work-Life-Balance

**3. Projekt-Netzwerk-Karte:**
- Was zeigt sie: Verbindungen zwischen Projekten
- Metriken: Knoten, Verbindungen, Netzwerkdichte
- Berechnung: Jaccard-Index für Überschneidungen

## 🎨 UI-Design Tipps

### InfoPopupView sollte enthalten:
1. **Header** mit Titel und Schließen-Button
2. **Beschreibung** was die Karte zeigt
3. **Metriken-Sektion** mit Bullet-Points
4. **Berechnung-Sektion** in abgehobener Box
5. **"Verstanden"-Button** zum Schließen

### Design-Konsistenz:
- Schwarzer Hintergrund mit weißem Text
- Blaue Akzentfarbe für Highlights
- Gleiche Schriftarten und -größen wie Hauptapp
- Scrollbar für längere Inhalte

## ✅ Testing-Checklist

- [ ] Info-Button erscheint in jeder Karte
- [ ] Popup öffnet sich beim Tippen
- [ ] Inhalte sind verständlich und vollständig
- [ ] Popup lässt sich schließen
- [ ] Design ist konsistent
- [ ] Funktioniert auf verschiedenen Bildschirmgrößen
- [ ] Keine Performance-Probleme

## 🚀 Erweiterte Features (Optional)

1. **Animationen:** Smooth Slide-In für Popups
2. **Interaktive Elemente:** Tappbare Beispiele in Erklärungen
3. **Personalisierung:** Nutzer-spezifische Berechnungsbeispiele
4. **Hilfe-System:** "Nie wieder zeigen" Option für erfahrene Nutzer

Diese Implementierung macht Ihre Statistiken transparenter und bildender für die Nutzer! 🎯