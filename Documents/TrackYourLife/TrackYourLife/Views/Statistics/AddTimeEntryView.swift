//
//  AddTimeEntryView.swift
//  TrackYourLife
//
//  Created by Assistant on 01.08.25.
//

import SwiftUI

struct AddTimeEntryView: View {
    let project: Project
    let onSave: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var selectedCategory: Category?
    @State private var selectedDate = Date()
    @State private var startTime = Date()
    @State private var endTime = Date()
    @State private var durationHours = 0
    @State private var durationMinutes = 30
    @State private var selectedTimerFunction: TimerFunction = .stopwatch
    @State private var notes = ""
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    // Computed properties für intelligente Logik
    private var shouldShowTimeRange: Bool {
        // Nur bei Timer und Stoppuhr sinnvoll
        selectedTimerFunction == .timer || selectedTimerFunction == .stopwatch
    }
    
    private var shouldShowManualDuration: Bool {
        // Nur bei Stempel sinnvoll (da keine Zeitspanne)
        selectedTimerFunction == .timeStamp
    }
    
    private var calculatedDuration: TimeInterval {
        switch selectedTimerFunction {
        case .timer, .stopwatch:
            // Bei Timer/Stoppuhr: Immer aus Zeitspanne berechnen
            return max(0, endTime.timeIntervalSince(startTime))
        case .timeStamp:
            // Bei Stempel: Manuelle Eingabe oder 0
            return TimeInterval((durationHours * 3600) + (durationMinutes * 60))
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                colors.background.ignoresSafeArea(.all)
                
                ScrollView {
                    VStack(spacing: 24) {
                        headerSection
                        categorySection
                        timerFunctionSection
                        dateTimeSection
                        
                        if shouldShowManualDuration {
//                            manualDurationCard
                        }
                        
                        notesSection
                        saveButton
                    }
                    .padding(20)
                    .padding(.bottom, 100)
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            selectedCategory = project.categories.first
            resetValuesForFunction(selectedTimerFunction)
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 16) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(colors.secondaryText)
                }
                
                Spacer()
                
                VStack(spacing: 4) {
                    Text("EINTRAG HINZUFÜGEN")
                        .font(.system(size: 18, weight: .black))
                        .foregroundColor(colors.primaryText)
                        .tracking(1.5)
                    
                    Text(project.name.uppercased())
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(project.color)
                        .tracking(1.0)
                }
                
                Spacer()
                
                Color.clear.frame(width: 24, height: 24)
            }
            
