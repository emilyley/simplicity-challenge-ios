import Foundation

/// Picks which product to show under a task: the day's product if it's in stock, otherwise
/// its backups in order, otherwise the house default. Stock comes from the shop's public
/// product page data (emilyley.com/products/<handle>.js → "available").
/// If the shop can't be reached, we show the day's product (never a blank).
actor ShopStock {
    static let shared = ShopStock()

    private var cache: [String: (available: Bool, checked: Date)] = [:]
    private let maxAge: TimeInterval = 6 * 3600

    func pick(_ upgrade: Upgrade, fallback: Upgrade?) async -> Upgrade {
        let options = upgrade.chain + (fallback.map { [$0] } ?? [])
        for option in options {
            // nil = couldn't tell: show it rather than guess.
            if await isAvailable(option.url) != false { return option }
        }
        return upgrade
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
              let available = json["available"] as? Bool
        else { return nil }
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
