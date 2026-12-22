# Player journeys: 30 days, levels 1-300, 24 players per profile

levels.json sha1: 015a5f827ea3. Made by `tools/bot_journey.py`; every assumption is a constant at the top of that script.

Profiles: skill (the bots of `bot_playtest.py`; the novice learns, halfway to the average bot every 60 levels) x habit (`2x10` = two sessions of 10 minutes a day, `3x20` = three of 20) x spending (`free`: no ads, no purchases; `ads`: every rewarded video; `small`: ads + the starter pack once + a $0.99 gem pack at most once a week; `regular`: ads + starter + $4.99 gems when short (at most every 3 days) + life refills + the jug when full + half of the stuck offers).

All numbers are medians over the players of a profile unless said otherwise.

## Where players are

| skill | habit | spending | day 1 | day 3 | day 7 | day 14 | day 30 | all 300 done on day | attempts / level | min played / active day | first session cut by 0 lives (day, level) | sessions cut by 0 lives |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| novice | 2x10 | free | 15 | 26 | 45 | 79 | 190 | - | 1.93 | 22 | day 2, level 20 (17/24) | 2% |
| novice | 2x10 | ads | 14 | 27 | 48 | 86 | 205 | - | 1.52 | 22 | never | 0% |
| novice | 2x10 | small | 14 | 29 | 52 | 91 | 212 | - | 1.47 | 22 | never | 0% |
| novice | 2x10 | regular | 14 | 30 | 57 | 102 | 235 | - | 1.30 | 22 | never | 0% |
| novice | 3x20 | free | 22 | 40 | 80 | 213 | 300 | 18 (24/24) | 1.76 | 54 | day 1, level 13 (24/24) | 42% |
| novice | 3x20 | ads | 26 | 57 | 124 | 276 | 300 | 16 (24/24) | 1.46 | 62 | never | 0% |
| novice | 3x20 | small | 28 | 58 | 118 | 274 | 300 | 16 (24/24) | 1.46 | 61 | never | 0% |
| novice | 3x20 | regular | 29 | 62 | 140 | 298 | 300 | 15 (24/24) | 1.34 | 61 | day 2, level 44 (1/24) | 0% |
| average | 2x10 | free | 23 | 47 | 88 | 153 | 292 | 30 (5/24) | 1.25 | 22 | never | 0% |
| average | 2x10 | ads | 19 | 42 | 81 | 144 | 278 | - | 1.16 | 22 | never | 0% |
| average | 2x10 | small | 19 | 42 | 81 | 145 | 280 | - | 1.15 | 22 | never | 0% |
| average | 2x10 | regular | 19 | 42 | 83 | 150 | 286 | - | 1.12 | 22 | never | 0% |
| average | 3x20 | free | 45 | 100 | 208 | 300 | 300 | 12 (24/24) | 1.30 | 60 | day 4, level 114 (3/24) | 0% |
| average | 3x20 | ads | 40 | 93 | 196 | 300 | 300 | 12 (24/24) | 1.18 | 61 | never | 0% |
| average | 3x20 | small | 41 | 95 | 199 | 300 | 300 | 12 (24/24) | 1.16 | 61 | never | 0% |
| average | 3x20 | regular | 41 | 96 | 204 | 300 | 300 | 12 (24/24) | 1.13 | 60 | never | 0% |
| strong | 2x10 | free | 27 | 63 | 119 | 221 | 300 | 21 (24/24) | 1.02 | 21 | never | 0% |
| strong | 2x10 | ads | 22 | 52 | 103 | 195 | 300 | 24 (24/24) | 1.02 | 21 | never | 0% |
| strong | 2x10 | small | 22 | 52 | 104 | 196 | 300 | 24 (24/24) | 1.02 | 21 | never | 0% |
| strong | 2x10 | regular | 22 | 52 | 103 | 192 | 300 | 24 (24/24) | 1.02 | 21 | never | 0% |
| strong | 3x20 | free | 60 | 147 | 295 | 300 | 300 | 8 (24/24) | 1.03 | 57 | never | 0% |
| strong | 3x20 | ads | 50 | 126 | 264 | 300 | 300 | 9 (24/24) | 1.03 | 57 | never | 0% |
| strong | 3x20 | small | 50 | 124 | 262 | 300 | 300 | 9 (24/24) | 1.02 | 58 | never | 0% |
| strong | 3x20 | regular | 50 | 124 | 262 | 300 | 300 | 9 (24/24) | 1.02 | 57 | never | 0% |

