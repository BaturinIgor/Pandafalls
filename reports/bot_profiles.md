# Player journeys: 30 days, levels 1-300, 100 players per profile

levels.json sha1: 015a5f827ea3. Made by `tools/bot_journey.py`; every assumption is a constant at the top of that script.

Profiles: skill (the bots of `bot_playtest.py`; the novice learns, halfway to the average bot every 60 levels) x habit (`2x10` = two sessions of 10 minutes a day, `3x20` = three of 20) x spending (`free`: no ads, no purchases; `ads`: every rewarded video; `small`: ads + the starter pack once + a $0.99 gem pack at most once a week; `regular`: ads + starter + $4.99 gems when short (at most every 3 days) + life refills + the jug when full + half of the stuck offers).

All numbers are medians over the players of a profile unless said otherwise.

## Where players are

| skill | habit | spending | day 1 | day 3 | day 7 | day 14 | day 30 | all 300 done on day | attempts / level | min played / active day | first session cut by 0 lives (day, level) | sessions cut by 0 lives |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| novice | 2x10 | free | 15 | 27 | 43 | 76 | 180 | - | 2.01 | 22 | day 3, level 23 (81/100) | 3% |
| novice | 2x10 | ads | 14 | 27 | 49 | 86 | 201 | - | 1.54 | 22 | never | 0% |
| novice | 2x10 | small | 14 | 28 | 52 | 92 | 212 | - | 1.47 | 22 | never | 0% |
| novice | 2x10 | regular | 14 | 29 | 57 | 104 | 235 | - | 1.29 | 22 | never | 0% |
| novice | 3x20 | free | 23 | 37 | 74 | 197 | 300 | 19 (100/100) | 1.81 | 53 | day 1, level 12 (100/100) | 44% |
| novice | 3x20 | ads | 26 | 56 | 119 | 268 | 300 | 16 (100/100) | 1.50 | 62 | day 2, level 38 (10/100) | 0% |
| novice | 3x20 | small | 28 | 59 | 123 | 273 | 300 | 16 (100/100) | 1.47 | 62 | day 2, level 40 (5/100) | 0% |
| novice | 3x20 | regular | 29 | 65 | 145 | 300 | 300 | 14 (100/100) | 1.31 | 62 | never | 0% |
| average | 2x10 | free | 22 | 46 | 85 | 151 | 291 | 30 (10/100) | 1.27 | 22 | never | 0% |
| average | 2x10 | ads | 19 | 42 | 80 | 142 | 276 | - | 1.17 | 22 | never | 0% |
| average | 2x10 | small | 19 | 42 | 81 | 145 | 279 | - | 1.15 | 22 | never | 0% |
| average | 2x10 | regular | 19 | 42 | 82 | 148 | 286 | - | 1.12 | 22 | never | 0% |
| average | 3x20 | free | 45 | 100 | 208 | 300 | 300 | 12 (100/100) | 1.30 | 60 | day 2, level 64 (27/100) | 1% |
| average | 3x20 | ads | 40 | 93 | 194 | 300 | 300 | 12 (100/100) | 1.21 | 61 | never | 0% |
| average | 3x20 | small | 40 | 94 | 199 | 300 | 300 | 12 (100/100) | 1.18 | 61 | never | 0% |
| average | 3x20 | regular | 41 | 97 | 204 | 300 | 300 | 12 (100/100) | 1.14 | 61 | never | 0% |
| strong | 2x10 | free | 27 | 62 | 119 | 221 | 300 | 21 (100/100) | 1.02 | 21 | never | 0% |
| strong | 2x10 | ads | 22 | 52 | 104 | 194 | 300 | 24 (100/100) | 1.02 | 21 | never | 0% |
| strong | 2x10 | small | 22 | 52 | 103 | 194 | 300 | 24 (100/100) | 1.02 | 21 | never | 0% |
| strong | 2x10 | regular | 22 | 52 | 103 | 194 | 300 | 24 (100/100) | 1.02 | 21 | never | 0% |
| strong | 3x20 | free | 60 | 147 | 296 | 300 | 300 | 8 (100/100) | 1.03 | 57 | never | 0% |
| strong | 3x20 | ads | 51 | 125 | 263 | 300 | 300 | 9 (100/100) | 1.03 | 58 | never | 0% |
| strong | 3x20 | small | 50 | 125 | 262 | 300 | 300 | 9 (100/100) | 1.02 | 58 | never | 0% |
| strong | 3x20 | regular | 50 | 124 | 262 | 300 | 300 | 9 (100/100) | 1.02 | 58 | never | 0% |

