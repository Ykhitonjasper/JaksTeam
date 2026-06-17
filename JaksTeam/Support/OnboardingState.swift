import Foundation
import SwiftUI

final class OnboardingState: ObservableObject {
    @Published var currentPage = 0
    @AppStorage("hasSeenOnboarding") var hasSeenOnboarding = false

    let pages: [OnboardingPage] = [
        OnboardingPage(
            image: "mappin.and.ellipse",
            title: "Drop Breadcrumbs",
            description: "Mark a place, snap a photo, and set a deadline to return."
        ),
        OnboardingPage(
            image: "person.2.fill",
            title: "Friend Bets",
            description: "Challenge friends to bet on whether you'll make it back in time."
        ),
        OnboardingPage(
            image: "arrow.counterclockwise",
            title: "Track Your Return",
            description: "Check in with a return photo, compare the match, and build your streak."
        ),
    ]

    func complete() {
        hasSeenOnboarding = true
    }

    func next() {
        if currentPage < pages.count - 1 {
            withAnimation { currentPage += 1 }
        } else {
            complete()
        }
    }

    func skip() {
        complete()
    }
}

struct OnboardingPage {
    let image: String
    let title: String
    let description: String
}