Levels passed by the end of the day (0 = still on level 1; 300 = finished everything).

## Money, coins, gems, pay moments

A **pay moment** = out of moves with 1-2 tiles still wrong (after the video continue, if the profile watches videos), fewer than 8 losses in a row on the level. `gems short` = pay moments where the player wanted +5 and could not afford it.

| skill | habit | spending | first pay moment (day, level) | pay moments / day (week 1, 2, 3-4) | +5 bought for gems + for coins (30 d) | gems short (30 d) | first gems short (day, level) | gems day 7 / 14 / 30 | coins day 7 / 14 / 30 | coins spent / earned | boosters used / bought for coins | videos / day | $ in 30 days |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| novice | 2x10 | free | day 1, level 6 (24/24) | 4.4, 2.9, 2.2 | 11.8 + 1.1 | 72.1 | day 1, level 9 (24/24) | 9 / 23 / 40 | 122 / 137 / 1605 | 8488 / 10020 (85%) | 64 / 22 | 0.0 | 0.00 |
| novice | 2x10 | ads | day 1, level 6 (24/24) | 2.9, 2.0, 1.3 | 11.4 + 2.3 | 40.6 | day 1, level 12 (24/24) | 6 / 23 / 59 | 608 / 704 / 2159 | 11042 / 12978 (85%) | 48 / 18 | 6.8 | 0.00 |
| novice | 2x10 | small | day 1, level 6 (24/24) | 2.6, 1.8, 1.2 | 22.2 + 3.7 | 28.2 | day 2, level 16 (24/24) | 9 / 23 / 93 | 971 / 624 / 2218 | 13346 / 15258 (87%) | 48 / 14 | 6.8 | 5.74 |
| novice | 2x10 | regular | day 1, level 6 (24/24) | 2.7, 2.0, 1.1 | 74.5 + 4.8 | 10.7 | day 1, level 7 (24/24) | 409 / 331 / 408 | 1161 / 1888 / 2199 | 14004 / 16187 (87%) | 33 / 7 | 6.9 | 33.33 (2.6 jugs) |
| novice | 3x20 | free | day 1, level 5 (24/24) | 7.5, 5.8, 0.6 | 12.5 + 3.2 | 85.9 | day 1, level 9 (24/24) | 6 / 32 / 74 | 114 / 1386 / 2466 | 14192 / 16328 (87%) | 58 / 24 | 0.0 | 0.00 |
| novice | 3x20 | ads | day 1, level 7 (24/24) | 5.9, 2.4, 0.1 | 11.2 + 4.2 | 44.5 | day 1, level 14 (24/24) | 10 / 44 / 96 | 1799 / 2437 / 3783 | 15767 / 19468 (81%) | 43 / 18 | 9.1 | 0.00 |
| novice | 3x20 | small | day 1, level 6 (24/24) | 6.1, 2.4, 0.1 | 18.9 + 5.3 | 40.8 | day 1, level 19 (24/24) | 48 / 47 / 96 | 1546 / 2391 / 3295 | 17354 / 20598 (84%) | 51 / 15 | 9.0 | 4.34 |
| novice | 3x20 | regular | day 1, level 7 (24/24) | 5.7, 2.1, 0.0 | 60.9 + 5.5 | 21.4 | day 1, level 8 (24/24) | 246 / 352 / 386 | 1511 / 2649 / 3897 | 16571 / 20401 (81%) | 41 / 10 | 8.6 | 23.34 (3.5 jugs) |
| average | 2x10 | free | day 1, level 11 (24/24) | 2.1, 1.7, 0.9 | 15.7 + 6.7 | 20.0 | day 2, level 28 (24/24) | 56 / 35 / 61 | 528 / 2062 / 2243 | 17238 / 19186 (90%) | 17 / 2 | 0.0 | 0.00 |
| average | 2x10 | ads | day 1, level 18 (24/24) | 1.0, 0.9, 0.5 | 11.9 + 7.3 | 4.3 | day 6, level 66 (18/24) | 100 / 70 / 278 | 2412 / 2228 / 3449 | 18408 / 21943 (84%) | 11 / 0 | 6.1 | 0.00 |
| average | 2x10 | small | day 2, level 22 (24/24) | 1.1, 1.0, 0.6 | 17.0 + 8.0 | 2.3 | day 12, level 118 (16/24) | 222 / 120 / 304 | 1502 / 1541 / 3268 | 20000 / 23561 (85%) | 12 / 0 | 6.2 | 3.06 |
| average | 2x10 | regular | day 1, level 10 (24/24) | 1.1, 0.9, 0.5 | 22.4 + 8.4 | 0.5 | day 4, level 46 (12/24) | 457 / 522 / 596 | 1588 / 1849 / 2971 | 20938 / 24619 (85%) | 11 / 0 | 6.5 | 6.97 (1.2 jugs) |
| average | 3x20 | free | day 1, level 9 (24/24) | 4.8, 1.5, 0.0 | 12.1 + 5.3 | 27.1 | day 1, level 30 (24/24) | 46 / 48 / 88 | 1964 / 2192 / 3242 | 14442 / 17614 (82%) | 17 / 4 | 0.0 | 0.00 |
| average | 3x20 | ads | day 1, level 14 (24/24) | 2.7, 0.7, 0.0 | 11.2 + 7.3 | 7.2 | day 2, level 40 (23/24) | 48 / 86 / 126 | 2597 / 2956 / 4006 | 18404 / 22414 (82%) | 8 / 1 | 6.7 | 0.00 |
| average | 3x20 | small | day 1, level 22 (24/24) | 2.5, 0.9, 0.0 | 15.8 + 8.0 | 2.7 | day 6, level 149 (19/24) | 70 / 89 / 129 | 2448 / 2441 / 3491 | 20062 / 23698 (85%) | 10 / 0 | 6.7 | 2.94 |
| average | 3x20 | regular | day 1, level 20 (24/24) | 2.7, 0.9, 0.0 | 28.5 + 7.8 | 0.5 | day 2, level 49 (12/24) | 427 / 420 / 460 | 2262 / 2855 / 3905 | 19583 / 23407 (84%) | 8 / 0 | 6.6 | 8.63 (2.1 jugs) |
| strong | 2x10 | free | day 4, level 70 (9/24) | 0.1, 0.0, 0.0 | 0.2 + 0.4 | 0.0 | never | 532 / 665 / 850 | 9305 / 18850 / 28663 | 1042 / 28638 (4%) | 6 / 0 | 0.0 | 0.00 |
| strong | 2x10 | ads | day 7, level 95 (3/24) | 0.0, 0.0, 0.0 | 0.0 + 0.1 | 0.0 | never | 510 / 630 / 994 | 10459 / 21805 / 39079 | 208 / 38886 (1%) | 6 / 0 | 5.0 | 0.00 |
| strong | 2x10 | small | day 7, level 94 (1/24) | 0.0, 0.0, 0.0 | 0.0 + 0.0 | 0.0 | never | 662 / 790 / 1150 | 12090 / 23222 / 40681 | 104 / 40514 (0%) | 6 / 0 | 4.9 | 1.99 |
| strong | 2x10 | regular | day 6, level 82 (2/24) | 0.0, 0.0, 0.0 | 0.0 + 0.1 | 0.0 | never | 658 / 778 / 1146 | 12157 / 23073 / 41029 | 208 / 40857 (1%) | 6 / 0 | 5.1 | 1.99 (0.0 jugs) |
| strong | 3x20 | free | day 2, level 50 (10/24) | 0.1, 0.0, 0.0 | 0.2 + 0.3 | 0.0 | never | 726 / 753 / 793 | 25839 / 26684 / 27734 | 729 / 27903 (3%) | 4 / 0 | 0.0 | 0.00 |
| strong | 3x20 | ads | day 2, level 75 (1/24) | 0.0, 0.0, 0.0 | 0.0 + 0.0 | 0.0 | never | 696 / 756 / 796 | 30587 / 36303 / 37353 | 104 / 37176 (0%) | 4 / 0 | 4.9 | 0.00 |
| strong | 3x20 | small | day 2, level 54 (4/24) | 0.0, 0.0, 0.0 | 0.0 + 0.1 | 0.0 | never | 844 / 902 / 942 | 31839 / 37886 / 38936 | 312 / 38701 (1%) | 5 / 0 | 5.1 | 1.99 |
| strong | 3x20 | regular | day 3, level 95 (1/24) | 0.0, 0.0, 0.0 | 0.0 + 0.0 | 0.0 | never | 852 / 908 / 948 | 32305 / 38027 / 39077 | 104 / 38792 (0%) | 6 / 0 | 5.0 | 1.99 (0.0 jugs) |

