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

    /// Rainbow order, except challenge stickers wear their pack's cover color, the same as
    /// on the Bonus tab (Emily, Dec 9; repeats are fine as more packs arrive).
    var color: Color {
        switch self {
        case .holiday: return Color(hex: 0xF077AD)
        case .spring: return Color(hex: 0x7EAF35)
        case .summer: return Color(hex: 0x3E9FD6)
        case .school: return Color(hex: 0x1280BC)
        // The deepened day colors, in rainbow order (Emily, Dec 9 pm).
        default: return DayColor.all[(Self.allCases.firstIndex(of: self) ?? 0) % DayColor.all.count]
        }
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
        case .holiday, .spring, .summer, .school: return "Finish all 10 days of \(label)."
        }
    }

    var packID: String? {
        switch self {
        case .holiday: return "holiday"
        case .spring: return "spring"
        case .summer: return "summer"
        case .school: return "school"
        default: return nil
        }
    }

    var accessibilityHint: String { howToEarn(earned: false) }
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
        // A small gold star on every earned sticker: they're your gold stars (Emily, Dec 15).
        .overlay(alignment: .topTrailing) {
            if earned {
                ZStack {
                    Image(systemName: "star.fill")
                        .font(.system(size: size * 0.30))
                        .foregroundStyle(.white)
                    Image(systemName: "star.fill")
                        .font(.system(size: size * 0.22))
                        .foregroundStyle(Color(hex: 0xC9A24A))
                }
                .offset(x: size * 0.04, y: -size * 0.04)
                .accessibilityHidden(true)
            }
        }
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

/// The 4 x 3 sticker grid on Me. Tapping a sticker shows how to earn it.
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
