//
//  Loc.swift
//  Tiny string table (ru / en for now). All on-screen text goes through L(_:).
//

import Foundation

enum Loc {
    /// The 20 shipped languages (ru / en live in `table`, the rest in Resources/l10n/loc_<lang>.json).
    static let all = ["en", "ru", "de", "fr", "es", "it", "pt-BR", "nl", "sv", "pl", "tr", "uk", "ar", "id", "th", "vi",
                      "ja", "ko", "zh-Hans", "zh-Hant"]

    static var lang: String = pick(Locale.preferredLanguages)

    /// First preferred language we ship; Belarusian / Kazakh players read Russian, any Portuguese gets pt-BR.
    static func pick(_ preferred: [String]) -> String {
        for p in preferred {
            let id = p.lowercased()
            let base = String(id.prefix(while: { $0 != "-" && $0 != "_" }))
            switch base {
            case "ru", "be", "kk": return "ru"
            case "pt": return "pt-BR"
            case "zh":
                // zh-Hant (Taiwan, Hong Kong, Macau) or simplified for the rest
                if id.contains("hant") || id.contains("-tw") || id.contains("-hk") || id.contains("-mo") { return "zh-Hant" }
                return "zh-Hans"
            case "nb", "no", "da": continue
            default:
                if let hit = all.first(where: { $0 == base }) { return hit }
            }
        }
        return "en"
    }

