import Foundation

/// Which year a dated product is for, read from the start of its link:
/// "2027-..." is a calendar-year edition (Jan to Dec), "2027-2028-..." is an academic edition
/// (July to June). Undated products have no edition and never roll over.
struct Edition: Equatable {
    let academic: Bool
    let start: Date
    let end: Date
    /// The rest of the link after the year, e.g. "spiral-weekly-simplified-planner-pineapple-charm".
    let style: String

    init?(handle: String, calendar: Calendar = .current) {
        let parts = handle.split(separator: "-", omittingEmptySubsequences: false).map(String.init)
        guard let y1 = parts.first.flatMap({ $0.count == 4 ? Int($0) : nil }), (2000...2100).contains(y1) else { return nil }
        var restStart = 1
        if parts.count > 1, parts[1].count == 4, let y2 = Int(parts[1]), y2 == y1 + 1 {
            academic = true
            restStart = 2
            start = calendar.date(from: DateComponents(year: y1, month: 7, day: 1))!
            end = calendar.date(from: DateComponents(year: y2, month: 7, day: 1))!
        } else {
            academic = false
            start = calendar.date(from: DateComponents(year: y1, month: 1, day: 1))!
            end = calendar.date(from: DateComponents(year: y1 + 1, month: 1, day: 1))!
        }
        style = parts.dropFirst(restStart).joined(separator: "-")
        guard !style.isEmpty else { return nil }
    }

    /// Fine to recommend: not over, and less than halfway through. A not-yet-started edition
    /// is fine (people buy next year's planner ahead).
    func isFresh(on date: Date) -> Bool {
        date < start.addingTimeInterval(end.timeIntervalSince(start) / 2)
    }

    /// How far today is from when it starts, either way. The edition starting closest to
    /// today is the most relevant one: next year's planner in December, the new school-year
    /// planner in summer, this year's planner in spring.
    func distance(from date: Date) -> TimeInterval { abs(start.timeIntervalSince(date)) }

    /// The kind of product without its colorway: "spiral-weekly-simplified-planner" or
    /// "horizontal-wall-calendar". Colorways change every year, so this is how we find next
    /// year's version when the exact print isn't made again.
    var format: String {
        let words = style.split(separator: "-")
        guard let last = words.lastIndex(where: { $0 == "planner" || $0 == "calendar" }) else { return style }
        return words[...last].joined(separator: "-")
    }
}

