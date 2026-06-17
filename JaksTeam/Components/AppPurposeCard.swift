import SwiftUI

struct AppPurposeCard: View {
    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("How JaksTeam works", systemImage: "sparkles")
                    .font(.headline)

                purposeStep(number: "1", icon: "mappin.and.ellipse", text: "Drop a breadcrumb with photo & deadline")
                purposeStep(number: "2", icon: "person.2", text: "Friends bet on whether you'll return")
                purposeStep(number: "3", icon: "arrow.counterclockwise", text: "Check in on location — build your streak")
            }
        }
    }

    private func purposeStep(number: String, icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Text(number)
                .font(.caption.bold())
                .frame(width: 22, height: 22)
                .background(AppTheme.brand.opacity(0.2))
                .foregroundStyle(AppTheme.brand)
                .clipShape(Circle())
            Image(systemName: icon)
                .foregroundStyle(AppTheme.brand)
                .frame(width: 20)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }
}
