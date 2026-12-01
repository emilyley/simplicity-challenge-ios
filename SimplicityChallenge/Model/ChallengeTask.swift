import Foundation

/// One day's task, as stored in tasks.json.
/// Short JSON keys match the prototype's file: t, m, why, s, x, p, theme, orig, week.
struct ChallengeTask: Decodable, Hashable {
    let title: String
    let minutes: Int
    let why: String?
    let steps: [String]
    /// Optional product upgrade ("Totally skippable").
    let upgrade: String?
    /// "Give yourself permission..." line (stored without the lead-in).
    let permission: String?
    let theme: String?
    /// True for tasks from the original Instagram challenges.
    let isOriginal: Bool
    let week: Int?

    enum CodingKeys: String, CodingKey {
        case title = "t"
        case minutes = "m"
        case why
        case steps = "s"
        case upgrade = "x"
        case permission = "p"
        case theme
        case isOriginal = "orig"
        case week
    }

    init(title: String, minutes: Int, why: String? = nil, steps: [String], upgrade: String? = nil,
         permission: String? = nil, theme: String? = nil, isOriginal: Bool = false, week: Int? = nil) {
        self.title = title
        self.minutes = minutes
        self.why = why
        self.steps = steps
        self.upgrade = upgrade
        self.permission = permission
        self.theme = theme
        self.isOriginal = isOriginal
        self.week = week
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = try c.decode(String.self, forKey: .title)
        minutes = try c.decodeIfPresent(Int.self, forKey: .minutes) ?? 15
        why = Self.clean(try c.decodeIfPresent(String.self, forKey: .why))
        let rawSteps = try c.decodeIfPresent([String?].self, forKey: .steps) ?? []
        steps = rawSteps.compactMap { Self.clean($0) }
        upgrade = Self.clean(try c.decodeIfPresent(String.self, forKey: .upgrade))
        permission = Self.clean(try c.decodeIfPresent(String.self, forKey: .permission))
        theme = Self.clean(try c.decodeIfPresent(String.self, forKey: .theme))
        isOriginal = try c.decodeIfPresent(Bool.self, forKey: .isOriginal) ?? false
        week = try c.decodeIfPresent(Int.self, forKey: .week)
    }

    private static func clean(_ s: String?) -> String? {
        guard let s = s?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else { return nil }
        return s
    }

    static let placeholder = ChallengeTask(
        title: "Clear one kitchen counter",
        minutes: 10,
        why: "The counter you see first sets the tone for the whole kitchen.",
        steps: ["Take everything off one counter.", "Wipe it down.", "Put back only what you use every day."],
        permission: "to let a bare counter stay bare."
    )
}

enum Season: String, CaseIterable, Identifiable, Codable {
    case winter, spring, summer, fall

    var id: String { rawValue }

    var name: String {
        switch self {
        case .winter: "Winter"
        case .spring: "Spring"
        case .summer: "Summer"
        case .fall: "Fall"
        }
    }

    var theme: String {
        switch self {
        case .winter: "Fresh Start"
        case .spring: "Lighten Up"
        case .summer: "Easy Days"
        case .fall: "Back to Rhythm"
        }
    }

    var months: String {
        switch self {
        case .winter: "Dec – Feb"
        case .spring: "Mar – May"
        case .summer: "Jun – Aug"
        case .fall: "Sep – Nov"
        }
    }

    /// Copy from the marketing site's season cards.
    var blurb: String {
        switch self {
        case .winter: "Our Holiday challenge in December, then The Original Simplicity Challenge®, all 31 days, in January."
        case .spring: "Closets, windows and gatherings, with our Spring challenge to close out May."
        case .summer: "Small systems for long, sunny days, plus our Back-to-School challenge in August."
        case .fall: "Gentle routines that carry your family all the way to Thanksgiving."
        }
    }

    var startMonth: Int {
        switch self {
        case .winter: 12
        case .spring: 3
        case .summer: 6
        case .fall: 9
        }
    }

    var next: Season {
        switch self {
        case .winter: .spring
        case .spring: .summer
        case .summer: .fall
        case .fall: .winter
        }
    }
}

/// The four classic challenges, for the "daily all year + challenge drops" option.
/// Dates line up with where these challenges already sit in tasks.json.
struct ChallengeDrop: Identifiable, Hashable {
    let id: String
    let name: String
    let shortName: String
    let month: Int
    let day: Int
    let length: Int
    let blurb: String

    static let all: [ChallengeDrop] = [
        ChallengeDrop(id: "original", name: "The Original Simplicity Challenge®", shortName: "The Original",
                      month: 1, day: 1, length: 31,
                      blurb: "The one that started it all. 31 days, every January since 2016."),
        ChallengeDrop(id: "spring", name: "The Spring Challenge", shortName: "Spring Challenge",
                      month: 5, day: 25, length: 7,
                      blurb: "One week to close out May and open up the house."),
        ChallengeDrop(id: "school", name: "The Back-to-School Challenge", shortName: "Back-to-School",
                      month: 8, day: 3, length: 14,
                      blurb: "Two weeks to get the whole family ready for fall."),
        ChallengeDrop(id: "holiday", name: "The Holiday Challenge", shortName: "Holiday Challenge",
                      month: 12, day: 1, length: 14,
                      blurb: "Two weeks to simplify the season before it gets busy.")
    ]
}
