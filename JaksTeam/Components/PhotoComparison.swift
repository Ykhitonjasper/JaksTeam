import SwiftUI

struct PhotoComparison: View {
    let beforeData: Data?
    let afterData: Data?
    @Binding var userMarkedMatch: Bool?
    var isInteractive = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isInteractive {
                Text("Photo comparison")
                    .font(.headline)
            }

            HStack(spacing: 12) {
                photoColumn(title: "Original drop", data: beforeData)
                photoColumn(title: "Your return", data: afterData)
            }

            if isInteractive, afterData != nil {
                HStack {
                    Button("Match") {
                        userMarkedMatch = true
                        Haptics.success()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Different") {
                        userMarkedMatch = false
                        Haptics.warning()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    @ViewBuilder
    private func photoColumn(title: String, data: Data?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            AsyncImageRenderer(data: data)
        }
        .frame(maxWidth: .infinity)
    }
}
