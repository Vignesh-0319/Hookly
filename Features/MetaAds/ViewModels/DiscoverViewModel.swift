import Foundation
import Observation

@MainActor @Observable
final class DiscoverViewModel {
    let ads: [InspirationAd]
    var searchText = ""
    var platform: InspirationAd.Platform?
    var category: String?

    init(ads: [InspirationAd] = InspirationAd.samples) {
        self.ads = ads
    }

    func resetFilters() {
        searchText = ""
        category = nil
        platform = nil
    }

    var filteredAds: [InspirationAd] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return ads.filter { ad in
            if let platform, !ad.platforms.contains(platform) { return false }
            if let category, ad.category.localizedCaseInsensitiveCompare(category) != .orderedSame {
                return false
            }
            return query.isEmpty || [ad.brandName, ad.headline, ad.category].contains {
                $0.localizedCaseInsensitiveContains(query)
            }
        }
    }
}
