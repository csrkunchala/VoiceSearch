import Foundation
import CoreLocation

enum VoiceNLU {
    static func parse(_ text: String, catalog: CatalogLookup, geocoder: GeoLookup = .shared) async -> VehicleFilters {
        var f = VehicleFilters()
        let lower = text.lowercased()

        // Years: e.g., "2018 to 2021" or "2018-21"
        let yearMatches = matches(#"\b(19|20)\d{2}\b"#, in: lower).compactMap(Int.init)
        if yearMatches.count >= 2 {
            f.yearMin = min(yearMatches[0], yearMatches[1])
            f.yearMax = max(yearMatches[0], yearMatches[1])
        } else if yearMatches.count == 1 {
            f.yearMin = yearMatches[0]; f.yearMax = yearMatches[0]
        }

        // Mileage: "under 120k", "less than 85,000 miles"
        if let m = firstMatch(#"(under|less than)\s*([\d,]+)\s*(k|km|miles|mile)?"#, in: lower) {
            let raw = m[2].replacingOccurrences(of: ",", with: "")
            var val = Int(raw) ?? 0
            if m.count > 3, m[3].contains("k") { val *= 1000 }
            f.mileageMax = val
        }

        // Price: "under 7k" / "below $10,000"
        if let p = firstMatch(#"(under|below|less than)\s*\$?\s*([\d,]+)\s*(k)?"#, in: lower) {
            var val = Int(p[2].replacingOccurrences(of: ",", with: "")) ?? 0
            if p.count > 3, p[3].contains("k") { val *= 1000 }
            f.priceMax = val
        }

        // Condition
        if lower.contains("run & drive") || lower.contains("run and drive") { f.runAndDrive = true }

        // Sale type
        if lower.contains("buy now") { f.saleTypes.insert(.buyNow) }
        if lower.contains("live") { f.saleTypes.insert(.live) }
        if lower.contains("timed") || lower.contains("time auction") { f.saleTypes.insert(.timed) }

        // Make/Model: catalog lookup
        let tokens = lower.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        if let mm = catalog.findMakeModel(in: tokens) {
            f.makes = [mm.make]
            if let model = mm.model { f.models = [model] }
        }

        // Location: "near Newark", "around Dallas within 100 miles"
        if let city = firstMatch(#"(near|around|in)\s+([a-z\s]+?)(?:\s+within\s+(\d{2,3})\s*miles?)?$"#, in: lower) {
            let place = city[2].trimmingCharacters(in: .whitespaces)
            let radius = Int(city.count > 3 ? city[3] : "")
            f.location = .init(near: place.capitalized, radiusMiles: radius)
            // Optionally: await geocoder.validate(place)
        }

        return f
    }

    // Helpers
    private static func matches(_ pattern: String, in s: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(s.startIndex..., in: s)
        return re.matches(in: s, range: range).compactMap {
            Range($0.range, in: s).map { String(s[$0]) }
        }
    }

    private static func firstMatch(_ pattern: String, in s: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(s.startIndex..., in: s)
        guard let m = re.firstMatch(in: s, range: range) else { return nil }
        var out: [String] = []
        for i in 0..<m.numberOfRanges {
            if let r = Range(m.range(at: i), in: s) {
                out.append(String(s[r]))
            } else {
                out.append("")
            }
        }
        return out
    }
}

struct CatalogLookup {
    let makes: Set<String>
    let modelsByMake: [String: Set<String>]

    func findMakeModel(in tokens: [String]) -> (make: String, model: String?)? {
        for (i, t) in tokens.enumerated() {
            if makes.contains(t) {
                if let models = modelsByMake[t], i+1 < tokens.count, models.contains(tokens[i+1]) {
                    return (t.capitalized, tokens[i+1].capitalized)
                }
                return (t.capitalized, nil)
            }
        }
        return nil
    }
}

final class GeoLookup { static let shared = GeoLookup(); private init() {} }
