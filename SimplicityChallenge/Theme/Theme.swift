import SwiftUI
import UIKit
import CoreText

/// Brand colors (approved Dec 9 2026 design). Text stays Simplified navy; buttons, checks and
/// everything that isn't the day's task wear the app-logo navy. Never add the ivory #F7F0E8.
enum Palette {
    static let navy = Color(hex: 0x375173)        // text
    static let brand = Color(hex: 0x14466C)       // app-logo navy: buttons, checks, active tabs
    static let cobalt = Color(hex: 0x3F6FB6)
    static let french = Color(hex: 0x4D6283)      // small labels (darkened Dec 12 for contrast, 6.2:1)
    static let carolina = Color(hex: 0x94CBE9)    // brand accent: toggles, outlines, chevrons
    static let sky = Color(hex: 0xE4ECF7)         // headers and scallops
    static let skyMid = Color(hex: 0xCFDCEF)
    static let cream = Color(hex: 0xFBF7F4)       // upgrade strip, challenge cards (not ivory)
    static let paper = Color(hex: 0xF6F8FB)
    static let inkSoft = Color(hex: 0x4D6283)
    static let muted = Color(hex: 0x5E6E82)       // quiet lines ("Already did it?")
    static let gray = Color(hex: 0x636B75)        // 5:1 on white (Dec 12)
    static let tabGray = Color(hex: 0x636B75)     // 5:1 (Dec 12)
    static let rule = Color(hex: 0x375173).opacity(0.16)
    static let gold = Color(hex: 0xB8963E)        // small accents only: eyebrows, streak, Start, crest
    static let goldInk = Color(hex: 0x8A6B1F)     // text on the gold pills
    static let goldSoft = Color(hex: 0xB8963E).tint(0.15)
    /// Light Carolina wash for tiles on non-day screens.
    static let carolinaWash = Color(hex: 0x94CBE9).tint(0.18)
    /// Free first task and its "Day one, done" check (Emily, Dec 9).
    static let firstTask = Color(hex: 0xE16FA2)   // medium pink, a little deeper (Dec 18)
    /// The 15-min timer button's light navy fill (Emily, Dec 12).
    static let navyTint = Color(hex: 0xEEF2F6)
    /// "Share to Instagram Stories" under a navy story card (deepened carolina, Dec 12).
    static let shareBlue = Color(hex: 0x3E9FD6)
    /// Light gold on navy (paywall timeline, Welcome stats).
    static let goldLight = Color(hex: 0xD9B860)

    // Kept for older code paths: checks are navy now.
    static let done = brand
    static let doneSoft = Color(hex: 0x94CBE9).tint(0.18)
    static let doneDeep = brand
}

/// The 12 official Happy Stripe colors, in rainbow order (Mint and Blush aren't day colors).
enum HappyStripe {
    static let hex: [UInt32] = [
        0x14466C,   // navy
        0x1280BC,   // azure
        0x94CBE9,   // carolina
        0x6AC9C9,   // turquoise
        0x009CA7,   // teal
        0x2BB673,   // kelly
        0xA2CF5F,   // chartreuse
        0xFED318,   // yellow
        0xF8C0D9,   // light pink
        0xF49CC3,   // medium pink
        0xEE4097,   // raspberry
        0xE91E76,   // fuchsia
    ]
    static let all: [Color] = hex.map { Color(hex: $0) }
}

/// Each daily task wears one day color, rotating in rainbow order: Jan 1 navy, Jan 2 azure...
/// Shown only on the task card and the Today tab (Emily, Dec 12). Every button is navy.
/// Emily, Dec 9 pm: 11 colors. Light Pink is out; Carolina, Turquoise, Chartreuse, Yellow and
/// Medium Pink are deepened so white button text reads. (Confetti and the launch ring keep the
/// 12 official HappyStripe colors.) Dec 15: yellow is out of the day colors; it doesn't hold up as a
/// full card. 10 colors now, chartreuse goes straight to medium pink.
enum DayColor {
    static let hex: [UInt32] = [
        0x14466C,   // navy
        0x1280BC,   // azure
        0x3D9DD3,   // carolina, a little deeper (Dec 18: white titles reach 3:1)
        0x3AA3A3,   // turquoise, a little deeper
        0x009CA7,   // teal
        0x27A96A,   // kelly, a little deeper
        0x75A231,   // chartreuse, a little deeper
        0xE16FA2,   // medium pink, a little deeper
        0xEE4097,   // raspberry
        0xE91E76,   // fuchsia
    ]
    static let all: [Color] = hex.map { Color(hex: $0) }