Levels passed by the end of the day (0 = still on level 1; 300 = finished everything).

## Money, coins, gems, pay moments

A **pay moment** = out of moves with 1-2 tiles still wrong (after the video continue, if the profile watches videos), fewer than 8 losses in a row on the level. `gems short` = pay moments where the player wanted +5 and could not afford it.

| skill | habit | spending | first pay moment (day, level) | pay moments / day (week 1, 2, 3-4) | +5 bought for gems (30 d) | gems short (30 d) | first gems short (day, level) | gems day 7 / 14 / 30 | coins day 7 / 14 / 30 | coins spent / earned | boosters used / bought for coins | videos / day | $ in 30 days |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| novice | 2x10 | free | day 1, level 6 (100/100) | 3.9, 3.0, 2.2 | 11.7 | 71.3 | day 1, level 9 (100/100) | 6 / 23 / 35 | 137 / 152 / 3877 | 5952 / 9583 (62%) | 63 / 23 | 0.0 | 0.00 |
| novice | 2x10 | ads | day 1, level 6 (100/100) | 2.8, 2.1, 1.3 | 11.9 | 41.4 | day 1, level 11 (100/100) | 9 / 23 / 45 | 560 / 559 / 7586 | 5487 / 12901 (43%) | 50 / 19 | 6.8 | 0.00 |
| novice | 2x10 | small | day 1, level 7 (100/100) | 2.6, 1.9, 1.3 | 22.9 | 31.9 | day 2, level 19 (100/100) | 9 / 23 / 53 | 2395 / 1861 / 9534 | 5605 / 14935 (38%) | 49 / 19 | 6.6 | 5.96 |
| novice | 2x10 | regular | day 1, level 6 (100/100) | 2.5, 1.8, 1.0 | 78.3 | 5.8 | day 1, level 8 (100/100) | 369 / 414 / 532 | 3618 / 4561 / 14698 | 2151 / 16562 (13%) | 33 / 7 | 6.8 | 25.02 (3.8 jugs) |
| novice | 3x20 | free | day 1, level 6 (100/100) | 7.2, 5.8, 0.9 | 13.3 | 90.3 | day 1, level 9 (100/100) | 6 / 30 / 89 | 133 / 2937 / 10778 | 6372 / 16892 (38%) | 61 / 24 | 0.0 | 0.00 |
| novice | 3x20 | ads | day 1, level 7 (100/100) | 6.1, 2.4, 0.2 | 11.7 | 49.6 | day 1, level 13 (100/100) | 10 / 41 / 68 | 1777 / 10811 / 14310 | 5378 / 19514 (28%) | 49 / 19 | 9.3 | 0.00 |
| novice | 3x20 | small | day 1, level 6 (100/100) | 6.1, 2.3, 0.1 | 19.5 | 42.3 | day 1, level 21 (100/100) | 10 / 37 / 81 | 2044 / 11433 / 14721 | 6352 / 20908 (30%) | 48 / 22 | 8.8 | 4.53 |
| novice | 3x20 | regular | day 1, level 6 (100/100) | 5.8, 2.0, 0.0 | 79.8 | 11.1 | day 1, level 8 (100/100) | 568 / 536 / 582 | 5639 / 16177 / 17261 | 3021 / 20104 (15%) | 33 / 10 | 8.4 | 21.28 (4.9 jugs) |
| average | 2x10 | free | day 1, level 10 (100/100) | 2.1, 1.7, 0.9 | 16.6 | 24.0 | day 2, level 30 (100/100) | 54 / 30 / 49 | 4939 / 7584 / 18644 | 756 / 19079 (4%) | 19 / 3 | 0.0 | 0.00 |
| average | 2x10 | ads | day 1, level 15 (100/100) | 1.0, 0.9, 0.5 | 14.3 | 7.4 | day 5, level 57 (97/100) | 94 / 40 / 170 | 4947 / 9517 / 22409 | 69 / 22313 (0%) | 12 / 0 | 6.1 | 0.00 |
| average | 2x10 | small | day 2, level 20 (100/100) | 1.0, 0.9, 0.5 | 20.0 | 3.5 | day 12, level 117 (85/100) | 154 / 70 / 177 | 6412 / 11105 / 24191 | 0 / 23942 (0%) | 12 / 0 | 6.2 | 3.44 |
| average | 2x10 | regular | day 1, level 18 (100/100) | 1.1, 0.9, 0.5 | 33.5 | 0.2 | day 2, level 30 (16/100) | 622 / 539 / 604 | 6546 / 11368 / 24683 | 0 / 24373 (0%) | 11 / 0 | 6.4 | 6.67 (1.9 jugs) |
| average | 3x20 | free | day 1, level 10 (100/100) | 4.7, 1.4, 0.0 | 12.3 | 29.4 | day 1, level 30 (100/100) | 23 / 46 / 86 | 10074 / 16023 / 17073 | 1062 / 17951 (6%) | 16 / 4 | 0.0 | 0.00 |
| average | 3x20 | ads | day 1, level 18 (100/100) | 2.6, 0.9, 0.0 | 11.9 | 11.8 | day 2, level 50 (99/100) | 43 / 48 / 88 | 12451 / 21266 / 22316 | 330 / 22507 (1%) | 10 / 1 | 6.7 | 0.00 |
| average | 3x20 | small | day 1, level 18 (100/100) | 2.5, 0.8, 0.0 | 17.6 | 7.1 | day 4, level 115 (97/100) | 47 / 58 / 98 | 14382 / 23038 / 24088 | 27 / 23991 (0%) | 11 / 0 | 6.7 | 3.43 |
| average | 3x20 | regular | day 1, level 19 (100/100) | 2.7, 0.8, 0.0 | 34.5 | 0.2 | day 1, level 15 (16/100) | 586 / 560 / 600 | 14583 / 22667 / 23717 | 0 / 23465 (0%) | 8 / 0 | 6.7 | 7.35 (2.3 jugs) |
| strong | 2x10 | free | day 3, level 62 (44/100) | 0.1, 0.0, 0.0 | 0.6 | 0.0 | never | 523 / 640 / 833 | 9393 / 19023 / 28825 | 0 / 28609 (0%) | 6 / 0 | 0.0 | 0.00 |
| strong | 2x10 | ads | day 8, level 102 (12/100) | 0.0, 0.0, 0.0 | 0.1 | 0.0 | never | 510 / 634 / 997 | 10603 / 21823 / 39279 | 0 / 39096 (0%) | 6 / 0 | 5.0 | 0.00 |
| strong | 2x10 | small | day 4, level 60 (11/100) | 0.0, 0.0, 0.0 | 0.1 | 0.0 | never | 660 / 781 / 1148 | 12042 / 23175 / 40692 | 0 / 40501 (0%) | 6 / 0 | 5.0 | 1.99 |
| strong | 2x10 | regular | day 9, level 129 (12/100) | 0.0, 0.0, 0.0 | 0.1 | 0.0 | never | 660 / 781 / 1144 | 12100 / 23223 / 40879 | 0 / 40645 (0%) | 6 / 0 | 5.1 | 1.99 (0.0 jugs) |
| strong | 3x20 | free | day 1, level 40 (35/100) | 0.1, 0.0, 0.0 | 0.4 | 0.0 | never | 718 / 740 / 780 | 26226 / 27002 / 28052 | 0 / 27877 (0%) | 5 / 0 | 0.0 | 0.00 |
| strong | 3x20 | ads | day 2, level 64 (12/100) | 0.0, 0.0, 0.0 | 0.1 | 0.0 | never | 685 / 750 / 790 | 30499 / 36288 / 37338 | 0 / 37134 (0%) | 5 / 0 | 5.0 | 0.00 |
| strong | 3x20 | small | day 2, level 64 (8/100) | 0.0, 0.0, 0.0 | 0.1 | 0.0 | never | 844 / 906 / 946 | 31927 / 37771 / 38821 | 0 / 38643 (0%) | 6 / 0 | 5.0 | 1.99 |
| strong | 3x20 | regular | day 3, level 95 (5/100) | 0.0, 0.0, 0.0 | 0.1 | 0.0 | never | 838 / 900 / 940 | 31967 / 37939 / 38989 | 0 / 38673 (0%) | 6 / 0 | 5.0 | 1.99 (0.0 jugs) |

