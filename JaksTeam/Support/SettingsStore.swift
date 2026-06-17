import Foundation
import SwiftUI

final class SettingsStore: ObservableObject {
    @AppStorage("notificationsEnabled") var notificationsEnabled = true
    @AppStorage("locationAccuracy") var locationAccuracy = "best"
    @AppStorage("autoReturnDetection") var autoReturnDetection = true
    @AppStorage("distanceThreshold") var distanceThreshold = 50.0
    @AppStorage("defaultDeadlineHours") var defaultDeadlineHours = 24.0
    @AppStorage("geofenceRadius") var geofenceRadius = 100.0
    @AppStorage("liveActivitiesEnabled") var liveActivitiesEnabled = true

    var defaultDeadline: TimeInterval {
        defaultDeadlineHours * 3600
    }
}
