import ActivityKit
import SwiftUI
import WidgetKit

struct BreadcrumbCountdownLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BreadcrumbCountdownAttributes.self) { context in
            lockScreenView(context: context)
                .activityBackgroundTint(context.state.isUrgent ? AppTheme.urgent.opacity(0.15) : AppTheme.warning.opacity(0.12))
                .activitySystemActionForegroundColor(context.state.isUrgent ? AppTheme.urgent : AppTheme.warning)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "mappin.circle.fill")
                        .foregroundStyle(context.state.isUrgent ? AppTheme.urgent : AppTheme.warning)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    timerText(deadline: context.state.deadline, urgent: context.state.isUrgent)
                        .font(.caption.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title)
                        .font(.caption)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Label("Return deadline", systemImage: "clock")
                            .font(.caption2)
                        Spacer()
                        if context.state.friendBetCount > 0 {
                            Text("\(context.state.friendBetCount) bets")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: "mappin.circle.fill")
                    .foregroundStyle(context.state.isUrgent ? AppTheme.urgent : AppTheme.warning)
            } compactTrailing: {
                timerText(deadline: context.state.deadline, urgent: context.state.isUrgent)
                    .font(.caption2.monospacedDigit())
            } minimal: {
                Image(systemName: "mappin")
                    .foregroundStyle(context.state.isUrgent ? AppTheme.urgent : AppTheme.warning)
            }
        }
    }

    @ViewBuilder
    private func lockScreenView(context: ActivityViewContext<BreadcrumbCountdownAttributes>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "mappin.and.ellipse")
                .font(.title2)
                .foregroundStyle(context.state.isUrgent ? AppTheme.urgent : AppTheme.warning)

            VStack(alignment: .leading, spacing: 4) {
                Text(context.state.title)
                    .font(.headline)
                    .lineLimit(1)
                Text(context.state.isUrgent ? "Hurry — deadline soon" : "Return before time runs out")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                timerText(deadline: context.state.deadline, urgent: context.state.isUrgent)
                    .font(.title3.monospacedDigit().bold())
                if context.state.friendBetCount > 0 {
                    Text("\(context.state.friendBetCount) bets")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 4)
    }

    private func timerText(deadline: Date, urgent: Bool) -> some View {
        Text(deadline, style: .timer)
            .foregroundStyle(urgent ? AppTheme.urgent : .primary)
    }
}