## Stuck for more than a day

A level is a wall for a player when more than 24 hours pass between the first attempt and the win.

| skill | habit | spending | players with a wall | first wall (level) | walls per player | most common walls (level: players) | longest time on one level (hours; level it was most often) |
|---|---|---|---|---|---|---|---|
| novice | 2x10 | free | 9/24 | 80 | 0.4 | 80: 4, 30: 2, 38: 1, 43: 1, 60: 1, 105: 1 | 24.0; 80 |
| novice | 2x10 | ads | 0/24 | - | 0.0 | - | 12.0; 80 |
| novice | 2x10 | small | 0/24 | - | 0.0 | - | 12.0; 80 |
| novice | 2x10 | regular | 0/24 | - | 0.0 | - | 12.0; 80 |
| novice | 3x20 | free | 0/24 | - | 0.0 | - | 12.3; 33 |
| novice | 3x20 | ads | 0/24 | - | 0.0 | - | 11.3; 80 |
| novice | 3x20 | small | 0/24 | - | 0.0 | - | 11.3; 70 |
| novice | 3x20 | regular | 0/24 | - | 0.0 | - | 11.3; 30 |
| average | 2x10 | free | 0/24 | - | 0.0 | - | 12.0; 105 |
| average | 2x10 | ads | 0/24 | - | 0.0 | - | 11.9; 250 |
| average | 2x10 | small | 0/24 | - | 0.0 | - | 11.9; 227 |
| average | 2x10 | regular | 0/24 | - | 0.0 | - | 11.9; 250 |
| average | 3x20 | free | 0/24 | - | 0.0 | - | 11.2; 292 |
| average | 3x20 | ads | 0/24 | - | 0.0 | - | 11.2; 140 |
| average | 3x20 | small | 0/24 | - | 0.0 | - | 11.2; 193 |
| average | 3x20 | regular | 0/24 | - | 0.0 | - | 11.2; 202 |
| strong | 2x10 | free | 0/24 | - | 0.0 | - | 0.1; 232 |
| strong | 2x10 | ads | 0/24 | - | 0.0 | - | 0.1; 294 |
| strong | 2x10 | small | 0/24 | - | 0.0 | - | 0.1; 230 |
| strong | 2x10 | regular | 0/24 | - | 0.0 | - | 11.9; 242 |
| strong | 3x20 | free | 0/24 | - | 0.0 | - | 0.1; 258 |
| strong | 3x20 | ads | 0/24 | - | 0.0 | - | 0.1; 285 |
| strong | 3x20 | small | 0/24 | - | 0.0 | - | 0.1; 289 |
| strong | 3x20 | regular | 0/24 | - | 0.0 | - | 0.1; 227 |

