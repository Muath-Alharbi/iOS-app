import Foundation

/// One step in the customizable night routine.
struct RoutineStep: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var detail: String
    /// Minutes before bedtime. 0 means "at bedtime".
    var minutesBefore: Int
    var symbol: String
    var isEnabled: Bool

    static let defaults: [RoutineStep] = [
        RoutineStep(id: "screens-off", title: "Stop stimulating entertainment",
                    detail: "Switch to something calm: dim lights, quiet music, stretching, or a paper book.",
                    minutesBefore: 60, symbol: "play.slash", isEnabled: true),
        RoutineStep(id: "phone-away", title: "Put the phone away",
                    detail: "Charge it outside the bedroom if you can, or across the room. Set your alarm first.",
                    minutesBefore: 30, symbol: "iphone.slash", isEnabled: true),
        RoutineStep(id: "prepare", title: "Hygiene and preparation",
                    detail: "Brush your teeth, wash up, set out tomorrow's clothes. A consistent sequence becomes a sleep cue.",
                    minutesBefore: 15, symbol: "drop", isEnabled: true),
        RoutineStep(id: "bedtime", title: "Bedtime",
                    detail: "Lights down. Open the calm sleep screen and let your breathing slow.",
                    minutesBefore: 0, symbol: "moon.stars", isEnabled: true),
    ]

    static func custom(title: String, minutesBefore: Int) -> RoutineStep {
        RoutineStep(id: UUID().uuidString, title: title, detail: "", minutesBefore: minutesBefore, symbol: "sparkle", isEnabled: true)
    }
}

/// An item in the daily checklist on the Home dashboard.
struct ChecklistItem: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var symbol: String
    var isEnabled: Bool

    static let defaults: [ChecklistItem] = [
        ChecklistItem(id: "intention", title: "Set an intention for the day", symbol: "sun.max", isEnabled: true),
        ChecklistItem(id: "movement", title: "Move for 20 minutes", symbol: "figure.walk", isEnabled: true),
        ChecklistItem(id: "connect", title: "Connect with someone", symbol: "person.2", isEnabled: true),
        ChecklistItem(id: "plans", title: "Review my If–Then plans", symbol: "arrow.branch", isEnabled: true),
        ChecklistItem(id: "phone-outside", title: "Phone charges outside the bedroom", symbol: "bolt.horizontal", isEnabled: true),
    ]

    static func custom(title: String) -> ChecklistItem {
        ChecklistItem(id: UUID().uuidString, title: title, symbol: "checkmark.circle", isEnabled: true)
    }
}

enum AppearancePreference: String, CaseIterable, Codable, Identifiable, Sendable {
    case dark
    case system
    case light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dark: "Dark"
        case .system: "System"
        case .light: "Light"
        }
    }
}

enum LockGracePeriod: Int, CaseIterable, Codable, Identifiable, Sendable {
    case immediately = 0
    case oneMinute = 60
    case fiveMinutes = 300

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .immediately: "Immediately"
        case .oneMinute: "After 1 minute"
        case .fiveMinutes: "After 5 minutes"
        }
    }
}

/// Everything the notification scheduler needs, as a Sendable value.
struct ReminderPlan: Equatable, Sendable {
    var checkInEnabled: Bool
    var checkInMinutes: Int
    var nightEnabled: Bool
    var bedtimeMinutes: Int
    var steps: [RoutineStep]
}

/// Minutes-from-midnight helpers.
enum ClockTime {
    static func components(fromMinutes minutes: Int) -> DateComponents {
        let normalized = ((minutes % 1440) + 1440) % 1440
        return DateComponents(hour: normalized / 60, minute: normalized % 60)
    }

    static func date(fromMinutes minutes: Int, on day: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: day)
        return calendar.date(byAdding: .minute, value: minutes, to: start) ?? start
    }

    static func minutes(from date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}