    private static var cache: [String: [String: String]] = [:]
    static func strings(_ l: String) -> [String: String] {
        if let c = cache[l] { return c }
        var d: [String: String] = [:]
        if let u = Bundle.main.url(forResource: "loc_\(l)", withExtension: "json"),
           let data = try? Data(contentsOf: u),
           let j = try? JSONDecoder().decode([String: String].self, from: data) { d = j }
        cache[l] = d
        return d
    }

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
        "give_up": ("Выйти", "Leave"),
        "retry": ("Ещё раз", "Try again"),
        "minus_life": ("−1 жизнь", "−1 life"),
        "booster_opens": ("Откроется на уровне %d", "Opens at level %d"),
        "booster_later": ("Бустеры откроются после первого уровня", "Boosters open after the first level"),
        "coins_short": ("Не хватает %d монет: они даются за победы", "%d coins short: wins give coins"),
        "teach_compass": ("Подарок: компас! Он покажет трубу", "A gift: the compass shows a pipe"),
        "teach_turn": ("Подарок: волшебный поворот ставит трубу сам", "A gift: the magic turn sets a pipe for you"),
        "teach_hammer": ("Подарок: молот ставит сразу 3 трубы", "A gift: the hammer sets 3 pipes at once"),
        "exp_new": ("Новая экспедиция!", "A new expedition!"),
        "next_try_moves": ("В следующей попытке подарок: ходы +%d", "Next try: +%d bonus moves"),
        "next_try_compass": ("В следующей попытке: ходы +%d и компас", "Next try: +%d moves and a compass"),
        "closed_text": ("Эта попытка закрыта. Пополни жизни, и уровень начнётся заново.", "This attempt is over. Refill your lives and the level starts again."),
        "get_lives": ("Пополнить жизни", "Get lives"),
        "attempt_closed": ("Жизни кончились: попытка закрыта", "Out of lives: this attempt is over"),
        "mech_ice_title": ("Лёд!", "Ice!"),
        "mech_ice_text": ("Плитка во льду не крутится. Первое нажатие разбивает лёд, потом она поворачивается.", "A frozen tile won't turn. The first tap breaks the ice, then it turns."),
        "mech_leak_title": ("Дырявая труба!", "Leaky pipe!"),
        "mech_leak_text": ("Если вода попадёт в дырявую трубу, она утечёт. Поверни трубу поперёк воды.", "Water that reaches a leaky pipe drains away. Turn the pipe across the flow."),
        "mech_mill_title": ("Мельница!", "Windmill!"),
        "mech_mill_text": ("Доведи воду до мельницы, и она закрутится. Вода течёт через неё дальше, к остальным целям.", "Bring water to the windmill and it spins. Water flows on through it to the other goals."),
        "mech_honey_title": ("Мёд!", "Honey!"),
        "mech_honey_text": ("Из улья течёт мёд. Мёд нужен только медовым горшкам, а пруды, грядки и мельница ждут воду. Не давай им смешаться!", "Honey flows from the hive. Only honey pots want honey; ponds, gardens and windmills want water. Don't let them mix!"),
        "honey_mixed": ("Мёд и вода смешались! Разверни трубу", "Honey and water mixed! Turn a pipe away"),
        "mech_fog_title": ("Туман!", "Fog!"),
        "mech_fog_text": ("Туман прячет плитки. Первое нажатие открывает плитку бесплатно, а рядом с водой туман уходит сам.", "Fog hides tiles. The first tap reveals a tile for free, and fog clears next to the water."),
        "mech_gate_title": ("Шлюз!", "Sluice gate!"),
        "mech_gate_text": ("Закрытый шлюз не пускает воду. Нажми, чтобы поднять заслонку. Шлюз не поворачивается.", "A closed gate stops the water. Tap to lift it. Gates don't turn."),
        "got_it": ("Понятно!", "Got it!"),
        "boss_level": ("Босс! Уровень %d · монеты ×2", "Boss! Level %d · coins ×2"),
        "golden_level": ("Золотой уровень %d · монеты ×3", "Golden level %d · coins ×3"),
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
        "ad_limit": ("На сегодня видео за бустеры закончились. Завтра будут снова!", "No more booster videos today. Come back tomorrow!"),
        "contact_us": ("Написать нам", "Contact us"),
        "privacy_policy": ("Политика конфиденциальности", "Privacy policy"),
        "exp_late": ("Награды прошлой экспедиции", "Last expedition's rewards"),
        "got_boosters": ("бустеры: %d", "boosters: %d"),
        "gems_short": ("%d · у тебя %d", "%d · you have %d"),
        "lives_free": ("жизни без лимита", "unlimited lives"),
        "rw_stars": ("для острова", "for island"),
        "rw_stars_chest": ("для сундука", "for a chest"),
        "rw_coins": ("монеты", "coins"),
        "video_not_done": ("Видео не досмотрено, награды нет", "Video not finished, no reward"),
        "x2_done": ("Монеты уже удвоены", "Coins already doubled"),
        "rw_shells": ("ракушки", "shells"),
        "moves_to_coins": ("%@ → +%d", "%@ → +%d"),
        "leak_plaque": ("Утечка! Поверни дырявую трубу", "Leak! Turn the leaky pipe"),
        "lose_leak": ("Вода утекла в дырявую трубу. Поверни её поперёк!", "The water drained into a leaky pipe. Turn it across!"),
        "no_lives": ("Жизни кончились", "Out of lives"),
        "daily": ("Подарки", "Gifts"),
        "need_gems": ("Не хватает кристаллов", "Not enough gems"),
        "restore": ("Восстановить покупки", "Restore purchases"),
        "restored": ("Покупки восстановлены", "Purchases restored"),
        "store_off": ("Магазин сейчас недоступен", "The store is unavailable right now"),
        "store_pending": ("Покупка ждёт подтверждения", "The purchase is waiting for approval"),
        "starter": ("Набор новичка", "Starter pack"),
        "starter_sub": ("Всё для старта", "All you need to start"),
        "tab_gems": ("Кристаллы", "Gems"),
        "tab_coins": ("Монеты", "Coins"),
        "piggy": ("Медовый кувшин", "Honey jug"),
        "piggy_ready": ("Можно открыть!", "Ready to open!"),
        "piggy_more": ("Ещё %d до открытия", "%d more to open"),
        "piggy_add": ("+%d в медовый кувшин", "+%d to the honey jug"),
        "stuck_title": ("Застрял?", "Stuck?"),
        "stuck_sub": ("Набор помощи для трудного уровня", "A helping hand for a tough level"),
        "backpack_title": ("Рюкзак путника", "Explorer's backpack"),
        "backpack_sub": ("Ракушки сразу и подарки в дорогу", "Shells right now and gifts for the road"),
        "once_only": ("Можно купить только один раз", "Can be bought only once"),
        "popular": ("Популярно", "Popular"),
        "best": ("Выгодно", "Best value"),
        "thanks": ("Спасибо!", "Thank you!"),
        "unlimited_1h": ("1 час бесконечных жизней", "1 hour of unlimited lives"),
        "refill": ("Все жизни", "All lives"),
        "push_miss": ("Панда скучает! Острову нужна вода", "The panda misses you! The island needs water"),
        "for_gems": ("за %d кристаллов", "for %d gems"),
        "nothing_to_restore": ("Нечего восстанавливать", "Nothing to restore"),
        "lives_out_title": ("Нет жизней", "Out of lives"),
        "lives_out_btn": ("Нет жизней", "No lives"),
        "lives_out_sub": ("нажми, чтобы вернуть", "tap to get them back"),
        "unlimited_btn": ("Час без лимита", "Unlimited hour"),
        "video_life": ("Жизнь за видео", "Life for a video"),
        "ad_loading": ("видео загружается", "video is loading"),
        "ad_lives_done": ("На сегодня видео закончились", "No more videos today"),
        "refill_sub": ("до полных за %d кристаллов", "fill up for %d gems"),
        "lives_n": ("Жизни %d/%d", "Lives %d/%d"),
        "video": ("Видео", "Video"),
        "bonus_moves": ("Подарок на этот уровень: ходы +%d", "Gift: +%d moves for this level"),
        "free_compass": ("Подарок: компас покажет трубу", "Gift: the compass shows a pipe"),
        "notify_title": ("Напомнить?", "Remind you?"),
        "notify_text": ("Панда скажет, когда жизни восстановятся и подарок будет ждать", "The panda will tell you when lives are full and a gift is waiting"),
        "yes": ("Да", "Yes"),
        "not_now": ("Не сейчас", "Not now"),
        "push_lives": ("Жизни восстановились! Вода ждёт", "Lives are full! The water is waiting"),
        "push_gift": ("Сегодняшний подарок ждёт тебя", "Today's gift is waiting for you"),
        "push_exp_chapter": ("Глава экспедиции пройдена! Награда ждёт", "An expedition chapter is done! Your reward is waiting"),
        "push_build": ("Звёзд хватает на постройку! Остров ждёт", "You have the stars to build! The island is waiting"),
        "push_exp_end": ("Экспедиция закончится завтра: успей забрать призы", "The expedition ends tomorrow: grab your prizes"),
        "great": ("Отлично", "Great"),
        "lose_text_far": ("Попробуй другой путь!", "Try another path!"),
        "restart_title": ("Начать заново?", "Start over?"),
        "restart": ("Заново", "Restart"),
        "island_built": ("Построен", "Built"),
        "island_locked": ("Откроется позже", "Opens later"),
        "lives_full": ("Все жизни на месте", "Lives are full"),
        "levels_range": ("Уровни %d–%d", "Levels %d–%d"),
        "exp_title": ("Экспедиция", "Expedition"),
        "exp_locked": ("Экспедиция откроется на уровне %d", "The expedition opens at level %d"),
        "exp_over": ("Экспедиция закончилась. Новая скоро!", "The expedition is over. A new one soon!"),
        "exp_days": ("%d д %d ч", "%dd %dh"),
        "exp_hours": ("%d ч %d мин", "%dh %dm"),
        "exp_chapter": ("Глава %d", "Chapter %d"),
        "exp_prize": ("Главный приз", "Grand prize"),
        "exp_ch1": ("В путь на плоту", "Off on a sky raft"),
        "exp_ch2": ("Тайная лагуна", "The hidden lagoon"),
        "exp_ch3": ("Старый акведук", "The old aqueduct"),
        "exp_ch4": ("Вершина мира", "Top of the world"),
        "exp_ch5": ("Радужный фонтан на твой остров", "A rainbow fountain for your island"),
        "exp_how": ("Побеждай на уровнях и собирай ракушки. Чем больше ходов осталось, тем больше ракушек.", "Win levels to collect shells. More moves left means more shells."),
        "exp_claim": ("Забрать", "Claim"),
        "exp_ch5_again": ("Сундук экспедиции с кристаллами", "Expedition chest of gems"),
        "open_chest": ("Открыть", "Open"),
        "exp_soon": ("Новая экспедиция скоро", "A new expedition is coming soon"),
        "exp_done": ("Экспедиция пройдена!", "Expedition complete!"),
        "exp_next": ("Новая экспедиция через %@", "Next expedition in %@"),
        "got_coins": ("%d монет", "%d coins"),
        "got_gems": ("%d кристаллов", "%d gems"),
        "exp_need": ("Нужно ещё %d", "%d more needed"),
        "intro_1": ("Небесные острова засохли. Старые акведуки стоят пустые.", "The sky islands dried up. The old aqueducts stand empty."),
        "intro_2": ("Но Панда нашла в лесу волшебный родник!", "Then Panda found a magic spring deep in the forest!"),
        "intro_3": ("Поворачивай каналы, верни воду, и острова снова зацветут!", "Turn the channels, bring the water back, and the islands will bloom again!"),
        "intro_next": ("Дальше", "Next"),
        "intro_go": ("Вперёд!", "Let's go!"),
        "intro_skip": ("Пропустить", "Skip"),
        "map": ("Карта", "Map"),
        "map_later": ("Дальше откроется позже", "Opens later"),
        "map_locked": ("Сначала пройди уровень %d", "Finish level %d first"),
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
        "star_chest": ("Звёздный сундук", "Star chest"),
        "exp_chapter_done": ("Глава пройдена!", "Chapter complete!"),
        "come_tomorrow": ("Завтра будет новый", "New one tomorrow"),
        "privacy": ("Конфиденциальность", "Privacy"),
        "built": ("Построено!", "Built!"),
        "life_for_ad": ("Жизнь за видео", "Life for a video"),
        "ad_not_ready": ("Видео пока не готово", "Video not ready yet"),
        "moves_for_ad": ("+3 хода за видео", "+3 moves for a video"),
        "have_of": ("У тебя %d из %d", "You have %d of %d"),
        "vibration": ("Вибрация", "Vibration"),
        "credits": ("Авторы", "Credits"),
        "continue": ("Продолжить", "Continue"),
        "att_title": ("Реклама по интересам", "Ads that fit you"),
        "att_text": ("Видео за награды в игре смотрят только по желанию. На следующем шаге можно разрешить подбирать их по интересам. Выбор всегда можно изменить в настройках телефона.", "Reward videos in this game are always your choice. On the next step you can allow them to be picked by your interests. You can change this any time in the phone settings."),
        "exp_chapter_title": ("Глава %d. %@", "Chapter %d: %@"),
        "exp2_title": ("Зимний праздник", "Winter Festival"),
        "exp2_new": ("Зимний праздник!", "Winter Festival!"),
        "exp2_ch1": ("С горы на санках", "Sledding downhill"),
        "exp2_ch2": ("Ледяная пещера", "The ice cave"),
        "exp2_ch3": ("Зимняя мельница", "The winter mill"),
        "exp2_ch4": ("Праздничная ночь", "Festive night"),
        "exp2_ch5": ("Праздничная ёлка на твой остров", "A festive tree for your island"),
        "exp2_how": ("Побеждай на уровнях и собирай подарки. Чем больше ходов осталось, тем больше подарков.", "Win levels to collect gifts. More moves left means more gifts."),
        "rw_gifts": ("подарки", "gifts"),
        "exp_bonus_how": ("Все главы пройдены! Сундук за каждые %d ракушек.", "All chapters done! Every %d more shells open a bonus chest."),
        "exp2_bonus_how": ("Все главы пройдены! Сундук за каждые %d подарков.", "All chapters done! Every %d more gifts open a bonus chest."),
        "exp_bonus_title": ("Бонусный сундук!", "Bonus chest!"),
        "backpack2_sub": ("Подарки сразу и бустеры в дорогу", "Gifts right now and boosters for the road"),
        "push_exp_new": ("Новая экспедиция началась! Главы и главный приз ждут", "A new expedition has begun! New chapters and a grand prize await"),
        "push_exp2_new": ("Зимний праздник начался! Собирай подарки и получи ёлку на остров", "The Winter Festival has begun! Collect gifts and win the festive tree"),
        "notify2_text": ("Панда скажет, когда начнётся новая экспедиция и когда тебя ждёт награда за главу", "The panda will tell you when a new expedition starts and when a chapter reward is waiting"),
        "wk_shells_x2": ("Экспедиция ×2", "Expedition ×2"),
        "wk_coins_x2": ("Монеты ×2", "Coins ×2"),
        "wk_free_compass": ("Компас в подарок", "Free compass"),
        "wk_shells_x2_text": ("Пока идёт событие, каждая победа приносит экспедиции вдвое больше.", "While the event is on, every win brings twice as much for the expedition."),
        "wk_coins_x2_text": ("Пока идёт событие, каждая победа приносит вдвое больше монет.", "While the event is on, every win pays double coins."),
        "wk_free_compass_text": ("Пока идёт событие, на каждом уровне один компас бесплатно.", "While the event is on, one compass is free on every level."),
        "wk_ends_in": ("До конца", "Ends in"),
        "wk_starts_in": ("До начала", "Starts in"),
        "mech_count_title": ("Счётная плитка!", "Counting tile!"),
        "mech_count_text": ("Число на плитке показывает, сколько раз её ещё можно повернуть. На нуле она больше не повернётся. Сначала подумай, потом крути.", "The number on the tile shows how many more times it can turn. At zero it locks in place. Think first, then turn."),
        "jam_title": ("Плитка застряла", "The tile is stuck"),
        "jam_text": ("Поворотов ей уже не хватит, и так уровень не пройти. Начни заново или поверни её бустером.", "It doesn't have enough turns left, so the level can't be won like this. Start again or turn it with a booster."),
        "jam_free": ("В этот раз бесплатно", "Free this time"),
        "no_turns": ("Повороты кончились", "No turns left"),
        "dda_hint": ("Панда подсказывает: начни с этой трубы", "The panda's tip: start with this pipe"),
        "praise_1": ("Отлично!", "Great!"),
        "praise_2": ("Супер!", "Super!"),
        "praise_3": ("Великолепно!", "Brilliant!"),
        "plus5_coins_once": ("За монеты ходы даются один раз за попытку", "Moves for coins: once per try"),
        "ax_channel": ("Канал", "Channel"),
        "ax_spring": ("Родник", "Spring"),
        "ax_pond": ("Пруд", "Pond"),
        "ax_garden": ("Грядка", "Garden"),
        "ax_rock": ("Камень", "Rock"),
        "ax_hive": ("Улей", "Beehive"),
        "ax_honeypot": ("Медовый горшок", "Honey pot"),
        "ax_open": ("открыт", "open"),
        "ax_closed": ("закрыт", "closed"),
        "ax_water": ("с водой", "with water"),
        "ax_full": ("заполнено", "filled"),
        "ax_locked": ("не поворачивается", "does not turn"),
        "ax_turns": ("осталось поворотов: %d", "turns left: %d"),
        "ax_back": ("Назад", "Back"),
        "ax_lives": ("Жизни", "Lives"),
        "soon_title": ("Все уровни пройдены!", "All levels done!"),
        "soon_text": ("Панда уже строит мост к новым островам. Новые уровни скоро, а пока сыграй ещё раз в лучшие.", "The panda is building a bridge to new islands. New levels are coming soon; meanwhile, play the best ones again."),
        "soon_play": ("Играть дальше", "Keep playing"),
        "share": ("Поделиться", "Share"),
    ]
}

