//
//  Notify.swift
//  Local reminders only (no server): lives full again, today's gift waiting.
//  Asked once, through our own popup first, after the first island build.
//

import Foundation
import UserNotifications

enum Notify {
    static func request() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
            Track.log("push_permission", ["granted": ok ? 1 : 0])
        }
    }

    /// Called when the app goes to the background: replace all pending reminders.
    static func schedule() {
        let c = UNUserNotificationCenter.current()
        c.getNotificationSettings { st in
            guard st.authorizationStatus == .authorized else { return }
            c.removeAllPendingNotificationRequests()
            let p = Player.shared
            let missing = Player.maxLives - p.save.lives
            if missing > 0, let next = p.nextLifeIn() {
                let full = next + Double(missing - 1) * Player.lifeSeconds
                add(c, id: "lives", text: L("push_lives"), after: max(60, full))
            }
            // tomorrow 10:00 local: the daily gift
            var d = Calendar.current.dateComponents([.year, .month, .day], from: Date().addingTimeInterval(86_400))
            d.hour = 10
            if let t = Calendar.current.date(from: d) {
                add(c, id: "gift", text: L("push_gift"), after: t.timeIntervalSinceNow)
            }
        }
    }

    private static func add(_ c: UNUserNotificationCenter, id: String, text: String, after: TimeInterval) {
        let n = UNMutableNotificationContent()
        n.title = "Panda Falls"
        n.body = text
        n.sound = .default
        c.add(UNNotificationRequest(identifier: id, content: n,
                                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(60, after), repeats: false)))
    }
}
