import Foundation
import UserNotifications

@MainActor
final class NotificationService: NSObject, ObservableObject {
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()
    private var lastGeofenceNotificationDates: [UUID: Date] = [:]
    private let geofenceCooldown: TimeInterval = 300

    override init() {
        super.init()
        center.delegate = self
        refreshAuthorization()
    }

    func refreshAuthorization() {
        center.getNotificationSettings { [weak self] settings in
            Task { @MainActor in
                self?.authorizationStatus = settings.authorizationStatus
            }
        }
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorized || authorizationStatus == .provisional
    }

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            refreshAuthorization()
            return granted
        } catch {
            return false
        }
    }

    func syncNotifications(for crumbs: [Crumb], enabled: Bool) {
        let activeIDs = Set(crumbs.filter(\.isActive).map(\.id))
        center.getPendingNotificationRequests { [weak self] requests in
            Task { @MainActor in
                guard let self else { return }
                let stale = requests
                    .map(\.identifier)
                    .filter { id in
                        guard let crumbID = Self.crumbID(from: id) else { return false }
                        return !activeIDs.contains(crumbID)
                    }
                self.center.removePendingNotificationRequests(withIdentifiers: stale)

                guard enabled else {
                    self.center.removeAllPendingNotificationRequests()
                    return
                }

                for crumb in crumbs where crumb.isActive {
                    self.scheduleReminders(for: crumb)
                }
            }
        }
    }

    func cancelNotifications(for crumb: Crumb) {
        let ids = Self.allIdentifiers(for: crumb.id)
        center.removePendingNotificationRequests(withIdentifiers: ids)
        lastGeofenceNotificationDates.removeValue(forKey: crumb.id)
    }

    func notifyGeofenceArrival(for crumb: Crumb) {
        guard crumb.isActive else { return }

        if let last = lastGeofenceNotificationDates[crumb.id],
           Date().timeIntervalSince(last) < geofenceCooldown {
            return
        }
        lastGeofenceNotificationDates[crumb.id] = .now

        let content = UNMutableNotificationContent()
        content.title = "You're near \(crumb.title)"
        content.body = "Open JaksTeam to check in and verify your return photo."
        content.sound = .default
        content.userInfo = ["crumbId": crumb.id.uuidString]

        let request = UNNotificationRequest(
            identifier: Self.geofenceIdentifier(for: crumb.id),
            content: content,
            trigger: nil
        )
        center.add(request)
    }

    private func scheduleReminders(for crumb: Crumb) {
        let now = Date.now
        let reminders: [(suffix: String, date: Date, body: String)] = [
            (
                "1h",
                crumb.deadline.addingTimeInterval(-3600),
                "One hour left to return to \(crumb.title)."
            ),
            (
                "15m",
                crumb.deadline.addingTimeInterval(-900),
                "Fifteen minutes left — head back to \(crumb.title)."
            ),
            (
                "deadline",
                crumb.deadline,
                "Time's up for \(crumb.title). Check in now or it counts as missed."
            ),
        ]

        for reminder in reminders {
            let identifier = Self.identifier(for: crumb.id, kind: reminder.suffix)
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            guard reminder.date > now else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Return to \(crumb.title)"
            content.body = reminder.body
            content.sound = .default
            content.userInfo = ["crumbId": crumb.id.uuidString]

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: reminder.date
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            center.add(request)
        }
    }

    private static func identifier(for crumbID: UUID, kind: String) -> String {
        "\(crumbID.uuidString)-\(kind)"
    }

    private static func geofenceIdentifier(for crumbID: UUID) -> String {
        "\(crumbID.uuidString)-geofence"
    }

    private static func allIdentifiers(for crumbID: UUID) -> [String] {
        ["1h", "15m", "deadline"].map { identifier(for: crumbID, kind: $0) }
            + [geofenceIdentifier(for: crumbID)]
    }

    private static let kinds = ["1h", "15m", "deadline", "geofence"]

    private static func crumbID(from notificationID: String) -> UUID? {
        for kind in kinds {
            let suffix = "-\(kind)"
            guard notificationID.hasSuffix(suffix) else { continue }
            let raw = String(notificationID.dropLast(suffix.count))
            return UUID(uuidString: raw)
        }
        return nil
    }
}

extension NotificationService: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
