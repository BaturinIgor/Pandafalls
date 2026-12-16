//
//  Cloud.swift
//  Player progress in Firestore `players/{uid}` (anonymous auth), written after wins and builds,
//  at most once a minute. Keeps the save for future teams / clans; the game itself runs offline.
//

import Foundation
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

    func push(force: Bool = false) {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard Services.firebaseOn else { return }
        guard force || Date().timeIntervalSince(lastWrite) > 60 else { pending = true; return }
        lastWrite = Date()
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
        Task {
            do {
                let uid: String
                if let u = Auth.auth().currentUser { uid = u.uid } else { uid = try await Auth.auth().signInAnonymously().user.uid }
                try await Firestore.firestore().collection("players").document(uid).setData(data, merge: true)
            } catch {
                Track.log("cloud_fail", ["error": String(error.localizedDescription.prefix(90))])
            }
        }
        #endif
    }

    /// On launch: if this phone's save is fresher than nothing (a reinstall) and the cloud holds more
    /// progress, take the cloud save. Never overwrites a save that has more progress than the cloud.
    func pull() {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard Services.firebaseOn, let uid = Auth.auth().currentUser?.uid else { return }
        Task { @MainActor in
            do {
                let doc = try await Firestore.firestore().collection("players").document(uid).getDocument()
                guard let str = doc.data()?["save"] as? String, let d = str.data(using: .utf8),
                      let cloud = try? JSONDecoder().decode(PlayerSave.self, from: d) else { return }
                let local = Player.shared.save
                if (cloud.level, cloud.stars) > (local.level, local.stars) {
                    Player.shared.replace(cloud)
                    Track.log("cloud_restore", ["level": cloud.level])
                }
            } catch {
                Track.log("cloud_fail", ["error": String(error.localizedDescription.prefix(90)), "op": "read"])
            }
        }
        #endif
    }

    /// On going to background: flush a write that was held back.
    func flush() { if pending { push(force: true) } }
}
