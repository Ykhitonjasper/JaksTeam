import Foundation
import CoreLocation

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var lastLocation: CLLocation?
    @Published var isMonitoring = false
    @Published var monitoredRegionsCount = 0
    @Published var lastEnteredCrumbID: UUID?

    var onEnteredBreadcrumb: ((UUID) -> Void)?

    private var monitoredCrumbIDs: Set<UUID> = []

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.pausesLocationUpdatesAutomatically = false
    }

    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func requestAlwaysAuthorization() {
        manager.requestAlwaysAuthorization()
    }

    func configureBackgroundUpdates(enabled: Bool) {
        manager.allowsBackgroundLocationUpdates = enabled
        manager.showsBackgroundLocationIndicator = enabled
    }

    func startMonitoring() {
        manager.startUpdatingLocation()
        isMonitoring = true
    }

    func stopMonitoring() {
        manager.stopUpdatingLocation()
        isMonitoring = false
    }

    func updateGeofences(for crumbs: [Crumb], radius: CLLocationDistance, enabled: Bool) {
        for region in manager.monitoredRegions {
            manager.stopMonitoring(for: region)
        }
        monitoredCrumbIDs.removeAll()

        guard enabled else {
            monitoredRegionsCount = 0
            return
        }

        for crumb in crumbs where crumb.status == .active {
            let region = CLCircularRegion(
                center: CLLocationCoordinate2D(latitude: crumb.latitude, longitude: crumb.longitude),
                radius: computeRadius(requested: radius),
                identifier: crumb.id.uuidString
            )
            region.notifyOnEntry = true
            region.notifyOnExit = false
            manager.startMonitoring(for: region)
            monitoredCrumbIDs.insert(crumb.id)
        }
        monitoredRegionsCount = manager.monitoredRegions.count
    }

    func computeRadius(requested: CLLocationDistance) -> CLLocationDistance {
        max(50, min(requested, 1000))
    }

    func distance(to crumb: Crumb) -> CLLocationDistance? {
        guard let lastLocation else { return nil }
        let target = CLLocation(latitude: crumb.latitude, longitude: crumb.longitude)
        return lastLocation.distance(from: target)
    }

    func isInGeofence(for crumb: Crumb, radius: CLLocationDistance) -> Bool {
        guard let distance = distance(to: crumb) else { return false }
        return distance <= computeRadius(requested: radius)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        let canBackground = authorizationStatus == .authorizedAlways
        configureBackgroundUpdates(enabled: canBackground)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastLocation = locations.last
    }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        guard let id = UUID(uuidString: region.identifier) else { return }
        Task { @MainActor in
            lastEnteredCrumbID = id
            onEnteredBreadcrumb?(id)
        }
    }

    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {}
}
