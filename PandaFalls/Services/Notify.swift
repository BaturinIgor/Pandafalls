//
//  Notify.swift
//  Local reminders only (no server): lives full again, today's gift waiting.
//  Asked once, through our own popup first, after the first island build.
//

import Foundation
import UserNotifications

enum Notify {
    static func request() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
            Track.log("push_permission", ["granted": ok ? 1 : 0])
        }
    }

    /// Called when the app goes to the background: replace all pending reminders.
    static func schedule() {
        // read the save on the main thread, schedule from the callback
        let p = Player.shared
        let missing = Player.maxLives - p.save.lives
        let fullIn = p.nextLifeIn().map { $0 + Double(max(0, missing - 1)) * Player.lifeSeconds }
        let s = p.save
        // expedition: a chapter waiting to be opened, and the last day before the season ends
        let expOn = Expedition.active(s) && s.level >= Expedition.unlockLevel && s.expClaimed < Expedition.goals(s).count
        let chapterWaits = Expedition.claimable(s)
        let expEnd = Expedition.end(s)
        // build: enough stars for the next step but the player left without building
        let canBuild = p.nextStepCost.map { s.stars >= $0 } ?? false
        let c = UNUserNotificationCenter.current()
        c.getNotificationSettings { st in
            guard st.authorizationStatus == .authorized else { return }
            c.removeAllPendingNotificationRequests()
            if missing > 0, let full = fullIn {
                add(c, id: "lives", text: L("push_lives"), at: quiet(Date().addingTimeInterval(max(60, full))))
            }
            if chapterWaits {
                add(c, id: "exp_chapter", text: L("push_exp_chapter"), at: quiet(Date().addingTimeInterval(3 * 3600)))
            } else if canBuild {
                add(c, id: "build", text: L("push_build"), at: quiet(Date().addingTimeInterval(3 * 3600)))
            }
            let lastDay = expEnd.addingTimeInterval(-86_400)
            if expOn && lastDay > Date().addingTimeInterval(3600) {
                add(c, id: "exp_end", text: L("push_exp_end"), at: quiet(lastDay))
            }
            // the daily gift at 10:00 local tomorrow, then day 3 and day 7 for players who drifted away
            for (i, day) in [1, 3, 7].enumerated() {
                var d = Calendar.current.dateComponents([.year, .month, .day], from: Date().addingTimeInterval(Double(day) * 86_400))
                d.hour = 10
                if let t = Calendar.current.date(from: d) {
                    add(c, id: "gift\(i)", text: L(i == 0 ? "push_gift" : "push_miss"), at: t)
                }
            }
        }
    }

    /// No pushes between 22:00 and 9:00 local: such a time moves to 9:00.
    static func quiet(_ t: Date) -> Date {
        let cal = Calendar.current
        let h = cal.component(.hour, from: t)
        guard h >= 22 || h < 9 else { return t }
        let day = h >= 22 ? t.addingTimeInterval(86_400) : t
        return cal.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? t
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