/// "N moves" with the right plural form in every language (CLDR rules for the 20 languages).
func movesWord(_ n: Int) -> String {
    let m10 = n % 10, m100 = n % 100
    /// Slavic: one / few / many (ru, uk; pl has no "one" for 21, 31…)
    func slavic(_ one: String, _ few: String, _ many: String, polish: Bool = false) -> String {
        if n == 1 || (!polish && m10 == 1 && m100 != 11) { return one }
        return (2...4).contains(m10) && !(12...14).contains(m100) ? few : many
    }
    switch Loc.lang {
    case "ru": return "\(n) " + slavic("ход", "хода", "ходов")
    case "uk": return "\(n) " + slavic("хід", "ходи", "ходів")
    case "pl": return "\(n) " + slavic("ruch", "ruchy", "ruchów", polish: true)
    case "en": return n == 1 ? "1 move" : "\(n) moves"
    case "de": return n == 1 ? "1 Zug" : "\(n) Züge"
    case "fr": return n <= 1 ? "\(n) coup" : "\(n) coups"
    case "es": return n == 1 ? "1 movimiento" : "\(n) movimientos"
    case "it": return n == 1 ? "1 mossa" : "\(n) mosse"
    case "pt-BR": return n <= 1 ? "\(n) jogada" : "\(n) jogadas"
    case "nl": return n == 1 ? "1 zet" : "\(n) zetten"
    case "sv": return "\(n) drag"
    case "tr": return "\(n) hamle"
    case "id": return "\(n) langkah"
    case "vi": return "\(n) lượt"
    case "th": return "\(n) ตา"
    case "ja": return "\(n)手"
    case "ko": return "\(n)번 이동"
    case "zh-Hans": return "\(n)步"
    case "zh-Hant": return "\(n)步"
    case "ar":
        // Arabic: 1 / 2 (dual) / 3–10 (plural) / 11+ (singular); the number kept left-to-right
        let w = n == 1 ? "حركة واحدة" : n == 2 ? "حركتان" : (3...10).contains(m100) ? "حركات" : "حركة"
        return n <= 2 ? w : "\u{2066}\(n)\u{2069} " + w
    default: return "\(n) " + L("moves").lowercased()
    }
}