## Stuck for more than a day

A level is a wall for a player when more than 24 hours pass between the first attempt and the win.

| skill | habit | spending | players with a wall | first wall (level) | walls per player | most common walls (level: players) | longest time on one level (hours; level it was most often) |
|---|---|---|---|---|---|---|---|
| novice | 2x10 | free | 71/100 | 35 | 1.2 | 43: 18, 30: 17, 80: 17, 33: 6, 38: 6, 83: 5 | 24.1; 43 |
| novice | 2x10 | ads | 5/100 | 43 | 0.1 | 80: 2, 30: 1, 33: 1, 43: 1 | 12.0; 80 |
| novice | 2x10 | small | 2/100 | 59 | 0.0 | 38: 1, 80: 1 | 12.0; 80 |
| novice | 2x10 | regular | 0/100 | - | 0.0 | - | 12.0; 80 |
| novice | 3x20 | free | 19/100 | 39 | 0.2 | 30: 3, 38: 3, 43: 3, 39: 2, 40: 2, 50: 2 | 18.9; 30 |
| novice | 3x20 | ads | 0/100 | - | 0.0 | - | 11.3; 43 |
| novice | 3x20 | small | 0/100 | - | 0.0 | - | 11.3; 43 |
| novice | 3x20 | regular | 0/100 | - | 0.0 | - | 11.3; 29 |
| average | 2x10 | free | 0/100 | - | 0.0 | - | 11.9; 140 |
| average | 2x10 | ads | 0/100 | - | 0.0 | - | 11.9; 203 |
| average | 2x10 | small | 0/100 | - | 0.0 | - | 11.9; 245 |
| average | 2x10 | regular | 0/100 | - | 0.0 | - | 11.9; 250 |
| average | 3x20 | free | 0/100 | - | 0.0 | - | 11.2; 99 |
| average | 3x20 | ads | 0/100 | - | 0.0 | - | 11.2; 39 |
| average | 3x20 | small | 0/100 | - | 0.0 | - | 11.2; 200 |
| average | 3x20 | regular | 0/100 | - | 0.0 | - | 11.2; 240 |
| strong | 2x10 | free | 0/100 | - | 0.0 | - | 0.1; 230 |
| strong | 2x10 | ads | 0/100 | - | 0.0 | - | 0.1; 287 |
| strong | 2x10 | small | 0/100 | - | 0.0 | - | 0.1; 230 |
| strong | 2x10 | regular | 0/100 | - | 0.0 | - | 0.1; 227 |
| strong | 3x20 | free | 0/100 | - | 0.0 | - | 0.1; 280 |
| strong | 3x20 | ads | 0/100 | - | 0.0 | - | 0.1; 291 |
| strong | 3x20 | small | 0/100 | - | 0.0 | - | 0.1; 230 |
| strong | 3x20 | regular | 0/100 | - | 0.0 | - | 0.1; 300 |

