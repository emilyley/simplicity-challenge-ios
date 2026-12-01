import SwiftUI
import CoreText

/// Colors from the marketing site (one blue family + green only for "done").
/// Never add the ivory #F7F0E8.
enum Palette {
    static let navy = Color(hex: 0x375173)
    static let navyDeep = Color(hex: 0x2A3F5C)
    static let cobalt = Color(hex: 0x3F6FB6)
    static let french = Color(hex: 0x6D8CB0)
    static let carolina = Color(hex: 0xB8CAE8)
    static let sky = Color(hex: 0xE4ECF7)        // site "sky ground"
    static let skyMid = Color(hex: 0xCFDCEF)
    static let paper = Color(hex: 0xF6F8FB)      // task card
    static let inkSoft = Color(hex: 0x4D6283)
    static let gray = Color(hex: 0x7B818B)
    static let onNavySoft = Color(hex: 0xDFE7F3)
    static let rule = Color(hex: 0x375173).opacity(0.16)
    static let gold = Color(hex: 0xB8963E)

    // Green means "done". Use it for nothing else.
    static let done = Color(hex: 0x5F8F6B)
    static let doneSoft = Color(hex: 0xE3EDE4)
    static let doneDeep = Color(hex: 0x3F6B4C)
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

/// Small spaced-out uppercase label, like "HOW IT WORKS" on the site.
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

/// Fine vertical pinstripes, as on the task card in the site's phone.
struct Pinstripes: View {
    var color: Color = Palette.cobalt
    var line: CGFloat = 3
    var gap: CGFloat = 3

    var body: some View {
        Canvas { context, size in
            var x: CGFloat = 0
            while x < size.width {
                context.fill(Path(CGRect(x: x, y: 0, width: line, height: size.height)), with: .color(color))
                x += line + gap
            }
        }
        .accessibilityHidden(true)
    }
}

/// A row of half circles hanging below an edge (the site's scallops).
struct ScallopEdge: Shape {
    var radius: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let diameter = radius * 2
        var x = rect.minX
        while x < rect.maxX {
            path.addEllipse(in: CGRect(x: x, y: rect.minY - radius, width: diameter, height: diameter))
            x += diameter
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

struct Chip: View {
    let text: String
    var fill: Color = .white
    var stroke: Color = Palette.rule

    init(_ text: String, fill: Color = .white, stroke: Color = Palette.rule) {
        self.text = text
        self.fill = fill
        self.stroke = stroke
    }

    var body: some View {
        Text(text.uppercased())
            .font(Typeface.label(10))
            .tracking(1.4)
            .foregroundStyle(Palette.navy)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(fill, in: Capsule())
            .overlay(Capsule().stroke(stroke, lineWidth: 1))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var fill: Color = Palette.navy

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(13))
            .tracking(2.6)
            .textCase(.uppercase)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(fill.opacity(configuration.isPressed ? 0.85 : 1), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct OutlineButtonStyle: ButtonStyle {
    var color: Color = Palette.navy

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typeface.label(13))
            .tracking(2.6)
            .textCase(.uppercase)
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .overlay(Capsule().stroke(color, lineWidth: 1.5))
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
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

/// The "Viral on Instagram · 10 years running" badge from the site hero.
struct ViralBadge: View {
    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Palette.gold)
                .frame(width: 7, height: 7)
                .background(Circle().fill(Palette.gold.opacity(0.3)).frame(width: 15, height: 15))
            Text("VIRAL ON INSTAGRAM · 10 YEARS RUNNING")
                .font(Typeface.label(11))
                .tracking(2)
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(Palette.navy, in: RoundedRectangle(cornerRadius: 3))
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
