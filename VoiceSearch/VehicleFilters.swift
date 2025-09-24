import Foundation

struct VehicleFilters: Equatable, Codable {
    var makes: [String] = []
    var models: [String] = []
    var yearMin: Int?
    var yearMax: Int?
    var mileageMax: Int?
    var priceMax: Int?
    var runAndDrive: Bool?
    var saleTypes: Set<SaleType> = []
    var location: GeoFilter?

    enum SaleType: String, Codable, CaseIterable { case buyNow, live, timed }

    struct GeoFilter: Codable, Equatable { let near: String; let radiusMiles: Int? }
}
