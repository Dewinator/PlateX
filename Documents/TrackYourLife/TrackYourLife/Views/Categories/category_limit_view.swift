import SwiftUI

// MARK: - Category Limit Enforcement View
struct CategoryLimitView: View {
    let currentCount: Int
    let maxCount: Int
    let onUpgrade: () -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        VStack(spacing: 20) {
            limitIcon
            limitText
            upgradeButton
        }
        .padding(30)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(colors.cardBackground)
                .stroke(Color.orange.opacity(0.3), lineWidth: 2)
        )
        .padding(.horizontal, 20)
    }
    
    private var limitIcon: some View {
        ZStack {
            Circle()
                .fill(Color.orange.opacity(0.1))
                .frame(width: 80, height: 80)
            
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 32))
                .foregroundColor(.orange)
        }
    }
    
    private var limitText: some View {
        VStack(spacing: 12) {
            Text("Kategorie-Limit erreicht")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(colors.primaryText)
                .multilineTextAlignment(.center)
            
            Text("Sie haben das Maximum von \(maxCount) Kategorien in der kostenlosen Version erreicht.")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(colors.secondaryText)
                .multilineTextAlignment(.center)
            
            Text("Upgrade zu Premium für unbegrenzte Kategorien!")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.orange)
                .multilineTextAlignment(.center)
        }
    }
    
    private var upgradeButton: some View {
        Button {
            onUpgrade()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 16))
                
                Text("Zu Premium upgraden")
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(.vertical, 14)
            .padding(.horizontal, 24)
            .background(
                LinearGradient(
                    colors: [.orange, .red],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(12)
        }
    }
}

// MARK: - CategoryLimitView Preview
#Preview {
    CategoryLimitView(
        currentCount: 6,
        maxCount: 6,
        onUpgrade: { }
    )
    .preferredColorScheme(.light)
}

// MARK: - Subscription Status Banner
struct SubscriptionStatusBanner: View {
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @Environment(\.colorScheme) private var colorScheme
    
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        if subscriptionManager.currentSubscription == .free {
            HStack(spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.blue)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Kostenlose Version")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(colors.primaryText)
                    
                    Text("Limitiert auf 6 Kategorien pro Projekt")
                        .font(.system(size: 12))
                        .foregroundColor(colors.secondaryText)
                }
                
                Spacer()
                
                Button("Upgrade") {
                    // Show paywall
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.blue)
                .cornerRadius(8)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.blue.opacity(0.1))
                    .stroke(Color.blue.opacity(0.3), lineWidth: 1)
            )
            .padding(.horizontal, 20)
        }
    }
}
