import SwiftUI
import StoreKit

struct PaywallView: View {
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var selectedSubscription: SubscriptionType = .yearly
    @State private var showingError = false
    @State private var errorMessage = ""
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                colors.background.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 30) {
                        headerSection
                        featuresSection
                        subscriptionOptionsSection
                        ctaSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 100)
                }
                
                if subscriptionManager.isLoading {
                    loadingOverlay
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Schließen") {
                        dismiss()
                    }
                    .foregroundColor(colors.primaryText)
                }
            }
        }
        .alert("Fehler", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
        .onReceive(subscriptionManager.$purchaseError) { error in
            if let error = error {
                errorMessage = error.localizedDescription
                showingError = true
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 20) {
            Image(systemName: "crown.fill")
                .font(.system(size: 60))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.yellow, .orange],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            VStack(spacing: 8) {
                Text("TrackYourLife Premium")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(colors.primaryText)
                
                Text("Schalten Sie alle Funktionen frei")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(colors.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.top, 40)
    }
    
    // MARK: - Features Section
    private var featuresSection: some View {
        VStack(spacing: 20) {
            Text("Premium Features")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(colors.primaryText)
            
            VStack(spacing: 16) {
                featureRow(
                    icon: "folder.badge.plus",
                    title: "Unbegrenzte Kategorien",
                    description: "Erstellen Sie so viele Kategorien wie Sie möchten",
                    highlight: true
                )
                
                featureRow(
                    icon: "chart.bar.fill",
                    title: "Erweiterte Statistiken",
                    description: "Detaillierte Produktivitätsanalysen und Reports"
                )
                
                featureRow(
                    icon: "icloud.fill",
                    title: "Cloud Synchronisation",
                    description: "Synchronisieren Sie Ihre Daten zwischen allen Geräten"
                )
                
                featureRow(
                    icon: "bell.fill",
                    title: "Smart Notifications",
                    description: "Intelligente Erinnerungen und Zeitlimits"
                )
            }
        }
    }
    
    private func featureRow(icon: String, title: String, description: String, highlight: Bool = false) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(highlight ? .orange : .blue)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(colors.primaryText)
                
                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(colors.secondaryText)
                    .multilineTextAlignment(.leading)
            }
            
            Spacer()
            
            if highlight {
                Image(systemName: "star.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.orange)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)
                .stroke(highlight ? Color.orange.opacity(0.3) : colors.borderColor, lineWidth: 1)
        )
    }
    
    // MARK: - Subscription Options
    private var subscriptionOptionsSection: some View {
        VStack(spacing: 16) {
            Text("Wählen Sie Ihr Abo")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(colors.primaryText)
            
            VStack(spacing: 12) {
                subscriptionOption(.yearly, isPopular: true)
                subscriptionOption(.monthly, isPopular: false)
            }
        }
    }
    
    private func subscriptionOption(_ type: SubscriptionType, isPopular: Bool) -> some View {
        Button {
            selectedSubscription = type
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(type.displayName)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(colors.primaryText)
                        
                        if isPopular {
                            Text("BELIEBT")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(.orange)
                                )
                        }
                        
                        Spacer()
                    }
                    
                    Text(type.price)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(colors.secondaryText)
                    
                    if type == .yearly {
                        Text("2 Monate geschenkt!")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.green)
                    }
                }
                
                Spacer()
                
                Image(systemName: selectedSubscription == type ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundColor(selectedSubscription == type ? .blue : colors.secondaryText)
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(colors.cardBackground)
                    .stroke(
                        selectedSubscription == type ? Color.blue : colors.borderColor,
                        lineWidth: selectedSubscription == type ? 2 : 1
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - CTA Section
    private var ctaSection: some View {
        VStack(spacing: 16) {
            Button {
                Task {
                    await purchaseSelectedSubscription()
                }
            } label: {
                Text("Premium freischalten")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(16)
            }
            .disabled(subscriptionManager.isLoading)
            
            Button("Käufe wiederherstellen") {
                Task {
                    await subscriptionManager.restorePurchases()
                }
            }
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(colors.secondaryText)
            
            Text("• Jederzeit kündbar • Sichere Bezahlung • Keine versteckten Kosten")
                .font(.system(size: 12))
                .foregroundColor(colors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.top, 8)
        }
    }
    
    // MARK: - Loading Overlay
    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(.white)
                
                Text("Wird verarbeitet...")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.black.opacity(0.8))
            )
        }
    }
    
    // MARK: - Purchase Logic
    private func purchaseSelectedSubscription() async {
        guard let product = subscriptionManager.products.first(where: { $0.id == selectedSubscription.rawValue }) else {
            return
        }
        
        await subscriptionManager.purchase(product)
        
        if subscriptionManager.currentSubscription != .free {
            dismiss()
        }
    }
}