## The ten worst levels per skill (attempts to pass, mean over every player of that skill who passed it)

- **novice**: 30 (2.8 attempts, 192 players), 43 (2.8 attempts, 192 players), 80 (2.7 attempts, 192 players), 38 (2.7 attempts, 192 players), 33 (2.5 attempts, 192 players), 60 (2.4 attempts, 192 players), 50 (2.4 attempts, 192 players), 70 (2.3 attempts, 192 players), 39 (2.3 attempts, 192 players), 65 (2.3 attempts, 192 players)
- **average**: 230 (1.6 attempts, 192 players), 290 (1.6 attempts, 120 players), 140 (1.5 attempts, 192 players), 260 (1.5 attempts, 191 players), 240 (1.5 attempts, 192 players), 250 (1.5 attempts, 192 players), 255 (1.5 attempts, 192 players), 280 (1.5 attempts, 163 players), 220 (1.4 attempts, 192 players), 210 (1.4 attempts, 192 players)
- **strong**: 300 (1.1 attempts, 192 players), 272 (1.1 attempts, 192 players), 285 (1.1 attempts, 192 players), 270 (1.1 attempts, 192 players), 235 (1.1 attempts, 192 players), 294 (1.1 attempts, 192 players), 250 (1.1 attempts, 192 players), 230 (1.1 attempts, 192 players), 228 (1.1 attempts, 192 players), 210 (1.1 attempts, 192 players)

