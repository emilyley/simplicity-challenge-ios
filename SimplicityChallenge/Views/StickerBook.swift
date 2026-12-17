import SwiftUI

/// The 14 gold stars on Me (stickers until Dec 15). One Happy Stripe star each, in
/// rainbow order, so a full set is a rainbow. Earned automatically (see ProgressStore.refreshStickers).
enum Sticker: String, CaseIterable, Identifiable {
    case firstTask, days7, days30, days100, tasks10, pineappleDay, simplicityDay, wrapped
    // Every Bonus Round earns one, anytime rounds first, then the seasons (Emily, Dec 15).
    case sprint, car, spring, summer, school, holiday

    var id: String { rawValue }

    /// The pack sticker for a challenge id in tasks.json.
    static func forPack(_ id: String) -> Sticker? {
        switch id {
        case "sprint": return .sprint
        case "car": return .car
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
        case .holiday, .spring, .summer, .school, .sprint, .car: return "Finish all 10 tasks of \(label)."
        }
    }

    var packID: String? {
        switch self {
        case .sprint: return "sprint"
        case .car: return "car"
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

    /// A round sticker in its Happy Stripe color with a small metallic gold star in the middle,
    /// like the gold stars on straight-A homework (Emily, Dec 15). Earned: solid color circle,
    /// white die-cut ring, foil star. Not yet: the same color, very transparent, with a
    /// faded star, so you can see what's coming.
    var body: some View {
        ZStack {
            Circle()
                .fill(sticker.color.opacity(earned ? 1 : 0.22))
                .overlay(Circle().strokeBorder(.white, lineWidth: size * 0.05))
                .shadow(color: .black.opacity(earned ? 0.12 : 0), radius: 3, y: 1)
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.42))
                .foregroundStyle(Self.foil)
                .overlay {
                    Image(systemName: "star.fill")
                        .font(.system(size: size * 0.42))
                        .foregroundStyle(LinearGradient(
                            colors: [.white.opacity(0.6), .white.opacity(0), .white.opacity(0)],
                            startPoint: .topLeading, endPoint: .center))
                }
                .opacity(earned ? 1 : 0.45)
        }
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

/// The 4-across gold star grid on Me (14 stars). Tapping a sticker shows how to earn it.
struct StickerGrid: View {
    @Environment(ProgressStore.self) private var progress
    var selected: Sticker? = nil
    var onTap: (Sticker) -> Void = { _ in }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 14) {
            ForEach(Sticker.allCases) { sticker in
                let earned = progress.hasSticker(sticker)
                Button { onTap(sticker) } label: {
                    VStack(spacing: 15) {
                        StickerView(sticker: sticker, earned: earned)
                            .scaleEffect(selected == sticker ? 1.08 : 1)
                        Text(sticker.label.uppercased())
                            .font(Typeface.label(8.5))
                            .tracking(0.85)
                            .foregroundStyle(Palette.navy)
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
