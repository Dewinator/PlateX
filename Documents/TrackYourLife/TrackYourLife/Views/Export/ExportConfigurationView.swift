import SwiftUI

struct ExportConfigurationView: View {
    let project: Project
    let availableEntries: [TimeEntry]
    let onExport: (ExportConfiguration) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    @State private var selectedFormat: ExportFormat = .excel
    @State private var selectedDateRange: DateRangeType = .month
    @State private var customStartDate = Date()
    @State private var customEndDate = Date()
    @State private var selectedCategories: Set<UUID> = []
    @State private var pdfOptions = PDFExportOptions()
    @State private var showingCustomDatePicker = false
    @State private var isExporting = false
    @State private var excelOptions = ExcelExportOptions()    // 🎨 ADAPTIVE Colors
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var filteredEntriesCount: Int {
        let dateRange = getDateRange()
        return availableEntries.filter { entry in
            let isInDateRange = entry.startTime >= dateRange.startDate &&
                               entry.startTime <= dateRange.endDate
            let isInSelectedCategories = selectedCategories.isEmpty ||
                                       selectedCategories.contains(entry.categoryId)
            return isInDateRange && isInSelectedCategories
        }.count
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                colors.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: 30) {
                            headerSection
                            formatSelectionSection
                            
                            // NEU: Excel Options Section hinzufügen
                            excelOptionsSection
                            
                            // Bestehende Sections...
                            if selectedFormat == .pdf {
                                pdfOptionsSection
                            }
                            
                            dateRangeSection
                            categorySelectionSection
                            exportPreviewSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 120)
                    }
                    
                    // Bottom Navigation bleibt unverändert
                    bottomNavigation
                }
            }
        }
        .navigationBarHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            setupInitialValues()
        }
        .sheet(isPresented: $showingCustomDatePicker) {
            CustomDateRangeView(
                startDate: $customStartDate,
                endDate: $customEndDate,
                onApply: {
                    selectedDateRange = .custom
                }
            )
        }
    }
    
    // MARK: - ADAPTIVE Header Section
    private var headerSection: some View {
        VStack(spacing: 15) {
            Text("EXPORT KONFIGURATION")
                .font(.system(size: 20, weight: .black))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                .tracking(1.5)
                .padding(.top, 80)
            
            Rectangle()
                .fill(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))  // 🎨 ADAPTIVE Projekt-Farbe
                .frame(width: 120, height: 2)
            
            Text(project.name.uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(2.0)
        }
        .padding(.bottom, 20)
    }
    
    // MARK: - ADAPTIVE Format Selection
    private var formatSelectionSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("EXPORT-FORMAT")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            VStack(spacing: 12) {
                ForEach(ExportFormat.allCases, id: \.self) { format in
                    formatSelectionButton(format)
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
    
    private var excelOptionsSection: some View {
        Group {
            if selectedFormat == .excel {
                ExcelColumnSelectionView(
                    selectedColumns: $excelOptions.selectedColumns,
                    excelOptions: $excelOptions
                )
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
    }
    
    private func formatSelectionButton(_ format: ExportFormat) -> some View {
        Button {
            selectedFormat = format
        } label: {
            HStack(spacing: 12) {
                Image(systemName: format.icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(selectedFormat == format ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)) : colors.primaryText)  // 🎨 ADAPTIVE
                    .frame(width: 24)
                
                Text(format.rawValue)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(selectedFormat == format ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)) : colors.primaryText)  // 🎨 ADAPTIVE
                
                Spacer()
                
                if selectedFormat == format {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))  // 🎨 ADAPTIVE
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(selectedFormat == format ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)).opacity(0.2) : colors.cardBackground)  // 🎨 ADAPTIVE
                    .stroke(selectedFormat == format ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)).opacity(0.5) : colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE
            )
        }
    }
    
    // MARK: - ADAPTIVE Date Range Section
    private var dateRangeSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("ZEITRAUM")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            VStack(spacing: 12) {
                ForEach(DateRangeType.allCases, id: \.self) { range in
                    dateRangeButton(range)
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
    
    private func dateRangeButton(_ range: DateRangeType) -> some View {
        Button {
            if range == .custom {
                showingCustomDatePicker = true
            } else {
                selectedDateRange = range
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: range.icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(selectedDateRange == range ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)) : colors.primaryText)  // 🎨 ADAPTIVE
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(range.rawValue)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(selectedDateRange == range ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)) : colors.primaryText)  // 🎨 ADAPTIVE
                    
                    if range == .custom && selectedDateRange == .custom {
                        Text(customDateRangeText)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                    }
                }
                
                Spacer()
                
                if selectedDateRange == range {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))  // 🎨 ADAPTIVE
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(selectedDateRange == range ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)).opacity(0.2) : colors.cardBackground)  // 🎨 ADAPTIVE
                    .stroke(selectedDateRange == range ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)).opacity(0.5) : colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE
            )
        }
    }
    
    // MARK: - ADAPTIVE Category Selection
    private var categorySelectionSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("KATEGORIEN")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                    .tracking(1.0)
                
                Spacer()
                
                Button {
                    if selectedCategories.count == project.categories.count {
                        selectedCategories.removeAll()
                    } else {
                        selectedCategories = Set(project.categories.map { $0.id })
                    }
                } label: {
                    Text(selectedCategories.count == project.categories.count ? "ALLE ABWÄHLEN" : "ALLE WÄHLEN")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))  // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                ForEach(project.categories, id: \.id) { category in
                    categorySelectionButton(category)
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
    
    private func categorySelectionButton(_ category: Category) -> some View {
        Button {
            if selectedCategories.contains(category.id) {
                selectedCategories.remove(category.id)
            } else {
                selectedCategories.insert(category.id)
            }
        } label: {
            HStack(spacing: 8) {
                Circle()
                    .fill(colorScheme == .dark ? category.color : colors.coverColor(for: category.color))  // 🎨 ADAPTIVE Kategorie-Farbe
                    .frame(width: 12, height: 12)
                
                Text(category.name)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(selectedCategories.contains(category.id) ? colors.background : colors.primaryText)  // 🎨 ADAPTIVE Selected State
                    .lineLimit(1)
                
                Spacer()
                
                if selectedCategories.contains(category.id) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(colors.background)  // 🎨 ADAPTIVE
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(selectedCategories.contains(category.id) ? colors.primaryText : colors.cardBackground)  // 🎨 ADAPTIVE Background
                    .stroke((colorScheme == .dark ? category.color : colors.coverColor(for: category.color)).opacity(0.5), lineWidth: 1)  // 🎨 ADAPTIVE Border
            )
        }
    }
    
    // MARK: - ADAPTIVE PDF Options Section
    private var pdfOptionsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("PDF-OPTIONEN")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            VStack(spacing: 12) {
                pdfOptionToggle("Zusammenfassung einschließen", isOn: $pdfOptions.includeSummary)
                pdfOptionToggle("Diagramme einschließen", isOn: $pdfOptions.includeCharts)
                pdfOptionToggle("Tabelle einschließen", isOn: $pdfOptions.includeTable)
                pdfOptionToggle("Radar-Chart einschließen", isOn: $pdfOptions.includeRadarChart)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                .stroke((colorScheme == .dark ? project.color : colors.coverColor(for: project.color)).opacity(0.3), lineWidth: 1)  // 🎨 ADAPTIVE
        )
    }
    
    private func pdfOptionToggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
        } label: {
            HStack(spacing: 12) {
                // Custom Checkbox - ADAPTIVE
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isOn.wrappedValue ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)) : colors.cardBackground)  // 🎨 ADAPTIVE Checkbox Background
                        .stroke(isOn.wrappedValue ? (colorScheme == .dark ? project.color : colors.coverColor(for: project.color)) : colors.borderColor, lineWidth: 2)  // 🎨 ADAPTIVE Border
                        .frame(width: 20, height: 20)
                    
                    if isOn.wrappedValue {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)  // Checkmark bleibt weiß für optimalen Kontrast
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: isOn.wrappedValue)
                
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                
                Spacer()
            }
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.vertical, 4)
    }
    
    // MARK: - ADAPTIVE Export Preview Section
    private var exportPreviewSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("EXPORT-VORSCHAU")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            VStack(spacing: 8) {
                HStack {
                    Text("FORMAT:")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                    
                    Spacer()
                    
                    Text(selectedFormat.rawValue)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))  // 🎨 ADAPTIVE
                }
                
                HStack {
                    Text("ZEITRAUM:")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                    
                    Spacer()
                    
                    Text(selectedDateRange.rawValue)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))  // 🎨 ADAPTIVE
                }
                
                HStack {
                    Text("KATEGORIEN:")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                    
                    Spacer()
                    
                    Text("\(selectedCategories.count)/\(project.categories.count)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))  // 🎨 ADAPTIVE
                }
                
                Rectangle()
                    .fill(colors.borderColor)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                    .frame(height: 1)
                    .padding(.vertical, 4)
                
                HStack {
                    Text("EINTRÄGE:")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                    
                    Spacer()
                    
                    Text("\(filteredEntriesCount)")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))  // 🎨 ADAPTIVE
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                .stroke((colorScheme == .dark ? project.color : colors.coverColor(for: project.color)).opacity(0.3), lineWidth: 1)  // 🎨 ADAPTIVE
        )
    }
    
    // MARK: - ADAPTIVE Bottom Navigation
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(colors.borderColor)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                .frame(height: 1)
            
            HStack(spacing: 12) {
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
                
                Button {
                    handleExport()
                } label: {
                    Text("Exportieren")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.green.opacity(filteredEntriesCount == 0 ? (colorScheme == .dark ? 0.1 : 0.05) : (colorScheme == .dark ? 0.2 : 0.1)))  // 🎨 ADAPTIVE Grün
                                .stroke(Color.green.opacity(filteredEntriesCount == 0 ? (colorScheme == .dark ? 0.2 : 0.15) : (colorScheme == .dark ? 0.4 : 0.3)), lineWidth: 1)  // 🎨 ADAPTIVE Grün
                        )
                }
                .disabled(filteredEntriesCount == 0)
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.background)  // 🎨 ADAPTIVE statt Color.black
        }
    }
    
    // MARK: - Helper Methods
    private var customDateRangeText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yy"
        return "\(formatter.string(from: customStartDate)) - \(formatter.string(from: customEndDate))"
    }
    
    private func setupInitialValues() {
        selectedCategories = Set(project.categories.map { $0.id })
        setupDateRange()
    }
    
    private func setupDateRange() {
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedDateRange {
        case .today:
            customStartDate = calendar.startOfDay(for: now)
            customEndDate = calendar.date(byAdding: .day, value: 1, to: customStartDate) ?? now
        case .week:
            customStartDate = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
            customEndDate = calendar.dateInterval(of: .weekOfYear, for: now)?.end ?? now
        case .month:
            customStartDate = calendar.dateInterval(of: .month, for: now)?.start ?? now
            customEndDate = calendar.dateInterval(of: .month, for: now)?.end ?? now
        case .custom:
            // Keep current custom dates
            break
        }
    }
    
    private func getDateRange() -> DateRange {
        setupDateRange()
        return DateRange(
            startDate: customStartDate,
            endDate: customEndDate,
            type: selectedDateRange
        )
    }
    
    private func handleExport() {
        let configuration = ExportConfiguration(
            format: selectedFormat,
            dateRange: getDateRange(),
            includedCategories: selectedCategories,
            pdfOptions: selectedFormat == .pdf ? pdfOptions : nil,
            excelOptions: selectedFormat == .excel ? excelOptions : nil // NEU hinzugefügt
        )
        
        onExport(configuration)
        
        // Navigate back after starting export
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            dismiss()
        }
    }
}
