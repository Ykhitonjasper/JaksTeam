import SwiftUI

struct OnboardingScreen: View {
    @StateObject private var state = OnboardingState()
    @State private var hapticTrigger = false

    var body: some View {
        ZStack {
            ScreenBackdrop()

            VStack {
                HStack {
                    Spacer()
                    Button("Skip") {
                        state.skip()
                    }
                    .padding()
                }

                TabView(selection: $state.currentPage) {
                    ForEach(Array(state.pages.enumerated()), id: \.offset) { index, page in
                        VStack(spacing: 24) {
                            Spacer()

                            Image(systemName: page.image)
                                .font(.system(size: 80))
                                .foregroundStyle(.tint)

                            Text(page.title)
                                .font(.title.bold())
                                .multilineTextAlignment(.center)

                            Text(page.description)
                                .font(.body)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 40)

                            Spacer()
                        }
                        .tag(index)
                        .accessibilityLabel(
                            index == state.pages.count - 1
                                ? "Complete onboarding and start using JaksTeam"
                                : page.title
                        )
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))

                Button {
                    hapticTrigger.toggle()
                    state.next()
                } label: {
                    Text(state.currentPage == state.pages.count - 1 ? "Get started" : "Continue")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.tint)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .sensoryFeedback(.impact(weight: .light), trigger: hapticTrigger)
                .padding(.horizontal, 40)
                .padding(.bottom, 60)
            }
        }
        .ignoresSafeArea()
    }
}