private func rawL(_ key: String) -> String {
    guard let e = Loc.table[key] else { return key }
    switch Loc.lang {
    case "ru": return e.ru
    case "en": return e.en
    default: return Loc.strings(Loc.lang)[key] ?? e.en
    }
}

/// Arabic: each number token ("18:12", "4/5", "11–20", "+5", "−1", "12 000") is kept left-to-right
/// as ONE piece inside the right-to-left line. Plain strings and formatted ones go through the same place.
func arIsolate(_ s: String) -> String {
    guard Loc.lang == "ar" else { return s }
    return s.replacingOccurrences(of: "[+\\-−]?\\d+(?:(?: \\d{3})+|(?:[:/.,×–\\-]\\d+)+)?%?",
                                  with: "\u{2066}$0\u{2069}", options: .regularExpression)
}

func L(_ key: String) -> String { arIsolate(rawL(key)) }

func L(_ key: String, _ args: CVarArg...) -> String {
    arIsolate(String(format: rawL(key), arguments: args))
}

/// Full number with thin groups: 12 000 (shop amounts are never shortened).
func fmtFull(_ n: Int) -> String {
    var s = String(n), out = ""
    while s.count > 3 { out = " " + String(s.suffix(3)) + out; s.removeLast(3) }
    return s + out
}

/// One number style everywhere: 1 250, 12.3K, 1.2M.
func fmt(_ n: Int) -> String {
    if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
    if n >= 100_000 { return String(format: "%.0fK", Double(n) / 1_000) }
    if n >= 10_000 { return String(format: "%.1fK", Double(n) / 1_000) }
    if n >= 1_000 { return "\(n / 1000) \(String(format: "%03d", n % 1000))" }
    return "\(n)"
}