            Rectangle()
                .fill(project.color)
                .frame(height: 2)
                .frame(width: 100)
        }
    }
    
    // MARK: - Category Section
    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("KATEGORIE")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(colors.secondaryText)
                .tracking(1.0)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(project.categories, id: \.id) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            HStack(spacing: 8) {
                              
                                
                                Text(category.name)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(selectedCategory?.id == category.id ? .white : colors.primaryText)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(selectedCategory?.id == category.id ? category.color : colors.cardBackground)
                                    .stroke(category.color.opacity(0.5), lineWidth: 1)
                            )
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
        }
    }
    
    // MARK: - Timer Function Section
    private var timerFunctionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TIMER-FUNKTION")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(colors.secondaryText)
                .tracking(1.0)
            
            HStack(spacing: 8) {
                ForEach(TimerFunction.allCases, id: \.self) { function in
                    Button {
                        selectedTimerFunction = function
                        resetValuesForFunction(function)
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: function.icon)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(selectedTimerFunction == function ? .white : function.color)
                            
                            Text(function.rawValue)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(selectedTimerFunction == function ? .white : colors.primaryText)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(selectedTimerFunction == function ? function.color : colors.cardBackground)
                                .stroke(function.color.opacity(0.5), lineWidth: 1)
                        )
                    }
                }
            }
            
            // Hilfe-Text je nach Funktion
            functionExplanationText
        }
    }
    
    // MARK: - Function Explanation
    private var functionExplanationText: some View {
        Group {
            switch selectedTimerFunction {
            case .timer:
                Text("Timer: Geben Sie Start- und Endzeit ein. Die Dauer wird automatisch berechnet.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(colors.secondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(TimerFunction.timer.color.opacity(0.1))
                    )
            
            case .stopwatch:
                Text("Stoppuhr: Geben Sie Start- und Endzeit ein. Die Laufzeit wird automatisch berechnet.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(colors.secondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(TimerFunction.stopwatch.color.opacity(0.1))
                    )
            
            case .timeStamp:
                Text("Zeitstempel: Nur ein Zeitpunkt. Geben Sie die Dauer manuell ein.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(colors.secondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(TimerFunction.timeStamp.color.opacity(0.1))
                    )
            }
        }
    }
    
    // MARK: - Date & Time Section
    private var dateTimeSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("DATUM & ZEIT")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(colors.secondaryText)
                .tracking(1.0)
            
            VStack(spacing: 20) {
                customDateCard
                
                if shouldShowTimeRange {
                    customTimeRangeCard
                } else {
                    customTimePointCard
                }
            }
        }
    }
    
    // MARK: - Custom Date Card
    private var customDateCard: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "calendar")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(project.color)
                
                Text("Datum")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.primaryText)
                
                Spacer()
                
                HStack(spacing: 8) {
                    quickDateButton("Heute", isSelected: Calendar.current.isDateInToday(selectedDate)) {
                        selectedDate = Date()
                    }
                    
                    quickDateButton("Gestern", isSelected: Calendar.current.isDateInYesterday(selectedDate)) {
                        selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
                    }
                }
            }
            
            DatePicker("", selection: $selectedDate, displayedComponents: .date)
                .datePickerStyle(.compact)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(colors.cardBackground.opacity(0.7))
                        .stroke(project.color.opacity(0.3), lineWidth: 1)
                )
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(colors.cardBackground)
                .stroke(colors.borderColor, lineWidth: 1)
                .shadow(color: project.color.opacity(0.1), radius: 4, x: 0, y: 2)
        )
    }
    
    // MARK: - Custom Time Range Card
    private var customTimeRangeCard: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "clock")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(project.color)
                
                Text("Zeitspanne")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.primaryText)
                
                Spacer()
                
                Text(formatDuration(calculatedDuration))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(calculatedDuration > 0 ? project.color : colors.secondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(calculatedDuration > 0 ? project.color.opacity(0.2) : colors.cardBackground)
                    )
            }
            
            timeRangeVisual
            
            HStack(spacing: 20) {
                functionalTimeInputControl(
                    title: "VON",
                    time: $startTime,
                    icon: "",
                    color: .green
                )
                
                VStack {
                    Rectangle()
                        .fill(LinearGradient(
                            colors: [.green, project.color],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                        .frame(height: 2)
                    
                    Text(formatDuration(calculatedDuration))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(colors.secondaryText)
                }
                .frame(maxWidth: 60)
                
                functionalTimeInputControl(
                    title: "BIS",
                    time: $endTime,
                    icon: "",
                    color: project.color
                )
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(colors.cardBackground)
                .stroke(colors.borderColor, lineWidth: 1)
                .shadow(color: project.color.opacity(0.1), radius: 4, x: 0, y: 2)
        )
    }
    
    // MARK: - Time Range Visual
    private var timeRangeVisual: some View {
        VStack(spacing: 8) {
            HStack {
                ForEach([6, 9, 12, 15, 18, 21], id: \.self) { hour in
                    Text("\(hour)")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundColor(colors.secondaryText)
                        .frame(maxWidth: .infinity)
                }
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(colors.borderColor.opacity(0.3))
                        .frame(height: 8)
                    
                    if calculatedDuration > 0 {
                        let startPercent = timeToPercent(startTime)
                        let endPercent = timeToPercent(endTime)
                        let width = geometry.size.width * CGFloat(endPercent - startPercent)
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(LinearGradient(
                                colors: [.green, project.color],
                                startPoint: .leading,
                                endPoint: .trailing
                            ))
                            .frame(width: max(0, width), height: 8)
                            .offset(x: geometry.size.width * CGFloat(startPercent))
                            .animation(.easeInOut(duration: 0.3), value: startTime)
                            .animation(.easeInOut(duration: 0.3), value: endTime)
                    }
                }
            }
            .frame(height: 8)
        }
    }
    
    // MARK: - Custom Time Point Card (für Stempel)
    private var customTimePointCard: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "clock.badge.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(project.color)
                
                Text("Zeitpunkt")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.primaryText)
                
                Spacer()
                
                Text("Stempel")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(TimerFunction.timeStamp.color)
                    )
            }
            
            VStack(spacing: 12) {
                Text("Wann fand die Aktivität statt?")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(colors.secondaryText)
                
                HStack(spacing: 16) {
                    
                    
                    DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(TimerFunction.timeStamp.color.opacity(0.1))
                                .stroke(TimerFunction.timeStamp.color.opacity(0.3), lineWidth: 1)
                        )
                    
                    
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(colors.cardBackground)
                .stroke(colors.borderColor, lineWidth: 1)
                .shadow(color: TimerFunction.timeStamp.color.opacity(0.1), radius: 4, x: 0, y: 2)
        )
    }
    
    // MARK: - Manual Duration Card
    private var manualDurationCard: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "hourglass")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(TimerFunction.timeStamp.color)
                
                Text("Dauer")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.primaryText)
                
                Spacer()
                
                Text(formatDuration(calculatedDuration))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(calculatedDuration > 0 ? TimerFunction.timeStamp.color : colors.secondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(calculatedDuration > 0 ? TimerFunction.timeStamp.color.opacity(0.2) : colors.cardBackground)
                    )
            }
            
            Text("Wie lange dauerte die Aktivität?")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(colors.secondaryText)
            
            HStack(spacing: 12) {
                VStack(spacing: 4) {
                    Text("Std")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(colors.secondaryText)
                    
                    Picker("Stunden", selection: $durationHours) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text("\(hour)").tag(hour)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 80)
                }
                .frame(maxWidth: .infinity)
                
                VStack(spacing: 4) {
                    Text("Min")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(colors.secondaryText)
                    
                    Picker("Minuten", selection: $durationMinutes) {
                        ForEach(Array(stride(from: 0, through: 59, by: 5)), id: \.self) { minute in
                            Text("\(minute)").tag(minute)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 80)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(colors.cardBackground)
                .stroke(colors.borderColor, lineWidth: 1)
                .shadow(color: TimerFunction.timeStamp.color.opacity(0.1), radius: 4, x: 0, y: 2)
        )
    }
    
    // MARK: - Functional Time Input Control
    private func functionalTimeInputControl(title: String, time: Binding<Date>, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(color)
                
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(colors.secondaryText)
                    .tracking(1.0)
            }
            
            DatePicker("", selection: time, displayedComponents: .hourAndMinute)
                .datePickerStyle(.compact)
                .labelsHidden()
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.1))
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Quick Date Button
    private func quickDateButton(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(isSelected ? .white : colors.primaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isSelected ? project.color : colors.cardBackground)
                        .stroke(project.color.opacity(0.5), lineWidth: 1)
                )
        }
    }
    
    // MARK: - Notes Section
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NOTIZEN (OPTIONAL)")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(colors.secondaryText)
                .tracking(1.0)
            
            TextField("Notizen zum Zeiteintrag...", text: $notes, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(PlainTextFieldStyle())
                .foregroundColor(colors.primaryText)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(colors.cardBackground)
                        .stroke(colors.borderColor, lineWidth: 1)
                )
        }
    }
    
    // MARK: - Save Button
    private var saveButton: some View {
        Button {
            saveTimeEntry()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: calculatedDuration > 0 && selectedCategory != nil ? "checkmark.circle.fill" : "exclamationmark.circle")
                    .font(.system(size: 16, weight: .bold))
                
                Text(calculatedDuration > 0 && selectedCategory != nil ? "Eintrag speichern" : "Eingaben prüfen")
                    .font(.system(size: 16, weight: .bold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(calculatedDuration > 0 && selectedCategory != nil ? project.color : colors.secondaryText)
                    .shadow(
                        color: calculatedDuration > 0 && selectedCategory != nil ? project.color.opacity(0.3) : Color.clear,
                        radius: 8, x: 0, y: 4
                    )
            )
        }
        .disabled(calculatedDuration <= 0 || selectedCategory == nil)
    }
    
    // MARK: - Helper Functions
    private func resetValuesForFunction(_ function: TimerFunction) {
        switch function {
        case .timer, .stopwatch:
            let now = Date()
            startTime = now
            endTime = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now
            
        case .timeStamp:
            durationHours = 0
            durationMinutes = 30
        }
    }
    
    private func saveTimeEntry() {
        guard let dataManager = dataManager,
              let category = selectedCategory,
              calculatedDuration > 0 else { return }
        
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: selectedDate)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: startTime)
        
        guard let finalStartTime = calendar.date(from: DateComponents(
            year: dateComponents.year,
            month: dateComponents.month,
            day: dateComponents.day,
            hour: timeComponents.hour,
            minute: timeComponents.minute
        )) else { return }
        
        let newEntry = dataManager.addTimeEntry(
            projectId: project.id,
            categoryId: category.id,
            startTime: finalStartTime,
            timerFunction: selectedTimerFunction,
            notes: notes.isEmpty ? nil : notes
        )
        
        dataManager.updateTimeEntry(newEntry, duration: calculatedDuration)
        onSave()
        dismiss()
    }
    
    private func formatDuration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = Int(seconds) % 3600 / 60
        
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
    
    private func timeToPercent(_ time: Date) -> Double {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: time)
        let minute = calendar.component(.minute, from: time)
        return (Double(hour) + Double(minute) / 60.0) / 24.0
    }
}
