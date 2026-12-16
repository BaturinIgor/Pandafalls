# Panda Falls: review round 1

Date: 16 Dec 2026. Material: screenshots `screens-r1` (one commit old), current code in `PandaFalls/`, `levels.json` (120 levels), `reports/bot_playtest.md`, the art in `Resources/Art`, and the owner's rules in `CLAUDE.md`, `docs/*`.
Release bar: every reviewer's average must be at least 9.0. This round, no reviewer is close to it.

**Summary.** The Gemini art is strong and consistent. The core rotate-and-flow loop works, and every level is proven solvable. The problems are everywhere else:

- No sound at all.
- No tutorial.
- The win has no celebration moment.
- 10 of the 13 home/level buttons lead to "Скоро".
- Coins and gems do nothing.
- The tile tap targets are 27–35 pt on phones.
- The 120 levels use only 4 channel types and 2 goals that behave the same, while the art folder already has gates, leaks, ice, honey, fog, splits and cracks that no level uses.

---

## 1. Loyal player (cozy puzzler fan: Royal Match, Gardenscapes, Water Connect Flow)

| # | Criterion | Score | Why |
|---|---|---|---|
| 1 | First impression (60 s) | 7 | The home island and red panda are charming. Then level 1 is a 3x4 board with no guidance: I tapped around until water flowed. |
| 2 | Beauty of the art | 8 | Painterly, warm, one style. The level background is pretty. The board stone is grey and dull next to it. |
| 3 | Puzzle fun | 6 | Satisfying when the water snakes through. Many tiles are pure decoys, so often I am just tracing one path. |
| 4 | Difficulty curve | 6 | Levels 1–10 are fine. From level 41 every board is 6x8 at about 60% win for the average player, with no easy "breather" levels and no marked boss. |
| 5 | Juice / dopamine | 5 | The tile spin and water front are nice. The win popup covers the board before the water reaches the pond. There is no burst, no coin flight, no confetti. |
| 6 | Island meta | 6 | Seeing the island repaired is lovely. A build is one tap plus a 0.6 s crossfade, with no ceremony. The bubble always shows a bridge. |
| 7 | Rewards feel | 5 | +1 star and +N coins, but the coins buy nothing, so the coin count-up means nothing. |
| 8 | Content I can see | 5 | 5 islands and 120 levels, but the island is the only thing to do. Daily, event, offer, album, friends and shop all say "Скоро". |
| 9 | Sound and music | 1 | There is no audio in the app. |
| 10 | Reason to come back tomorrow | 3 | Lives refill, and that is the only reason. There is no daily gift (the button has a red "!" but is fake) and no streak. |

**Average: 5.2**

## 2. Harsh player (quits fast, hates cheap or confusing)

