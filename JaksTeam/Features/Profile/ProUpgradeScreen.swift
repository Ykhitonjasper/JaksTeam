import SwiftUI

struct ProUpgradeScreen: View {
    @EnvironmentObject private var store: JaksTeamStore
    @EnvironmentObject private var storeManager: StoreManager

    @State private var isPurchasing = false
    @State private var showPurchaseAlert = false

    private var activeCount: Int { store.activeCrumbs.count }
    private var freeLimit: Int { storeManager.activeBreadcrumbsLimit }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                planCard
                featuresCard
                purchaseCard
                legalCard
                disclaimerText
            }
            .padding()
        }
        .background { ScreenBackdrop() }
        .navigationTitle("JaksTeam Pro")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await storeManager.loadProducts()
        }
        .alert(alertTitle, isPresented: $showPurchaseAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
        .onChange(of: storeManager.purchaseError) { _, error in
            if error != nil { showPurchaseAlert = true }
        }
        .onChange(of: storeManager.isProUnlocked) { _, unlocked in
            if unlocked { Haptics.success() }
        }
    }

    private var planCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("One-time purchase", systemImage: "bag")
                    .font(.headline)

                HStack(spacing: 12) {
                    planColumn(
                        title: "Free",
                        detail: "\(freeLimit) active drops",
                        isHighlighted: !storeManager.isProUnlocked
                    )
                    planColumn(
                        title: "Pro",
                        detail: "Unlimited drops",
                        isHighlighted: storeManager.isProUnlocked
                    )
                }

                Text("\(activeCount) active drop\(activeCount == 1 ? "" : "s") right now")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var featuresCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("What's included")
                    .font(.headline)

                featureRow(icon: "infinity", text: "Unlimited active breadcrumbs")
                featureRow(icon: "mappin.and.ellipse", text: "Drop anywhere with photos and deadlines")
                featureRow(icon: "person.2", text: "Friend bets on every drop")
                featureRow(icon: "livephoto", text: "Live Activities and reminders")
            }
        }
    }

    private var purchaseCard: some View {
        GlassCard {
            VStack(spacing: 14) {
                if storeManager.isProUnlocked {
                    Label("Pro unlocked on this Apple ID", systemImage: "checkmark.seal.fill")
                        .font(.headline)
                        .foregroundStyle(AppTheme.success)
                    Text("You can create unlimited active drops.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    priceRow

                    Button {
                        purchase()
                    } label: {
                        Group {
                            if isPurchasing {
                                ProgressView()
                                    .tint(.white)
                            } else if let price = storeManager.proDisplayPrice {
                                Text("Unlock Pro — \(price)")
                                    .font(.headline)
                            } else if storeManager.isLoadingProduct {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Unlock Pro")
                                    .font(.headline)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isPurchasing || storeManager.isLoadingProduct || !storeManager.isProductAvailable)

                    if !storeManager.isLoadingProduct && !storeManager.isProductAvailable {
                        Text("Pro isn't available from the App Store right now. Try again later.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.warning)
                            .multilineTextAlignment(.center)
                    }
                }

                Button {
                    restore()
                } label: {
                    Label("Restore purchases", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(isPurchasing)
            }
        }
    }

  private var priceRow: some View {
        VStack(spacing: 4) {
            if let price = storeManager.proDisplayPrice {
                Text(price)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text("One-time · charged to your Apple ID")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if storeManager.isLoadingProduct {
                ProgressView()
                Text("Loading price from App Store…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Price unavailable")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let name = storeManager.proProduct?.displayName {
                Text(name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var legalCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Legal")
                    .font(.headline)

                SafariLegalLink(
                    title: "Privacy Policy",
                    icon: "hand.raised",
                    url: LegalDocuments.privacyURL
                )

                SafariLegalLink(
                    title: "Terms of Service",
                    icon: "doc.text",
                    url: LegalDocuments.termsURL
                )

                if let eulaURL = LegalDocuments.appleEULAURL {
                    SafariLegalLink(
                        title: "Apple Terms of Use (EULA)",
                        icon: "apple.logo",
                        url: eulaURL
                    )
                }
            }
        }
    }

    private var disclaimerText: some View {
        Text(
            "Payment is processed by Apple. This is a one-time in-app purchase, not a subscription. "
            + "Refunds are handled by Apple. Pro unlock is tied to your Apple ID and can be restored on this device."
        )
        .font(.caption2)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 8)
    }

    private var alertTitle: String {
        if storeManager.isProUnlocked { return "Pro unlocked" }
        return "Purchase"
    }

    private var alertMessage: String {
        storeManager.purchaseError ?? (storeManager.isProUnlocked ? "Unlimited active drops." : "")
    }

    private func planColumn(title: String, detail: String, isHighlighted: Bool) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.subheadline.bold())
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(isHighlighted ? AppTheme.brand.opacity(0.12) : Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay {
            if isHighlighted {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(AppTheme.brand.opacity(0.35), lineWidth: 1)
            }
        }
    }

    private func featureRow(icon: String, text: String) -> some View {
        Label(text, systemImage: icon)
            .font(.subheadline)
    }

    private func purchase() {
        isPurchasing = true
        Task {
            await storeManager.purchaseProUnlock()
            isPurchasing = false
            if storeManager.purchaseError != nil {
                showPurchaseAlert = true
            }
        }
    }

    private func restore() {
        isPurchasing = true
        Task {
            await storeManager.restorePurchases()
            isPurchasing = false
            if storeManager.purchaseError != nil {
                showPurchaseAlert = true
            }
        }
    }
}
