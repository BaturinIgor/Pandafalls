//
//  Weekend.swift
//  Weekend events switched on from Remote Config, no release needed. Key `weekend` holds JSON:
//    {"type":"shells_x2","from":"Fri 18:00","to":"Mon 06:00"}
//  type: shells_x2 (expedition currency doubled), coins_x2 (win coins doubled),
//        free_compass (one free compass on every level).
//  from / to: weekday (Mon Tue Wed Thu Fri Sat Sun) and 24-hour time on the player's own clock;
//  the event repeats every week. Anything that does not parse means "no event".
//

import Foundation

struct WeekendEvent: Equatable {
    enum Kind: String {
        case shellsX2 = "shells_x2"
        case coinsX2 = "coins_x2"
        case freeCompass = "free_compass"

        /// the event's name and its one-sentence explanation (keys for L)
        var nameKey: String { "wk_" + rawValue }
        var textKey: String { "wk_" + rawValue + "_text" }
    }

    let kind: Kind
    /// start and end as minutes from Monday 00:00 local time (0 ..< 10080); `from > to` runs over the week's end
    let from: Int
    let to: Int

    private static let days = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]

    /// "Fri 18:00" -> minutes from Monday 00:00; nil for anything else
    static func minute(_ text: String) -> Int? {
        let parts = text.trimmingCharacters(in: .whitespaces).lowercased().split(separator: " ")
        guard parts.count == 2, let day = days.firstIndex(of: String(parts[0])) else { return nil }
        let time = parts[1].split(separator: ":", omittingEmptySubsequences: false)
        guard time.count == 2, (1...2).contains(time[0].count), time[1].count == 2,
              time.allSatisfy({ $0.allSatisfy({ $0.isASCII && $0.isNumber }) }),
              let h = Int(time[0]), let m = Int(time[1]), h <= 23, m <= 59 else { return nil }
        return day * 1440 + h * 60 + m
    }

    /// Defensive: any missing field, unknown type, bad day or time, or an empty window gives nil.
    static func parse(_ json: String?) -> WeekendEvent? {
        guard let json, let data = json.data(using: .utf8),
              let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let type = obj["type"] as? String, let kind = Kind(rawValue: type),
              let f = obj["from"] as? String, let t = obj["to"] as? String,
              let from = minute(f), let to = minute(t), from != to else { return nil }
        return WeekendEvent(kind: kind, from: from, to: to)
    }

    /// minutes from Monday 00:00 for a moment, on the given calendar's clock
    static func minuteOfWeek(_ date: Date, calendar: Calendar) -> Int {
        let c = calendar.dateComponents([.weekday, .hour, .minute], from: date)
        let day = ((c.weekday ?? 2) + 5) % 7          // Calendar: 1 = Sunday … 7 = Saturday; here Monday = 0
        return day * 1440 + (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    /// Is the event on at `now`? The start minute is inside, the end minute is not.
    func active(_ now: Date = Date(), calendar: Calendar = Weekend.calendar) -> Bool {
        let m = Self.minuteOfWeek(now, calendar: calendar)
        return from < to ? (from <= m && m < to) : (m >= from || m < to)
    }

    private static func components(_ minute: Int) -> DateComponents {
        var c = DateComponents()
        c.weekday = (minute / 1440 + 1) % 7 + 1       // Monday (0) -> 2 … Saturday (5) -> 7, Sunday (6) -> 1
        c.hour = minute % 1440 / 60
        c.minute = minute % 60
        c.second = 0
        return c
    }

    /// the next end after `now`: while the event is on, the moment it stops
    func end(after now: Date = Date(), calendar: Calendar = Weekend.calendar) -> Date {
        calendar.nextDate(after: now, matching: Self.components(to), matchingPolicy: .nextTime) ?? now
    }

    /// the next start after `now`
    func start(after now: Date = Date(), calendar: Calendar = Weekend.calendar) -> Date {
        calendar.nextDate(after: now, matching: Self.components(from), matchingPolicy: .nextTime) ?? now
    }
}

enum Weekend {
    /// Gregorian weekdays on the phone's own clock (it follows the time zone when the player travels),
    /// whatever calendar the player reads dates in
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone.autoupdatingCurrent
        return c
    }()

    /// screenshots and tests put an event here; the game itself reads Remote Config
    static var forced: WeekendEvent?
    private static var parsedRaw = ""
    private static var parsed: WeekendEvent?

    /// The event set in Remote Config, running or not; nil when the key is empty or does not parse
    /// (and always nil in unit tests, where Remote Config gives its defaults).
    static var event: WeekendEvent? {
        if let o = forced { return o }
        let raw = Remote.string("weekend", "")
        if raw != parsedRaw { parsedRaw = raw; parsed = WeekendEvent.parse(raw) }
        return parsed
    }

    /// the event, if it is on right now
    static func running(_ now: Date = Date()) -> WeekendEvent? {
        guard let e = event, e.active(now) else { return nil }
        return e
    }

    /// what is doubled or free right now (nil: an ordinary day)
    static func kind(_ now: Date = Date()) -> WeekendEvent.Kind? { running(now)?.kind }

    /// 2 while win coins are doubled, else 1 (for texts that show a coin amount)
    static var coinFactor: Int { kind() == .coinsX2 ? 2 : 1 }
    /// one free compass on every level
    static var freeCompass: Bool { kind() == .freeCompass }

    // MARK: analytics

    private static let seenKey = "weekendSeen"
    private static let seenEndKey = "weekendSeenEnd"

    /// Called while home is on screen. Logs `event_start` when a running event is first seen and
    /// `event_end` once it is over (also when the app was closed at that moment: on the next visit).
    static func track(now: Date = Date()) {
        guard !Services.isTesting else { return }
        let d = UserDefaults.standard
        if let seen = d.string(forKey: seenKey), let until = d.object(forKey: seenEndKey) as? Date, until <= now {
            Track.log("event_end", ["event": "weekend_" + seen])
            d.removeObject(forKey: seenKey)
            d.removeObject(forKey: seenEndKey)
        }
        if let e = running(now), d.string(forKey: seenKey) == nil {
            d.set(e.kind.rawValue, forKey: seenKey)
            d.set(e.end(after: now), forKey: seenEndKey)
            Track.log("event_start", ["event": "weekend_" + e.kind.rawValue])
        }
    }
}
