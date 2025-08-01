import SwiftUI

struct CategoryEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) private var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme // 🔄 AUTO DETECTION
    
    let category: Category?
    let project: Project
    let onSave: (String, Color, TimerFunction, [Weekday: Int]) -> Void  // NEU: Quotas hinzugefügt
    
    @State private var name: String = ""
    @State private var selectedColor: Color = .red
    @State private var selectedTimerFunction: TimerFunction = .timer
    
    // NEU: Zeitkontingente für Timer und Stempel
    @State private var weeklyQuotas: [Weekday: Int] = [:] // in Minuten
    @State private var showingQuotaSettings = false
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @State private var showingPaywall = false    // Adaptive Colors basierend auf Color Scheme
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    private var isEditing: Bool {
        category != nil
    }
    
    private var canSave: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let existingCategories = dataManager?.fetchCategories(for: project) ?? []
        
        return !trimmedName.isEmpty &&
        !existingCategories.contains { $0.name.lowercased() == trimmedName.lowercased() && $0.id != category?.id }
    }
    
    // NEU: Prüft ob Zeitkontingente für diese Funktion relevant sind
    private var supportsQuotas: Bool {
        selectedTimerFunction == .timer || selectedTimerFunction == .timeStamp
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // ADAPTIVE Background
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Content
                    ScrollView {
                        VStack(spacing: 40) {
                            titleSection
                            formSection
                            timerFunctionSection
                            
                            // NEU: Zeitkontingent-Sektion
                            if supportsQuotas {
                                quotaSection
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 80)
                        .padding(.bottom, 120)
                    }
                    
                    // Bottom Navigation
                    bottomNavigation
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            setupInitialValues()
        }
        .sheet(isPresented: $showingQuotaSettings) {
            QuotaSettingsView(
                quotas: $weeklyQuotas,
                categoryName: name.isEmpty ? "Kategorie" : name,
                categoryColor: selectedColor,
                timerFunction: selectedTimerFunction
            )
        }
    }
    
    // MARK: - Title Section
    private var titleSection: some View {
        VStack(spacing: 15) {
            Text(isEditing ? "KATEGORIE BEARBEITEN" : "NEUE KATEGORIE")
                .font(.system(size: 24, weight: .black, design: .default))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                .tracking(2.0)
            
            Rectangle()
                .fill(colorScheme == .dark ? selectedColor : colors.coverColor(for: selectedColor)) // 🎨 ADAPTIVE
                .frame(width: 120, height: 2)
            
            HStack(spacing: 10) {
                Text("FÜR PROJEKT: \(project.name.uppercased())")
                    .font(.system(size: 12, weight: .bold, design: .default))
                    .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                    .tracking(1.0)
            }
        }
    }
    
    // MARK: - Form Section
    private var formSection: some View {
        VStack(spacing: 30) {
            // Category Name
            VStack(alignment: .leading, spacing: 15) {
                Text("KATEGORIENAME")
                    .font(.system(size: 14, weight: .black, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(1.5)
                
                TextField("z.B. UI DESIGN", text: $name)
                    .font(.system(size: 16, weight: .bold, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(0.5)
                    .textCase(.uppercase)
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(colors.cardBackground) // 🎨 ADAPTIVE
                            .stroke(
                                colorScheme == .dark ? selectedColor : colors.coverColor(for: selectedColor),
                                lineWidth: 2
                            ) // 🎨 ADAPTIVE Border
                            .shadow(color: colors.shadowColor, radius: 4, x: 0, y: 2) // 🎨 ADAPTIVE Schatten
                    )
            }
            
            // Color Selection
            colorSelectionSection
        }
    }
    
    private var colorSelectionSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("KATEGORIEFARBE")
                .font(.system(size: 14, weight: .black, design: .default))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                .tracking(1.5)
            
            // Predefined Colors mit Custom Color Picker
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 15) {
                // Predefined Colors
                ForEach(predefinedColors, id: \.self) { color in
                    Button {
                        selectedColor = color
                    } label: {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(colorScheme == .dark ? color : colors.coverColor(for: color)) // 🎨 ADAPTIVE
                            .frame(width: 40, height: 40)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(
                                        colors.primaryText, // 🎨 ADAPTIVE
                                        lineWidth: selectedColor == color ? 3 : 0
                                    )
                            )
                            .scaleEffect(selectedColor == color ? 1.1 : 1.0)
                            .shadow(
                                color: selectedColor == color ? colors.shadowColor : Color.clear,
                                radius: selectedColor == color ? 8 : 0,
                                x: 0,
                                y: selectedColor == color ? 4 : 0
                            ) // 🎨 ADAPTIVE Schatten
                    }
                    .buttonStyle(PlainButtonStyle())
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedColor)
                }
                
                // Custom Color Picker
                ColorPicker("", selection: $selectedColor, supportsOpacity: false)
                    .labelsHidden()
                    .scaleEffect(1.2)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(
                                colors.primaryText, // 🎨 ADAPTIVE
                                lineWidth: !predefinedColors.contains(selectedColor) ? 3 : 0
                            )
                            .frame(width: 40, height: 40)  // ← Diese Zeile hinzufügen
                    )
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedColor)
            }
        }
    }
    
    // MARK: - Timer Function Section
    private var timerFunctionSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("TIMER-FUNKTION")
                .font(.system(size: 14, weight: .black, design: .default))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                .tracking(1.5)
            
            VStack(spacing: 15) {
                ForEach([TimerFunction.timer, .stopwatch, .timeStamp], id: \.self) { function in
                    timerFunctionButton(function)
                }
            }
        }
    }
    
    private func timerFunctionButton(_ function: TimerFunction) -> some View {
        Button {
            selectedTimerFunction = function
        } label: {
            HStack(spacing: 15) {
                // Icon
                Image(systemName: iconName(for: function))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(
                        selectedTimerFunction == function ?
                        (colorScheme == .dark ? selectedColor : colors.coverColor(for: selectedColor)) :
                        colors.secondaryText
                    ) // 🎨 ADAPTIVE
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(function.rawValue.uppercased())
                        .font(.system(size: 14, weight: .bold, design: .default))
                        .foregroundColor(
                            selectedTimerFunction == function ?
                            colors.primaryText :
                            colors.secondaryText
                        ) // 🎨 ADAPTIVE
                        .tracking(1.0)
                    
                    Text(functionDescription(for: function))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                }
                
                Spacer()
                
                // Selection Indicator
                Circle()
                    .fill(
                        selectedTimerFunction == function ?
                        (colorScheme == .dark ? selectedColor : colors.coverColor(for: selectedColor)) :
                        Color.clear
                    ) // 🎨 ADAPTIVE
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(
                                selectedTimerFunction == function ?
                                (colorScheme == .dark ? selectedColor : colors.coverColor(for: selectedColor)) :
                                colors.borderColor,
                                lineWidth: 2
                            ) // 🎨 ADAPTIVE
                    )
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        selectedTimerFunction == function ?
                        (colorScheme == .dark ? selectedColor.opacity(0.1) : colors.coverColor(for: selectedColor).opacity(0.1)) :
                        colors.cardBackground
                    ) // 🎨 ADAPTIVE
                    .stroke(
                        selectedTimerFunction == function ?
                        (colorScheme == .dark ? selectedColor.opacity(0.3) : colors.coverColor(for: selectedColor).opacity(0.3)) :
                        colors.borderColor,
                        lineWidth: selectedTimerFunction == function ? 2 : 1
                    ) // 🎨 ADAPTIVE
                    .shadow(color: colors.shadowColor, radius: 2, x: 0, y: 1) // 🎨 ADAPTIVE Schatten
            )
        }
        .buttonStyle(PlainButtonStyle())
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedTimerFunction)
    }
    
    // MARK: - Quota Section
    private var quotaSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("ZEITKONTINGENT")
                    .font(.system(size: 14, weight: .black, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(1.5)
                
                Spacer()
                
                Button {
                    showingQuotaSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(colorScheme == .dark ? selectedColor : colors.coverColor(for: selectedColor)) // 🎨 ADAPTIVE
                }
                .buttonStyle(PlainButtonStyle())
            }
            
            // Quota Overview
            quotaOverview
        }
    }
    
    private var quotaOverview: some View {
        VStack(spacing: 12) {
            // Total Weekly Time
            HStack {
                Text("Gesamt pro Woche:")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                
                Spacer()
                
                Text(formatTotalMinutes(weeklyQuotas.values.reduce(0, +)))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
            }
            
            // Active Days
            HStack {
                Text("Aktive Tage:")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                
                Spacer()
                
                Text("\(weeklyQuotas.values.filter { $0 > 0 }.count)/7")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground) // 🎨 ADAPTIVE
                .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                .shadow(color: colors.shadowColor, radius: 2, x: 0, y: 1) // 🎨 ADAPTIVE Schatten
        )
    }
    
    // MARK: - Bottom Navigation
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            Divider()
                .background(colors.borderColor) // 🎨 ADAPTIVE
            
            HStack(spacing: 20) {
                // Cancel Button
                Button {
                    dismiss()
                } label: {
                    Text("ABBRECHEN")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.red.opacity(colorScheme == .dark ? 0.2 : 0.1)) // 🎨 ROT
                                .stroke(Color.red.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1) // 🎨 ROT
                        )
                }
                .buttonStyle(PlainButtonStyle())
                
                // Save Button
                Button {
                    saveCategory()
                } label: {
                    Text("SPEICHERN")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(canSave ? colors.primaryText : colors.secondaryText) // 🎨 ADAPTIVE
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(
                                    canSave ?
                                    (colorScheme == .dark ? Color.green.opacity(0.2) : Color.green.opacity(0.1)) :
                                    colors.cardBackground
                                ) // 🎨 ADAPTIVE
                                .stroke(
                                    canSave ?
                                    (colorScheme == .dark ? Color.green.opacity(0.4) : Color.green.opacity(0.3)) :
                                    colors.borderColor,
                                    lineWidth: 1
                                ) // 🎨 ADAPTIVE
                        )
                }
                .disabled(!canSave)
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.cardBackground) // 🎨 ADAPTIVE Navigation-Hintergrund
        }
    }
    
    // MARK: - Helper Properties and Functions
    private var predefinedColors: [Color] {
        [
            .red, .orange, .yellow, .green, .blue, .purple,
            .pink, .cyan, .mint, .teal, .indigo
        ]
    }
    
    private func iconName(for function: TimerFunction) -> String {
        switch function {
        case .timer:
            return "timer"
        case .stopwatch:
            return "stopwatch"
        case .timeStamp:
            return "clock.badge.checkmark"
        }
    }
    
    private func functionDescription(for function: TimerFunction) -> String {
        switch function {
        case .timer:
            return "Countdown für fokussierte Arbeitsblöcke"
        case .stopwatch:
            return "Freie Zeiterfassung ohne Limits"
        case .timeStamp:
            return "Ein/Aus-Stempel für Arbeitszeiten"
        }
    }
    
    private func formatTotalMinutes(_ minutes: Int) -> String {
        if minutes == 0 {
            return "Keine Zeit festgelegt"
        }
        
        let hours = minutes / 60
        let mins = minutes % 60
        
        if hours > 0 && mins > 0 {
            return "\(hours)h \(mins)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(mins)m"
        }
    }
    
    private func setupInitialValues() {
        if let category = category {
            name = category.name
            selectedColor = category.color
            selectedTimerFunction = category.timerFunction
            
            // NEU: Lade bestehende Kontingente
            for weekday in Weekday.allCases {
                if let quota = category.getQuota(for: weekday) {
                    weeklyQuotas[weekday] = quota.minutes
                } else {
                    weeklyQuotas[weekday] = 0
                }
            }
        } else {
            // NEU: Initialisiere leere Kontingente für neue Kategorie
            for weekday in Weekday.allCases {
                weeklyQuotas[weekday] = 0
            }
        }
    }
    
    // MARK: - KORRIGIERTE Save-Funktion
    private func saveCategory() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if let category = category {
            // Update existing category - direkt über DataManager
            dataManager?.updateCategory(category, name: trimmedName, color: selectedColor, timerFunction: selectedTimerFunction)
            
            // Update quotas if this function supports them
            if supportsQuotas {
                for (weekday, minutes) in weeklyQuotas {
                    category.setQuota(for: weekday, minutes: minutes)
                }
            }
        } else {
            // Create new category - über onSave callback
            onSave(trimmedName, selectedColor, selectedTimerFunction, weeklyQuotas)
        }
        
        dismiss()
    }
}

#Preview {
    CategoryEditView(
        category: nil,
        project: Project(name: "Sample Project", color: .blue),
        onSave: { name, color, function, quotas in
            print("Saved: \(name), \(color), \(function), \(quotas)")
        }
    )
    .preferredColorScheme(.light)
}
