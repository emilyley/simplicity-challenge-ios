import SwiftUI

/// The 20 gold stars on Me (stickers until Dec 15). One Happy Stripe star each, in
/// rainbow order, so a full set is a rainbow. Earned automatically (see ProgressStore.refreshStickers).
enum Sticker: String, CaseIterable, Identifiable {
    case firstTask, days7, days30, days100, tasks10, pineappleDay, simplicityDay, wrapped
    // Every Bonus Round earns one, anytime rounds first, then the seasons (Emily, Dec 15).
    case sprint, car, room, desk, bag, phone, closet, pantry, spring, summer, school, holiday

    var id: String { rawValue }

    /// The pack sticker for a challenge id in tasks.json.
    static func forPack(_ id: String) -> Sticker? {
        switch id {
        case "sprint": return .sprint
        case "car": return .car
        case "room": return .room
        case "desk": return .desk
        case "bag": return .bag
        case "phone": return .phone
        case "closet": return .closet
        case "pantry": return .pantry
        case "holiday": return .holiday
        case "spring": return .spring
        case "summer": return .summer
        case "school": return .school
        default: return nil
        }
    }

    /// Each sticker's circle color: the 12 official Happy Stripe colors (not the deepened
    /// task-card colors), in rainbow order navy to fuchsia, every color once before it repeats;
    /// stars 13 and 14 start the next rainbow.
    var color: Color {
        HappyStripe.all[(Self.allCases.firstIndex(of: self) ?? 0) % HappyStripe.all.count]
    }

    /// The star's color for its name: the Happy Stripe color, the pale ones a touch deeper so
    /// the small letters read on white.
    var textColor: Color {
        let deeper: [UInt32: UInt32] = [0x94CBE9: 0x709AB1, 0x6AC9C9: 0x55A1A1, 0x2BB673: 0x27A96A, 0xA2CF5F: 0x7DA049,
                                         0xFED318: 0xB09210, 0xF8C0D9: 0xB1899B, 0xF49CC3: 0xC87F9F]
        let hex = HappyStripe.hex[(Self.allCases.firstIndex(of: self) ?? 0) % HappyStripe.hex.count]
        return Color(hex: deeper[hex] ?? hex)
    }

    var label: String {
        switch self {
        case .firstTask: return "First task"
        case .days7: return "7 days"
        case .days30: return "30 days"
        case .days100: return "100 days"
        case .tasks10: return "10 tasks"
        case .pineappleDay: return "Pineapple Day"
        case .simplicityDay: return "Simplicity Day"
        case .wrapped: return "Wrapped"
        case .sprint: return "1-Hour Sprint"
        case .car: return "Car Reset"
        case .room: return "Your Room"
        case .desk: return "Your Desk"
        case .bag: return "Your Bag"
        case .phone: return "Your Phone"
        case .closet: return "Your Closet"
        case .pantry: return "Your Pantry"
        case .holiday: return "Holiday Prep"
        case .spring: return "Spring Cleaning"
        case .summer: return "Summer Prep"
        case .school: return "Back to School"
        }
    }

    /// Fun-day stickers show "?" until earned: people discover them on the day.
    var isSecret: Bool { self == .pineappleDay || self == .simplicityDay }

    /// Shown when a sticker is tapped (Emily, Dec 9: tell people how to earn each one).
    func howToEarn(earned: Bool) -> String {
        switch self {
        case .firstTask: return "Check off your very first task."
        case .days7, .days30, .days100:
            let n = self == .days7 ? 7 : self == .days30 ? 30 : 100
            return "Check something off \(n) days in a row. Paused days never break your streak."
        case .tasks10: return "Check off 10 tasks in all."
        case .pineappleDay:
            return earned ? "You did the fun task on National Pineapple Day, June 27."
                          : "A secret gold star. It shows up on a fun day, so keep checking in."
        case .simplicityDay:
            return earned ? "You did the fun task on National Simplicity Day, July 12."
                          : "A secret gold star. It shows up on a fun day, so keep checking in."
        case .wrapped: return "Coming December 31: your year, wrapped."
        case .holiday, .spring, .summer, .school, .sprint, .car, .room, .desk, .bag, .phone, .closet, .pantry:
            return "Finish all 10 tasks of \(label)."
        }
    }

    var packID: String? {
        switch self {
        case .sprint: return "sprint"
        case .car: return "car"
        case .room: return "room"
        case .desk: return "desk"
        case .bag: return "bag"
        case .phone: return "phone"
        case .closet: return "closet"
        case .pantry: return "pantry"
        case .holiday: return "holiday"
        case .spring: return "spring"
        case .summer: return "summer"
        case .school: return "school"
        default: return nil
        }
    }

    var accessibilityHint: String { howToEarn(earned: false) }
}

struct StickerView: View {
    let sticker: Sticker
    var earned: Bool
    var size: CGFloat = 69