## Attempts per level by band (free players; mean attempts to pass / lives lost / jam restarts / pay moments, each per level passed)

| levels | novice | average | strong |
|---|---|---|---|
| 1-20 | 1.62 / 0.62 / 0.00 / 0.48 | 1.04 / 0.04 / 0.00 / 0.10 | 1.00 / 0.00 / 0.00 / 0.01 |
| 21-40 | 2.65 / 1.65 / 0.00 / 0.83 | 1.18 / 0.18 / 0.00 / 0.17 | 1.00 / 0.00 / 0.00 / 0.00 |
| 41-60 | 2.40 / 1.40 / 0.00 / 0.67 | 1.17 / 0.17 / 0.00 / 0.17 | 1.00 / 0.00 / 0.00 / 0.00 |
| 61-80 | 2.39 / 1.39 / 0.00 / 0.59 | 1.26 / 0.26 / 0.00 / 0.21 | 1.00 / 0.00 / 0.00 / 0.00 |
| 81-100 | 2.11 / 1.11 / 0.00 / 0.53 | 1.27 / 0.27 / 0.00 / 0.22 | 1.00 / 0.00 / 0.00 / 0.00 |
| 101-120 | 1.88 / 0.88 / 0.00 / 0.50 | 1.32 / 0.32 / 0.00 / 0.24 | 1.00 / 0.00 / 0.00 / 0.00 |
| 121-140 | 1.57 / 0.40 / 0.17 / 0.27 | 1.31 / 0.21 / 0.11 / 0.16 | 1.02 / 0.00 / 0.02 / 0.00 |
| 141-160 | 1.56 / 0.31 / 0.26 / 0.24 | 1.32 / 0.15 / 0.16 / 0.13 | 1.02 / 0.00 / 0.02 / 0.00 |
| 161-180 | 1.50 / 0.25 / 0.25 / 0.20 | 1.30 / 0.11 / 0.19 / 0.11 | 1.03 / 0.00 / 0.03 / 0.00 |
| 181-200 | 1.44 / 0.19 / 0.24 / 0.16 | 1.31 / 0.13 / 0.18 / 0.12 | 1.04 / 0.00 / 0.04 / 0.00 |
| 201-220 | 1.49 / 0.18 / 0.31 / 0.15 | 1.32 / 0.10 / 0.22 / 0.10 | 1.05 / 0.00 / 0.05 / 0.00 |
| 221-240 | 1.47 / 0.18 / 0.29 / 0.12 | 1.36 / 0.11 / 0.24 / 0.11 | 1.07 / 0.00 / 0.07 / 0.00 |
| 241-260 | 1.42 / 0.15 / 0.27 / 0.11 | 1.36 / 0.11 / 0.25 / 0.11 | 1.07 / 0.00 / 0.07 / 0.00 |
| 261-280 | 1.37 / 0.12 / 0.25 / 0.10 | 1.27 / 0.08 / 0.19 / 0.10 | 1.05 / 0.00 / 0.05 / 0.00 |
| 281-300 | 1.35 / 0.14 / 0.21 / 0.12 | 1.34 / 0.12 / 0.22 / 0.11 | 1.07 / 0.00 / 0.07 / 0.00 |

## Findings

Hand-written; `bot_journey.py` keeps this section when it rewrites the tables above. A model, not a forecast: nobody quits here, and how people spend is an assumption (the `SPEND` table of the script).

### What the tables say

