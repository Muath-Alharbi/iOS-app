import Foundation

/// A fixed, locale-independent calendar so tests behave the same on every machine.
enum TestCalendar {
    static func make() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        calendar.firstWeekday = 1
        return calendar
    }

    /// Wednesday 2025-03-12, 12:00 UTC, used as "now".
    static func now(calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: 2025, month: 3, day: 12, hour: 12))!
    }

    /// Start of the day `offset` days from `now`.
    static func day(_ offset: Int, calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: now(calendar: calendar))
        return calendar.date(byAdding: .day, value: offset, to: today)!
    }

    static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0, calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// A timestamp on day `offset` at the given hour.
    static func time(day offset: Int, hour: Int, calendar: Calendar) -> Date {
        calendar.date(byAdding: .hour, value: hour, to: day(offset, calendar: calendar))!
    }
}
