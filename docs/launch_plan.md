# Panda Falls: launch plan (draft, Dec 17 2026)

Owner: Igor (solo + AI). Budget ceiling for the test: $5–8k. Decisions marked (Igor) need his yes.

## Stage 0. Internal TestFlight (now → Dec 23)
- Igor and the internal group play builds daily; every phone note beats reviewer scores.
- Exit gate: reviewer average ≥ 8.5, no blocker/major bugs open, crash-free sessions ≥ 99.5% in Crashlytics.
- Feature freeze for 1.0 on Dec 23: after that only fixes, plus what 1.0 still needs to be worth testing: water sounds, the win finale, store page, and the first offer SKUs behind Remote Config flags (new IAP products need a binary, so they must be in 1.0). Event themes (more expeditions) go in 1.1 through Remote Config.

## Stage 1. Soft launch, measuring only (Jan 12 → Jan 26, decision Feb 2)
- Geos: Canada, Australia, New Zealand (English), plus Russian-speaking organic. (Igor)
- Paid test through Apple Search Ads (attribution built in, no IDFA): $3–5k for 3,000–5,000 installs, enough for money metrics; if the budget is smaller, call it a retention-only test.
- Count Russian-speaking organic players separately: retention only (App Store payments do not work there), never in money metrics.
- Store: title «Panda Falls: Water Puzzle», subtitle «Connect pipes, build islands», 6 screenshots with captions, EN + RU.
- Measure: D1, D7, D30, levels per day, share of players reaching levels 10 / 30 / 61 / 91, payer conversion, ARPDAU, ad views per DAU, CPI.

## Gates after 14 days of soft launch
| Metric | Go further | Iterate | Stop and rethink |
|---|---|---|---|
| D1 | ≥ 40% | 30–40% | < 30% |
| D7 | ≥ 15% | 9–15% | < 9% |
| D30 (forecast) | ≥ 5% | 3–5% | < 3% |
| Payer conversion (D7) | ≥ 2% | 1–2% | < 1% |
| CPI (ASA, CA/AU/NZ) | ≤ $3.5 | $3.5–5 | > $5 |
| Levels on day 1 | ≥ 15 | 10–15 | < 10 |
| ARPDAU (D7, paid geos) | ≥ $0.15 | $0.08–0.15 | < $0.08 |
| Rewarded views per DAU | ≥ 2.5 | 1.5–2.5 | < 1.5 |

## Stage 2. Content and LiveOps (Jan → Feb)
- 1.1: rotating 14-day expeditions (winter theme art ready), weekend events, more levels (to 300).
- A/B through Remote Config: price of +5 moves, video boosters per day, «5 levels then home» rule.
- Cross-promo from «Жуки» and a public TestFlight link.

## Stage 3. Worldwide launch
- Only after the Stage 1 gates are in the «Go further» column.
- Attribution: SKAN / AdAttributionKit only, no IDFA-based MMP (the app declares no tracking: NSPrivacyTracking=false). Set the SKAN conversion schema before Stage 1.

## If the gates say stop
- Two weeks of fixes aimed at the weakest gate, one more measured week. If still in the stop column, Panda stays live without paid UA and time moves to the next game.

## Time split
- While Panda is in soft launch, about 60% of time on Panda (fixes, events), 40% on the next game.