/// The shop's newest products, read once a day from emilyley.com/products.json (the public
/// list every Shopify store has; no login or key). Used to keep dated planners and calendars
/// current without an app update:
/// - a dated product rolls to the newest edition of the same planner when its year is over
///   or more than half gone,
/// - the house default is the newest in-stock Simplified planner for today's date, unless
///   the team tags a product "app-default" in Shopify.
actor ShopCatalog {
    static let shared = ShopCatalog()
    static let overrideTag = "app-default"

    struct Product: Codable {
        let handle: String
        let title: String
        let image: URL?
        let available: Bool
        let type: String
        let tags: [String]
        let published: Date?

        var url: URL { URL(string: "https://www.emilyley.com/products/\(handle)")! }
        var edition: Edition? { Edition(handle: handle) }
        var isOverride: Bool { tags.contains { $0.caseInsensitiveCompare(ShopCatalog.overrideTag) == .orderedSame } }
        var isPhysical: Bool { ProductRule.isPhysical(handle: handle, type: type, tags: tags) }
    }

    private static let cacheKey = "shopCatalog.v1"
    private static let cacheDateKey = "shopCatalog.v1.date"
    private static let maxAge: TimeInterval = 24 * 3600
    private static let feed = URL(string: "https://www.emilyley.com/products.json")!

    private var products: [Product] = ShopCatalog.loadCache()

    /// What we know right now (never waits on the network).
    func current() -> [Product] { products }

    /// Call at launch. Fetches the list if the saved copy is over a day old. Quietly keeps
    /// the old copy if the shop can't be reached.
    func refresh(force: Bool = false) async {
        let last = UserDefaults.standard.object(forKey: Self.cacheDateKey) as? Date ?? .distantPast
        guard force || Date().timeIntervalSince(last) > Self.maxAge else { return }
        // The store has more than one page (250 per page): read until a short page, max 6.
        var fresh: [Product] = []
        for page in 1...6 {
            guard var parts = URLComponents(url: Self.feed, resolvingAgainstBaseURL: false) else { return }
            parts.queryItems = [URLQueryItem(name: "limit", value: "250"), URLQueryItem(name: "page", value: "\(page)")]
            var request = URLRequest(url: parts.url!, timeoutInterval: 15)
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  (response as? HTTPURLResponse)?.statusCode == 200,
                  let (kept, count) = Self.parse(data)
            else { return }  // keep the old copy rather than save half a list
            fresh += kept
            if count < 250 { break }
        }
        guard !fresh.isEmpty else { return }
        products = fresh
        if let encoded = try? JSONEncoder().encode(fresh) {
            UserDefaults.standard.set(encoded, forKey: Self.cacheKey)
            UserDefaults.standard.set(Date(), forKey: Self.cacheDateKey)
        }
    }

    /// Keeps only what the app uses: dated products and anything tagged "app-default", and
    /// only physical ones (no printables, digital planners or gift cards), so nothing can
    /// roll over to, or default to, a download.
    /// Returns the kept products and how many were on the page.
    static func parse(_ data: Data) -> (kept: [Product], count: Int)? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let list = root["products"] as? [[String: Any]] else { return nil }
        let iso = ISO8601DateFormatter()
        let kept: [Product] = list.compactMap { p in
            guard let handle = p["handle"] as? String, let title = p["title"] as? String else { return nil }
            let tags = p["tags"] as? [String] ?? []
            let product = Product(
                handle: handle,
                title: title,
                image: ((p["images"] as? [[String: Any]])?.first?["src"] as? String).flatMap(URL.init(string:)),
                available: (p["variants"] as? [[String: Any]] ?? []).contains { $0["available"] as? Bool == true },
                type: p["product_type"] as? String ?? "",
                tags: tags,
                published: (p["published_at"] as? String).flatMap(iso.date(from:)))
            guard product.isPhysical else { return nil }
            return product.edition != nil || product.isOverride ? product : nil
        }
        return (kept, list.count)
    }

    private static func loadCache() -> [Product] {
        guard let data = UserDefaults.standard.data(forKey: cacheKey),
              let saved = try? JSONDecoder().decode([Product].self, from: data) else { return [] }
        return saved
    }

    // MARK: Picking

    /// The most relevant in-stock edition among `candidates` for `date`.
    static func best(_ candidates: [Product], on date: Date, preferStyle: String? = nil) -> Product? {
        candidates
            .filter { $0.available && ($0.edition?.isFresh(on: date) ?? false) }
            .min { a, b in
                let da = a.edition!.distance(from: date), db = b.edition!.distance(from: date)
                if da != db { return da < db }
                let sa = a.edition!.style == preferStyle, sb = b.edition!.style == preferStyle
                if sa != sb { return sa }
                return (a.published ?? .distantPast) > (b.published ?? .distantPast)
            }
    }

    /// A dated upgrade, kept current: itself while its year is fresh, otherwise the same
    /// planner in the newest edition of the same kind (school-year stays school-year, so the
    /// task's line still fits), the exact print first, then any print. Nil = nothing current,
    /// so the next backup is tried. Undated products come back unchanged.
    static func current(_ upgrade: Upgrade, in products: [Product], on date: Date) -> Upgrade? {
        let handle = upgrade.url.lastPathComponent
        guard upgrade.isPhysical else { return nil }
        guard let edition = Edition(handle: handle) else { return upgrade }
        let known = products.first { $0.handle == handle }
        if edition.isFresh(on: date), known?.available ?? true { return upgrade }
        let sameKind = products.filter { $0.edition?.academic == edition.academic && $0.handle != handle }
        let exact = best(sameKind.filter { $0.edition?.style == edition.style }, on: date)
        let anyPrint = best(sameKind.filter { $0.edition?.format == edition.format }, on: date)
        guard let replacement = exact ?? anyPrint else { return nil }
        return Upgrade(copy: upgrade.copy, name: replacement.title, url: replacement.url, image: replacement.image)
    }

    /// The last-resort pick. In order: a product the team tagged "app-default" in Shopify
    /// (if in stock and its year isn't mostly gone), the file at remoteConfigURL, the newest
    /// in-stock Simplified planner for today (calendar-year or school-year, whichever starts
    /// closest to today), then the one in tasks.json.
    static func houseDefault(in products: [Product], on date: Date, remote: Upgrade?, bundled: Upgrade?) -> Upgrade? {
        let copy = bundled?.copy ?? "Your plan for the year, all in one place."
        func upgrade(_ p: Product) -> Upgrade { Upgrade(copy: copy, name: p.title, url: p.url, image: p.image) }

        if let tagged = products.first(where: { $0.isOverride && $0.available && ($0.edition?.isFresh(on: date) ?? true) }) {
            return upgrade(tagged)
        }
        if let remote, remote.isPhysical { return remote }

        let preferStyle = bundled.flatMap { Edition(handle: $0.url.lastPathComponent)?.style }
        let planners = products.filter { $0.type == "Planners" && ($0.edition?.style.contains("simplified-planner") ?? false) }
        // Same planner as the bundled one first (spiral weekly), then any weekly, then any.
        let tiers: [(Product) -> Bool] = [
            { $0.edition?.format == "spiral-weekly-simplified-planner" },
            { $0.edition?.format.hasSuffix("weekly-simplified-planner") ?? false },
            { _ in true },
        ]
        for tier in tiers {
            if let pick = best(planners.filter(tier), on: date, preferStyle: preferStyle) { return upgrade(pick) }
        }
        return bundled?.isPhysical == true ? bundled : nil
    }
}
