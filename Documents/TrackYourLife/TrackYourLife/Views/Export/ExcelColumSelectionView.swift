// MARK: - Verbesserte ExcelColumnSelectionView mit besserem Design

import SwiftUI

struct ExcelColumnSelectionView: View {
    @Binding var selectedColumns: Set<ExcelColumn>
    @State private var showingFormatOptions = false
    @Binding var excelOptions: ExcelExportOptions
    
    @Environment(\.colorScheme) private var colorScheme
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Section Header
            Text("EXCEL-SPALTEN")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)
                .tracking(1.0)
            
            // Column Selection Grid
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                ForEach(ExcelColumn.allCases) { column in
                    columnSelectionCard(column)
                }
            }
            
            // Quick Actions
            quickActionButtons
            
            // Format Options Toggle
            formatOptionsToggle
            
            // Format Options (collapsible)
            if showingFormatOptions {
                formatOptionsSection
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)
                .stroke(colors.borderColor, lineWidth: 1)
        )
    }
    
    // MARK: - Column Selection Card (unverändert)
    private func columnSelectionCard(_ column: ExcelColumn) -> some View {
        let isSelected = selectedColumns.contains(column)
        
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                if isSelected {
                    selectedColumns.remove(column)
                } else {
                    selectedColumns.insert(column)
                }
            }
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(isSelected ?
                              (colorScheme == .dark ? Color.green : Color.green.opacity(0.8)) :
                              colors.cardBackground)
                        .frame(width: 32, height: 32)
                        .overlay(
                            Circle()
                                .stroke(isSelected ? Color.green : colors.borderColor, lineWidth: 2)
                        )
                    
                    Image(systemName: isSelected ? "checkmark" : column.icon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(isSelected ? .white : colors.primaryText)
                }
                
                Text(column.rawValue)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(colors.primaryText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                
                Text(column.description)
                    .font(.system(size: 8, weight: .medium))
                    .foregroundColor(colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 100)
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ?
                          Color.green.opacity(colorScheme == .dark ? 0.1 : 0.05) :
                          colors.background)
                    .stroke(isSelected ? Color.green.opacity(0.3) : colors.borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Quick Action Buttons (unverändert)
    private var quickActionButtons: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    selectedColumns = Set(ExcelColumn.allCases)
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("Alle")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(Color.green)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.green.opacity(0.1))
                        .stroke(Color.green.opacity(0.3), lineWidth: 1)
                )
            }
            
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    selectedColumns.removeAll()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("Keine")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(Color.red)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.red.opacity(0.1))
                        .stroke(Color.red.opacity(0.3), lineWidth: 1)
                )
            }
            
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    selectedColumns = [.date, .time, .category, .duration]
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("Standard")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(Color.orange)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.orange.opacity(0.1))
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )
            }
            
            Spacer()
        }
    }
    
    // MARK: - VERBESSERTE Format Options Toggle
    private var formatOptionsToggle: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.3)) {
                showingFormatOptions.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                // Icon in einem Kreis
                ZStack {
                    Circle()
                        .fill(colors.cardBackground)
                        .frame(width: 28, height: 28)
                        .overlay(
                            Circle()
                                .stroke(colors.borderColor, lineWidth: 1)
                        )
                    
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(colors.primaryText)
                }
                
                Text("FORMAT-OPTIONEN")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(colors.primaryText)
                    .tracking(0.5)
                
                Spacer()
                
                // Chevron in einem Kreis
                ZStack {
                    Circle()
                        .fill(colors.background)
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle()
                                .stroke(colors.borderColor, lineWidth: 1)
                        )
                    
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(colors.secondaryText)
                        .rotationEffect(.degrees(showingFormatOptions ? 180 : 0))
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(colors.background)
                    .stroke(colors.borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - KOMPLETT ÜBERARBEITETE Format Options Section
    private var formatOptionsSection: some View {
        VStack(spacing: 20) {
            // Toggle Options
            VStack(spacing: 16) {
                // Headers Toggle - Card Style
                toggleOptionCard(
                    title: "Spaltenüberschriften",
                    description: "Erste Zeile mit Spaltennamen",
                    icon: "textformat.123",
                    isOn: $excelOptions.includeHeaders
                )
                
                // Date/Time Separation Toggle - Card Style
                toggleOptionCard(
                    title: "Datum/Zeit trennen",
                    description: "Separate Spalten für Datum und Uhrzeit",
                    icon: "calendar.badge.clock",
                    isOn: $excelOptions.separateDateTime
                )
            }
            
            // Format Picker Sections
            VStack(spacing: 16) {
                // Date Format Picker - Card Style
                formatPickerCard(
                    title: "Datumsformat",
                    icon: "calendar",
                    selection: $excelOptions.dateFormat,
                    options: ExcelDateFormat.self
                ) { format in
                    format.displayName
                }
                
                // Time Format Picker - Card Style
                formatPickerCard(
                    title: "Zeitformat",
                    icon: "clock",
                    selection: $excelOptions.timeFormat,
                    options: ExcelTimeFormat.self
                ) { format in
                    format.displayName
                }
            }
        }
        .padding(.top, 16)
    }
    
    // MARK: - NEUE Hilfsfunktionen für besseres Design
    
    private func toggleOptionCard(
        title: String,
        description: String,
        icon: String,
        isOn: Binding<Bool>
    ) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                isOn.wrappedValue.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                // Icon
                ZStack {
                    Circle()
                        .fill(isOn.wrappedValue ? Color.green.opacity(0.2) : colors.cardBackground)
                        .frame(width: 32, height: 32)
                        .overlay(
                            Circle()
                                .stroke(isOn.wrappedValue ? Color.green : colors.borderColor, lineWidth: 2)
                        )
                    
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(isOn.wrappedValue ? Color.green : colors.primaryText)
                }
                
                // Text Content
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(colors.primaryText)
                    
                    Text(description)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(colors.secondaryText)
                        .lineLimit(2)
                }
                
                Spacer()
                
                // Checkbox instead of Toggle
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isOn.wrappedValue ? Color.green : colors.cardBackground)
                        .frame(width: 20, height: 20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(isOn.wrappedValue ? Color.green : colors.borderColor, lineWidth: 2)
                        )
                    
                    if isOn.wrappedValue {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(colors.background)
                    .stroke(isOn.wrappedValue ? Color.green.opacity(0.3) : colors.borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func formatPickerCard<T: Hashable & CaseIterable>(
        title: String,
        icon: String,
        selection: Binding<T>,
        options: T.Type,
        displayName: @escaping (T) -> String
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(colors.cardBackground)
                        .frame(width: 28, height: 28)
                        .overlay(
                            Circle()
                                .stroke(colors.borderColor, lineWidth: 1)
                        )
                    
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(colors.primaryText)
                }
                
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.primaryText)
                
                Spacer()
            }
            
            // Checkbox Style Options
            VStack(spacing: 12) {
                ForEach(Array(options.allCases), id: \.self) { option in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selection.wrappedValue = option
                        }
                    } label: {
                        HStack(spacing: 12) {
                            // Checkbox
                            ZStack {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(selection.wrappedValue == option ? Color.green : colors.cardBackground)
                                    .frame(width: 20, height: 20)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4)
                                            .stroke(selection.wrappedValue == option ? Color.green : colors.borderColor, lineWidth: 2)
                                    )
                                
                                if selection.wrappedValue == option {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            
                            // Option Text
                            Text(displayName(option))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(colors.primaryText)
                            
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(colors.background)
                .stroke(colors.borderColor, lineWidth: 1)
        )
    }
}

// MARK: - Preview
#Preview {
    @State var selectedColumns: Set<ExcelColumn> = [.date, .time, .category, .duration]
    @State var excelOptions = ExcelExportOptions()
    
    return VStack {
        ExcelColumnSelectionView(
            selectedColumns: $selectedColumns,
            excelOptions: $excelOptions
        )
        .preferredColorScheme(.dark)
    }
    .padding()
    .background(Color.black)
}