    /// `index` is the day of the year (Jan 1 = 1), so each date keeps its color.
    static func color(for index: Int) -> Color {
        let n = all.count
        return all[(((index - 1) % n) + n) % n]
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    /// "A33F63" or "#A33F63".
    init(hexString: String) {
        let clean = hexString.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        self.init(hex: UInt32(clean, radix: 16) ?? 0x375173)
    }

    /// This color mixed into white: `amount` 0.10 = a 10% wash (like CSS color-mix).
    func tint(_ amount: Double) -> Color { mix(with: .white, keep: amount) }

    /// Mixes two colors: `keep` of this one, the rest of `other`.
    func mix(with other: Color, keep: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let k = CGFloat(keep)
        return Color(.sRGB, red: Double(r1 * k + r2 * (1 - k)), green: Double(g1 * k + g2 * (1 - k)),
                     blue: Double(b1 * k + b2 * (1 - k)), opacity: 1)
    }
}

/// Layout numbers shared by every screen, so screens stay uniform.
enum Metrics {
    static let margin: CGFloat = 20
    static let heroTitle: CGFloat = 34
    static let pageTitle: CGFloat = 38
    static let buttonGap: CGFloat = 10
    /// Buttons radius 10, small pills 7, boxes square (Emily, Dec 9).
    static let buttonRadius: CGFloat = 10
    static let pillRadius: CGFloat = 7
}

/// Butler (headlines), Brandon Grotesque (caps labels and every number in a circle or
/// sticker), Helvetica (body and task steps). No handwriting anywhere (Dec 9).
enum Typeface {
    static func display(_ size: CGFloat, regular: Bool = false) -> Font {
        .custom(regular ? "Butler" : "Butler-Light", size: size, relativeTo: .title)
    }
    static func label(_ size: CGFloat = 11) -> Font {
        .custom("BrandonGrotesque-Bold", size: size, relativeTo: .caption)
    }
    /// Figtree (Emily, Dec 15): thin caps for small card lines, italic for the note, bold titles.
    static func figtree(_ size: CGFloat, weight: FigtreeWeight = .light, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: style)
    }
    enum FigtreeWeight: String {
        case light = "Figtree-Light", lightItalic = "Figtree-LightItalic", regular = "Figtree-Regular"
        case italic = "Figtree-Italic", bold = "Figtree-Bold"
    }
    static func body(_ size: CGFloat = 17, medium: Bool = false) -> Font {
        .custom(medium ? "HelveticaNeue-Medium" : "HelveticaNeue", size: size, relativeTo: .body)
    }
}

enum FontRegistrar {
    /// Loads the bundled fonts so we don't need an Info.plist entry.
    static func registerAll() {
        for ext in ["otf", "ttf"] {
            for url in Bundle.main.urls(forResourcesWithExtension: ext, subdirectory: nil) ?? [] {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }
}

// MARK: - Small building blocks

/// Small spaced-out uppercase label. French blue unless it sits over a big headline (gold).
struct Eyebrow: View {
    let text: String
    var color: Color = Palette.french
    var size: CGFloat = 11

    init(_ text: String, color: Color = Palette.french, size: CGFloat = 11) {
        self.text = text
        self.color = color
        self.size = size
    }

    var body: some View {
        Text(text.uppercased())
            .font(Typeface.label(size))
            .tracking(size * 0.22)
            .foregroundStyle(color)
    }
}

/// Solid gold pill with white tracked caps and a small Instagram glyph (Welcome, Emily Dec 9).
struct GoldPill: View {
    let text: String
    var size: CGFloat = 11.5

    var body: some View {
        HStack(spacing: 7) {
            InstagramGlyph().frame(width: size, height: size)
            Text(text.uppercased())
                .font(Typeface.label(size))
                .tracking(size * 0.16)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Capsule().fill(Palette.goldInk))
        .accessibilityElement(children: .combine)
    }
}

/// A plain line drawing of the camera glyph: rounded square, lens, dot.
struct InstagramGlyph: View {
    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, g.size.height)
            let line = max(1.2, w * 0.11)
            ZStack {
                RoundedRectangle(cornerRadius: w * 0.3, style: .continuous)
                    .strokeBorder(lineWidth: line)
                Circle().strokeBorder(lineWidth: line).frame(width: w * 0.48, height: w * 0.48)
                Circle().frame(width: w * 0.14, height: w * 0.14)
                    .offset(x: w * 0.25, y: -w * 0.25)
            }
            .frame(width: w, height: w)
        }
        .accessibilityHidden(true)
    }
}

