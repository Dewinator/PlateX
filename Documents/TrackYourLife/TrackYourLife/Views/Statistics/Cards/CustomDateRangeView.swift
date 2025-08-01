import SwiftUI

struct CustomDateRangeView: View {
    @Binding var startDate: Date
    @Binding var endDate: Date
    let onApply: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    @State private var tempStartDate: Date
    @State private var tempEndDate: Date
    @State private var showingValidationError = false
    
    // 🎨 ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    init(startDate: Binding<Date>, endDate: Binding<Date>, onApply: @escaping () -> Void) {
        self._startDate = startDate
        self._endDate = endDate
        self.onApply = onApply
        self._tempStartDate = State(initialValue: startDate.wrappedValue)
        self._tempEndDate = State(initialValue: endDate.wrappedValue)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 🎨 ADAPTIVE Background statt Color.black
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Content
                    ScrollView {
                        VStack(spacing: 24) {
                            headerSection
                            dateSelectionSection
                            quickSelectSection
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
        .alert("Ungültiger Zeitraum", isPresented: $showingValidationError) {
            Button("OK") { }
        } message: {
            Text("Das Startdatum muss vor dem Enddatum liegen.")
        }
    }
    
    // MARK: - ADAPTIVE Header Section
    private var headerSection: some View {
        VStack(spacing: 15) {
            Text("ZEITRAUM WÄHLEN")
                .font(.system(size: 24, weight: .black, design: .default))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                .tracking(2.0)
            
            Rectangle()
                .fill(Color.blue)  // Blau bleibt als Akzentfarbe
                .frame(width: 120, height: 2)
            
            Text("BENUTZERDEFINIERTEN ZEITRAUM")
                .font(.system(size: 12, weight: .bold, design: .default))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(1.0)
        }
        .padding(.top, 60)
    }
    
    // MARK: - ADAPTIVE Date Selection Section
    private var dateSelectionSection: some View {
        VStack(spacing: 20) {
            // Start Date - ADAPTIVE
            VStack(alignment: .leading, spacing: 12) {
                Text("VON")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                    .tracking(1.0)
                
                DatePicker(
                    "Startdatum",
                    selection: $tempStartDate,
                    displayedComponents: [.date]
                )
                .datePickerStyle(WheelDatePickerStyle())
                .colorScheme(colorScheme)  // 🎨 ADAPTIVE DatePicker Color Scheme statt .dark
                .labelsHidden()
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                    .stroke(Color.blue.opacity(0.3), lineWidth: 1)
            )
            
            // End Date - ADAPTIVE
            VStack(alignment: .leading, spacing: 12) {
                Text("BIS")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                    .tracking(1.0)
                
                DatePicker(
                    "Enddatum",
                    selection: $tempEndDate,
                    displayedComponents: [.date]
                )
                .datePickerStyle(WheelDatePickerStyle())
                .colorScheme(colorScheme)  // 🎨 ADAPTIVE DatePicker Color Scheme statt .dark
                .labelsHidden()
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                    .stroke(Color.blue.opacity(0.3), lineWidth: 1)
            )
        }
    }
    
    // MARK: - ADAPTIVE Quick Select Section
    private var quickSelectSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("SCHNELLAUSWAHL")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                quickSelectButton("Diese Woche") {
                    setThisWeek()
                }
                quickSelectButton("Letzter Monat") {
                    setLastMonth()
                }
                quickSelectButton("Dieses Jahr") {
                    setThisYear()
                }
                quickSelectButton("Alles zurücksetzen") {
                    resetToAll()
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
        )
    }
    
    private func quickSelectButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            action()
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                .tracking(0.5)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(colors.cardBackground.opacity(0.8))  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                        .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.3)
                )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - ADAPTIVE Bottom Navigation
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            // Subtle separator
            Rectangle()
                .fill(colors.borderColor)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                .frame(height: 1)
            
            HStack(spacing: 12) {
                // Abbrechen Button - ADAPTIVE Rot
                Button {
                    dismiss()
                } label: {
                    Text("Abbrechen")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.red.opacity(colorScheme == .dark ? 0.2 : 0.1))  // 🎨 ADAPTIVE Rot
                                .stroke(Color.red.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)  // 🎨 ADAPTIVE Rot
                        )
                }
                .frame(maxWidth: .infinity)
                
                // Anwenden Button - ADAPTIVE Grün
                Button {
                    applyDateRange()
                } label: {
                    Text("Anwenden")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.green.opacity(colorScheme == .dark ? 0.2 : 0.1))  // 🎨 ADAPTIVE Grün
                                .stroke(Color.green.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)  // 🎨 ADAPTIVE Grün
                        )
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.background)  // 🎨 ADAPTIVE statt Color.black
        }
    }
    
    // MARK: - Helper Functions
    private func validateDateRange() -> Bool {
        return tempStartDate <= tempEndDate
    }
    
    private func applyDateRange() {
        guard validateDateRange() else {
            showingValidationError = true
            return
        }
        
        startDate = tempStartDate
        endDate = tempEndDate
        onApply()
        dismiss()
    }
    
    private func setThisWeek() {
        let calendar = Calendar.current
        let now = Date()
        
        // Start of this week (Monday)
        let weekday = calendar.component(.weekday, from: now)
        let daysFromMonday = (weekday + 5) % 7 // Convert Sunday=1 to Monday=0 system
        tempStartDate = calendar.date(byAdding: .day, value: -daysFromMonday, to: now) ?? now
        tempStartDate = calendar.startOfDay(for: tempStartDate)
        
        // End of this week (Sunday)
        tempEndDate = calendar.date(byAdding: .day, value: 6 - daysFromMonday, to: now) ?? now
        tempEndDate = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: tempEndDate) ?? tempEndDate
    }
    
    private func setLastMonth() {
        let calendar = Calendar.current
        let now = Date()
        
        // Start of last month
        let lastMonth = calendar.date(byAdding: .month, value: -1, to: now) ?? now
        tempStartDate = calendar.date(from: calendar.dateComponents([.year, .month], from: lastMonth)) ?? now
        
        // End of last month
        tempEndDate = calendar.date(byAdding: .day, value: -1, to: calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now) ?? now
        tempEndDate = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: tempEndDate) ?? tempEndDate
    }
    
    private func setThisYear() {
        let calendar = Calendar.current
        let now = Date()
        
        // Start of this year
        tempStartDate = calendar.date(from: calendar.dateComponents([.year], from: now)) ?? now
        
        // End of this year
        tempEndDate = calendar.date(from: DateComponents(year: calendar.component(.year, from: now), month: 12, day: 31, hour: 23, minute: 59, second: 59)) ?? now
    }
    
    private func resetToAll() {
        // Set to a very wide range
        let calendar = Calendar.current
        tempStartDate = calendar.date(from: DateComponents(year: 2020, month: 1, day: 1)) ?? Date()
        tempEndDate = Date()
    }
}

#Preview {
    VStack(spacing: 30) {
        Text("Custom Date Range - Dark Mode")
            .font(.headline)
            .foregroundColor(.white)
        
        CustomDateRangeView(
            startDate: .constant(Date()),
            endDate: .constant(Date()),
            onApply: { }
        )
        .preferredColorScheme(.dark)
        .frame(height: 400)
        
        Text("Custom Date Range - Light Mode")
            .font(.headline)
            .foregroundColor(.black)
        
        CustomDateRangeView(
            startDate: .constant(Date()),
            endDate: .constant(Date()),
            onApply: { }
        )
        .preferredColorScheme(.light)
        .frame(height: 400)
    }
    .padding()
}