1. **300 levels last an hour-a-day player 12 days.** Average skill, three sessions of 20 minutes: everything is done on day 12; a strong player on day 8-9. With two sessions of 10 minutes the average player is on level 291 after 30 days, a learning novice on 180.
2. **Lives only bind for novices.** Average players never run out with 10-minute sessions (0 of 100); with 20-minute sessions 27 of 100 run out at least once (1% of sessions). A free novice with 20-minute sessions loses 44% of the sessions to 0 lives, from day 1, level 12; with 10-minute sessions first on day 3, level 23. Three video lives a day take the problem away almost completely (10 of 100 novices run out once). So refills for gems have one buyer: the novice who plays long and watches no videos.
3. **Gems are the real shop.** The 100 starting gems are two "+5 moves". An average free player first loses "1-2 tiles from winning" at level 10 (day 1) and first cannot pay at level 30 (day 2, or the evening of day 1 with long sessions). After that the game gives gems for one +5 about every two days against 1-2 pay moments a day. A novice is at 0 gems by level 9, on day 1.
4. **The video continue (+3 moves) halves the pay moments** (average, 2x10: 2.1 a day without videos, 1.0 with) and cuts the unaffordable ones from 24 to 7 a month.
5. **Coins have no use for anyone who plays well.** Average free players earn 19 000 in 30 days and spend 4%; video watchers spend 0-1% and hold 22 000-24 000; strong players hold 28 000-41 000 and spend nothing. Only the free novice spends them (38-62%, on boosters).
6. **Strong players meet no pay moment at all** (0.0-0.1 a day) and never lose a life. Nothing in the game asks them for anything.
7. **The late game is softer than the middle.** Pay moments per level passed (average, free): 0.18-0.21 on levels 21-120, 0.17 falling to 0.10 on 121-300. Lives lost per level: 0.19-0.30, then 0.20 falling to 0.10. The win rate is the same 70-72%, but on 201-300 more than half of the failed attempts end on a jammed counting tile (18-19 points of the 30), which costs no life and offers nothing to buy, and the budgets were raised to make up for those losses.
8. **No wall for the free average player**: nobody needed more than a day for any of the 300 levels (the longest wait is 12 hours: a level begun at the end of the evening session). Free novices with short sessions do hit walls: 71 of 100 at least once, first around level 35, most often on 43, 30 and 80.
9. **More moves do not help a novice.** Level 30 with +2 moves: novice 10% -> 13%, average 66% -> 73%. What helps is the safety net (see the what-ifs).
10. **Money in 30 days** under these spending rules: small spender $3.40-6.00 (starter pack and one to four $0.99 packs), regular spender of average skill $6.70-7.40, novice regular $21-25, strong $1.99.

### What-if runs (100 players per profile; each line changes one thing)

| what changes | result |
|---|---|
| **A jam counts as half a loss when budgets are set** (`JAM_WEIGHT=0.5`): 3 moves fewer on 121-200, 4.5 fewer on 201-300 | average-bot win rate 61-63% instead of 70-72% (67% on 121-140); lives lost per level 0.24-0.28 and pay moments 0.18-0.20 per level, the same as on levels 41-120; attempts per level 1.5 instead of 1.34; free average player on day 30: level 277 instead of 291; +5 bought by the regular spender 33.5 -> 41.6, $6.67 -> $7.92; small spender $3.44 -> $4.09 |
| **+5 for 900 coins**, the first of an attempt (round 17, A6) | soaks up 85-89% of a free average player's coins, but gives 16-19 free +5 a month, more than a free player buys for gems now (12-17); unaffordable moments of a video watcher 7.4 -> 1.1; small spender $3.44 -> $2.05, regular $6.67 -> $4.00 |
| +5 for 1500 coins, once a day | 9-12 a month; 61-90% of coins spent; small $2.29, regular $5.04 |
| +5 for 2500 coins | 5-8 a month; 81-91% of coins spent; small $2.62, regular $5.54 |
| **A life for 300 coins**, twice a day | no effect (run without the coin +5): average players have lives, the novices who lack lives have no coins (130-150 on day 7; in this model they buy boosters first); the free novice with long sessions loses 28% of all sessions of the month to 0 lives, before and after |
| **Jug** 10 gems a win up to 500 (now 25 up to 750) | the regular spender needs gem packs again: average $6.67 -> $9.41, novice $25.02 -> $32.60; gems left on day 30: 604 -> 438 |
| **Safety net grows**: +3 moves at the 2nd loss in a row, +6 at the 3rd, +9 from the 4th (now +3 flat) | free novices with a wall: 71 -> 32 of 100; their level on day 30: 180 -> 189; nothing changes for average players (same pay moments, same money) |
| A novice who never learns (`LEARN_HALF=0`) | free, 2x10: level 31 / 40 / 59 on day 7 / 14 / 30; with long sessions every session ends at 0 lives; spends 100% of the coins; as a regular spender $45-75 a month |