## The ten worst levels per skill (attempts to pass, mean over every player of that skill who passed it)

- **novice**: 43 (3.2 attempts, 800 players), 30 (3.1 attempts, 800 players), 80 (3.0 attempts, 800 players), 38 (2.8 attempts, 800 players), 33 (2.7 attempts, 800 players), 65 (2.6 attempts, 800 players), 50 (2.5 attempts, 800 players), 70 (2.4 attempts, 800 players), 29 (2.4 attempts, 800 players), 60 (2.4 attempts, 800 players)
- **average**: 230 (1.6 attempts, 800 players), 250 (1.5 attempts, 800 players), 270 (1.5 attempts, 781 players), 260 (1.5 attempts, 800 players), 210 (1.5 attempts, 800 players), 235 (1.5 attempts, 800 players), 280 (1.5 attempts, 656 players), 215 (1.5 attempts, 800 players), 300 (1.4 attempts, 410 players), 290 (1.4 attempts, 483 players)
- **strong**: 300 (1.1 attempts, 800 players), 290 (1.1 attempts, 800 players), 255 (1.1 attempts, 800 players), 230 (1.1 attempts, 800 players), 295 (1.1 attempts, 800 players), 270 (1.1 attempts, 800 players), 250 (1.1 attempts, 800 players), 215 (1.1 attempts, 800 players), 200 (1.1 attempts, 800 players), 260 (1.1 attempts, 800 players)

