import ActivityKit
import Foundation

@MainActor
final class LiveActivityManager: ObservableObject {
    @Published private(set) var areActivitiesEnabled = false

    init() {
        refreshAuthorization()
    }

    func refreshAuthorization() {
        areActivitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
    }

    func sync(with crumbs: [Crumb], enabled: Bool) async {
        refreshAuthorization()
        guard areActivitiesEnabled else { return }

        let active = crumbs.filter(\.isActive)
        let activeIDs = Set(active.map(\.id))

        for activity in Activity<BreadcrumbCountdownAttributes>.activities {
            guard !activeIDs.contains(activity.attributes.crumbID) else { continue }
            await activity.end(nil, dismissalPolicy: .immediate)
        }

        guard enabled else {
            await endAll()
            return
        }

        for crumb in active {
            await upsert(for: crumb)
        }
    }

    func end(for crumbID: UUID) async {
        guard let activity = Activity<BreadcrumbCountdownAttributes>.activities.first(where: {
            $0.attributes.crumbID == crumbID
        }) else { return }
        await activity.end(nil, dismissalPolicy: .immediate)
    }

    func endAll() async {
        for activity in Activity<BreadcrumbCountdownAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private func upsert(for crumb: Crumb) async {
        let state = BreadcrumbCountdownAttributes.ContentState(
            title: crumb.title,
            deadline: crumb.deadline,
            friendBetCount: crumb.friendBetCount,
            isUrgent: crumb.timeRemaining < 900
        )
        let content = ActivityContent(state: state, staleDate: crumb.deadline)

        if let existing = Activity<BreadcrumbCountdownAttributes>.activities.first(where: {
            $0.attributes.crumbID == crumb.id
        }) {
            await existing.update(content)
            return
        }

        let attributes = BreadcrumbCountdownAttributes(crumbID: crumb.id)
        do {
            _ = try Activity.request(attributes: attributes, content: content)
        } catch {
            // Live Activities may be disabled per-app in system settings.
        }
    }
}