### Proposals

**Level data, done in this branch**

- Budgets of 121-300 follow the average bot's target with a jam counted as a loss (the brief of round 17). No level of 121-300 is more than 8 points off (400 runs).
- Level 20: 29 -> 26 moves; level 107: 54 -> 51 moves. Level 50 and the 6x6 boards stay (see the notes in `bot_playtest.md`).
- Counting tiles never sit where another way through the board would make the engine call a winnable board stuck (9 levels).

**Level data, waiting for a decision**

- `JAM_WEIGHT=0.5` budgets for 121-300 (first row of the what-ifs). It keeps the late game as demanding on lives and wallet as levels 41-120, at the price of a 61-63% win rate for the average bot, which is under the 65-72% the brief names. One command, repeatable (the seeds are fixed): `JAM_WEIGHT=0.5 FROM=121 CALIBRATE=1 CRUNS=1500 python3 tools/bot_playtest.py`, then `python3 tools/check_levels.py`.
- Level 20 at 25 moves (67.6%) and level 107 at 50 moves (70.2%) would sit on their targets; -3 was what the reviewers asked for.

**Swift / Remote Config, for the main engineer**

1. **Coin price of +5 moves: 2500, not 900** (the A6 sink). At 900 it replaces every second gem purchase of a regular spender (33.5 -> 16.3 a month); at 2500 it still takes 81-91% of the coins and costs the least gem revenue of the three prices tried. Make it a Remote Config key (`price_plus5_coins`, default 2500).
2. **Drop "a life for 300 coins"**, or do not expect anything from it: nobody who needs a life has the coins.
3. **Safety net** (`Player.bonusMoves`): +3 at the 2nd loss in a row on a level, +6 at the 3rd, +9 from the 4th. The compass at the 3rd loss stays.
4. **Jug**: `piggy_per_win` 25 -> 10, `piggy_cap` 750 -> 500, `piggy_open` stays 300. Now a full jug is 750 gems for $1.99 against 550 gems for $4.99 in the shop, and it fills in 30 wins (one to three days); nobody who sees the jug buys a pack. At 500 it is still the best price in the game (2.3x the $4.99 pack) and fills in 50 wins.
5. **Starter pack at the first unaffordable +5.** The pack opens by itself after level 10, when an average player still holds the 100 starting gems. The first moment they lack gems is level 30. In `LevelView.buyMoves`, when gems are short and the pack is not bought, open the starter offer (`Router.shared.openOffer()`) instead of the shop. For novices the timing is already right (0 gems at level 9, offer at 11).
6. **Something for coins that good players want.** Levels cannot do it: a strong player never loses. Island decorations or panda outfits for 2 000-5 000 coins would meet the 28 000-41 000 coins they hold on day 30; without it the x3 coins of golden levels and the x2 video are rewards in a currency with no use.
7. **The "stuck" popup must stay an offer**, never a forced restart: the engine's verdict compares with the stored solution and other solutions exist (about half the levels have a cheaper one). The level data avoids the 9 cases the bots found; it cannot prove there are no others.
8. **Content pace.** 100 new levels are 3-4 days for an hour-a-day player. If round 18 has to choose, more levels (the generator and the calibration make 100 in minutes) are worth more to that player than any price change above.

### Left out of the model

The expedition backpack ($2.99), coin packs (off in Remote Config), the unlimited-lives hour for gems, replays of old levels, cloud saves, pushes and churn. The expedition's shells and rewards, the jug, the daily gift, islands and star chests, the starter pack and the stuck offer are in. A jam restart does not count as a loss in a row (no safety-net moves from it). The novice's learning speed (halfway to the average bot every 60 levels) is a guess; the last what-if row shows the other extreme.