| # | Criterion | Score | Why |
|---|---|---|---|
| 1 | First 60 seconds | 6 | Looks premium. No tutorial and no sound make it feel unfinished. |
| 2 | Clarity: what do I do? | 5 | Nothing says "tap a tile to turn it" (the string exists but is never used). The dry pond reads as a manhole. |
| 3 | Dead buttons | 3 | Settings, Подарки, Рейтинг (twice), event card, offer cloud, Магазин, Друзья, Альбом, hammer and booster refills all give a "Скоро" toast. Two of them carry red notification dots. That feels like a fake. |
| 4 | Fairness | 4 | The back arrow silently takes a life once I have made one move, with no confirmation. After a loss there is no "Try again", only "Сдаться", which takes a life and sends me home. |
| 5 | Stability | 7 | No crash paths seen, and it works offline. A few state bugs are listed below. |
| 6 | Visual polish | 7 | Nice art, but the progress-bar island badge and chest float away from the bar on phone and Pro Max, and the "Ходы" label sits outside its plaque. |
| 7 | Readability / touch | 5 | Tiles are 27 pt on SE and 31 pt on iPhone (Apple's minimum is 44). The lives timer "4 · 19:59" shrinks to about 8 pt. |
| 8 | Ad pressure | 8 | Rewarded ads only, opt-in. Good. |
| 9 | Do I want to keep playing? | 4 | Same board look and same two goals for 120 levels, and nothing to spend on. |
| 10 | Sound | 1 | Silent. |

**Average: 5.0**

## 3. Game designer

| # | Criterion | Score | Why |
|---|---|---|---|
| 1 | Core mechanic clarity | 6 | Rotate-to-connect is instantly known to genre fans. Goals accept water from any side, which is forgiving and clear. |
| 2 | Puzzle depth / "aha" | 5 | Leaking is free and decoys are free, so a solution is just "find one path". Locked tiles (`c!`, `s!`) are the only constraint. Only 6 cross tiles in the whole game. |
| 3 | Difficulty curve | 6 | Calibrated to bots (good). Levels 41–120 are a flat plateau at 6x8 / 50–65%. Spikes at 50 and 60 (26%) are not framed as bosses. Level 1 lets a novice bot fail 32% of the time with 13 moves for 2 turns, which means the board is misleading for a first level. |
| 4 | Mechanic variety | 3 | Pond and garden play identically. Unused art already exists for gate, leak, ice, honey pond, fog, split, crack, rain booster, fish and windmill goals. |
| 5 | Tutorial / first session | 3 | None. `hand_point`, `tap_to_turn` and `lead_water` exist but are unused. |
| 6 | Dopamine moments | 5 | Missing: a held win beat, goal-fill bursts (`lastFilled` is published but no view reads it), the cascade of leftover moves played on the board, and a build ceremony. |
| 7 | Meta loop | 6 | Stars to island steps is clear and visible (rule 15 met). It is thin: one currency does all the work. |
| 8 | Long-term goal | 4 | 110 stars finish everything at about level 110. After that come repeated levels and an "Остров восстановлен!" toast forever. |
| 9 | Retention hooks (D1/D7/D30) | 2 | No daily gift, streak, event, chest or notifications. Every visible hook is "Скоро". |
| 10 | F2P friendliness | 7 | Generous moves, rewarded +3 moves and a rewarded life make everything beatable for free. |
| 11 | Economy sinks and sources | 3 | Coins have no sink. Gems have no source (20 at start, which covers exactly one +5 moves). Boosters have no source. |
| 12 | Content volume | 5 | 120 levels is about one to two weeks for an engaged player. |

**Average: 4.6**

## 4. UI artist

| # | Criterion | Score | Why |
|---|---|---|---|
| 1 | Art quality | 8 | Gemini sprites are high quality: panda poses, island stages, buttons. |
| 2 | One consistent style | 8 | All wood, parchment and painterly. No code-drawn art found (rule kept). The scrim is a plain veil, which is acceptable. |
| 3 | Colourfulness | 7 | Home and backgrounds are colourful. The board is a large grey slab that dominates the level screen. Wet tiles are the only colour on it. |
| 4 | Readability of tiles | 6 | Channels are readable, but the dry pond (round stone well) and the garden (dark square) blend into the grey. Locked badges are small. |
| 5 | Hierarchy | 7 | Play button and build bubble are clear heroes. The home screen has 13 equally loud tappables, many of them dead. |
| 6 | Layout SE | 7 | Fits, with 16 pt margins. The lose popup (562 pt) fills almost all of the 647 pt screen. |
| 7 | Layout iPhone / Pro Max | 6 | Progress-bar badges are detached (bug B1). The board uses only about 48% of the screen width. Third goal socket is always empty. |
| 8 | Layout iPad | 5 | Capped at 520 pt: a small board in a huge sky, the panda and boosters lost in the corners. (The target is iPhone-only, so this is low priority.) |
| 9 | Use of board space | 4 | The board art's stone frame takes 41% of the width (`BoardArt.inner.width = 0.59`), so tiles are 27–35 pt on phones. |
| 10 | Text size rule (≥ 12 pt) | 6 | `GameText` uses `minimumScaleFactor(0.6)` everywhere. Size-12 labels can drop to 7 pt, and the lives pill timer visibly does. |
| 11 | Motion polish | 6 | Press squash, bob, pulse and tile spring are nice. The win and build moments are flat. |

**Average: 6.4**

## 5. Monetization + QA

| # | Criterion | Score | Why |
|---|---|---|---|
| 1 | Rewarded placements | 6 | +3 moves on lose and a life at 0 lives are right. Missing: booster for an ad, double coins on win, daily chest. |
| 2 | Ad-not-ready handling | 5 | Ad buttons are always orange. A tap gives a toast. They should read `Ads.rewardedReady` and grey out, per rule 11. |
| 3 | Gem economy | 3 | No source, so the green +5 button (the main lose CTA) is grey for almost every player after the first loss. Price never escalates. |
| 4 | Coin economy | 2 | Earned, never spent. Shown in the HUD as if it matters. |
| 5 | Booster economy | 3 | 3 compass and 1 free turn for life. At 0 the button stays coloured and says "Скоро". The hammer shows "1" but is permanently disabled. |
| 6 | Lives fairness | 5 | Back with moves spent costs a life silently. Unlimited ad continues make lives nearly meaningless. |
| 7 | Crash safety | 8 | Guards everywhere. The missing-levels fallback cannot crash (but it softlocks, see B10). |
| 8 | State / logic bugs | 6 | See the bug list: double compass spend, reward paid only on button tap, wrong analytics. |
| 9 | Analytics correctness | 6 | `movesUsed` is wrong after an ad continue. Win is tracked before the reward is paid. |
| 10 | Compliance (ATT, UMP, privacy) | 7 | Privacy manifest is correct (Tracking false, no domains key). ATT is asked after level 6 (good). There is no UMP "privacy options" entry point, which Google requires for EU users, because Settings is "Скоро". |

**Average: 5.2**

---

## Overall average: (5.2 + 5.0 + 4.6 + 6.4 + 5.2) / 5 = **5.3 / 10**

---

## TOP 20 fixes (ordered by impact on the score)

1. **Win celebration beat.**
   - Wrong: the popup appears 0.3 s after the last tap, covering the water front (`BoardView.swift:289` delays up to order × 0.05 s) and any goal fill. `GameSession.lastFilled` is never used.
   - Where: `LevelView.swift:54,82`, `GameSession.swift:48`.
   - Fix:
     - Hold the popup for about 1.2 s after `.won`.
     - Burst each goal as it fills (`badge_burst`, `fx_sparkle_a/b`, `fx_ring`).
     - Switch the panda to `panda_wow`, then `panda_win`.
     - Play the leftover moves as a "cascade": each move becomes a coin flying to the HUD.
     - Then show the popup.
   - New art: no.
2. **Sound and music.**
   - Wrong: the app is silent, so rubric #16 scores 1.
   - Fix: tile click, water gurgle, pond splash, win jingle, coin ticks, build "thunk", and a calm looping track. Add a sound/music toggle (the save fields already exist).
   - New art: no. Needs audio files (CC0 or licensed), not Gemini.
3. **First-time tutorial (levels 1–3).**
   - Wrong: the `tap_to_turn` / `lead_water` strings and the `hand_point` art are unused, and a novice bot fails level 1 32% of the time.
   - Where: `Loc.swift:43-44`, `levels.json` level 1.
   - Fix:
     - Make level 1 a 3x3 board that needs 1 tap, with `hand_point` on that tile and the text on a `plaque`, the rest dimmed.
     - Level 2 shows the move counter.
     - Level 3 shows a locked tile.
   - New art: no.
4. **Bigger board and tap targets.**
   - Wrong: tiles are 27 pt (SE) to 35 pt (Pro Max) because the grid must fit in 59% × 54.5% of `board_island.png`.
   - Where: `BoardView.swift:233-251`.
   - Fix: target ≥ 44 pt tiles (≥ 40 pt on SE for 6x8). Let the grid use about 92% of the screen width and scale the island behind it.
   - New Gemini art: yes. "Floating grassy island seen from straight above, with a large flat light-sandstone plaza in the middle that takes 85% of the width and 75% of the height. Thin mossy stone rim, small flowers and mushrooms only on the outer grass edge, two tiny waterfalls on the sides. Warm painterly cozy style like the existing island art. Magenta #FF00FF background. No frames, no circles, no borders, no text." A warmer sandstone plaza also fixes the "grey slab" colour complaint.
5. **Remove the fake "Скоро" hooks.**
   - Wrong: the daily button has a permanent red "!" (`dot: true`). The event card has a red dot. Settings, rating, offer and the bottom bar are full colour but dead. This breaks rule 11 and the harsh player's trust.
   - Where: `HomeView.swift:65,75,76,80-92,205`.
   - Fix:
     - Implement **Daily gift**: a 7-day calendar popup on `panel_parchment` with `cur_gift`, coins, boosters and gems.
     - Implement a **Settings** popup: sound, music, language, privacy options (UMP), restore. Use `toggle_on` / `toggle_off`.
     - Grey out and remove the dots from everything else.
     - Drop the duplicate "Рейтинг" side button.
   - New art: no.
6. **Economy sinks and sources.**
   - Wrong: coins have no sink, and gems and boosters have no source.
   - Where: `Player.swift:13-15,105-112`, `LevelView.swift:61,130-142`.
   - Fix:
     - Add a booster shop popup (coins → compass, free turn, hammer).
     - Give gems from island completion and day 7 of the daily gift.
     - Escalate the +5 moves price (20 → 40 → 60 gems per attempt).
     - At 0 count, a booster button opens "1 for a video / 1 for N coins" instead of "Скоро".
   - New art: no (`cur_*` and `bst_*` exist).
7. **Mechanic variety with art that already exists.**
   - Wrong: 120 levels use only s/c/t/e plus locks. Pond and garden behave the same.
   - Where: `Board.swift`, `tools/gen_levels.py`, `levels.json`.
   - Fix: introduce one mechanic every 8–10 levels:
     - gate (`ch_*_gate`, toggles every N moves)
     - leak (`ch_*_leak`, a wet leak fails the level, or costs a goal)
     - ice (`ov_ice`, the first tap only cracks it)
     - honey pond (`ov_pond_honey`, needs two inflows)
     - fog (`ov_fog`, hides a tile until it is wet)
     - split (`ov_split`)
     - cracked rock for the hammer (`ov_crack_*`)
     - windmill goal (`goal_windmill`, `windmill_body` / `windmill_blades` spin when wet)
   - New art: no.
8. **Lose popup and quit flow.**
   - Wrong:
     - The back arrow takes a life silently (`LevelView.swift:103-108`).
     - There is no Retry (the `retry` string is unused).
     - "Вода почти дошла!" is shown even when it is not true (`Loc.swift:23`).
     - The remaining goals are not shown.
   - Fix:
     - Add a custom "Leave level? You will lose a life" popup on `panel_parchment_small` with `btn_red` / `btn_green`.
     - On the lose popup, show the remaining goal icons with counts.
     - Make "Сдаться" become "Try again (−1 life)", plus a small home button.
   - New art: no.
9. **Build ceremony.**
   - Wrong: a build is a 0.6 s crossfade, and the bubble always shows `build_ghost_bridge` (`HomeView.swift:133`).
   - Fix:
     - Fade the bubble out, then a puff of `fx_leaf` / `fx_sparkle`, then the new island fades in with a short scale-pulse of the backdrop (fade only, no slide).
     - `panda_wow` appears and a short "+mill!" ribbon (`win_ribbon`) is shown.
     - Use a ghost icon per step (`Island.stepNames`).
   - New Gemini art: yes. Eight "ghost blueprint" icons in the same translucent-blue style as `build_ghost_bridge`: windmill, wooden bridge, vegetable garden bed, rope swing, small cottage, string of paper lanterns, small airship, waterfall. Square, magenta background, no frames.
10. **Progress bar and moves plaque geometry.**
    - Wrong: `progress_track` is 3.3:1 but is framed at 6.67:1, so the island badge and chest float far from the bar (visible on the phone and Pro Max home). `plaque` is 2.73:1 but framed at 1.15:1, so it renders tiny and "Ходы" floats above it.
    - Where: `Components.swift:210-224`, `LevelView.swift:229-240`.
    - Fix: frame both by `Art.aspect(...)`. Put the plaque label inside the art.
    - New art: no.
11. **Pay the win at the moment of winning.**
    - Wrong: stars, coins and level+1 are granted only when "Дальше" is tapped (`LevelView.swift:159-168`). Killing the app on the win popup loses the win, yet analytics already logged "win".
    - Fix: pay in `onChange(.won)` and make the button navigation only.
    - New art: no.
12. **Text never below 12 pt.**
    - Wrong: `GameText` `minimumScaleFactor(0.6)` (`Theme.swift:279`). The lives pill "4 · 19:59" renders at about 8 pt (`HomeView.swift:56`, `Components.swift:133`).
    - Fix: clamp the scale so the result stays ≥ 12 pt. Show only the timer "19:59" in the pill, with the life count on the heart (`count_badge`). Widen pills to the art's real aspect (2.65:1).
    - New art: no.
13. **Goal bar layout.**
    - Wrong: at most 2 goal kinds, so the right socket is always empty, and with 2 kinds the bar is lopsided (centre plus left).
    - Where: `LevelView.swift:184-212`.
    - Fix: 1 goal goes in the centre, 2 goals go left and right. Once item 7 lands, use the third socket for the new goal types (windmill, honey). Pulse the icon and fly a sparkle to it when a goal fills.
    - New art: no.
14. **Difficulty sawtooth and bosses.**
    - Wrong: levels 41–120 sit flat at 6x8 with about 50–65% average-bot win. The 26% spikes (50, 60) are unannounced.
    - Fix:
      - After every hard level, add 1–2 relief levels (≥ 85%).
      - Every 10th level is a marked boss: `node_boss` on the Play button, "Hard level" plaque, 2 stars reward.
      - Vary board shapes, not only 6x8.
    - New art: no.
15. **Content runway.**
    - Wrong: 110 stars finish all 5 islands around level 110. After that there is a toast and an endlessly pulsing "Остров восстановлен!" bubble (`HomeView.swift:105`).
    - Fix: generate 300+ levels, plan islands 6–10, and keep island 5's end state as "coming soon" with a greyed island card.
    - New Gemini art: yes, later. Island 6+ base and steps, same series as `island_N_stepK`.
16. **Ad readiness and placements.**
    - Wrong: ad buttons ignore `Ads.rewardedReady` (`LevelView.swift:391`, `HomeView.swift:173`).
    - Fix:
      - When no ad is loaded, grey the button out with a short label such as "Видео скоро".
      - Cap the +3 moves ad at 2 per attempt.
      - Add a "double coins for a video" button on the win popup and a "booster for a video" option.
    - New art: no.
17. **Booster buttons states.**
    - Wrong: the hammer shows count "1" but is always disabled (`LevelView.swift:140`). The compass and free turn at count 0 stay coloured.
    - Fix: implement the hammer (break a rock or a cracked tile into a straight, `ov_crack_*`), or show it greyed without a count. At 0 count, show `pill_plus` instead of the number.
    - New art: no.
18. **Moves alarm relative to the budget.**
    - Wrong: the alarm is fixed at ≤ 5 (`LevelView.swift:230`), so on 7-move levels it fires after 2 taps.
    - Fix: alarm at `min(5, max(2, moves / 5))`.
    - New art: no.
19. **Goal readability on the board.**
    - Wrong: the dry pond looks like a manhole and the garden looks like a dirt tile. Neither reads as "needs water" next to the grey channels.
    - Fix: gentle pulse or bob on unfilled goals, `fx_tear` drops above them, `goal_drop` ghost.
    - New Gemini art (optional): "dry cracked-mud pond with a sad little fish flopping, in a mossy stone ring, top-down tile, painterly cozy style, magenta background, no frame". Same treatment for "wilted flower bed in a wooden box".
20. **Small logic and analytics bugs.** Bugs B3, B4, B9, B10 and B11 below.
    - New art: no.

---

## Bugs found

| # | File:line | Bug |
|---|---|---|
| B1 | `UI/Components.swift:213,221-222` | `progress_track` (499x151, 3.3:1) is framed `width × 0.15·width` (6.67:1). `scaledToFit` draws it about half as wide, so the island badge and chest at `±width/2` float far from the bar (home on phone and Pro Max). |
| B2 | `UI/LevelView.swift:232,240` | `plaque` (2.73:1) is framed at `height·1.15 × height`. The plaque renders small and the "Ходы" label sits outside it (visible on the SE level screen). |
| B3 | `UI/LevelView.swift:133` + `Core/GameSession.swift:52-58` | Compass tapped again while a hint is showing picks the same cell, returns true, and spends another compass. |
| B4 | `UI/LevelView.swift:155` | `movesUsed` assumes +5 per extra purchase, but the ad continue gives +3 (`LevelView.swift:70`), so analytics are wrong. |
| B5 | `UI/LevelView.swift:103-108` | Back after any move silently costs a life. There is no confirmation. |
| B6 | `UI/LevelView.swift:159-168` | Reward and progress are paid only on the "Дальше" tap. An app kill or crash on the win popup loses the win, while `track("win")` (`:90`) has already fired. |
| B7 | `UI/HomeView.swift:133` | The build bubble always shows `build_ghost_bridge`, whatever the next step is (`Island.stepNames` unused). |
| B8 | `UI/HomeView.swift:75,83` | Permanent red notification dots on features that only say "Скоро". |
| B9 | `UI/HomeView.swift:105,155` | After the last island, `cost == nil`, so `affordable = true` and the "Остров восстановлен!" bubble pulses forever. |
| B10 | `UI/LevelView.swift:174-175` | The `LevelDef.empty` fallback has no goals and no turnable tiles. `isSolved` is only checked on tap, so the level can be neither won nor lost (soft-lock; back is free only because no move was made). |
| B11 | `UI/LevelView.swift:140` | Hammer shows count 1 but is always disabled. |
| B12 | `UI/LevelView.swift:391`, `UI/HomeView.swift:173` | Rewarded buttons never check `Ads.rewardedReady` (always look available). |
| B13 | `UI/Theme.swift:279` | `minimumScaleFactor(0.6)` lets text fall to 7–8 pt, breaking the ≥ 12 pt rule (lives pill timer, `MovesPlaque` 12 pt label). |
| B14 | `Core/Player.swift:13-15` + no gem source anywhere | Gems can only be spent, so after one +5 moves purchase the main lose CTA is grey forever. |
| B15 | `UI/LevelView.swift:187` + `Core/Levels.swift:51-56` | Goals are grouped by kind (max 2), so goal socket 3 is never used and the 2-goal layout is asymmetric. |
| B16 | `Core/Loc.swift:23` | The lose text says "the water is almost there" regardless of the board state. |
| B17 | `UI/LevelView.swift:54-58` vs `UI/BoardView.swift:289` | The win popup appears while the water-front animation (delay up to order × 0.05 s) is still running. The player never sees the pond fill. |
| B18 | `UI/HomeView.swift:65` | No UMP privacy-options entry point (Settings is "Скоро"). Google requires one for EU consent revocation. |
| B19 | `Core/GameSession.swift:22,48` | `lastFilled` is published but never consumed: the goal-fill burst is not implemented. |
| B20 | `UI/LevelView.swift:352` | The win coin count-up `Task` is not cancelled if the view disappears (harmless now, leaks on fast navigation). |

## Notes

- The "+3 moves for a video" button is in the current code but missing from the r1 screenshots. The current lose popup is 500 pt + ribbon, which fits SE (647 pt usable) with little room to spare.
- No rule violations found for code-drawn art, SF Symbols, emoji, system alerts or navigation. The privacy manifest matches the rule.
- The target is iPhone-only, so iPad screenshots show compatibility mode. The iPad score is weighted low.
