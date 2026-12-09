import SwiftUI

/// The shop photo as it is. Its background is already the cream #FBF7F4, so it blends into
/// the upgrade strip: no cutout, no shadow (Emily, Dec 9).
struct ProductPhoto: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: sized) { phase in
            if let image = phase.image {
                image.resizable().scaledToFit()
            } else {
                Palette.cream
            }
        }
        .accessibilityHidden(true)
    }

    /// Shopify serves a small copy (240px is plenty for a 76pt square at 3x).
    private var sized: URL? {
        guard let url, url.host()?.contains("shopify") == true,
              var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        parts.queryItems = (parts.queryItems ?? []).filter { $0.name != "width" } + [URLQueryItem(name: "width", value: "240")]
        return parts.url ?? url
    }
}
