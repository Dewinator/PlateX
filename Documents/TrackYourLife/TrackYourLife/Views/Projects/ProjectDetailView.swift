import SwiftUI

// Helper struct for category editing
struct CategoryEditItem: Identifiable {
    let id = UUID()
    let project: Project
    let category: Category
}

struct ProjectDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) private var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme // 🔄 AUTO DETECTION
    
    let project: Project
    
    @State private var showingEditProject = false
    @State private var showingAddCategory = false
    @State private var showingEditCategory: CategoryEditItem? = nil
    @State private var refreshTrigger = false
    @State private var showingDeleteAlert = false
    @State private var categoryToDelete: Category? = nil
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @State private var showingPaywall = false
    @State private var showingCategoryCreation = false
    
    // Adaptive Colors basierend auf Color Scheme
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var sortedCategories: [Category] {
        dataManager?.fetchCategories(for: project) ?? []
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
                    if sortedCategories.isEmpty {
                        emptyStateView
                    } else {
                        categoriesList
                    }
                    
                    // Bottom Navigation
                    bottomNavigation
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            refreshTrigger.toggle()
        }
        .sheet(isPresented: $showingPaywall) {
                   PaywallView()
               }        .sheet(isPresented: $showingEditProject) {
            ProjectEditView(
                project: project,
                onSave: updateProject
            )
        }
        .sheet(isPresented: $showingAddCategory) {
            CategoryEditView(
                category: nil,
                project: project,
                onSave: { name, color, timerFunction, weeklyQuotas in
                    addCategory(name: name, color: color, timerFunction: timerFunction, weeklyQuotas: weeklyQuotas)
                }
            )
        }
        .sheet(item: $showingEditCategory) { editItem in
            CategoryEditView(
                category: editItem.category,
                project: editItem.project,
                onSave: { name, color, timerFunction, weeklyQuotas in
                    updateCategory(editItem.category, name: name, color: color, timerFunction: timerFunction, weeklyQuotas: weeklyQuotas)
                }
            )
        }
        .alert("Kategorie löschen", isPresented: $showingDeleteAlert) {
            Button("Abbrechen", role: .cancel) {
                categoryToDelete = nil
            }
            Button("Löschen", role: .destructive) {
                if let category = categoryToDelete {
                    deleteCategory(category)
                }
                categoryToDelete = nil
            }
        } message: {
            if let category = categoryToDelete {
                Text("Möchten Sie '\(category.name)' wirklich löschen?")
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 25) {
            // Project Title
            VStack(spacing: 4) {
                Text(project.name.uppercased())
                    .font(.system(size: 24, weight: .black, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(2.0)
                    .multilineTextAlignment(.center)
                
                Rectangle()
                    .fill(colorScheme == .dark ? project.color : colors.coverColor(for: project.color)) // 🎨 ADAPTIVE
                    .frame(width: 120, height: 2)
            }
            .padding(.top, 60)
            
            // Project Actions
            HStack(spacing: 15) {
                
                
                // Statistics Info
                VStack(spacing: 2) {
                    Text("\(sortedCategories.count)")
                        .font(.system(size: 16, weight: .black))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    
                    Text("KATEGORIEN")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                        .tracking(1.0)
                }
            }
        }
        .padding(.bottom, 30)
    }
    
    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
            
            Text("Noch keine Kategorien")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
            
            Text("Erstellen Sie Kategorien, um die Zeiterfassung für dieses Projekt zu strukturieren.")
                .font(.body)
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Categories List
    private var categoriesList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(sortedCategories, id: \.id) { category in
                    categoryRow(category: category)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 100)
        }
    }
    
    private func categoryRow(category: Category) -> some View {
        HStack(spacing: 20) {
            // Color Indicator
            RoundedRectangle(cornerRadius: 3)
                .fill(colorScheme == .dark ? category.color : colors.coverColor(for: category.color)) // 🎨 ADAPTIVE
                .frame(width: 4, height: 60)
            
            // Category Info
            VStack(alignment: .leading, spacing: 8) {
                // Category Name
                Text(category.name)
                    .font(.system(size: 16, weight: .bold, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(0.5)
                    .lineLimit(1)
                
                // Timer Function & Quota Info
                HStack(spacing: 12) {
                    // Timer Function
                    HStack(spacing: 6) {
                        Image(systemName: category.timerFunction.icon)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(colorScheme == .dark ? category.color : colors.coverColor(for: category.color)) // 🎨 ADAPTIVE
                        
                        Text(category.timerFunction.rawValue.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                            .tracking(0.5)
                    }
                    
                   
                }
            }
            
            Spacer()
            
            // Action Buttons
            HStack(spacing: 12) {
                // Edit Button
                Button {
                    showingEditCategory = CategoryEditItem(project: project, category: category)
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(colors.cardBackground) // 🎨 ADAPTIVE
                                .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                        )
                }
                .buttonStyle(PlainButtonStyle())
                
                // Delete Button - nur wenn mehr als eine Kategorie vorhanden
                if sortedCategories.count > 1 {
                    Button {
                        categoryToDelete = category
                        showingDeleteAlert = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.red)
                            .frame(width: 40, height: 40)
                            .background(
                                Circle()
                                    .fill(Color.red.opacity(0.1))
                                    .stroke(Color.red.opacity(0.3), lineWidth: 1)
                            )
                    }
                    .buttonStyle(PlainButtonStyle())
                } else {
                    // Disabled delete button (last category protection)
                    Button {} label: {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(colors.secondaryText.opacity(0.4)) // 🎨 ADAPTIVE
                            .frame(width: 40, height: 40)
                            .background(
                                Circle()
                                    .fill(colors.cardBackground.opacity(0.5)) // 🎨 ADAPTIVE
                                    .stroke(colors.borderColor.opacity(0.5), lineWidth: 1) // 🎨 ADAPTIVE
                            )
                    }
                    .disabled(true)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground) // 🎨 ADAPTIVE
                .stroke(colors.borderColor, lineWidth: 1) // 🎨 ADAPTIVE
                .shadow(color: colors.shadowColor, radius: 4, x: 0, y: 2) // 🎨 ADAPTIVE
        )
        .contextMenu {
            Button {
                showingEditCategory = CategoryEditItem(project: project, category: category)
            } label: {
                Label("Bearbeiten", systemImage: "pencil")
            }
            
            // GEÄNDERT: Delete Protection - nur wenn mehr als eine Kategorie vorhanden
            if sortedCategories.count > 1 {
                Button(role: .destructive) {
                    categoryToDelete = category
                    showingDeleteAlert = true
                } label: {
                    Label("Löschen", systemImage: "trash")
                }
            } else {
                Button {} label: {
                    Label("Letzte Kategorie - kann nicht gelöscht werden", systemImage: "lock.fill")
                        .foregroundColor(.gray)
                }
                .disabled(true)
            }
        }
    }
    
    // MARK: - Bottom Navigation
    private var bottomNavigation: some View {
            VStack(spacing: 0) {
                // Subtle separator
                Rectangle()
                    .fill(colors.borderColor)
                    .frame(height: 1)
                
                HStack(spacing: 12) {
                    // Zurück Button - bleibt unverändert
                    Button {
                        dismiss()
                    } label: {
                        Text("Zurück")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(colors.primaryText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.red.opacity(colorScheme == .dark ? 0.2 : 0.1))
                                    .stroke(Color.red.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)
                            )
                    }
                    .frame(maxWidth: .infinity)
                    
                    // GEÄNDERT: Kategorie hinzufügen Button mit Limit-Check
                    Button {
                                        let totalCategories = dataManager?.getTotalCategoriesCount() ?? 0
                                        if subscriptionManager.canCreateCategorySync(totalCategoriesCount: totalCategories) {
                                            showingAddCategory = true
                                        } else {
                                            showingPaywall = true
                                        }
                                    } label: {
                                        HStack(spacing: 8) {
                                            let totalCategories = dataManager?.getTotalCategoriesCount() ?? 0
                                            let canCreate = subscriptionManager.canCreateCategorySync(totalCategoriesCount: totalCategories)
                                            
                                          
                                            
                                            Text(canCreate ? "Neue Kategorie" : "Premium holen")
                                                .font(.headline)
                                                .fontWeight(.semibold)
                                        }
                                        .foregroundColor(colors.primaryText)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 16)
                                        .padding(.horizontal, 2)
                                        .background(
                                            RoundedRectangle(cornerRadius: 16)
                                                .fill({
                                                    let totalCategories = dataManager?.getTotalCategoriesCount() ?? 0
                                                    let canCreate = subscriptionManager.canCreateCategorySync(totalCategoriesCount: totalCategories)
                                                    return canCreate ?
                                                        Color.green.opacity(colorScheme == .dark ? 0.2 : 0.1) :
                                                        Color.orange.opacity(colorScheme == .dark ? 0.2 : 0.1)
                                                }())
                                                .stroke({
                                                    let totalCategories = dataManager?.getTotalCategoriesCount() ?? 0
                                                    let canCreate = subscriptionManager.canCreateCategorySync(totalCategoriesCount: totalCategories)
                                                    return canCreate ?
                                                        Color.green.opacity(colorScheme == .dark ? 0.4 : 0.3) :
                                                        Color.orange.opacity(colorScheme == .dark ? 0.4 : 0.3)
                                                }(), lineWidth: 1)
                                        )
                                    }
                                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
                .background(colors.cardBackground)
            }
        }
    
    // MARK: - Helper Functions
    private func hasQuotas(for category: Category) -> Bool {
        category.weeklyQuotas.contains { $0.minutes > 0 }
    }
    
    // MARK: - Data Management
    private func updateProject(name: String, color: Color) {
        guard let dataManager = dataManager else { return }
        dataManager.updateProject(project, name: name, color: color)
        refreshTrigger.toggle()
    }
    
    private func addCategory(name: String, color: Color, timerFunction: TimerFunction, weeklyQuotas: [Weekday : Int]) {
            guard let dataManager = dataManager else { return }
            
            // NEU: App-weites Kategorie-Limit prüfen
            let totalCategories = dataManager.getTotalCategoriesCount()
            if !subscriptionManager.canCreateCategorySync(totalCategoriesCount: totalCategories) {
                showingPaywall = true
                return
            }
            
            // Bestehende Logic
            let newCategory = dataManager.addCategory(to: project, name: name, color: color, timerFunction: timerFunction)
            
            // Apply quotas if any are set
            for (weekday, minutes) in weeklyQuotas where minutes > 0 {
                newCategory.setQuota(for: weekday, minutes: minutes)
            }
            
            refreshTrigger.toggle()
        }
    
    private func updateCategory(_ category: Category, name: String, color: Color, timerFunction: TimerFunction, weeklyQuotas: [Weekday : Int]) {
        guard let dataManager = dataManager else { return }
        dataManager.updateCategory(category, name: name, color: color, timerFunction: timerFunction)
        
        // Update quotas
        for (weekday, minutes) in weeklyQuotas {
            category.setQuota(for: weekday, minutes: minutes)
        }
        
        refreshTrigger.toggle()
    }
    
    private func deleteCategory(_ category: Category) {
        guard let dataManager = dataManager else { return }
        // Zusätzliche Sicherheitscheck
        if sortedCategories.count > 1 {
            dataManager.deleteCategory(category)
            refreshTrigger.toggle()
        }
    }
}

#Preview {
    let sampleProject = Project(name: "Sample Project", color: .blue)
    ProjectDetailView(project: sampleProject)
        .preferredColorScheme(.light)
}
