# Panda Falls: Firebase Analytics events

| event | params | when |
|---|---|---|
| app_open | level | app start |
| screen_view | screen_name | home / level |
| level_start | level, moves, lives | level opens |
| level_end | level, result (win/out_of_moves/give_up/quit), moves_left, moves_used, extra_moves_bought, boosters_used | level ends |
| level_win | level | win (for funnels) |
| booster_use | booster (compass/turn), level | booster used |
| island_build | island, step, stars_spent | island step built |
| island_complete | island | island finished, next one opens |
| earn_virtual_currency | virtual_currency_name, value, source | coins/stars earned |
| spend_virtual_currency | virtual_currency_name, value, item_name | gems/coins spent |
| ad_show / ad_reward / ad_not_ready | placement (moves/life) | rewarded ad |
| ad_load_fail | error | rewarded failed to load |
| att_result | status | ATT answered (asked after level 6) |
| soon_tap | feature | tap on a feature that is not there yet |
| cloud_fail | error | Firestore write failed |
| event_start | event (expedition / weekend_shells_x2 / weekend_coins_x2 / weekend_free_compass), run, theme (expedition only) | an expedition season starts; a running weekend event is first seen |
| event_open | event (expedition_1, expedition_2 = theme number; weekend_<type>), shells (expedition), active 0/1 (weekend) | the expedition screen opens; the weekend card on home is tapped |
| event_step | event, run, step (1–5) | an expedition chapter is claimed |
| event_bonus | event, run, chest (1, 2, …) | a bonus chest past the top goal is opened |
| event_end | event (expedition_<theme number>: run, shells, steps; weekend_<type>) | the season is over (logged when the next one starts); the weekend event ended (logged on the next visit to home) |
| notification_open | id (exp_new, exp_chapter, exp_end, lives, build, gift0–2) | a local notification was tapped |
| push_preprompt | yes 0/1, ask (2 = the second popup, after the first claimed chapter) | our own "remind you?" popup answered |

User properties: island, rc_variant (Remote Config `ab_group`, "none" without one).

## Remote Config keys added in 1.1 (LiveOps)

| key | value | default | allowed |
|---|---|---|---|
| exp_theme | theme of the NEXT season to start: `falls`, `winter` or 1, 2 | empty: themes take turns by run | anything else = empty |
| weekend | JSON `{"type":"shells_x2"\|"coins_x2"\|"free_compass","from":"Fri 18:00","to":"Mon 06:00"}`, weekly, player's local time | empty: no event | anything that does not parse = no event |
| juice | 0 everything, 1 no idle motion, 2 only move feedback | 0 | 0…2 |
| nudge_after_s | seconds without a tap before the idle nudge | 8 | 3…120 |
| nudge_max | idle nudges per pause (0 = off) | 3 | 0…10 |
| ab_group | A/B group name, sent as user property `rc_variant` | empty ("none") | letters, digits, `_`, `-`, up to 36 |
