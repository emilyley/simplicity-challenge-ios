import SwiftUI

/// The shop photo on the cream strip: no cutout, no shadow (Emily, Dec 9). Shop photo
/// backgrounds are #FBF7F4 or a shade lighter (FCF8F5, FDF9F6), and JPEG/color-profile
/// shifts can leave a faint box. "Darken" keeps the darker of photo and cream per channel,
/// so anything at or lighter than the cream becomes exactly the strip, and the box is gone.
struct ProductPhoto: View {
    let url: URL?

    var body: some View {
        ZStack {
            Palette.cream
            AsyncImage(url: sized) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFit()
                }
            }
            .blendMode(.darken)
        }
        .compositingGroup()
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
