import SwiftUI
import CoreText

/// Brand colors. One blue family, plus the 2027 palette for daily colors and challenges.
/// Never add the ivory #F7F0E8.
enum Palette {
    static let navy = Color(hex: 0x375173)
    static let cobalt = Color(hex: 0x3F6FB6)
    static let french = Color(hex: 0x6D8CB0)      // small labels
    static let carolina = Color(hex: 0xB8CAE8)
    static let sky = Color(hex: 0xE4ECF7)         // headers and scallops
    static let paper = Color(hex: 0xF6F8FB)       // task card
    static let inkSoft = Color(hex: 0x4D6283)
    static let gray = Color(hex: 0x7B818B)
    static let rule = Color(hex: 0x375173).opacity(0.16)
    static let gold = Color(hex: 0xB8963E)        // eyebrow over a big headline only

    // Green means "done" (checks, streak pill).
    static let done = Color(hex: 0x5F8F6B)
    static let doneSoft = Color(hex: 0xE3EDE4)
    static let doneDeep = Color(hex: 0x3F6B4C)
}

/// Each day's task wears one color, only on its ribbon and "Mark it done".
/// Seven colors from the 2027 palette rotate through the week.
enum DayColor {
    static let all: [Color] = [
        Color(hex: 0xA33F63),   // raspberry
        Color(hex: 0x14796B),   // emerald
        Color(hex: 0x3F658C),   // chambray
        Color(hex: 0xB8457A),   // rose
        Color(hex: 0x6E6414),   // citron
        Color(hex: 0x64598E),   // lavender
        Color(hex: 0x022857)    // navy
    ]

    /// `index` is the day of the year (Jan 1 = 1), so each date keeps its color.
    static func color(for index: Int) -> Color {
        all[((index % all.count) + all.count) % all.count]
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
}

/// Layout numbers shared by every screen, so screens stay uniform.
enum Metrics {
    static let margin: CGFloat = 20
    static let heroTitle: CGFloat = 34
    static let pageTitle: CGFloat = 38
    static let buttonGap: CGFloat = 10
}

/// Butler (display), Brandon Grotesque (labels), Brandon Text (body), Caveat (hand notes).
enum Typeface {
    static func display(_ size: CGFloat, regular: Bool = false) -> Font {
        .custom(regular ? "Butler" : "Butler-Light", size: size, relativeTo: .title)
    }
    static func label(_ size: CGFloat = 11) -> Font {
        .custom("BrandonGrotesque-Bold", size: size, relativeTo: .caption)
    }
    static func body(_ size: CGFloat = 17, medium: Bool = false) -> Font {
        .custom(medium ? "BrandonText-Medium" : "BrandonText-Regular", size: size, relativeTo: .body)
    }
    static func hand(_ size: CGFloat = 26) -> Font {
        .custom("Caveat-Medium", size: size, relativeTo: .title3)
    }
    static func permission(_ size: CGFloat = 16) -> Font {
        .custom("Georgia-Italic", size: size, relativeTo: .body)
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

/// Fine vertical stripes. Every line and every gap is exactly the same width,
/// snapped to whole device pixels.
struct Stripes: View {
    var color: Color
    var line: CGFloat = 2
    var gap: CGFloat = 2
    @Environment(\.displayScale) private var scale

    var body: some View {
        Canvas { context, size in
            let px = 1 / scale
            let l = max(px, (line * scale).rounded() / scale)
            let g = max(px, (gap * scale).rounded() / scale)
            var x: CGFloat = 0
            while x < size.width {
                context.fill(Path(CGRect(x: x, y: 0, width: l, height: size.height)), with: .color(color))
                x += l + g
            }
        }
        .accessibilityHidden(true)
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
    }
}

/// Main button: 53pt tall.
struct PrimaryButtonStyle: ButtonStyle {
    var fill: Color = Palette.navy

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(13))
            .tracking(2.6)
            .textCase(.uppercase)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 53)
            .background(fill.opacity(configuration.isPressed ? 0.85 : 1), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Secondary button: navy outline, 45pt tall.
struct OutlineButtonStyle: ButtonStyle {
    var color: Color = Palette.navy

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(12))
            .tracking(2.2)
            .textCase(.uppercase)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, minHeight: 45)
            .overlay(Capsule().stroke(color, lineWidth: 1.5))
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Small filled button (45pt), used inside cards ("Do it now").
struct SmallFilledButtonStyle: ButtonStyle {
    var fill: Color = Palette.navy

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(12))
            .tracking(2.2)
            .textCase(.uppercase)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 45)
            .background(fill.opacity(configuration.isPressed ? 0.85 : 1), in: Capsule())
    }
}

/// Small text button under the big buttons ("Undo", "Not now"): plain words in Brandon
/// Text Medium, no wide letter spacing (Emily, Dec 8). One style everywhere.
struct TextLinkStyle: ButtonStyle {
    var minHeight: CGFloat = 0

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.body(15, medium: true))
            .foregroundStyle(Palette.navy)
            .frame(minHeight: minHeight)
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
         + Text("®").font(Typeface.display(size * 0.36)).baselineOffset(size * 0.45))
            .font(Typeface.display(size))
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
    }
}

/// The light blue header on Today: logo and date, with a scalloped edge.
struct ScallopHeader: View {
    let date: Date

    var body: some View {
        VStack(spacing: 6) {
            SimplifiedLogo(height: 26)
            // Sentence case, regular weight, so it never blends with the logo or the caps label below.
            Text(date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(Typeface.body(14))
                .foregroundStyle(Palette.inkSoft)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
        .padding(.bottom, 18)
        .background(Palette.sky.ignoresSafeArea(edges: .top))
        .scallopedBottom(Palette.sky)
    }
}

/// Green streak pill. Before the first task: "Start your streak" (never a zero).
struct StreakPill: View {
    let days: Int

    var body: some View {
        Group {
            if days == 0 {
                Text("START YOUR STREAK")
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .overlay(Capsule().stroke(Palette.done, lineWidth: 1))
            } else {
                Text("♥ \(days) DAY STREAK")
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Palette.doneSoft, in: Capsule())
            }
        }
        .font(Typeface.label(10))
        .tracking(1)
        .foregroundStyle(Palette.doneDeep)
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

    /// Happy Stripe order: navy, blues, aqua, green, lime, yellow, blush, pinks, magenta.
    private static let colors: [UInt32] = [0x1E3F6E, 0x5B8BD0, 0x8ED3D0, 0x5FB38A, 0xC9DB6B, 0xF2D35B, 0xF4B9C8, 0xE46A9A, 0xC2336F]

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
            .replacingOccurrences(of: "-", with: "-\u{2060}")
        return String(text[..<tailStart]) + tail
    }
}