    /// A real gold star, not a circle (Emily, Dec 18): foil star with a white die-cut edge.
    /// The rainbow lives in the star's name underneath. Not yet: a pale gray star.
    var body: some View {
        ZStack {
            StarShape()
                .stroke(.white, style: StrokeStyle(lineWidth: size * 0.09, lineJoin: .round))
                .shadow(color: .black.opacity(earned ? 0.14 : 0), radius: 1.5, y: 1)
            StarShape()
                .fill(earned ? AnyShapeStyle(Self.foil) : AnyShapeStyle(Color(hex: 0xE6E9EE)))
                .overlay {
                    if earned {
                        StarShape().fill(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0), .white.opacity(0)],
                                                        startPoint: .topLeading, endPoint: .center))
                    }
                }
        }
        .padding(size * 0.08)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    /// Metallic gold: light and deep golds banded on a diagonal, like foil catching light.
    static let foil = LinearGradient(
        stops: [
            .init(color: Color(hex: 0xF7DE8A), location: 0.0),
            .init(color: Color(hex: 0xD9A92E), location: 0.28),
            .init(color: Color(hex: 0xFCEBA6), location: 0.5),
            .init(color: Color(hex: 0xB8862A), location: 0.74),
            .init(color: Color(hex: 0xE8C25A), location: 1.0),
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing)
}

/// The 5-across gold star grid on Me (20 stars). Tapping a sticker shows how to earn it.
struct StickerGrid: View {
    @Environment(ProgressStore.self) private var progress
    var selected: Sticker? = nil
    var onTap: (Sticker) -> Void = { _ in }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 5), spacing: 14) {
            ForEach(Sticker.allCases) { sticker in
                let earned = progress.hasSticker(sticker)
                Button { onTap(sticker) } label: {
                    VStack(spacing: 10) {
                        StickerView(sticker: sticker, earned: earned, size: 58)
                            .scaleEffect(selected == sticker ? 1.08 : 1)
                        Text(sticker.label.uppercased())
                            .font(Typeface.label(8.5))
                            .tracking(0.85)
                            // The name wears the star's Happy Stripe color (Emily, Dec 18).
                            .foregroundStyle(earned ? sticker.textColor : Color(hex: 0x8994A3))
                            .multilineTextAlignment(.center)
                            .lineSpacing(1)
                            // Two lines when needed ("Spring / Cleaning"), shrinking a touch on
                            // narrower phones rather than cutting a word (Dec 9, 18 Pro).
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(minHeight: 24, alignment: .top)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(sticker.isSecret && !earned ? "Secret gold star" : sticker.label)
                .accessibilityValue(earned ? "Earned" : sticker.accessibilityHint)
                .accessibilityAddTraits(.isButton)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: selected)
    }
}


/// The banner that slides down when a gold star is earned (Emily, Dec 17): navy, the star,
/// "You earned a gold star!" and its name. Tap to open Me.
struct GoldStarBanner: View {
    let sticker: Sticker
    var onTap: () -> Void
    /// Swipe it up (or sideways) to put it away (Emily, Dec 17).
    var onDismiss: () -> Void = {}
    @State private var drag: CGSize = .zero

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                StickerView(sticker: sticker, earned: true, size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text("You earned a gold star!")
                        .font(Typeface.label(11))
                        .tracking(1.4)
                        .textCase(.uppercase)
                        .foregroundStyle(Palette.goldLight)
                    Text(sticker.label)
                        .font(Typeface.body(16))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Palette.brand, in: RoundedRectangle(cornerRadius: 14))   // off-card navy #14466C
        }
        .buttonStyle(.plain)
        .offset(x: drag.width, y: min(0, drag.height))
        .simultaneousGesture(
            DragGesture(minimumDistance: 8)
                .onChanged { drag = $0.translation }
                .onEnded { value in
                    if value.translation.height < -24 || abs(value.translation.width) > 80 { onDismiss() }
                    else { withAnimation(.spring(duration: 0.3)) { drag = .zero } }
                }
        )
        .padding(.horizontal, Metrics.margin)
        .padding(.top, 6)
        .sensoryFeedback(.success, trigger: sticker)
        .accessibilityLabel("You earned a gold star: \(sticker.label). Double-tap to see your stars.")
    }
}


/// A five-point gold star with softly rounded points, the same star on every screen (Dec 18).
struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        // Drawn on a 24 x 24 box, then scaled to fit.
        let raw: [(CGFloat, CGFloat)] = [(12, 1.6), (15, 8), (22, 8.9), (16.8, 13.7), (18.2, 20.6),
                                         (12, 17.2), (5.8, 20.6), (7.2, 13.7), (2, 8.9), (9, 8)]
        let pts = raw.map { CGPoint(x: $0.0, y: $0.1) }
        let s = min(rect.width, rect.height) / 22
        let ox = rect.midX - 12 * s, oy = rect.midY - 11.2 * s
        var p = Path()
        for (i, pt) in pts.enumerated() {
            let q = CGPoint(x: ox + pt.x * s, y: oy + pt.y * s)
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        p.closeSubpath()
        return p
    }
}
