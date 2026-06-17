import SwiftUI

struct CountdownTimer: View {
    let deadline: Date
    @State private var now = Date.now

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text(formatted)
            .font(.caption.monospacedDigit())
            .foregroundStyle(deadline < now ? AppTheme.urgent : .secondary)
            .onReceive(timer) { value in
                now = value
            }
    }

    private var formatted: String {
        let remaining = max(0, deadline.timeIntervalSince(now))
        let hours = Int(remaining) / 3600
        let minutes = (Int(remaining) % 3600) / 60
        let seconds = Int(remaining) % 60
        if hours > 0 {
            return String(format: "%dh %02dm %02ds", hours, minutes, seconds)
        }
        return String(format: "%02dm %02ds", minutes, seconds)
    }
}
