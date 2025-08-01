//
//  QuotaSettignsView.swift
//  TrackYourLife
//
//  Created by Enrico Becker on 31.07.25.
//

import SwiftUI

// MARK: - QuotaSettingsView
struct QuotaSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme // 🔄 AUTO DETECTION
    @Binding var quotas: [Weekday: Int]
    
    let categoryName: String
    let categoryColor: Color
    let timerFunction: TimerFunction
    
    @State private var localQuotas: [Weekday: Int] = [:]
    @State private var showingTimeInput = false
    @State private var selectedWeekday: Weekday?
    @State private var inputText = ""
    @FocusState private var isInputFocused: Bool
    
    // Adaptive Colors basierend auf Color Scheme
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // ADAPTIVE Background
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Header
                    headerSection
                    
                    // Content
                    ScrollView {
                        VStack(spacing: 20) {
                            infoSection
                            weekdaysSection
                            presetSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 30)
                        .padding(.bottom, 100)
                    }
                    
                    // Bottom Navigation
                    bottomNavigation
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            localQuotas = quotas
        }
        .sheet(isPresented: $showingTimeInput) {
            TimeInputView(
                weekday: selectedWeekday?.rawValue ?? "",
                categoryColor: colorScheme == .dark ? categoryColor : colors.coverColor(for: categoryColor),
                currentMinutes: localQuotas[selectedWeekday ?? .monday] ?? 0,
                onSave: { minutes in
                    if let weekday = selectedWeekday {
                        localQuotas[weekday] = minutes
                    }
                }
            )
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 20) {
            Text("ZEITKONTINGENTE")
                .font(.system(size: 24, weight: .black, design: .default))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                .tracking(2.0)
            
            Rectangle()
                .fill(colorScheme == .dark ? categoryColor : colors.coverColor(for: categoryColor)) // 🎨 ADAPTIVE
                .frame(width: 120, height: 2)
            
            Text("FÜR \(categoryName.uppercased())")
                .font(.system(size: 12, weight: .bold, design: .default))
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                .tracking(1.0)
        }
        .padding(.top, 60)
        .padding(.bottom, 20)
    }
    
    // MARK: - Info Section
    private var infoSection: some View {
        VStack(spacing: 15) {
            HStack {
                VStack(alignment: .center, spacing: 4) {
                    Text("\(totalWeeklyMinutes / 60)")
                        .font(.system(size: 20, weight: .black, design: .default))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    
                    Text("STUNDEN/WOCHE")
                        .font(.system(size: 8, weight: .bold, design: .default))
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                .frame(maxWidth: .infinity)
                
                Rectangle()
                    .fill(colors.borderColor) // 🎨 ADAPTIVE
                    .frame(width: 1, height: 30)
                
                VStack(alignment: .center, spacing: 4) {
                    Text("\(activeDaysCount)")
                        .font(.system(size: 20, weight: .black, design: .default))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    
                    Text("AKTIVE TAGE")
                        .font(.system(size: 8, weight: .bold, design: .default))
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(colors.cardBackground) // 🎨 ADAPTIVE
                    .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                    .shadow(color: colors.shadowColor, radius: 4, x: 0, y: 2) // 🎨 ADAPTIVE
            )
        }
    }
    
    // MARK: - Weekdays Section
    private var weekdaysSection: some View {
        VStack(spacing: 12) {
            ForEach(Weekday.allCases, id: \.self) { weekday in
                weekdayRow(weekday: weekday)
            }
        }
    }
    
    private func weekdayRow(weekday: Weekday) -> some View {
        HStack(spacing: 16) {
            // Weekday Name
            VStack(alignment: .leading, spacing: 2) {
                Text(weekday.rawValue.uppercased())
                    .font(.system(size: 12, weight: .black, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(0.5)
                
                Text(weekday.shortName)
                    .font(.system(size: 10, weight: .medium, design: .default))
                    .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
            }
            .frame(width: 100, alignment: .leading)
            
            Spacer()
            
            // Controls
            HStack(spacing: 12) {
                // Decrease Button
                Button {
                    decreaseTime(for: weekday)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .frame(width: 32, height: 32)
                        .background(
                            Circle()
                                .fill(colors.cardBackground) // 🎨 ADAPTIVE
                                .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                        )
                }
                .disabled((localQuotas[weekday] ?? 0) <= 0)
                .opacity((localQuotas[weekday] ?? 0) <= 0 ? 0.5 : 1.0)
                
                // Time Display - Tappable
                Button {
                    selectedWeekday = weekday
                    showingTimeInput = true
                } label: {
                    Text(formatMinutes(localQuotas[weekday] ?? 0))
                        .font(.system(size: 14, weight: .bold, design: .default))
                        .foregroundColor(colorScheme == .dark ? categoryColor : colors.coverColor(for: categoryColor)) // 🎨 ADAPTIVE
                        .frame(width: 90)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(colors.cardBackground) // 🎨 ADAPTIVE
                                .stroke((colorScheme == .dark ? categoryColor : colors.coverColor(for: categoryColor)).opacity(0.3), lineWidth: 1) // 🎨 ADAPTIVE
                        )
                }
                
                // Increase Button
                Button {
                    increaseTime(for: weekday)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .frame(width: 32, height: 32)
                        .background(
                            Circle()
                                .fill(colors.cardBackground) // 🎨 ADAPTIVE
                                .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                        )
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(colors.cardBackground.opacity((localQuotas[weekday] ?? 0) > 0 ? 1.0 : 0.5)) // 🎨 ADAPTIVE
                .stroke(
                    (localQuotas[weekday] ?? 0) > 0 ?
                    (colorScheme == .dark ? categoryColor : colors.coverColor(for: categoryColor)).opacity(0.3) :
                    colors.borderColor, // 🎨 ADAPTIVE
                    lineWidth: 1
                )
                .shadow(color: colors.shadowColor, radius: 2, x: 0, y: 1) // 🎨 ADAPTIVE
        )
    }
    
    // MARK: - Preset Section
    private var presetSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("VORLAGEN")
                .font(.system(size: 14, weight: .black, design: .default))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                .tracking(1.5)
            
            VStack(spacing: 8) {
                presetButton(title: "Alle Tage: 1 Stunde", minutes: 60)
                presetButton(title: "Alle Tage: 2 Stunden", minutes: 120)
                presetButton(title: "Werktage: 1 Stunde", minutes: -1)
                presetButton(title: "Werktage: 8 Stunden", minutes: -2)
                presetButton(title: "Alle Tage: Aus", minutes: 0)
            }
        }
    }
    
    private func presetButton(title: String, minutes: Int) -> some View {
        Button {
            applyPreset(minutes: minutes)
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .default))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(colors.cardBackground) // 🎨 ADAPTIVE
                        .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Bottom Navigation
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            // Separator
            Rectangle()
                .fill(colors.borderColor) // 🎨 ADAPTIVE
                .frame(height: 1)
            
            HStack(spacing: 12) {
                // Abbrechen Button
                Button {
                    dismiss()
                } label: {
                    Text("Abbrechen")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.red.opacity(colorScheme == .dark ? 0.2 : 0.1)) // ADAPTIVE Rot
                                .stroke(Color.red.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)
                        )
                }
                .frame(maxWidth: .infinity)
                
                // Speichern Button
                Button {
                    quotas = localQuotas
                    dismiss()
                } label: {
                    Text("Speichern")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.green.opacity(colorScheme == .dark ? 0.2 : 0.1)) // ADAPTIVE Grün
                                .stroke(Color.green.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)
                        )
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.cardBackground) // 🎨 ADAPTIVE Navigation-Hintergrund
        }
    }
    
    // MARK: - Helper Properties
    private var totalWeeklyMinutes: Int {
        localQuotas.values.reduce(0, +)
    }
    
    private var activeDaysCount: Int {
        localQuotas.values.filter { $0 > 0 }.count
    }
    
    // MARK: - Helper Functions
    private func formatMinutes(_ minutes: Int) -> String {
        if minutes == 0 {
            return "Aus"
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
    
    private func increaseTime(for weekday: Weekday) {
        let current = localQuotas[weekday] ?? 0
        // Increase in 15-minute increments up to 8 hours max
        if current < 480 {
            localQuotas[weekday] = current + 15
        }
    }
    
    private func decreaseTime(for weekday: Weekday) {
        let current = localQuotas[weekday] ?? 0
        if current > 0 {
            localQuotas[weekday] = max(0, current - 15)
        }
    }
    
    private func applyPreset(minutes: Int) {
        if minutes == -1 {
            // Nur Werktage (Mo-Fr) - 1 Stunde
            for weekday in Weekday.allCases {
                switch weekday {
                case .monday, .tuesday, .wednesday, .thursday, .friday:
                    localQuotas[weekday] = 60 // 1 Stunde
                case .saturday, .sunday:
                    localQuotas[weekday] = 0
                }
            }
        } else if minutes == -2 {
            // Werktage (Mo-Fr) - 8 Stunden
            for weekday in Weekday.allCases {
                switch weekday {
                case .monday, .tuesday, .wednesday, .thursday, .friday:
                    localQuotas[weekday] = 480 // 8 Stunden
                case .saturday, .sunday:
                    localQuotas[weekday] = 0
                }
            }
        } else {
            // Alle Tage gleich
            for weekday in Weekday.allCases {
                localQuotas[weekday] = minutes
            }
        }
    }
}

// MARK: - Custom Time Input View
struct TimeInputView: View {
    let weekday: String
    let categoryColor: Color
    let currentMinutes: Int
    let onSave: (Int) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme // 🔄 AUTO DETECTION
    @State private var selectedHours: Int = 0
    @State private var selectedMinutes: Int = 0
    
    // Adaptive Colors basierend auf Color Scheme
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // ADAPTIVE Background
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 30) {
                    // Header
                    headerSection
                    
                    // Time Picker
                    timePickerSection
                    
                    // Quick Select
                    quickSelectSection
                    
                    Spacer()
                    
                    // Save Button
                    saveButtonSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
                .padding(.bottom, 40)
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            setupInitialValues()
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 15) {
            HStack {
              
                
                Spacer()
                
                Text("ZEIT EINGEBEN")
                    .font(.system(size: 18, weight: .black))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(1.5)
                
                Spacer()
                
                // Spacer for balance
                Color.clear.frame(width: 24, height: 24)
            }
            
            Rectangle()
                .fill(categoryColor) // Behält Original-Farbe
                .frame(width: 80, height: 2)
            
            Text("FÜR \(weekday.uppercased())")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                .tracking(1.0)
        }
    }
    
    private var timePickerSection: some View {
        HStack(spacing: 20) {
            // Hours Picker
            VStack(spacing: 8) {
                Text("STUNDEN")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                    .tracking(1.0)
                
                Picker("Stunden", selection: $selectedHours) {
                    ForEach(0...8, id: \.self) { hour in
                        Text("\(hour)")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    }
                }
                .pickerStyle(WheelPickerStyle())
                .frame(width: 80, height: 120)
            }
            
            Text(":")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
            
            // Minutes Picker
            VStack(spacing: 8) {
                Text("MINUTEN")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                    .tracking(1.0)
                
                Picker("Minuten", selection: $selectedMinutes) {
                    ForEach([0, 15, 30, 45], id: \.self) { minute in
                        Text("\(minute)")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    }
                }
                .pickerStyle(WheelPickerStyle())
                .frame(width: 80, height: 120)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground) // 🎨 ADAPTIVE
                .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                .shadow(color: colors.shadowColor, radius: 4, x: 0, y: 2) // 🎨 ADAPTIVE
        )
    }
    
    private var quickSelectSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("SCHNELLAUSWAHL")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                .tracking(1.0)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                ForEach([0, 30, 60, 90, 120, 180], id: \.self) { minutes in
                    quickSelectButton(minutes: minutes)
                }
            }
        }
    }
    
    private func quickSelectButton(minutes: Int) -> some View {
        Button {
            selectedHours = minutes / 60
            selectedMinutes = minutes % 60
        } label: {
            Text(formatQuickMinutes(minutes))
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(colors.cardBackground) // 🎨 ADAPTIVE
                        .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var saveButtonSection: some View {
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
                
                // Save Button - grün
                Button {
                    let totalMinutes = selectedHours * 60 + selectedMinutes
                    onSave(totalMinutes)
                    dismiss()
                } label: {
                    Text("SPEICHERN")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.green.opacity(colorScheme == .dark ? 0.2 : 0.1)) // 🎨 GRÜN
                                .stroke(Color.green.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1) // 🎨 GRÜN
                        )
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.cardBackground) // 🎨 ADAPTIVE Navigation-Hintergrund
        }
    }
    
    // MARK: - Helper Functions
    private func setupInitialValues() {
        selectedHours = currentMinutes / 60
        selectedMinutes = currentMinutes % 60
        // Round minutes to nearest 15-minute increment
        selectedMinutes = (selectedMinutes / 15) * 15
    }
    
    private func formatQuickMinutes(_ minutes: Int) -> String {
        if minutes == 0 {
            return "Aus"
        } else if minutes < 60 {
            return "\(minutes)m"
        } else {
            let hours = minutes / 60
            let mins = minutes % 60
            if mins == 0 {
                return "\(hours)h"
            } else {
                return "\(hours)h \(mins)m"
            }
        }
    }
}

#Preview {
    QuotaSettingsView(
        quotas: .constant([
            .monday: 60,
            .tuesday: 120,
            .wednesday: 0,
            .thursday: 90,
            .friday: 60,
            .saturday: 0,
            .sunday: 0
        ]),
        categoryName: "UI Design",
        categoryColor: .blue,
        timerFunction: .timer
    )
    .preferredColorScheme(.light)
}