/// Gold label with hairlines either side ("Viral on Instagram for 10 years").
struct HairlineLabel: View {
    let text: String
    var color: Color = Palette.gold
    var size: CGFloat = 11
    var line: CGFloat = 22

    var body: some View {
        HStack(spacing: 10) {
            Rectangle().fill(color).frame(width: line, height: 1)
            Eyebrow(text, color: color, size: size)
            Rectangle().fill(color).frame(width: line, height: 1)
        }
    }
}

/// Fine vertical stripes, painted on whole device pixels: every line the same width, every
/// gap the same width, and each run starts and ends with a whole line (approved Dec 9:
/// 2 pt lines, 3 pt gaps). Never half-point stripes.
struct Stripes: View {
    var color: Color
    var line: CGFloat = 2
    var gap: CGFloat = 3
    @Environment(\.displayScale) private var scale

    var body: some View {
        Canvas { context, size in
            let px = 1 / scale
            let l = max(px, (line * scale).rounded() / scale)
            let g = max(px, (gap * scale).rounded() / scale)
            let count = max(1, Int(((size.width + g) / (l + g) + 0.0001).rounded(.down)))
            let run = CGFloat(count) * l + CGFloat(count - 1) * g
            var x = (((size.width - run) / 2) * scale).rounded(.down) / scale   // centered, on a pixel
            for _ in 0..<count {
                context.fill(Path(CGRect(x: x, y: 0, width: l, height: size.height)), with: .color(color))
                x += l + g
            }
        }
        .accessibilityHidden(true)
    }
}

/// Narrows a stripe-topped card to a whole number of stripe periods plus one line,
/// centered, so its Stripes start AND end with a line exactly at the card's edges
/// (Emily, Dec 9: no empty sliver on either side). Lines and gaps stay equal whole pixels.
struct StripeSnapLayout: Layout {
    var scale: CGFloat
    var line: CGFloat = 2
    var gap: CGFloat = 3

    func snapped(_ width: CGFloat) -> CGFloat {
        let px = 1 / scale
        let l = max(px, (line * scale).rounded() / scale)
        let g = max(px, (gap * scale).rounded() / scale)
        let n = max(0, ((width - l) / (l + g) + 0.0001).rounded(.down))
        return n * (l + g) + l
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        guard let w = proposal.width, w.isFinite else { return child.sizeThatFits(proposal) }
        let size = child.sizeThatFits(ProposedViewSize(width: snapped(w), height: proposal.height))
        return CGSize(width: w, height: size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let child = subviews.first else { return }
        let w = snapped(bounds.width)
        let x = ((bounds.minX + (bounds.width - w) / 2) * scale).rounded(.down) / scale
        child.place(at: CGPoint(x: x, y: bounds.minY), anchor: .topLeading,
                    proposal: ProposedViewSize(width: w, height: bounds.height))
    }
}

private struct StripeSnapped: ViewModifier {
    var line: CGFloat
    var gap: CGFloat
    @Environment(\.displayScale) private var scale
    func body(content: Content) -> some View {
        StripeSnapLayout(scale: scale, line: line, gap: gap) { content }
    }
}

extension View {
    /// Use on any card with a `Stripes` top; pass the same line and gap as its Stripes.
    func stripeSnapped(line: CGFloat = 2, gap: CGFloat = 3) -> some View {
        modifier(StripeSnapped(line: line, gap: gap))
    }
}

/// A row of half circles hanging below an edge. The bumps stretch a little so a
/// whole number of them fits, so the row never ends on a cut-off bump.
struct ScallopEdge: Shape {
    var radius: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let count = max(1, Int((rect.width / (radius * 2)).rounded()))
        let width = rect.width / CGFloat(count)
        for i in 0..<count {
            let x = rect.minX + CGFloat(i) * width
            path.addEllipse(in: CGRect(x: x, y: rect.minY - radius, width: width, height: radius * 2))
        }
        return path
    }
}

extension View {
    /// Adds a scalloped bottom edge in `color` below the view.
    func scallopedBottom(_ color: Color, radius: CGFloat = 10) -> some View {
        overlay(alignment: .bottom) {
            ScallopEdge(radius: radius)
                .fill(color)
                .frame(height: radius)
                .clipped()
                .offset(y: radius)
                .accessibilityHidden(true)
        }
    }
}

