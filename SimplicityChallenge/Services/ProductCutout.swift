import SwiftUI
import UIKit

/// Product photos sit straight on the cream strip (Emily, Dec 9): the photo's plain studio
/// background is removed in the app by flood-filling from the edges (tolerance 7: the shop's photo
/// backgrounds are exactly #FBF7F4, so light planners and the white dish stay whole). Lifestyle photos with busy edges are left as they are.
actor ProductCutout {
    static let shared = ProductCutout()
    private var cache: [URL: UIImage] = [:]

    func image(for url: URL) async -> UIImage? {
        if let hit = cache[url] { return hit }
        // A small Shopify thumbnail is plenty for a 76 pt square (3x = 228 px).
        var request = url
        if var parts = URLComponents(url: url, resolvingAgainstBaseURL: false), url.host?.contains("shopify") == true {
            parts.queryItems = (parts.queryItems ?? []).filter { $0.name != "width" } + [URLQueryItem(name: "width", value: "240")]
            request = parts.url ?? url
        }
        guard let (data, _) = try? await URLSession.shared.data(from: request),
              let photo = UIImage(data: data) else { return nil }
        let result = Self.cutout(photo) ?? photo
        cache[url] = result
        return result
    }

    /// Clears the background connected to the edges. nil = leave the photo alone.
    static func cutout(_ image: UIImage, tolerance: Int = 7) -> UIImage? {
        guard let cg = image.cgImage else { return nil }
        let w = cg.width, h = cg.height
        guard w > 4, h > 4, w * h <= 400_000 else { return nil }
        // The context owns its pixel memory, so the pointer stays valid while we edit it.
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let raw = ctx.data else { return nil }
        let px = raw.bindMemory(to: UInt8.self, capacity: w * h * 4)

        func rgb(_ i: Int) -> (Int, Int, Int) { (Int(px[i * 4]), Int(px[i * 4 + 1]), Int(px[i * 4 + 2])) }
        func dist(_ a: (Int, Int, Int), _ b: (Int, Int, Int)) -> Int {
            max(abs(a.0 - b.0), abs(a.1 - b.1), abs(a.2 - b.2))
        }

        // The background color: the four corners must agree, or it's a lifestyle photo.
        let corners = [0, w - 1, (h - 1) * w, h * w - 1].map(rgb)
        let bg = corners[0]
        guard corners.allSatisfy({ dist($0, bg) <= tolerance }) else { return nil }

        var seen = [Bool](repeating: false, count: w * h)
        var queue: [Int] = []
        queue.reserveCapacity(w * 4 + h * 4)
        for x in 0..<w { queue.append(x); queue.append((h - 1) * w + x) }
        for y in 0..<h { queue.append(y * w); queue.append(y * w + w - 1) }
        var cleared = 0
        var head = 0
        while head < queue.count {
            let i = queue[head]; head += 1
            if seen[i] { continue }
            seen[i] = true
            let d = dist(rgb(i), bg)
            guard d <= tolerance else { continue }
            // Soft edge: fully clear the flat background, fade pixels near the limit.
            let keep = d <= tolerance / 2 ? 0 : Double(d - tolerance / 2) / Double(tolerance - tolerance / 2)
            for c in 0..<4 { px[i * 4 + c] = UInt8(Double(px[i * 4 + c]) * keep) }
            cleared += 1
            let x = i % w, y = i / w
            if x > 0 { queue.append(i - 1) }
            if x < w - 1 { queue.append(i + 1) }
            if y > 0 { queue.append(i - w) }
            if y < h - 1 { queue.append(i + w) }
        }
        // Nothing much removed (or almost everything): keep the original.
        guard cleared > w * h / 20, cleared < w * h * 19 / 20, let out = ctx.makeImage() else { return nil }
        return UIImage(cgImage: out, scale: image.scale, orientation: image.imageOrientation)
    }
}

/// The product photo for the upgrade strip, background removed.
struct ProductPhoto: View {
    let url: URL?
    /// Books and planners get a soft shadow so they look substantial (Emily, Dec 9).
    var lifted = false
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image).resizable().scaledToFit()
                    .shadow(color: Palette.navy.opacity(lifted ? 0.18 : 0), radius: 0.5, y: 1)
                    .shadow(color: Palette.navy.opacity(lifted ? 0.28 : 0), radius: 2, y: 3)
            }
        }
        .task(id: url) {
            guard let url else { return }
            image = await ProductCutout.shared.image(for: url)
        }
    }
}
