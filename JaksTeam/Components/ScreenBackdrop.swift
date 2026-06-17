import SwiftUI

struct ScreenBackdrop: View {
    @State private var isAnimated = false

    var body: some View {
        LinearGradient(
            colors: [
                AppTheme.brand.opacity(isAnimated ? 0.28 : 0.1),
                AppTheme.urgent.opacity(isAnimated ? 0.18 : 0.05),
                .clear,
            ],
            startPoint: isAnimated ? .topLeading : .bottomLeading,
            endPoint: isAnimated ? .bottomTrailing : .topTrailing
        )
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                isAnimated.toggle()
            }
        }
    }
}
