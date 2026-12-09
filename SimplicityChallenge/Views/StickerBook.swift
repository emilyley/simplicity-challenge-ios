import SwiftUI

/// The 12 stickers in the Me sticker book (approved Dec 9). One Happy Stripe color each, in
/// rainbow order, so a full book is a rainbow. Earned automatically (see ProgressStore.refreshStickers).
enum Sticker: String, CaseIterable, Identifiable {
    case firstTask, days7, days30, days100, tasks10, pineappleDay, simplicityDay, wrapped
    case holiday, spring, summer, school

    var id: String { rawValue }

    /// The pack sticker for a challenge id in tasks.json.
    static func forPack(_ id: String) -> Sticker? {
        switch id {
        case "holiday": return .holiday
        case "spring": return .spring
        case "summer": return .summer
        case "school": return .school
        default: return nil
        }
    }

    var color: Color { HappyStripe.all[Self.allCases.firstIndex(of: self) ?? 0] }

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
        case .holiday: return "Holiday Prep"
        case .spring: return "Spring Cleaning"
        case .summer: return "Summer Prep"
        case .school: return "Back to School"
        }
    }

    /// Fun-day stickers show "?" until earned: people discover them on the day.
    var isSecret: Bool { self == .pineappleDay || self == .simplicityDay }

    var accessibilityHint: String {
        switch self {
        case .firstTask: return "Mark your first task done."
        case .days7, .days30, .days100: return "A streak of \(label)."
        case .tasks10: return "Ten tasks done."
        case .pineappleDay, .simplicityDay: return "A secret fun-day sticker."
        case .wrapped: return "Open your year in review on December 31."
        default: return "Finish all 10 days of \(label)."
        }
    }
}

/// One sticker: a flat circle with a white icon. Earned = white die-cut ring and a soft
/// shadow. Not yet = flat gray. Secret = "?".
struct StickerView: View {
    let sticker: Sticker
    var earned: Bool
    var size: CGFloat = 69

    var body: some View {
        ZStack {
            Circle().fill(earned ? sticker.color : Color(hexString: "EEF1F5"))
            icon.foregroundStyle(earned ? Color.white : Color(hexString: "C9CFD8"))
        }
        .frame(width: size, height: size)
        .background {
            if earned {
                Circle().fill(.white).padding(-3)
                    .shadow(color: Color(red: 20/255, green: 40/255, blue: 70/255).opacity(0.10), radius: 3, y: 2)
                    .shadow(color: Color(red: 20/255, green: 40/255, blue: 70/255).opacity(0.12), radius: 7, y: 4)
            }
        }
    }

    @ViewBuilder private var icon: some View {
        let s = size / 69
        if sticker.isSecret && !earned {
            number("?", 22 * s)
        } else {
            switch sticker {
            case .firstTask:
                Image(systemName: "checkmark").font(.system(size: 22 * s, weight: .heavy))
            case .days7: number("7", 22 * s)
            case .days30: number("30", 22 * s)
            case .days100: number("100", 22 * s)
            case .tasks10: number("10", 22 * s)
            case .pineappleDay:
                Image("Pineapple").resizable().renderingMode(.template).scaledToFit().frame(height: 36 * s)
            case .simplicityDay:
                FlagShape().frame(width: 20 * s * 17 / 22.4, height: 20 * s)
            case .wrapped:
                Text("2027").font(Typeface.label(11 * s)).tracking(0.9 * s)
            case .holiday, .spring, .summer, .school:
                Image(systemName: "star.fill").font(.system(size: 22 * s))
            }
        }
    }

    private func number(_ text: String, _ size: CGFloat) -> some View {
        Text(text).font(Typeface.label(size)).tracking(size * 0.02).padding(.top, size * 0.08)
    }
}

/// The 4 x 3 sticker grid on Me.
struct StickerGrid: View {
    @Environment(ProgressStore.self) private var progress
    /// Tapping a pack sticker opens that pack on Challenges.
    var onTapPack: ((String) -> Void)? = nil

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 14) {
            ForEach(Sticker.allCases) { sticker in
                let earned = progress.hasSticker(sticker)
                VStack(spacing: 15) {
                    StickerView(sticker: sticker, earned: earned)
                    Text(sticker.label.uppercased())
                        .font(Typeface.label(8.5))
                        .tracking(0.85)
                        .foregroundStyle(Palette.navy)
                        .multilineTextAlignment(.center)
                        .lineSpacing(1)
                        .frame(height: 22, alignment: .top)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(sticker.isSecret && !earned ? "Secret sticker" : sticker.label)
                .accessibilityValue(earned ? "Earned" : sticker.accessibilityHint)
                .onTapGesture {
                    if let id = packID(sticker) { onTapPack?(id) }
                }
            }
        }
    }

    private func packID(_ s: Sticker) -> String? {
        switch s {
        case .holiday: return "holiday"
        case .spring: return "spring"
        case .summer: return "summer"
        case .school: return "school"
        default: return nil
        }
    }
}
