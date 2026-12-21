//
//  Cloud.swift
//  Player progress in Firestore `players/{uid}` (anonymous auth), written after wins and builds,
//  at most once a minute. Keeps the save for future teams / clans; the game itself runs offline.
//

import Foundation
import UIKit
#if canImport(FirebaseAuth)
import FirebaseAuth
#endif
#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class Cloud {
    static let shared = Cloud()
    private var lastWrite = Date.distantPast
    private var pending = false
    /// no write before the cloud copy was read once: a fresh reinstall must not overwrite real progress
    private var pulled = false
    /// the save revision last sent: any change since (gems or boosters spent too) is sent on going to background
    private var pushedRev = -1
    /// a read is under way / when the last one failed (it is tried again, not more than twice a minute)
    private var pulling = false
    private var pullFailedAt = Date.distantPast

    /// anonymous Firebase id: the key of the cloud save, shown in Settings for support
    var uid: String? {
        #if canImport(FirebaseAuth)
        guard Services.firebaseOn else { return nil }
        return Auth.auth().currentUser?.uid
        #else
        return nil
        #endif
    }

    func push(force: Bool = false) {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard Services.firebaseOn else { return }
        guard pulled else {
            // the first read failed (launched with no network): nothing is written until one succeeds,
            // or a reinstall could overwrite real progress. So try the read again from here.
            pending = true
            if !pulling && Date().timeIntervalSince(pullFailedAt) > 30 { pull() }
            return
        }
        guard force || Date().timeIntervalSince(lastWrite) > 60 else { pending = true; return }
        lastWrite = Date()
        let rev = Player.shared.save.rev
        pending = false
        let s = Player.shared.save
        let data: [String: Any] = [
            "level": s.level, "stars": s.stars, "coins": s.coins, "gems": s.gems,
            "island": s.island, "islandStep": s.islandStep, "boosters": s.boosters,
            "updated": FieldValue.serverTimestamp(), "platform": "ios",
            "version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "",
            // the whole save, so a reinstall (same anonymous account, kept in the keychain) gets it back
            "save": (try? JSONEncoder().encode(s)).flatMap { String(data: $0, encoding: .utf8) } ?? "",
        ]
        // a write started on the way to the background gets time to finish
        var bg = UIBackgroundTaskIdentifier.invalid
        bg = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bg) }
        Task {
            defer { UIApplication.shared.endBackgroundTask(bg) }
            do {
                let uid: String
                if let u = Auth.auth().currentUser { uid = u.uid } else { uid = try await Auth.auth().signInAnonymously().user.uid }
                try await Firestore.firestore().collection("players").document(uid).setData(data, merge: true)
                await MainActor.run { self.pushedRev = max(self.pushedRev, rev) }
            } catch {
                // not sent: the next push or the way to the background tries again
                await MainActor.run { self.pending = true; self.pushedRev = -1 }
                Track.log("cloud_fail", ["error": String(error.localizedDescription.prefix(90))])
            }
        }
        #endif
    }

    /// On launch and on return to the app: take the cloud save only when it is newer than this phone's
    /// (higher revision), e.g. after a reinstall. Purchases granted on either side are kept.
    func pull() {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard Services.firebaseOn, !pulling else { return }
        pulling = true
        Task { @MainActor in
            defer { pulling = false }
            do {
                let uid: String
                if let u = Auth.auth().currentUser { uid = u.uid } else { uid = try await Auth.auth().signInAnonymously().user.uid }
                let doc = try await Firestore.firestore().collection("players").document(uid).getDocument()
                defer { pulled = true; if pending { push(force: true) } }
                guard let str = doc.data()?["save"] as? String, let d = str.data(using: .utf8),
                      let cloud = try? JSONDecoder().decode(PlayerSave.self, from: d) else { return }
                let local = Player.shared.save
                if Self.cloudWins(cloud: cloud, local: local) {
                    Player.shared.replace(Self.merge(cloud: cloud, local: local))
                    Track.log("cloud_restore", ["level": cloud.level])
                    push(force: true)   // the cloud now holds this exact copy: it won't win again
                }
            } catch {
                pullFailedAt = Date()
                Track.log("cloud_fail", ["error": String(error.localizedDescription.prefix(90)), "op": "read"])
            }
        }
        #endif
    }

    /// The cloud copy, plus every purchase this phone granted that the cloud copy has not seen
    /// (bought offline or just before the first read): paid gems are never lost.
    static func merge(cloud: PlayerSave, local: PlayerSave) -> PlayerSave {
        var m = cloud
        for tx in local.grantedTx where !cloud.grantedTx.contains(tx) && cloud.paidLog[tx] == nil {
            if tx.hasPrefix("r") {
                // a refund this phone saw: take back that purchase from the cloud copy too
                let orig = String(tx.dropFirst())
                // (the list of granted purchases is kept short; the paid log still knows an old one)
                if let pid = local.paidLog[orig] ?? cloud.paidLog[orig], let item = ShopItem.find(pid),
                   m.grantedTx.contains(orig) || m.paidLog[orig] != nil {
                    if let j = local.paidJug[orig] { m.paidJug[orig] = j }
                    Store.remove(item, tx: orig, from: &m)
                }
            } else if let pid = local.paidLog[tx], let item = ShopItem.find(pid) {
                // the jug: what this phone really opened, not the cloud copy's jug
                Store.add(item, to: &m, tx: tx, jug: item.piggy ? (local.paidJug[tx] ?? 0) : nil)
            }
            m.grantedTx.append(tx)
            if let pid = local.paidLog[tx] { m.paidLog[tx] = pid }
        }
        m.introSeen = true
        m.rev = max(cloud.rev, local.rev)
        return m
    }

    /// Newer revision wins; an old cloud copy without revisions wins only over a brand-new local save.
    static func cloudWins(cloud: PlayerSave, local: PlayerSave) -> Bool {
        if cloud.rev > 0 || local.rev > 0 { return cloud.rev > local.rev && cloud.level >= local.level }
        return local.level <= 1 && local.stars == 0 && cloud.level > 1
    }

    /// On going to background: flush a write that was held back.
    func flush() { wasAway = true; if pending || Player.shared.save.rev != pushedRev { push(force: true) } }

    /// Back from the background: read the cloud once (another device may have played). Plain
    /// focus changes (notification centre, purchase sheet) don't re-read.
    private var wasAway = false
    func resume() { guard wasAway else { return }; wasAway = false; pull() }
}
