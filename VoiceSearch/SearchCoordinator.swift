import Foundation

final class SearchCoordinator {
    static let shared = SearchCoordinator()
    private init() {}

    func apply(filters: VehicleFilters) {
        // TODO: Replace with your actual search wiring.
        print("Applying filters: \(filters)")
        NotificationCenter.default.post(name: .didApplyFilters, object: filters)
    }
}

extension Notification.Name {
    static let didApplyFilters = Notification.Name("didApplyFilters")
}
