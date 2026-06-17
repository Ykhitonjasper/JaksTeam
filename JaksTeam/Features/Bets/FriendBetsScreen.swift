import SwiftUI

struct FriendBetsScreen: View {
    @EnvironmentObject private var store: JaksTeamStore
    @Bindable var crumb: Crumb

    @State private var showPlaceBet = false
    @State private var bettorName = ""
    @State private var prediction: BetPrediction = .willReturn
    @State private var showPlaceError = false
    @State private var showShareSheet = false

    private let suggestedBettors = ["Alex", "Casey", "Jordan", "Taylor"]

    private var pendingBets: [FriendBet] {
        crumb.friendBets.filter { $0.result == .pending }
    }

    private var settledBets: [FriendBet] {
        crumb.friendBets.filter { $0.result != .pending }
    }

    private var returnPredictions: Int {
        crumb.friendBets.filter { $0.prediction == .willReturn }.count
    }

    private var missPredictions: Int {
        crumb.friendBets.filter { $0.prediction == .willMiss }.count
    }

    private var canAddBets: Bool {
        crumb.isActive
    }

    var body: some View {
        ZStack {
            ScreenBackdrop()

            if crumb.friendBets.isEmpty {
                emptyState
            } else {
                betsList
            }
        }
        .navigationTitle("Friend Bets")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add Bet") {
                    Haptics.tap()
                    showPlaceBet = true
                }
                .disabled(!canAddBets)
            }
            ToolbarItem(placement: .secondaryAction) {
                Button {
                    Haptics.tap()
                    showShareSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
        .sheet(isPresented: $showPlaceBet) {
            placeBetSheet
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [challengeText])
        }
        .alert("Couldn't add bet", isPresented: $showPlaceError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try again in a moment.")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            GlassCard {
                VStack(spacing: 16) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)
                        .symbolEffect(.pulse)

                    Text("No bets yet")
                        .font(.title2.bold())

                    Text("Challenge friends to bet on whether you'll return")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)

            Button("Place a bet") {
                Haptics.tap()
                showPlaceBet = true
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canAddBets)
            .padding(.horizontal, 40)

            if !canAddBets {
                Text("Bets are closed — this breadcrumb is already completed.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .padding(.vertical)
    }

    private var betsList: some View {
        List {
            summarySection
            if !pendingBets.isEmpty {
                Section {
                    ForEach(pendingBets, id: \.id) { bet in
                        betRow(bet)
                    }
                    .onDelete(perform: deletePendingBets)
                } header: {
                    Label("Pending", systemImage: "clock")
                }
            }
            if !settledBets.isEmpty {
                Section {
                    ForEach(settledBets, id: \.id) { bet in
                        betRow(bet)
                    }
                } header: {
                    Label("Settled", systemImage: "checkmark.seal")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }

    private var summarySection: some View {
        Section {
            GlassCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(crumb.title)
                                .font(.headline)
                            Text("\(crumb.friendBets.count) bets on this breadcrumb")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(crumb.status.displayName)
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(crumb.status.color.opacity(0.15))
                            .foregroundStyle(crumb.status.color)
                            .clipShape(Capsule())
                    }

                    if crumb.isActive {
                        HStack {
                            Label("Deadline", systemImage: "clock")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            CountdownTimer(deadline: crumb.deadline)
                                .font(.caption.monospacedDigit().bold())
                        }
                    } else {
                        outcomeBanner
                    }

                    HStack(spacing: 10) {
                        summaryPill(title: "Will return", value: returnPredictions, color: AppTheme.success)
                        summaryPill(title: "Will miss", value: missPredictions, color: AppTheme.urgent)
                        summaryPill(title: "Pending", value: pendingBets.count, color: AppTheme.warning)
                    }
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    @ViewBuilder
    private var outcomeBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: crumb.status == .returned ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(crumb.status.color)
            Text(crumb.status == .returned ? "You returned — bets settled" : "Deadline missed — bets settled")
                .font(.caption)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(crumb.status.color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func betRow(_ bet: FriendBet) -> some View {
        HStack(spacing: 12) {
            bettorAvatar(name: bet.bettorName)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(bet.bettorName)
                        .font(.headline)
                    Spacer()
                    resultBadge(bet.result)
                }

                HStack(spacing: 6) {
                    Image(systemName: bet.prediction == .willReturn ? "arrow.uturn.backward.circle" : "xmark.circle")
                        .font(.caption)
                        .foregroundStyle(bet.prediction == .willReturn ? AppTheme.success : AppTheme.urgent)
                    Text("Predicted \(bet.prediction.displayName.lowercased())")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if bet.result != .pending {
                    Text(bet.result == .won ? "Called it right" : "Wrong call")
                        .font(.caption2)
                        .foregroundStyle(bet.result == .won ? AppTheme.success : AppTheme.urgent)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(bet.bettorName), predicted \(bet.prediction.displayName), \(bet.result.displayName)")
    }

    private func bettorAvatar(name: String) -> some View {
        let initial = name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1).uppercased()
        return Text(initial.isEmpty ? "?" : initial)
            .font(.headline.bold())
            .foregroundStyle(.white)
            .frame(width: 40, height: 40)
            .background(
                LinearGradient(
                    colors: [.accentColor, .accentColor.opacity(0.6)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(Circle())
    }

    private func resultBadge(_ result: BetResult) -> some View {
        Text(result.displayName)
            .font(.caption2.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(resultColor(result).opacity(0.15))
            .foregroundStyle(resultColor(result))
            .clipShape(Capsule())
    }

    private var placeBetSheet: some View {
        NavigationStack {
            Form {
                Section("Who's betting?") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(suggestedBettors, id: \.self) { name in
                                Button {
                                    Haptics.tap()
                                    bettorName = name
                                } label: {
                                    Text(name)
                                        .font(.subheadline)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(bettorName == name ? Color.accentColor : Color.secondary.opacity(0.15))
                                        .foregroundStyle(bettorName == name ? .white : .primary)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))

                    TextField("Or enter name", text: $bettorName)
                        .textInputAutocapitalization(.words)
                }

                Section("Prediction") {
                    Picker("Prediction", selection: $prediction) {
                        Text("Will return").tag(BetPrediction.willReturn)
                        Text("Will miss").tag(BetPrediction.willMiss)
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Bet preview")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            HStack {
                                bettorAvatar(name: bettorName.isEmpty ? "?" : bettorName)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(bettorName.isEmpty ? "Friend" : bettorName)
                                        .font(.headline)
                                    Text("Predicted \(prediction.displayName.lowercased())")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                Section {
                    Button("Confirm bet") { placeBet() }
                        .disabled(!canPlaceBet)
                }
            }
            .navigationTitle("Place a Bet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showPlaceBet = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var canPlaceBet: Bool {
        canAddBets && !bettorName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func summaryPill(title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title3.bold())
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func placeBet() {
        let name = bettorName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        do {
            try store.addFriendBet(to: crumb, bettorName: name, prediction: prediction)
            bettorName = ""
            prediction = .willReturn
            showPlaceBet = false
            Haptics.success()
        } catch {
            showPlaceError = true
            Haptics.error()
        }
    }

    private func deletePendingBets(at offsets: IndexSet) {
        for index in offsets {
            let bet = pendingBets[index]
            try? store.deleteFriendBet(bet)
        }
        Haptics.warning()
    }

    private func resultColor(_ result: BetResult) -> Color {
        switch result {
        case .pending: AppTheme.warning
        case .won: AppTheme.success
        case .lost: AppTheme.urgent
        }
    }

    private var challengeText: String {
        let deadline = crumb.deadline.formatted(date: .abbreviated, time: .shortened)
        return """
        Bet on my breadcrumb "\(crumb.title)"!
        Will I return by \(deadline)?
        \(returnPredictions) think I'll return, \(missPredictions) think I'll miss.
        """
    }
}
