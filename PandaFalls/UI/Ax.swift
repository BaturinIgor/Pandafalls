//
//  Ax.swift
//  What VoiceOver says: tiles and picture buttons get words in the player's language
//  (pictures themselves are hidden from it, see Sprite).
//

import SwiftUI

enum Ax {
    /// a mechanic's title without its "!" ("Ice!" -> "Ice")
    private static func plain(_ key: String) -> String {
        L(key).trimmingCharacters(in: CharacterSet(charactersIn: "!！ "))
    }

    static func tile(_ t: Tile, wet: Bool, filled: Bool) -> String {
        if t.fog { return plain("mech_fog_title") }
        var parts: [String] = []
        switch t.kind {
        case .spring: parts.append(L("ax_spring"))
        case .pond: parts.append(L("ax_pond"))
        case .garden: parts.append(L("ax_garden"))
        case .rock: parts.append(L("ax_rock"))
        case .mill: parts.append(plain("mech_mill_title"))
        case .hive: parts.append(L("ax_hive"))
        case .honeyPot: parts.append(L("ax_honeypot"))
        case .leak: parts.append(plain("mech_leak_title"))
        case .gate: parts += [plain("mech_gate_title"), L("ax_closed")]
        case .gateOpen: parts += [plain("mech_gate_title"), L("ax_open")]
        default: parts.append(L("ax_channel"))
        }
        if t.ice > 0 { parts.append(plain("mech_ice_title")) }
        if t.kind.isTarget {
            if filled { parts.append(L("ax_full")) }
        } else if wet && !t.kind.isSource {
            parts.append(L("ax_water"))
        }
        if t.counted { parts.append(L("ax_turns", t.count)) }
        else if t.fixed && t.kind.canTurn { parts.append(L("ax_locked")) }
        return parts.joined(separator: ", ")
    }

    /// a currency pill: "Coins 1240"
    static func pill(icon: String, badge: String?, value: String) -> String {
        let name = ["cur_coin": L("rw_coins"), "cur_gem": L("tab_gems"), "cur_heart": L("ax_lives"),
                    "cur_star": L("rw_stars")][icon] ?? ""
        return [name, badge ?? "", value].filter { !$0.isEmpty }.joined(separator: " ")
    }
}
