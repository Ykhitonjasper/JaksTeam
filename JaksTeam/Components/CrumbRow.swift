import SwiftUI

struct CrumbRow: View {
    let crumb: Crumb

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .font(.title2)
                .foregroundStyle(crumb.status.color)

            VStack(alignment: .leading, spacing: 4) {
                Text(crumb.title)
                    .font(.headline)

                if let note = crumb.note {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 8) {
                    Text(crumb.timestamp.relativeDescription())
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Text(crumb.status.displayName)
                        .font(.caption2)
                        .foregroundStyle(crumb.status.color)
                    if crumb.isActive {
                        CountdownTimer(deadline: crumb.deadline)
                    }
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }

    private var iconName: String {
        switch crumb.status {
        case .active: "mappin.circle.fill"
        case .returned: "checkmark.circle.fill"
        case .missed: "xmark.circle.fill"
        }
    }
}
