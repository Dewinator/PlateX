# TrackYourLife - Ordnerstruktur

## Übersicht

```
TrackYourLife/
├── Models/
│   └── data_models.swift          # Alle Datenmodelle (Project, Category, TimeEntry, etc.)
├── Views/
│   ├── Shared/
│   │   └── ContentView.swift      # Hauptview und gemeinsam genutzte Components
│   ├── Picker/
│   │   └── PickerView.swift       # 2D Picker für Projekte und Kategorien
│   ├── Projects/
│   │   ├── ProjectListView.swift  # Liste aller Projekte
│   │   ├── ProjectEditView.swift  # Projekt bearbeiten/erstellen
│   │   └── ProjectDetailView.swift # Projekt-Detailansicht
│   ├── Categories/
│   │   ├── CategoryListView.swift # Liste der Kategorien eines Projekts
│   │   ├── CategoryEditView.swift # Kategorie bearbeiten/erstellen
│   │   └── CategoryDetailView.swift # Kategorie-Detailansicht
│   └── JogWheel/
│       ├── JogWheelView.swift     # Hauptkomponente für Zeiterfassung
│       ├── TimerView.swift        # Timer-spezifische Ansicht
│       ├── StopwatchView.swift    # Stoppuhr-spezifische Ansicht
│       └── TimeStampView.swift    # Stempel-spezifische Ansicht
├── Utils/
│   ├── TimeFormatter.swift        # Hilfsfunktionen für Zeitformatierung
│   ├── DataManager.swift          # Persistierung der Daten
│   └── Constants.swift            # App-weite Konstanten
├── Extensions/
│   ├── Color+Extensions.swift     # Erweiterungen für Color
│   ├── Date+Extensions.swift      # Erweiterungen für Date
│   └── View+Extensions.swift      # Erweiterungen für SwiftUI Views
├── Assets.xcassets/               # Bilder, Icons, Farben
├── TrackYourLifeApp.swift         # App Entry Point
└── Info.plist                    # App Konfiguration
```

## Ordner-Beschreibungen

### `/Models`
Enthält alle Datenstrukturen der App:
- `Project` - Projekt mit Kategorien und Zeitkontingenten
- `Category` - Kategorie mit Timer-Funktion und Zeitkontingenten  
- `TimeEntry` - Einzelne Zeiterfassung
- `WeeklyQuota` - Zeitkontingent pro Wochentag
- Enums für `TimerFunction` und `Weekday`

### `/Views`
Strukturiert nach Features:

**`/Shared`**: Gemeinsam genutzte UI-Komponenten
- Haupt-ContentView
- Wiederverwendbare UI-Elemente

**`/Picker`**: 2D Picker Interface
- Hauptpicker für Projekt/Kategorie-Auswahl
- 3D Karussell-Effekte

**`/Projects`**: Projekt-Management
- Projekt-Liste
- Projekt bearbeiten
- Projekt-Details

**`/Categories`**: Kategorie-Management  
- Kategorie-Liste
- Kategorie bearbeiten
- Kategorie-Details

**`/JogWheel`**: Zeiterfassungs-Komponenten
- JogWheel Hauptansicht
- Spezifische Views für Timer/Stoppuhr/Stempel

### `/Utils`
Hilfsfunktionen und Services:
- Zeitformatierung
- Datenmanagement/Persistierung
- App-Konstanten

### `/Extensions`
Swift/SwiftUI Erweiterungen:
- Color-Hilfsfunktionen
- Date-Formatierung
- View-Modifikatoren

## Vorteile dieser Struktur

1. **Modular**: Jedes Feature ist klar getrennt
2. **Skalierbar**: Einfach neue Views hinzuzufügen  
3. **Wartbar**: Klare Verantwortlichkeiten
4. **Testbar**: Models und Utils isoliert testbar
5. **SwiftUI Best Practice**: Folgt SwiftUI Konventionen

## Nächste Schritte

1. Views nach und nach erstellen
2. Utils implementieren
3. Extensions hinzufügen
4. Tests schreiben