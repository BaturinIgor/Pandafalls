//
//  Loc.swift
//  Tiny string table (ru / en for now). All on-screen text goes through L(_:).
//

import Foundation

enum Loc {
    static var lang: String = {
        let l = Locale.preferredLanguages.first?.prefix(2).lowercased() ?? "en"
        return ["ru", "uk", "be", "kk"].contains(String(l)) ? "ru" : "en"
    }()

    static let table: [String: (ru: String, en: String)] = [
        "play": ("Играть", "Play"),
        "level_n": ("Уровень %d", "Level %d"),
        "build": ("Строить", "Build"),
        "goal": ("Цель", "Goal"),
        "moves": ("Ходы", "Moves"),
        "win_title": ("Победа!", "Well done!"),
        "next": ("Дальше", "Continue"),
        "lose_title": ("Ходы кончились", "Out of moves"),
        "lose_text": ("Вода почти дошла! Ещё 5 ходов?", "The water is almost there! 5 more moves?"),
        "plus5": ("+5 ходов", "+5 moves"),
        "give_up": ("Сдаться", "Give up"),
        "retry": ("Ещё раз", "Try again"),
        "minus_life": ("−1 жизнь", "−1 life"),
        "ad_lives_left": ("сегодня ещё %d", "%d left today"),
        "soon": ("Скоро", "Soon"),
        "shop": ("Магазин", "Shop"),
        "friends": ("Друзья", "Friends"),
        "island": ("Остров", "Island"),
        "rating": ("Рейтинг", "Rating"),
        "album": ("Альбом", "Album"),
        "island_n": ("Остров %d", "Island %d"),
        "island_done": ("Остров восстановлен!", "Island restored!"),
        "next_island": ("Новый остров", "Next island"),
        "no_lives": ("Жизни кончились", "No lives left"),
        "next_life": ("Новая жизнь через %@", "Next life in %@"),
        "full": ("Полно", "Full"),
        "hint": ("Компас", "Compass"),
        "hammer": ("Молоток", "Hammer"),
        "turn": ("Поворот", "Free turn"),
        "need_stars": ("Нужно ещё %d", "Need %d more"),
        "tap_to_turn": ("Нажми на плитку, чтобы повернуть её", "Tap a tile to turn it"),
        "lead_water": ("Проведи воду до пруда", "Lead the water to the pond"),
        "close": ("Закрыть", "Close"),
        "settings": ("Настройки", "Settings"),
        "sound": ("Звук", "Sound"),
        "music": ("Музыка", "Music"),
        "coins_won": ("+%d", "+%d"),
        "moves_to_coins": ("%d ходов → +%d", "%d moves → +%d"),
        "daily": ("Подарки", "Gifts"),
        "need_gems": ("Не хватает кристаллов", "Not enough gems"),
        "lose_text_far": ("Не хватило ходов. Попробуй другой путь!", "Out of moves. Try another path!"),
        "quit_title": ("Выйти?", "Leave?"),
        "quit_text": ("Уровень не закончен, жизнь сгорит", "The level is not finished, you will lose a life"),
        "keep_playing": ("Играть дальше", "Keep playing"),
        "leave": ("Выйти", "Leave"),
        "free_for_ad": ("За видео", "For a video"),
        "bst_compass_text": ("Покажет плитку, которую надо повернуть", "Shows a tile that needs turning"),
        "bst_turn_text": ("Сам повернёт плитку как надо, без хода", "Turns one tile right, no move spent"),
        "bst_hammer_text": ("Сразу ставит три плитки на место", "Sets three tiles right at once"),
        "gift_title": ("Подарок дня", "Daily gift"),
        "gift_day": ("День %d", "Day %d"),
        "take": ("Забрать", "Claim"),
        "come_tomorrow": ("Завтра будет новый", "New one tomorrow"),
        "privacy": ("Конфиденциальность", "Privacy"),
        "built": ("Построено!", "Built!"),
        "life_for_ad": ("Жизнь за видео", "Life for a video"),
        "ad_not_ready": ("Видео пока не готово", "Video not ready yet"),
        "moves_for_ad": ("+3 хода за видео", "+3 moves for a video"),
    ]
}

func L(_ key: String) -> String {
    guard let e = Loc.table[key] else { return key }
    return Loc.lang == "ru" ? e.ru : e.en
}

func L(_ key: String, _ args: CVarArg...) -> String {
    String(format: L(key), arguments: args)
}

/// One number style everywhere: 1 250, 12.3K, 1.2M.
func fmt(_ n: Int) -> String {
    if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
    if n >= 100_000 { return String(format: "%.0fK", Double(n) / 1_000) }
    if n >= 10_000 { return String(format: "%.1fK", Double(n) / 1_000) }
    if n >= 1_000 { return "\(n / 1000) \(String(format: "%03d", n % 1000))" }
    return "\(n)"
}
