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

User property: island.