/// "15 MIN" and "$0": both white with the same thin outline.
struct Chip: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(Typeface.label(10))
            .tracking(1.4)
            .foregroundStyle(Palette.navy)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white, in: Capsule())
            .overlay(Capsule().stroke(Palette.rule, lineWidth: 1))
            .fixedSize()
    }
}

/// Main button: 52 pt tall, radius 10, label optically centered (Brandon caps sit on the
/// line, so a hair of top padding centers what you see).
struct PrimaryButtonStyle: ButtonStyle {
    var fill: Color = Palette.brand
    var ink: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(13))
            .tracking(2.6)
            .textCase(.uppercase)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(ink)
            .padding(.top, 1)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(fill.opacity(configuration.isPressed ? 0.85 : 1),
                        in: RoundedRectangle(cornerRadius: Metrics.buttonRadius))
            .contentShape(RoundedRectangle(cornerRadius: Metrics.buttonRadius))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// The main action on a task (Emily, Dec 9 pm): full-width navy, 54 pt, sentence case
/// Helvetica Medium 18 in white.
struct ActionButtonStyle: ButtonStyle {
    var fill: Color = Palette.navy
    var ink: Color = .white
    /// A 1.5 pt outline (Save for later: white with a day-color outline).
    var stroke: Color? = nil
    var height: CGFloat = 54
    var size: CGFloat = 18

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.body(size, medium: true))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(fill.opacity(configuration.isPressed ? 0.85 : 1),
                        in: RoundedRectangle(cornerRadius: Metrics.buttonRadius))
            .overlay {
                if let stroke {
                    RoundedRectangle(cornerRadius: Metrics.buttonRadius).strokeBorder(stroke, lineWidth: 1.5)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: Metrics.buttonRadius))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Secondary button: outline, 46 pt tall (52 with `tall`, to match a primary next to it).
struct OutlineButtonStyle: ButtonStyle {
    var color: Color = Palette.brand
    var tall = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(tall ? 13 : 12))
            .tracking(tall ? 2.6 : 1.7)
            .textCase(.uppercase)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(color)
            .padding(.top, 1)
            .frame(maxWidth: .infinity, minHeight: tall ? 52 : 46)
            .overlay(RoundedRectangle(cornerRadius: Metrics.buttonRadius).strokeBorder(color, lineWidth: 1.5))
            .contentShape(RoundedRectangle(cornerRadius: Metrics.buttonRadius))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// The 15-min timer button: a light tint of the task's color with the color as text.
struct TintButtonStyle: ButtonStyle {
    var color: Color = Palette.brand
    /// Fill; nil = a 16% tint of `color`.
    var fill: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(12))
            .tracking(1.7)
            .textCase(.uppercase)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(color)
            .padding(.top, 1)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(fill ?? color.tint(0.16), in: RoundedRectangle(cornerRadius: Metrics.buttonRadius))
            .contentShape(RoundedRectangle(cornerRadius: Metrics.buttonRadius))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Small filled button (46 pt), used inside cards.
struct SmallFilledButtonStyle: ButtonStyle {
    var fill: Color = Palette.brand

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(12))
            .tracking(1.7)
            .textCase(.uppercase)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(.white)
            .padding(.top, 1)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(fill.opacity(configuration.isPressed ? 0.85 : 1),
                        in: RoundedRectangle(cornerRadius: Metrics.buttonRadius))
    }
}

/// Small pill button ("Shop", "Keep going", "Start"): Brandon caps, radius 7.
struct PillButtonStyle: ButtonStyle {
    var fill: Color = Palette.brand
    var ink: Color = .white
    var outline = false

    static let size: CGFloat = 10
    static let tracking: CGFloat = 1.6   // 0.16em
    /// Moves the line so the cap height sits in the middle: (capHeight − ascender − descender) / 2
    /// (descender is negative). About +0.15 pt for Brandon Bold at 10.
    static let capOffset: CGFloat = {
        guard let f = UIFont(name: "BrandonGrotesque-Bold", size: size) else { return 0 }
        return (f.capHeight - f.ascender - f.descender) / 2
    }()