## Attempts per level by band (free players; mean attempts to pass / lives lost / jam restarts / pay moments, each per level passed)

| levels | novice | average | strong |
|---|---|---|---|
| 1-20 | 1.61 / 0.61 / 0.00 / 0.49 | 1.05 / 0.05 / 0.00 / 0.10 | 1.00 / 0.00 / 0.00 / 0.00 |
| 21-40 | 2.90 / 1.90 / 0.00 / 0.82 | 1.19 / 0.19 / 0.00 / 0.18 | 1.00 / 0.00 / 0.00 / 0.01 |
| 41-60 | 2.54 / 1.54 / 0.00 / 0.70 | 1.23 / 0.23 / 0.00 / 0.19 | 1.00 / 0.00 / 0.00 / 0.00 |
| 61-80 | 2.49 / 1.49 / 0.00 / 0.62 | 1.26 / 0.26 / 0.00 / 0.20 | 1.00 / 0.00 / 0.00 / 0.00 |
| 81-100 | 2.19 / 1.19 / 0.00 / 0.54 | 1.26 / 0.26 / 0.00 / 0.20 | 1.00 / 0.00 / 0.00 / 0.00 |
| 101-120 | 1.86 / 0.86 / 0.00 / 0.46 | 1.30 / 0.30 / 0.00 / 0.21 | 1.00 / 0.00 / 0.00 / 0.00 |
| 121-140 | 1.57 / 0.42 / 0.15 / 0.29 | 1.29 / 0.20 / 0.09 / 0.17 | 1.02 / 0.00 / 0.02 / 0.00 |
| 141-160 | 1.55 / 0.30 / 0.25 / 0.23 | 1.34 / 0.16 / 0.18 / 0.13 | 1.03 / 0.00 / 0.03 / 0.00 |
| 161-180 | 1.52 / 0.27 / 0.24 / 0.20 | 1.35 / 0.15 / 0.20 / 0.12 | 1.04 / 0.00 / 0.04 / 0.00 |
| 181-200 | 1.51 / 0.26 / 0.25 / 0.20 | 1.30 / 0.14 / 0.17 / 0.12 | 1.04 / 0.00 / 0.04 / 0.00 |
| 201-220 | 1.46 / 0.18 / 0.27 / 0.14 | 1.34 / 0.11 / 0.23 / 0.10 | 1.05 / 0.00 / 0.05 / 0.00 |
| 221-240 | 1.47 / 0.19 / 0.27 / 0.13 | 1.35 / 0.11 / 0.24 / 0.09 | 1.05 / 0.00 / 0.05 / 0.00 |
| 241-260 | 1.43 / 0.16 / 0.27 / 0.13 | 1.34 / 0.10 / 0.23 / 0.10 | 1.06 / 0.00 / 0.06 / 0.00 |
| 261-280 | 1.40 / 0.14 / 0.26 / 0.11 | 1.34 / 0.11 / 0.23 / 0.10 | 1.04 / 0.00 / 0.04 / 0.00 |
| 281-300 | 1.36 / 0.13 / 0.23 / 0.12 | 1.35 / 0.11 / 0.24 / 0.10 | 1.06 / 0.00 / 0.06 / 0.00 |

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
