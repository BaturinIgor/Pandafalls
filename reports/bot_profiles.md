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