    func makeBody(configuration: Configuration) -> some View {
        // Optically centered both ways (Emily, Dec 9 pm): fixed 30 pt height with the CAPS
        // centered (not the line box), and the leading edge padded by the tracking so the
        // space after the last letter doesn't push the word right.
        configuration.label
            .font(Typeface.label(Self.size))
            .tracking(Self.tracking)
            .textCase(.uppercase)
            .lineLimit(1)
            .fixedSize()
            .offset(y: Self.capOffset)
            .foregroundStyle(outline ? fill : ink)
            .padding(.leading, 13 + Self.tracking)
            .padding(.trailing, 13)
            .frame(height: 30)
            .background(outline ? .clear : fill, in: RoundedRectangle(cornerRadius: Metrics.pillRadius))
            .overlay {
                if outline { RoundedRectangle(cornerRadius: Metrics.pillRadius).strokeBorder(fill, lineWidth: 1.5) }
            }
            .opacity(configuration.isPressed ? 0.75 : 1)
            .padding(.vertical, 7)          // a 44 pt tap target around the 30 pt pill
            .contentShape(Rectangle())
    }
}

/// Small text button under the big buttons ("Undo", "Not now"): quiet gray caps, as on the
/// approved board. One style everywhere.
struct TextLinkStyle: ButtonStyle {
    var minHeight: CGFloat = 0

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(11))
            .tracking(2.2)
            .textCase(.uppercase)
            .foregroundStyle(Palette.gray)
            .frame(minHeight: max(minHeight, 32))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct SimplifiedLogo: View {
    var white = false
    var height: CGFloat = 40

    var body: some View {
        Image(white ? "SimplifiedLogoWhite" : "SimplifiedLogo")
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .accessibilityLabel("Simplified")
    }
}

struct Pineapple: View {
    var height: CGFloat = 34

    var body: some View {
        Image("Pineapple")
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .accessibilityHidden(true)
    }
}

/// Product name with a small raised ®.
struct ChallengeTitle: View {
    var size: CGFloat = 44
    var color: Color = Palette.navy

    var body: some View {
        (Text("The Simplicity Challenge")
         + Text("®").font(Typeface.display(size * 0.18)).baselineOffset(size * 0.34))   // half size, at the top right of the "e" (Emily, Dec 9)
            .font(Typeface.display(size))
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
    }
}

/// The light blue header: logo, then the date in small caps 2 pt below, scalloped edge.
struct ScallopHeader: View {
    let date: Date
    /// Scrolled down: the logo goes away and the date sits alone, centered, scallop kept
    /// (Emily, Dec 18).
    var collapsed = false

    var body: some View {
        VStack(spacing: 2) {
            if !collapsed {
                SimplifiedLogo(height: 26)
                    .transition(.opacity)
            }
            Eyebrow(date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()), color: Palette.inkSoft, size: 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, collapsed ? 4 : 14)
        .padding(.bottom, collapsed ? 8 : 12)
        .background(Palette.sky.ignoresSafeArea(edges: .top))
        .scallopedBottom(Palette.sky)
        // The bumps hang below the header; drawn on top, so scrolled tiles slide under them
        // instead of covering them (Emily's phone, Dec 18).
        .zIndex(1)
    }
}

/// Gold streak pill with a trophy. Before the first task: "Start your streak" (never a zero).
struct StreakPill: View {
    let days: Int

