//
//  Notify.swift
//  Local reminders only (no server): lives full again, today's gift waiting, a chapter to claim,
//  a new expedition season. Asked through our own popup first, after the first island build,
//  and once more after the first claimed chapter if the answer was "not now".
//  Never more than 2 a day and never closer than 3 hours to each other; none at night.
//

import Foundation
import UserNotifications

enum Notify {
    /// one planned local notification
    struct Planned: Equatable {
        let id: String
        let at: Date
    }

    static let perDay = 2
    static let gap: TimeInterval = 3 * 3600
    /// tapping one of these opens the expedition screen
    static let expeditionIds: Set<String> = ["exp_new", "exp_chapter", "exp_end"]
    private static let planKey = "notifyPlan"

    /// On launch, before the first scene: taps on notifications come to `NotifyDelegate`.
    static func start() {
        UNUserNotificationCenter.current().delegate = NotifyDelegate.shared
    }

    static func request() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
            Track.log("push_permission", ["granted": ok ? 1 : 0])
        }
    }

    /// Has iOS itself never been asked? Only then may our own popup lead to the system one again:
    /// once the system has an answer (allowed or denied) it is final here. Calls back on the main thread.
    static func systemUndecided(_ done: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { st in
            let open = st.authorizationStatus == .notDetermined
            DispatchQueue.main.async { done(open) }
        }
    }

    /// The second own popup: only after the first one was answered "not now" (so the system was never
    /// asked), only once, and only when a chapter was claimed (the player has a reason to come back).
    static func askAgain(firstAsked: Bool, secondAsked: Bool, chaptersClaimed: Int, systemUndecided: Bool) -> Bool {
        firstAsked && !secondAsked && chaptersClaimed >= 1 && systemUndecided
    }

    /// Should the expedition screen show the second popup now? Calls back on the main thread.
    static func secondAsk(_ done: @escaping (Bool) -> Void) {
        let s = Player.shared.save
        systemUndecided { open in
            done(askAgain(firstAsked: s.notifyAsked, secondAsked: s.notifyAsked2,
                          chaptersClaimed: s.expClaimed, systemUndecided: open))
        }
    }

    /// Called when the app goes to the background: replace all pending reminders.
    static func schedule() {
        // read the save on the main thread, schedule from the callback
        let p = Player.shared
        let now = Date()
        let missing = Player.maxLives - p.save.lives
        let fullIn = p.nextLifeIn().map { $0 + Double(max(0, missing - 1)) * Player.lifeSeconds }
        let s = p.save
        // expedition: a chapter waiting to be opened, and the last day before the season ends
        let expOn = Expedition.active(s) && s.level >= Expedition.unlockLevel && s.expClaimed < Expedition.goals(s).count
        let chapterWaits = Expedition.waiting(s)
        let expEnd = Expedition.end(s)
        // build: enough stars for the next step but the player left without building
        let canBuild = p.nextStepCost.map { s.stars >= $0 } ?? false

        // what we would like to send, the most important first: `throttle` keeps the daily limit
        var wanted: [Planned] = []
        var texts: [String: String] = [:]
        func want(_ id: String, _ text: String, _ at: Date) {
            wanted.append(Planned(id: id, at: at))
            texts[id] = text
        }
        // a new season: at the moment the rest after this one ends (it starts when the game is opened)
        let nextStart = Expedition.nextStart(s)
        if Expedition.enabled && s.level >= Expedition.unlockLevel && s.expStart != .distantPast
            && nextStart > now.addingTimeInterval(60) {
            want("exp_new", L(Expedition.nextTheme(s).pushKey), quiet(nextStart))
        }
        if chapterWaits {
            want("exp_chapter", L("push_exp_chapter"), quiet(now.addingTimeInterval(3 * 3600)))
        } else if canBuild {
            want("build", L("push_build"), quiet(now.addingTimeInterval(3 * 3600)))
        }
        if missing > 0, let full = fullIn {
            want("lives", L("push_lives"), quiet(now.addingTimeInterval(max(60, full))))
        }
        let lastDay = expEnd.addingTimeInterval(-86_400)
        if expOn && lastDay > now.addingTimeInterval(3600) {
            want("exp_end", L("push_exp_end"), quiet(lastDay))
        }
        // the daily gift at 10:00 local tomorrow, then day 3 and day 7 for players who drifted away
        for (i, day) in [1, 3, 7].enumerated() {
            var d = Calendar.current.dateComponents([.year, .month, .day], from: now.addingTimeInterval(Double(day) * 86_400))
            d.hour = 10
            if let t = Calendar.current.date(from: d) {
                want("gift\(i)", L(i == 0 ? "push_gift" : "push_miss"), t)
            }
        }
        // what the last plan has shown in the past 24 hours counts towards today's limit too
        let defaults = UserDefaults.standard
        let old = (defaults.array(forKey: planKey) as? [Double] ?? []).map { Date(timeIntervalSince1970: $0) }
        let fired = old.filter { $0 <= now && $0 > now.addingTimeInterval(-86_400) }
        let plan = throttle(wanted, fired: fired)
        let lines = texts

        let c = UNUserNotificationCenter.current()
        c.getNotificationSettings { st in
            guard st.authorizationStatus == .authorized else { return }
            c.removeAllPendingNotificationRequests()
            for n in plan { add(c, id: n.id, text: lines[n.id] ?? "", at: n.at) }
            defaults.set((fired + plan.map(\.at)).map(\.timeIntervalSince1970), forKey: planKey)
        }
    }

    /// The limit, as a pure function: `wanted` comes in order of importance, `fired` are the times of
    /// notifications already shown. One that falls closer than `gap` to another is tried once more a
    /// full gap after the latest of those (moved past the night if needed); it is dropped when that
    /// is still too close, or when its day already has `perDay`. Returned in time order.
    static func throttle(_ wanted: [Planned], fired: [Date] = [], perDay: Int = Notify.perDay,
                         gap: TimeInterval = Notify.gap, calendar: Calendar = .current) -> [Planned] {
        var kept: [Planned] = []
        for w in wanted {
            let taken = fired + kept.map(\.at)
            var t = w.at
            if let last = taken.filter({ abs($0.timeIntervalSince(t)) < gap }).max() {
                t = quiet(last.addingTimeInterval(gap), calendar: calendar)
            }
            let tooClose = taken.contains { abs($0.timeIntervalSince(t)) < gap }
            let sameDay = taken.filter { calendar.isDate($0, inSameDayAs: t) }.count
            if !tooClose && sameDay < perDay { kept.append(Planned(id: w.id, at: t)) }
        }
        return kept.sorted { $0.at < $1.at }
    }

    /// No pushes between 22:00 and 9:00 local: such a time moves to 9:00.
    static func quiet(_ t: Date, calendar cal: Calendar = .current) -> Date {
        let h = cal.component(.hour, from: t)
        guard h >= 22 || h < 9 else { return t }
        let day = h >= 22 ? t.addingTimeInterval(86_400) : t
        return cal.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? t
    }

    /// Does a tap on this notification lead to the expedition screen? (not before the expedition is open)
    static func opensExpedition(_ id: String, level: Int) -> Bool {
        expeditionIds.contains(id) && level >= Expedition.unlockLevel
    }

    /// A notification was tapped (main thread): analytics, and expedition ones open the expedition.
    static func opened(_ id: String) {
        Track.log("notification_open", ["id": id])
        guard opensExpedition(id, level: Player.shared.save.level) else { return }
        // never out of a level being played: home and the map give way, a level does not
        if case .level = Router.shared.screen { return }
        Player.shared.startExpeditionIfNeeded()
        Router.shared.go(.expedition)
    }

    private static func add(_ c: UNUserNotificationCenter, id: String, text: String, at: Date) {
        let after = at.timeIntervalSinceNow
        let n = UNMutableNotificationContent()
        n.title = "Panda Falls"
        n.body = text
        n.sound = .default
        c.add(UNNotificationRequest(identifier: id, content: n,
                                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(60, after), repeats: false)))
    }
}

/// Receives taps on notifications. While the game is open nothing is shown over it.
final class NotifyDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotifyDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let id = response.notification.request.identifier
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            DispatchQueue.main.async { Notify.opened(id) }
        }
        completionHandler()
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([])
    }
}
