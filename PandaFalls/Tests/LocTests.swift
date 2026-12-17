//
//  LocTests.swift
//  Every shipped language has every string, with the same %d / %@ placeholders in the same order.
//

import XCTest
@testable import PandaFalls

final class LocTests: XCTestCase {
    private func specs(_ s: String) -> [String] {
        let r = try! NSRegularExpression(pattern: "%[d@]")
        return r.matches(in: s, range: NSRange(s.startIndex..., in: s)).map { String(s[Range($0.range, in: s)!]) }
    }

    func testAllLanguagesComplete() {
        XCTAssertGreaterThanOrEqual(Loc.all.count, 20)
        for l in Loc.all where l != "ru" && l != "en" {
            let d = Loc.strings(l)
            XCTAssertFalse(d.isEmpty, "\(l): loc_\(l).json missing from the bundle")
            for (k, e) in Loc.table {
                guard let v = d[k] else { XCTFail("\(l): no \(k)"); continue }
                XCTAssertFalse(v.isEmpty, "\(l): empty \(k)")
                XCTAssertEqual(specs(v), specs(e.en), "\(l): placeholders differ in \(k)")
            }
        }
        for (k, e) in Loc.table { XCTAssertEqual(specs(e.ru), specs(e.en), "ru: placeholders differ in \(k)") }
    }

    func testLanguagePick() {
        XCTAssertEqual(Loc.pick(["de-DE"]), "de")
        XCTAssertEqual(Loc.pick(["pt-PT"]), "pt-BR")
        XCTAssertEqual(Loc.pick(["zh-Hant-TW"]), "zh-Hant")
        XCTAssertEqual(Loc.pick(["zh-Hans-CN"]), "zh-Hans")
        XCTAssertEqual(Loc.pick(["kk-KZ"]), "ru")
        XCTAssertEqual(Loc.pick(["nb-NO", "sv-SE"]), "sv")
        XCTAssertEqual(Loc.pick(["xx"]), "en")
    }

    func testFormatsDoNotCrash() {
        let saved = Loc.lang
        defer { Loc.lang = saved }
        for l in Loc.all {
            Loc.lang = l
            XCTAssertFalse(L("level_n", 7).contains("%"), "\(l)")
            XCTAssertFalse(L("exp_days", 3, 4).contains("%"), "\(l)")
            XCTAssertFalse(L("moves_to_coins", movesWord(5), 10).contains("%"), "\(l)")
        }
    }

    func testMovesPlurals() {
        let saved = Loc.lang
        defer { Loc.lang = saved }
        let cases: [(String, Int, String)] = [
            ("ru", 1, "1 ход"), ("ru", 3, "3 хода"), ("ru", 11, "11 ходов"), ("ru", 21, "21 ход"), ("ru", 24, "24 хода"),
            ("uk", 1, "1 хід"), ("uk", 2, "2 ходи"), ("uk", 5, "5 ходів"),
            ("pl", 1, "1 ruch"), ("pl", 3, "3 ruchy"), ("pl", 21, "21 ruchów"), ("pl", 22, "22 ruchy"),
            ("de", 1, "1 Zug"), ("de", 4, "4 Züge"), ("fr", 1, "1 coup"), ("fr", 2, "2 coups"), ("en", 1, "1 move"),
        ]
        for (l, n, want) in cases { Loc.lang = l; XCTAssertEqual(movesWord(n), want, l) }
        for l in Loc.all { Loc.lang = l; XCTAssertFalse(movesWord(7).isEmpty, l) }
    }

    func testArabicKeepsNumberTokensWhole() {
        let was = Loc.lang; defer { Loc.lang = was }
        Loc.lang = "ar"
        let iso = arIsolate("18:12 4/5 11–20 −1 12 000")
        XCTAssertEqual(iso.components(separatedBy: "\u{2066}").count - 1, 5, iso)
        XCTAssertTrue(iso.contains("\u{2066}18:12\u{2069}"))
        XCTAssertTrue(iso.contains("\u{2066}4/5\u{2069}"))
        XCTAssertTrue(iso.contains("\u{2066}−1\u{2069}"))
        Loc.lang = "en"
        XCTAssertEqual(arIsolate("18:12"), "18:12")
    }
}