    var body: some View {
        Group {
            if days == 0 {
                // Same size as the streak pill, outlined in the same metallic gold (Emily, Dec 18).
                Text("START YOUR STREAK")
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .overlay(Capsule().strokeBorder(LinearGradient(colors: [Color(hex: 0xD9B860), Color(hex: 0xB8963E)],
                                                                   startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5))
            } else {
                HStack(spacing: 5) {
                    Image(systemName: "trophy.fill").font(.system(size: 9))
                    Text("\(days) DAY STREAK")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                // Metallic gold, not ivory (Emily, Dec 18).
                .background(LinearGradient(colors: [Color(hex: 0xEBD48E), Color(hex: 0xC9A24A)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing), in: Capsule())
            }
        }
        .font(Typeface.label(10))
        .tracking(1)
        .foregroundStyle(Color(hex: 0x4F3B0C))
        .lineLimit(1)
        .fixedSize()
    }
}

/// Happy Stripe confetti for celebration screens.
struct Confetti: View {
    /// The settled ring Emily approved (site story card, app icon): 12 evenly spaced dots.
    var pieces = 12
    /// Show the settled ring right away, no animation (story card image).
    var settled = false
    /// Dot size when settled (6 on screen; the story card scales it).
    var dot: CGFloat = 6
    @State private var burst = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The 12 Happy Stripe colors in rainbow order.
    private static let colors: [UInt32] = HappyStripe.hex

    // On appear, little dashes pop out from behind the check with a spring and a twirl
    // (like the confetti on the sales page), then settle into a circle of 12 dots,
    // all the same distance apart. With Reduce Motion on, the ring just appears.
    var body: some View {
        GeometryReader { geo in
            let r = min(geo.size.width, geo.size.height) / 2 * 0.84
            ZStack {
                ForEach(0..<pieces, id: \.self) { i in
                    let burst = burst || settled
                    let angle = Double(i) / Double(pieces) * 2 * .pi - .pi / 2
                    Capsule()
                        .fill(Color(hex: Self.colors[i % Self.colors.count]))
                        .frame(width: burst ? dot : dot * 2, height: burst ? dot : dot / 2)   // dash -> dot
                        .rotationEffect(.radians(burst ? angle : angle - .pi))
                        .scaleEffect(burst ? 1 : 0.3)
                        .offset(x: burst ? cos(angle) * r : 0, y: burst ? sin(angle) * r : 0)
                        .opacity(burst ? 1 : 0)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            guard !burst else { return }
            if reduceMotion {
                burst = true
            } else {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.08)) { burst = true }
            }
        }
        .accessibilityHidden(true)
    }
}

extension String {
    /// Emily's rule: never one word alone on the last line. Joins the last two words with a
    /// non-breaking space, so the last line always has at least two. A hyphen inside those two
    /// words gets an invisible word joiner after it, so "first-aid kit." can't split at the
    /// hyphen either (our fonts have no non-breaking hyphen glyph, so we don't use U+2011).
    var noWidow: String {
        let text = trimmingCharacters(in: .whitespacesAndNewlines)
        guard let space = text.range(of: " ", options: .backwards) else { return text }
        let tailStart = text[..<space.lowerBound].range(of: " ", options: .backwards)?.upperBound ?? text.startIndex
        let tail = text[tailStart...]
            .replacingOccurrences(of: " ", with: "\u{00A0}")
        // Hyphenated words never split across lines ("10-day", "15-minute"; Emily, Dec 9).
        return (String(text[..<tailStart]) + tail).replacingOccurrences(of: "-", with: "-\u{2060}")
    }
}

/// Celebration confetti: 12 Happy Stripe dashes and dots burst out from behind the check,
/// then fall and fade away, once (Emily, Dec 9: "fall and then disappear").
/// Reduce Motion: no confetti. Give it a new `.id` to play it again.
struct ConfettiBurst: View {
    @State private var out = false
    @State private var fall = false
    @State private var gone = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Positions on a 140 x 90 box (from the board), color index, dash or dot, angle.
    private static let pieces: [(x: CGFloat, y: CGFloat, color: Int, dash: Bool, angle: Double)] = [
        (14, 20, 0, true, -90), (30, 70, 1, false, 0), (22, 46, 2, true, -16), (118, 18, 5, false, 0),
        (128, 52, 7, true, 58), (110, 76, 9, false, 0), (48, 8, 10, true, -48), (92, 6, 11, false, 0),
        (40, 86, 3, true, 26), (100, 88, 8, false, 0), (6, 62, 6, true, -80), (134, 34, 4, false, 0),
    ]

    var body: some View {
        // Bigger and slower so it can be enjoyed (Emily, Dec 9): pieces 1.6x, a second ring of
        // pieces mirrored outward, a longer fall and fade.
        GeometryReader { geo in
            let sx = geo.size.width / 140, sy = geo.size.height / 90
            ZStack {
                ForEach(0..<(Self.pieces.count * 2), id: \.self) { n in
                    let i = n % Self.pieces.count
                    let outer = n >= Self.pieces.count
                    let p = Self.pieces[i]
                    let spread: CGFloat = outer ? 1.55 : 1
                    let dx = (p.x - 70) * sx * spread * (outer ? -1 : 1), dy = (p.y - 45) * sy * spread
                    let drop = 240 + CGFloat(n % 5) * 45
                    Capsule()
                        .fill(HappyStripe.all[(p.color + (outer ? 6 : 0)) % HappyStripe.all.count])
                        .frame(width: p.dash ? 13 : 8, height: p.dash ? 5 : 8)
                        .rotationEffect(.degrees(p.angle + (fall ? Double(160 + n * 23) : 0)))
                        .scaleEffect(out ? 1 : 0.3)
                        .offset(x: out ? dx * (fall ? 1.2 : 1) : 0,
                                y: out ? dy + (fall ? drop : 0) : 0)
                        .opacity(out && !gone ? 1 : 0)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .allowsHitTesting(false)
        .onAppear {
            guard !out, !reduceMotion else { return }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.62).delay(0.1)) { out = true }
            // No hold: as the burst peaks, the pieces drift down and fade, slowly.
            withAnimation(.easeIn(duration: 2.4).delay(0.45)) { fall = true }
            withAnimation(.easeIn(duration: 2.0).delay(0.9)) { gone = true }
        }
        .accessibilityHidden(true)
    }
}

/// The round back button on pushed screens.
struct BackCircleButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Palette.navy)
                .frame(width: 40, height: 40)
                .background(.white, in: Circle())
                .shadow(color: .black.opacity(0.12), radius: 0.5)
                .shadow(color: .black.opacity(0.14), radius: 6, y: 3)
        }
        .accessibilityLabel("Back")
    }
}

