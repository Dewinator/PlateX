import SwiftUI

struct ProjectEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) private var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme // 🔄 AUTO DETECTION
    
    let project: Project?
    let onSave: (String, Color) -> Void
    
    @State private var name: String = ""
    @State private var selectedColor: Color = .blue
    
    // NEU: Kategorie-Management für neue Projekte
    @State private var showingCategoryDraftEdit = false
    @State private var categories: [CategoryDraft] = []
    @State private var editingCategoryDraft: CategoryDraft? = nil
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @State private var showingPaywall = false
    
    // Adaptive Colors basierend auf Color Scheme
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    private var isEditing: Bool {
        project != nil
    }
    
    private var canSave: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let existingProjects = dataManager?.fetchProjects() ?? []
        
        let nameIsValid = !trimmedName.isEmpty &&
        !existingProjects.contains { $0.name.lowercased() == trimmedName.lowercased() && $0.id != project?.id }
        
        if isEditing {
            // Bei bestehenden Projekten: nur Name prüfen
            return nameIsValid
        } else {
            // Bei neuen Projekten: Name UND mindestens eine Kategorie
            return nameIsValid && !categories.isEmpty
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // ADAPTIVE Background
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Header Section
                    headerSection
                    
                    // Scrollable Content
                    ScrollView {
                        VStack(spacing: 30) {
                            formSection
                            
                            if !isEditing {
                                categoryDraftsSection
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 100)
                    }
                    // NEU: Info-Sektion für fehlende Kategorien
                    if !isEditing && categories.isEmpty {
                        infoSection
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
        .sheet(isPresented: $showingCategoryDraftEdit) {
            if let editingDraft = editingCategoryDraft {
                CategoryDraftEditView(
                    categoryDraft: editingDraft,
                    existingCategoryNames: categories.map { $0.name },
                    onSave: updateCategoryDraft
                )
            } else {
                CategoryDraftEditView(
                    categoryDraft: nil,
                    existingCategoryNames: categories.map { $0.name },
                    onSave: addCategoryDraft
                )
            }
        }
        .sheet(isPresented: $showingPaywall) {
            PaywallView()
        }
    }
    
    // MARK: - Info Section
    private var infoSection: some View {
        VStack(spacing: 15) {
            HStack(spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.orange)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("KATEGORIE ERFORDERLICH")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.orange)
                        .tracking(1.0)
                    
                    Text("Fügen Sie mindestens eine Kategorie hinzu, um das Projekt zu speichern.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(colors.secondaryText)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.orange.opacity(colorScheme == .dark ? 0.1 : 0.05))
                    .stroke(Color.orange.opacity(colorScheme == .dark ? 0.3 : 0.2), lineWidth: 1)
            )
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 25) {
            // Title
            VStack(spacing: 4) {
                Text(isEditing ? "PROJEKT BEARBEITEN" : "NEUES PROJEKT")
                    .font(.system(size: 24, weight: .black, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(2.0)
                
                Rectangle()
                    .fill(colorScheme == .dark ? selectedColor : colors.coverColor(for: selectedColor)) // 🎨 ADAPTIVE
                    .frame(width: 120, height: 2)
                
                Text(isEditing ? "BEARBEITEN SIE DIE PROJEKTDETAILS" : "ERSTELLEN SIE EIN NEUES PROJEKT")
                    .font(.system(size: 12, weight: .bold, design: .default))
                    .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                    .tracking(1.0)
            }
        }
        .padding(.top, 60)
        .padding(.bottom, 30)
    }
    
    // MARK: - Form Section
    private var formSection: some View {
        VStack(spacing: 30) {
            // Project Name
            VStack(alignment: .leading, spacing: 15) {
                Text("PROJEKTNAME")
                    .font(.system(size: 14, weight: .black, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(1.5)
                
                TextField("z.B. Mobile App Entwicklung", text: $name)
                    .font(.system(size: 16, weight: .bold, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(0.5)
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
            Text("PROJEKTFARBE")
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
                    .scaleEffect(1.2)  // Angepasst für bessere Größe
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(
                                colors.primaryText, // 🎨 ADAPTIVE
                                lineWidth: !predefinedColors.contains(selectedColor) ? 3 : 0
                            )
                            .frame(width: 40, height: 40)  // Rahmen-Größe anpassen
                    )
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedColor)
            }
        }
    }
    
    // MARK: - Category Drafts Section (nur für neue Projekte)
    private var categoryDraftsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("KATEGORIEN")
                    .font(.system(size: 14, weight: .black, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(1.5)
                
                Spacer()
                
                Button {
                    editingCategoryDraft = nil
                    showingCategoryDraftEdit = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(colorScheme == .dark ? selectedColor : colors.coverColor(for: selectedColor)) // 🎨 ADAPTIVE
                }
                .buttonStyle(PlainButtonStyle())
            }
            
            if categories.isEmpty {
                VStack(spacing: 15) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 40))
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                    
                    Text("Noch keine Kategorien")
                        .font(.headline)
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    
                    Text("Fügen Sie Kategorien hinzu, um Ihr Projekt zu strukturieren.")
                        .font(.subheadline)
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(categories) { categoryDraft in
                        categoryDraftRow(categoryDraft)
                    }
                }
            }
        }
    }
    
    private func categoryDraftRow(_ categoryDraft: CategoryDraft) -> some View {
        HStack(spacing: 15) {
            // Color Indicator
            RoundedRectangle(cornerRadius: 3)
                .fill(colorScheme == .dark ? categoryDraft.color : colors.coverColor(for: categoryDraft.color)) // 🎨 ADAPTIVE
                .frame(width: 4, height: 40)
            
            // Category Info
            VStack(alignment: .leading, spacing: 4) {
                Text(categoryDraft.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                
                Text(categoryDraft.timerFunction.rawValue.uppercased())
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
            }
            
            Spacer()
            
            // Edit Button
            Button {
                editingCategoryDraft = categoryDraft
                showingCategoryDraftEdit = true
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(colors.cardBackground) // 🎨 ADAPTIVE
                            .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                    )
            }
            .buttonStyle(PlainButtonStyle())
            
            // Delete Button
            Button {
                if let index = categories.firstIndex(where: { $0.id == categoryDraft.id }) {
                    categories.remove(at: index)
                }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.red)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(Color.red.opacity(0.1))
                            .stroke(Color.red.opacity(0.3), lineWidth: 1)
                    )
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground) // 🎨 ADAPTIVE
                .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                .shadow(color: colors.shadowColor, radius: 4, x: 0, y: 2) // 🎨 ADAPTIVE Schatten
        )
    }
    
    // MARK: - Bottom Navigation
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            Divider()
                .background(colors.borderColor) // 🎨 ADAPTIVE
            
            HStack(spacing: 20) {
                // Cancel Button - Rot wie in CategoryEditView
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
                
                // Save Button - Grün bleibt gleich
                Button {
                    saveProject()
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
            .blue, .green, .orange, .red, .purple, .pink,
            .cyan, .mint, .teal, .indigo, .yellow
        ]
    }
    
    private func setupInitialValues() {
        if let project = project {
            name = project.name
            selectedColor = project.color
        }
    }
    
    // MARK: - Category Draft Management
    private func addCategoryDraft(name: String, color: Color, timerFunction: TimerFunction) {
           // DOPPELTE SICHERHEIT: Limit nochmals prüfen
           if let dataManager = dataManager {
               let totalExistingCategories = dataManager.getTotalCategoriesCount()
               let totalWithDrafts = totalExistingCategories + categories.count
               
               if !subscriptionManager.canCreateCategorySync(totalCategoriesCount: totalWithDrafts) {
                   showingPaywall = true
                   return
               }
           }
           
           // Bestehende Logic
           let draft = CategoryDraft(name: name, color: color, timerFunction: timerFunction)
           categories.append(draft)
       }
    
    private func updateCategoryDraft(name: String, color: Color, timerFunction: TimerFunction) {
        if let index = categories.firstIndex(where: { $0.id == editingCategoryDraft?.id }) {
            categories[index] = CategoryDraft(name: name, color: color, timerFunction: timerFunction)
        }
        editingCategoryDraft = nil
    }
    
    
    private func saveProject() {
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if isEditing {
                // Existing project - just update
                onSave(trimmedName, selectedColor)
            } else {
                // FINALE SICHERHEITSPRÜFUNG vor dem Speichern
                guard let dataManager = dataManager else { return }
                
                let totalExistingCategories = dataManager.getTotalCategoriesCount()
                let totalAfterSave = totalExistingCategories + categories.count
                
                if !subscriptionManager.canCreateCategorySync(totalCategoriesCount: totalAfterSave) {
                    showingPaywall = true
                    return
                }
                
                // New project - create with categories using DataManager
                let categoryData = categories.map { ($0.name, $0.color, $0.timerFunction) }
                _ = dataManager.addProjectWithCategories(name: trimmedName, color: selectedColor, categories: categoryData)
            }
            
            dismiss()
        }
    private var addCategoryButton: some View {
        Button {
            // App-weites Limit prüfen BEVOR CategoryDraftEditView geöffnet wird
            if let dataManager = dataManager {
                let totalExistingCategories = dataManager.getTotalCategoriesCount()
                let totalWithDrafts = totalExistingCategories + categories.count
                
                if subscriptionManager.canCreateCategorySync(totalCategoriesCount: totalWithDrafts) {
                    showingCategoryDraftEdit = true
                } else {
                    showingPaywall = true
                }
            } else {
                showingCategoryDraftEdit = true
            }
        } label: {
            VStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(colors.cardBackground)
                        .stroke(
                            canAddMoreCategories ?
                            colors.borderColor : Color.orange.opacity(0.5),
                            lineWidth: 2
                        )
                        .frame(height: 60)
                    
                    if canAddMoreCategories {
                        HStack(spacing: 8) {
                            
                            
                            Text("Kategorie hinzufügen")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(colors.primaryText)
                        }
                    } else {
                        HStack(spacing: 8) {
                            
                            
                            VStack(spacing: 2) {
                                Text("Limit erreicht")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.orange)
                                
                                Text("Premium erforderlich")
                                    .font(.system(size: 10))
                                    .foregroundColor(colors.secondaryText)
                            }
                        }
                    }
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
    @ViewBuilder
    private var subscriptionStatusSection: some View {
        if subscriptionManager.currentSubscription == .free {
            VStack(spacing: 12) {
                Text("KOSTENLOSE VERSION")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.orange)
                    .tracking(1.0)
                
                HStack(spacing: 8) {
                    Text("Kategorien: \(categories.count)/\(subscriptionManager.currentSubscription.maxCategories)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(colors.primaryText)
                    
                    Spacer()
                    
                    if categories.count >= subscriptionManager.currentSubscription.maxCategories {
                        Button("Upgrade") {
                            showingPaywall = true
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.orange)
                        .cornerRadius(6)
                    }
                }
                
                ProgressView(value: Double(categories.count), total: Double(subscriptionManager.currentSubscription.maxCategories))
                    .tint(categories.count >= subscriptionManager.currentSubscription.maxCategories ? .orange : .green)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.orange.opacity(0.1))
                    .stroke(Color.orange.opacity(0.3), lineWidth: 1)
            )
        }
    }
    private var canAddMoreCategories: Bool {
           guard let dataManager = dataManager else { return true }
           let totalExistingCategories = dataManager.getTotalCategoriesCount()
           let totalWithDrafts = totalExistingCategories + categories.count
           return subscriptionManager.canCreateCategorySync(totalCategoriesCount: totalWithDrafts)
       }
}

#Preview {
    ProjectEditView(project: nil, onSave: { _, _ in })
        .preferredColorScheme(.light)
}
