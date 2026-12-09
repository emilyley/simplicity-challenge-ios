import Foundation

/// Picks which product to show under a task: the day's product if it's in stock (and not a
/// Printful item; the tag comes with the stock check), otherwise
/// its backups in order, otherwise the house default. Stock comes from the shop's public
/// product page data (emilyley.com/products/<handle>.js → "available").
/// Dated planners and calendars are first rolled to their newest edition (ShopCatalog), so a
/// past year is never recommended. If the shop can't be reached, we show the day's product.
actor ShopStock {
    static let shared = ShopStock()

    private var cache: [String: (available: Bool, checked: Date)] = [:]
    private let maxAge: TimeInterval = 6 * 3600

    func pick(_ upgrade: Upgrade, bundledFallback: Upgrade?, on date: Date = Date()) async -> Upgrade? {
        let products = await ShopCatalog.shared.current()
        let house = ShopCatalog.houseDefault(in: products, on: date,
                                             remote: RemoteConfig.fallbackUpgrade, bundled: bundledFallback)
        // Physical products only, before and after rolling a dated one to its newest edition.
        let options = (upgrade.chain + (house.map { [$0] } ?? []))
            .filter(\.isPhysical)
            .compactMap { ShopCatalog.current($0, in: products, on: date) }
            .filter(\.isPhysical)
        for option in options {
            // nil = couldn't tell: show it rather than guess.
            if await isAvailable(option.url) != false { return option }
        }
        // Shop unreachable for all of them: show the first current one. Nil only when every
        // option is a past-year planner or calendar (or not a physical product), so the row
        // stays hidden.
        return options.first
    }

    private func isAvailable(_ url: URL) async -> Bool? {
        let key = url.path
        if let hit = cache[key], Date().timeIntervalSince(hit.checked) < maxAge { return hit.available }
        guard var parts = URLComponents(url: url, resolvingAgainstBaseURL: false), parts.path.contains("/products/") else { return nil }
        parts.query = nil
        parts.path += ".js"
        guard let jsURL = parts.url else { return nil }
        var request = URLRequest(url: jsURL, timeoutInterval: 1.5)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let inStock = json["available"] as? Bool
        else { return nil }
        // Printful (print-on-demand) items are never shown (Emily, Dec 9): same as sold out.
        let tags = json["tags"] as? [String] ?? (json["tags"] as? String)?.components(separatedBy: ", ") ?? []
        let available = inStock && ProductRule.isPhysical(handle: url.lastPathComponent, tags: tags)
        cache[key] = (available, Date())
        return available
    }
}

/// Small settings the team can change without an app update, from a JSON file on the web
/// (AppConfig.remoteConfigURL). Today: the house-default upgrade, e.g.
/// {"fallbackUpgrade": {"copy": "...", "name": "...", "url": "https://...", "img": "https://..."}}
enum RemoteConfig {
    private static let cacheKey = "remoteConfig.fallbackUpgrade"

    /// The last value fetched (kept between launches), or nil to use the one in tasks.json.
    static var fallbackUpgrade: Upgrade? {
        guard let data = UserDefaults.standard.data(forKey: cacheKey) else { return nil }
        return try? JSONDecoder().decode(Upgrade.self, from: data)
    }

    private struct File: Decodable { let fallbackUpgrade: Upgrade? }

    /// Call at launch. Quietly does nothing if the URL isn't set or the file can't be read.
    static func refresh() async {
        guard let url = AppConfig.remoteConfigURL,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let file = try? JSONDecoder().decode(File.self, from: data),
              let upgrade = file.fallbackUpgrade,
              let encoded = try? JSONEncoder().encode(upgrade)
        else { return }
        UserDefaults.standard.set(encoded, forKey: cacheKey)
    }
}