/// The app-icon check: white circle, navy check, a ring of 12 Happy Stripe dots.
struct IconCheck: View {
    var size: CGFloat = 90
    var ring: Color? = nil

    var body: some View {
        ZStack {
            ForEach(0..<12, id: \.self) { i in
                let angle = Double(i) / 12 * 2 * .pi - .pi / 2
                Circle()
                    .fill(i == 0 ? (ring ?? .white) : HappyStripe.all[i])
                    .frame(width: size / 15, height: size / 15)
                    .offset(x: cos(angle) * size * 0.4, y: sin(angle) * size * 0.4)
            }
            Circle().fill(.white).frame(width: size * 0.533, height: size * 0.533)
            Image(systemName: "checkmark")
                .font(.system(size: size * 0.24, weight: .bold))
                .foregroundStyle(Palette.brand)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}


/// The same header on all four tabs, under the scallop (Emily, Dec 17): the page title in
/// Butler on the left, the streak pill on the right, and a hairline under them.
struct TabHeader: View {
    let title: String
    var onStreakTap: (() -> Void)? = nil
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The pill's middle sits on the middle of the title's letters, not the middle of the
            // font's box, so every title and pill line up (Emily, Dec 18). Butler's cap height is
            // 0.704 em and its x-height 0.42 em; 0.33 em above the baseline splits the difference.
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(Typeface.display(34))
                    .foregroundStyle(Palette.navy)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if progress.data.streaksOn {
                    // Never dimmed (Emily, Dec 18): a disabled button grays its label, so the
                    // pill only stops taking taps when there's nowhere to go.
                    Button { onStreakTap?() } label: { StreakPill(days: progress.streak) }
                        .buttonStyle(.plain)
                        .allowsHitTesting(onStreakTap != nil)
                        .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + 34 * 0.33 }
                }
            }
            .frame(minHeight: 40)
            Rectangle().fill(Palette.navy.opacity(0.16)).frame(height: 1)
        }
    }
}


extension View {
    /// Shrinks the scallop header once the list scrolls (Emily, Dec 18). Two thresholds, so the
    /// header doesn't flicker as the space under it changes.
    func collapsesHeader(_ collapsed: Binding<Bool>) -> some View {
        onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, y in
            let now = collapsed.wrappedValue ? y > 4 : y > 40
            if now != collapsed.wrappedValue {
                withAnimation(.easeInOut(duration: 0.22)) { collapsed.wrappedValue = now }
            }
        }
    }
}


/// Mark it done (Emily, Dec 18): the app icon's 12 Happy Stripe dots pop out from the button
/// in a small, soft ring and fade. Reduce Motion shows nothing.
struct DotBurst: View {
    @State private var out = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let c = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            ZStack {
                ForEach(0..<12, id: \.self) { i in
                    let a = Double(i) / 12 * 2 * .pi - .pi / 2
                    Circle()
                        .fill(HappyStripe.all[i])
                        .frame(width: 6, height: 6)
                        .position(x: c.x + (out ? cos(a) * 46 : 0),
                                  y: c.y + (out ? sin(a) * 46 : 0))   // a little circle, not an oval (Emily, Dec 18)
                }
            }
            .opacity(out ? 0 : 0.6)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.75)) { out = true }
        }
    }
}
