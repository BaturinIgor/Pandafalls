# Bot playtest (400 runs per level for novice / average / strong, 300 for the searcher)

levels.json sha1: 015a5f827ea3

novice / average / strong know the solution and differ in stray taps and over-turns; the **searcher** does not know it and pulls the water from the wet front toward the nearest target. `count` = counting tiles: with a spare turn + exact. `jam` = share of average-bot attempts that end on a jammed counting tile (a lost attempt, but the game restarts it without taking a life).

## Win rate per band of 20 levels

| levels | need | moves | novice | average | strong | searcher | target (avg) | jam (avg) |
|---|---|---|---|---|---|---|---|---|
| 1-20 | 7.7 | 20.6 | 46% | 88% | 100% | 89% | 86% | 0% |
| 21-40 | 17.4 | 37.6 | 14% | 78% | 99% | 81% | 77% | 0% |
| 41-60 | 19.9 | 40.5 | 10% | 75% | 100% | 84% | 74% | 0% |
| 61-80 | 23.7 | 46.8 | 8% | 72% | 100% | 88% | 71% | 0% |
| 81-100 | 24.7 | 49.1 | 7% | 72% | 100% | 86% | 71% | 0% |
| 101-120 | 25.9 | 51.2 | 5% | 72% | 100% | 81% | 70% | 0% |
| 121-140 | 22.0 | 45.6 | 13% | 72% | 96% | 80% | 71% | 8% |
| 141-160 | 23.6 | 47.0 | 9% | 70% | 94% | 75% | 70% | 14% |
| 161-180 | 23.9 | 48.4 | 8% | 71% | 93% | 78% | 70% | 15% |
| 181-200 | 25.4 | 50.4 | 9% | 72% | 94% | 77% | 70% | 15% |
| 201-220 | 30.8 | 62.2 | 7% | 71% | 92% | 76% | 70% | 19% |
| 221-240 | 31.1 | 63.2 | 6% | 70% | 93% | 75% | 70% | 18% |
| 241-260 | 30.9 | 61.0 | 6% | 72% | 92% | 71% | 70% | 18% |
| 261-280 | 32.5 | 63.6 | 5% | 71% | 93% | 74% | 70% | 19% |
| 281-300 | 32.3 | 62.6 | 5% | 70% | 92% | 69% | 70% | 19% |
| all | 24.8 | 50.0 | 11% | 73% | 96% | 79% | 72% | 10% |

Average-player win rate overall: 73%; searcher: 79%
Hard spikes (average < 35%): []
Hard spikes for the searcher (< 35%): [145, 223, 233, 252, 257, 260, 269, 291, 293]
Searcher gives up with moves left in more than 30% of attempts (it cannot trace a way to every target: the level is hard to read, or beyond this bot's planning): 145 (48%), 221 (40%), 223 (49%), 233 (46%), 257 (49%), 260 (37%), 291 (83%), 293 (76%)
Too easy after level 10 (average > 97%): []
Average bot more than 8 points off its target (after level 15): 18 (90% vs 80%), 19 (90% vs 80%), 20 (75% vs 65%), 55 (70% vs 62%)

## Where the searcher disagrees with the average bot by more than 15 points (100 levels)

Searcher lower = the path is harder to FIND than the tap count says (few ways through, costly detours); searcher higher = there are cheaper ways than the stored solution or the level is mostly a tap count.

| lvl | average | searcher | diff |
|---|---|---|---|
| 28 | 81% | 97% | +16 |
| 32 | 77% | 98% | +20 |
| 35 | 70% | 98% | +28 |
| 38 | 71% | 45% | -26 |
| 39 | 71% | 99% | +28 |
| 43 | 71% | 93% | +22 |
| 45 | 64% | 93% | +30 |
| 50 | 55% | 90% | +35 |
| 52 | 67% | 100% | +33 |
| 53 | 74% | 92% | +17 |
| 54 | 71% | 100% | +29 |
| 55 | 70% | 100% | +30 |
| 57 | 74% | 56% | -18 |
| 63 | 77% | 99% | +22 |
| 64 | 73% | 100% | +27 |
| 65 | 62% | 94% | +32 |
| 68 | 70% | 99% | +29 |
| 70 | 56% | 86% | +30 |
| 71 | 79% | 99% | +20 |
| 73 | 68% | 98% | +29 |
| 75 | 62% | 91% | +30 |
| 80 | 55% | 100% | +44 |
| 82 | 72% | 91% | +20 |
| 83 | 68% | 97% | +29 |
| 85 | 64% | 87% | +24 |
| 86 | 84% | 100% | +16 |
| 88 | 63% | 92% | +30 |
| 89 | 73% | 100% | +27 |
| 90 | 62% | 100% | +38 |
| 93 | 68% | 97% | +29 |
| 97 | 72% | 99% | +27 |
| 99 | 72% | 95% | +23 |
| 102 | 68% | 99% | +30 |
| 103 | 67% | 97% | +30 |
| 104 | 74% | 91% | +18 |
| 105 | 64% | 100% | +36 |
| 106 | 85% | 100% | +15 |
| 107 | 72% | 97% | +25 |
| 116 | 85% | 100% | +15 |
| 117 | 73% | 100% | +27 |
| 119 | 70% | 41% | -29 |
| 126 | 82% | 100% | +17 |
| 128 | 66% | 87% | +21 |
| 129 | 72% | 100% | +28 |
| 138 | 70% | 100% | +31 |
| 139 | 74% | 98% | +24 |
| 143 | 68% | 95% | +27 |
| 145 | 63% | 34% | -29 |
| 146 | 82% | 98% | +16 |
| 147 | 71% | 100% | +29 |
| 149 | 71% | 92% | +21 |
| 154 | 70% | 91% | +21 |
| 157 | 68% | 87% | +19 |
| 165 | 57% | 78% | +21 |
| 174 | 75% | 97% | +22 |
| 179 | 73% | 96% | +23 |
| 186 | 79% | 100% | +21 |
| 190 | 60% | 78% | +18 |
| 193 | 71% | 55% | -15 |
| 199 | 74% | 99% | +26 |
| 202 | 69% | 84% | +15 |
| 210 | 56% | 87% | +30 |
| 213 | 67% | 43% | -24 |
| 215 | 59% | 76% | +18 |
| 217 | 71% | 88% | +17 |
| 218 | 70% | 86% | +15 |
| 221 | 83% | 42% | -40 |
| 223 | 73% | 32% | -41 |
| 224 | 72% | 88% | +16 |
| 227 | 69% | 92% | +24 |
| 228 | 72% | 97% | +25 |
| 230 | 53% | 77% | +24 |
| 231 | 81% | 99% | +18 |
| 233 | 68% | 32% | -36 |
| 234 | 70% | 89% | +19 |
| 235 | 55% | 73% | +19 |
| 244 | 74% | 89% | +15 |
| 247 | 71% | 89% | +18 |
| 248 | 67% | 99% | +32 |
| 250 | 56% | 77% | +21 |
| 251 | 86% | 62% | -24 |
| 252 | 69% | 25% | -44 |
| 253 | 68% | 88% | +20 |
| 257 | 77% | 19% | -58 |
| 258 | 70% | 91% | +20 |
| 260 | 53% | 34% | -19 |
| 262 | 67% | 90% | +22 |
| 265 | 64% | 89% | +25 |
| 268 | 73% | 39% | -34 |
| 269 | 72% | 13% | -58 |
| 272 | 72% | 87% | +15 |
| 274 | 73% | 91% | +18 |
| 279 | 70% | 92% | +22 |
| 281 | 80% | 100% | +20 |
| 282 | 72% | 88% | +15 |
| 284 | 72% | 100% | +28 |
| 289 | 71% | 88% | +17 |
| 291 | 84% | 10% | -75 |
| 293 | 68% | 12% | -55 |
| 294 | 74% | 89% | +15 |

## All levels

| lvl | size | moves | need | mech | count | novice | average | strong | searcher | target | jam (avg) | avg moves left (avg bot) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 3x3 | 8 | 4 |  |  | 80% | 91% | 100% | 95% | 95% | 0% | 2.6 |
| 2 | 3x4 | 9 | 3 |  |  | 84% | 96% | 99% | 95% | 95% | 0% | 4.4 |
| 3 | 4x5 | 11 | 2 |  |  | 76% | 95% | 100% | 94% | 95% | 0% | 6.5 |
| 4 | 4x5 | 13 | 3 |  |  | 86% | 98% | 100% | 96% | 95% | 0% | 8.2 |
| 5 | 4x5 | 15 | 4 |  |  | 74% | 96% | 100% | 95% | 95% | 0% | 7.9 |
| 6 | 4x5 | 15 | 5 |  |  | 46% | 86% | 99% | 88% | 85% | 0% | 6.4 |
| 7 | 4x5 | 19 | 7 |  |  | 48% | 86% | 100% | 76% | 85% | 0% | 7.7 |
| 8 | 4x5 | 13 | 4 |  |  | 53% | 90% | 100% | 87% | 85% | 0% | 5.8 |
| 9 | 4x5 | 14 | 5 |  |  | 40% | 85% | 100% | 83% | 85% | 0% | 5.3 |
| 10 | 4x5 | 17 | 6 |  |  | 40% | 84% | 99% | 94% | 85% | 0% | 6.5 |
| 11 | 5x6 | 23 | 9 |  |  | 43% | 88% | 100% | 89% | 85% | 0% | 8.0 |
| 12 | 5x6 | 28 | 9 |  |  | 32% | 88% | 100% | 87% | 85% | 0% | 10.3 |
| 13 | 5x6 | 13 | 5 |  |  | 46% | 85% | 98% | 82% | 85% | 0% | 4.7 |
| 14 | 5x6 | 28 | 12 |  |  | 24% | 82% | 100% | 83% | 85% | 0% | 8.0 |
| 15 | 5x6 | 29 | 11 |  |  | 22% | 80% | 100% | 90% | 85% | 0% | 8.8 |
| 16 | 5x6 | 23 | 9 | ice |  | 43% | 92% | 100% | 90% | 88% | 0% | 7.8 |
| 17 | 5x6 | 42 | 16 | ice |  | 23% | 90% | 100% | 100% | 88% | 0% | 13.4 |
| 18 | 5x6 | 36 | 15 | ice |  | 25% | 90% | 100% | 89% | 80% | 0% | 9.9 |
| 19 | 5x6 | 29 | 11 | ice |  | 31% | 90% | 100% | 86% | 80% | 0% | 9.4 |
| 20 | 5x6 | 26 | 13 | ice |  | 14% | 75% | 99% | 88% | 65% | 0% | 5.7 |
| 21 | 5x7 | 26 | 10 | ice |  | 43% | 92% | 100% | 97% | 92% | 0% | 8.6 |
| 22 | 5x7 | 31 | 14 | ice |  | 16% | 83% | 100% | 81% | 80% | 0% | 7.6 |
| 23 | 5x7 | 37 | 16 | ice |  | 16% | 83% | 100% | 75% | 80% | 0% | 9.4 |
| 24 | 5x7 | 28 | 12 | ice |  | 23% | 80% | 100% | 82% | 80% | 0% | 7.6 |
| 25 | 5x7 | 35 | 18 | ice |  | 14% | 75% | 99% | 65% | 70% | 0% | 6.6 |
| 26 | 5x7 | 43 | 16 | leak |  | 18% | 89% | 100% | 96% | 88% | 0% | 12.9 |
| 27 | 5x7 | 57 | 25 | ice leak |  | 9% | 85% | 100% | 91% | 88% | 0% | 13.3 |
| 28 | 5x7 | 32 | 16 | ice leak |  | 20% | 81% | 100% | 97% | 80% | 0% | 8.0 |
| 29 | 5x7 | 56 | 24 | leak |  | 7% | 85% | 100% | 79% | 80% | 0% | 12.1 |
| 30 | 5x7 | 50 | 25 | ice |  | 3% | 64% | 100% | 60% | 65% | 0% | 8.6 |
| 31 | 6x7 | 33 | 15 | ice leak |  | 19% | 84% | 100% | 78% | 84% | 0% | 7.7 |
| 32 | 6x7 | 30 | 14 | leak |  | 16% | 77% | 98% | 98% | 72% | 0% | 7.0 |
| 33 | 6x7 | 49 | 23 | ice leak |  | 4% | 73% | 100% | 64% | 72% | 0% | 9.5 |
| 34 | 6x7 | 19 | 10 | ice |  | 22% | 72% | 98% | 68% | 72% | 0% | 4.2 |
| 35 | 6x7 | 31 | 17 | leak |  | 8% | 70% | 99% | 98% | 62% | 0% | 5.7 |
| 36 | 6x7 | 37 | 15 | ice fog |  | 17% | 88% | 100% | 85% | 88% | 0% | 10.0 |
| 37 | 6x7 | 43 | 19 | ice leak fog |  | 16% | 86% | 100% | 96% | 88% | 0% | 10.3 |
| 38 | 6x7 | 49 | 24 | leak fog |  | 2% | 71% | 100% | 45% | 72% | 0% | 8.2 |
| 39 | 6x7 | 42 | 23 | ice fog |  | 10% | 71% | 100% | 99% | 72% | 0% | 7.8 |
| 40 | 6x7 | 25 | 13 | ice fog |  | 4% | 57% | 96% | 68% | 57% | 0% | 4.8 |
| 41 | 5x8 | 32 | 13 | leak fog |  | 20% | 84% | 100% | 83% | 84% | 0% | 8.8 |
| 42 | 6x7 | 28 | 14 | ice fog |  | 12% | 76% | 99% | 70% | 72% | 0% | 6.2 |
| 43 | 7x8 | 60 | 29 | ice leak fog |  | 2% | 71% | 100% | 93% | 72% | 0% | 10.1 |
| 44 | 6x6 | 21 | 10 | leak fog |  | 22% | 77% | 100% | 74% | 72% | 0% | 5.3 |
| 45 | 5x7 | 40 | 22 | ice fog |  | 5% | 64% | 98% | 93% | 62% | 0% | 6.5 |
| 46 | 7x7 | 37 | 16 | ice leak |  | 16% | 82% | 100% | 96% | 84% | 0% | 9.5 |
| 47 | 6x8 | 56 | 24 | leak gate |  | 11% | 93% | 100% | 100% | 88% | 0% | 13.0 |
| 48 | 5x6 | 39 | 16 | ice gate |  | 26% | 92% | 100% | 96% | 88% | 0% | 12.1 |
| 49 | 7x8 | 48 | 25 | ice leak fog gate |  | 4% | 74% | 100% | 62% | 72% | 0% | 8.2 |
| 50 | 7x8 | 45 | 25 | leak gate |  | 2% | 55% | 99% | 90% | 57% | 0% | 5.7 |
| 51 | 5x8 | 33 | 15 | ice |  | 18% | 84% | 100% | 83% | 84% | 0% | 8.2 |
| 52 | 6x7 | 47 | 24 | ice leak gate |  | 5% | 67% | 100% | 100% | 72% | 0% | 8.3 |
| 53 | 7x8 | 34 | 18 | leak fog gate |  | 9% | 74% | 100% | 92% | 72% | 0% | 6.2 |
| 54 | 6x6 | 42 | 23 | ice gate |  | 6% | 71% | 100% | 100% | 72% | 0% | 7.3 |
| 55 | 5x7 | 45 | 24 | ice leak gate |  | 2% | 70% | 100% | 100% | 62% | 0% | 7.1 |
| 56 | 7x7 | 46 | 21 | leak |  | 15% | 86% | 100% | 96% | 84% | 0% | 10.6 |
| 57 | 6x8 | 46 | 23 | ice fog gate |  | 5% | 74% | 100% | 56% | 72% | 0% | 8.3 |
| 58 | 5x6 | 29 | 15 | ice gate |  | 15% | 75% | 100% | 75% | 72% | 0% | 5.8 |
| 59 | 7x8 | 40 | 19 | leak gate |  | 6% | 74% | 100% | 61% | 72% | 0% | 8.4 |
| 60 | 7x8 | 41 | 23 | ice gate |  | 1% | 56% | 98% | 50% | 57% | 0% | 5.5 |
| 61 | 5x6 | 25 | 10 | mill |  | 32% | 88% | 100% | 100% | 88% | 0% | 8.2 |
| 62 | 5x6 | 22 | 8 | mill |  | 40% | 88% | 100% | 91% | 88% | 0% | 8.1 |
| 63 | 7x8 | 43 | 20 | ice mill |  | 8% | 77% | 100% | 99% | 70% | 0% | 9.5 |
| 64 | 6x6 | 42 | 20 | leak mill |  | 6% | 73% | 100% | 100% | 70% | 0% | 8.1 |
| 65 | 5x7 | 51 | 25 | fog mill |  | 0% | 62% | 100% | 94% | 60% | 0% | 7.6 |
| 66 | 7x7 | 56 | 28 | ice mill |  | 8% | 84% | 100% | 90% | 82% | 0% | 10.3 |
| 67 | 6x8 | 40 | 22 | ice gate mill |  | 9% | 75% | 100% | 84% | 70% | 0% | 6.4 |
| 68 | 5x6 | 38 | 19 | leak gate mill |  | 7% | 70% | 100% | 99% | 70% | 0% | 7.3 |
| 69 | 7x8 | 51 | 27 | ice gate mill |  | 3% | 73% | 100% | 77% | 70% | 0% | 8.2 |
| 70 | 7x8 | 46 | 25 | leak gate mill |  | 2% | 56% | 100% | 86% | 55% | 0% | 6.2 |
| 71 | 5x8 | 41 | 17 | leak mill |  | 12% | 79% | 100% | 99% | 82% | 0% | 9.9 |
| 72 | 6x7 | 55 | 29 | ice gate mill |  | 3% | 65% | 100% | 69% | 70% | 0% | 8.0 |
| 73 | 7x8 | 51 | 27 | ice leak mill |  | 2% | 68% | 100% | 98% | 70% | 0% | 8.0 |
| 74 | 6x6 | 45 | 23 | leak gate mill |  | 4% | 67% | 100% | 78% | 70% | 0% | 6.8 |
| 75 | 5x7 | 44 | 25 | ice gate mill |  | 2% | 62% | 100% | 91% | 60% | 0% | 6.3 |
| 76 | 7x7 | 78 | 39 | ice leak mill |  | 2% | 87% | 100% | 100% | 82% | 0% | 13.4 |
| 77 | 6x8 | 39 | 20 | leak gate mill |  | 7% | 67% | 100% | 75% | 70% | 0% | 6.8 |
| 78 | 5x6 | 48 | 26 | ice gate mill |  | 4% | 72% | 100% | 69% | 70% | 0% | 7.9 |
| 79 | 7x8 | 51 | 27 | ice gate mill |  | 5% | 69% | 100% | 68% | 70% | 0% | 8.6 |
| 80 | 7x8 | 69 | 37 | leak gate mill |  | 1% | 55% | 100% | 100% | 55% | 0% | 7.8 |
| 81 | 5x8 | 57 | 28 | ice fog mill |  | 7% | 81% | 100% | 88% | 82% | 0% | 10.7 |
| 82 | 6x7 | 50 | 26 | leak gate mill |  | 6% | 72% | 100% | 91% | 70% | 0% | 8.4 |
| 83 | 7x8 | 63 | 30 | leak gate mill |  | 1% | 68% | 100% | 97% | 70% | 0% | 9.7 |
| 84 | 6x6 | 47 | 25 | ice gate mill |  | 7% | 74% | 100% | 88% | 70% | 0% | 9.2 |
| 85 | 5x7 | 41 | 22 | leak gate mill |  | 3% | 64% | 100% | 87% | 60% | 0% | 6.4 |
| 86 | 7x7 | 51 | 24 | leak mill |  | 10% | 84% | 100% | 100% | 82% | 0% | 10.5 |
| 87 | 6x8 | 66 | 34 | ice gate mill |  | 2% | 68% | 100% | 75% | 70% | 0% | 9.3 |
| 88 | 5x6 | 46 | 24 | leak gate mill |  | 3% | 63% | 100% | 92% | 70% | 0% | 7.4 |
| 89 | 7x8 | 54 | 26 | leak gate mill |  | 3% | 73% | 100% | 100% | 70% | 0% | 9.2 |
| 90 | 7x8 | 58 | 31 | ice gate mill |  | 1% | 62% | 100% | 100% | 55% | 0% | 7.5 |
| 91 | 5x6 | 19 | 6 | honey |  | 41% | 85% | 100% | 86% | 88% | 0% | 7.8 |
| 92 | 5x6 | 22 | 8 | honey |  | 36% | 88% | 100% | 85% | 88% | 0% | 7.9 |
| 93 | 7x8 | 54 | 28 | gate honey |  | 2% | 68% | 100% | 97% | 70% | 0% | 8.7 |
| 94 | 6x6 | 41 | 22 | ice mill |  | 7% | 70% | 99% | 63% | 70% | 0% | 7.0 |
| 95 | 5x7 | 35 | 18 | mill honey |  | 4% | 58% | 98% | 56% | 60% | 0% | 5.8 |
| 96 | 7x7 | 61 | 29 | ice |  | 6% | 87% | 100% | 85% | 82% | 0% | 11.8 |
| 97 | 6x8 | 56 | 28 | leak gate mill honey |  | 4% | 72% | 100% | 99% | 70% | 0% | 10.0 |
| 98 | 5x6 | 51 | 24 | gate mill |  | 4% | 71% | 100% | 67% | 70% | 0% | 9.0 |
| 99 | 7x8 | 59 | 33 | ice gate honey |  | 2% | 72% | 100% | 95% | 70% | 0% | 7.8 |
| 100 | 7x8 | 52 | 28 | ice gate mill honey |  | 1% | 60% | 100% | 68% | 55% | 0% | 7.1 |
| 101 | 5x8 | 66 | 30 | leak fog mill honey |  | 6% | 84% | 100% | 99% | 82% | 0% | 13.5 |
| 102 | 6x7 | 54 | 30 | ice gate |  | 4% | 68% | 100% | 99% | 70% | 0% | 7.8 |
| 103 | 7x8 | 61 | 30 | ice leak mill honey |  | 2% | 67% | 100% | 97% | 70% | 0% | 9.6 |
| 104 | 6x6 | 49 | 26 | leak gate mill |  | 6% | 74% | 100% | 91% | 70% | 0% | 7.7 |
| 105 | 5x7 | 53 | 29 | ice fog honey |  | 2% | 64% | 100% | 100% | 60% | 0% | 6.9 |
| 106 | 7x7 | 74 | 36 | ice leak mill |  | 3% | 85% | 100% | 100% | 82% | 0% | 12.6 |
| 107 | 6x8 | 51 | 26 | leak gate mill honey |  | 3% | 72% | 100% | 97% | 70% | 0% | 8.7 |
| 108 | 5x6 | 42 | 24 | ice gate |  | 8% | 73% | 100% | 71% | 70% | 0% | 6.4 |
| 109 | 7x8 | 48 | 20 | fog gate mill honey |  | 3% | 69% | 100% | 59% | 70% | 0% | 8.6 |
| 110 | 7x8 | 45 | 23 | leak gate mill honey |  | 2% | 55% | 99% | 60% | 55% | 0% | 7.0 |
| 111 | 5x8 | 51 | 25 | ice honey |  | 9% | 82% | 100% | 76% | 82% | 0% | 9.6 |
| 112 | 6x7 | 40 | 22 | ice gate mill |  | 8% | 74% | 99% | 85% | 70% | 0% | 6.8 |
| 113 | 7x8 | 51 | 26 | fog gate mill honey |  | 2% | 72% | 100% | 74% | 70% | 0% | 8.4 |
| 114 | 6x6 | 33 | 18 | ice |  | 9% | 72% | 100% | 64% | 70% | 0% | 5.8 |
| 115 | 5x7 | 63 | 34 | ice gate mill honey |  | 1% | 65% | 100% | 71% | 60% | 0% | 8.0 |
| 116 | 7x7 | 75 | 32 | leak mill |  | 4% | 85% | 100% | 100% | 82% | 0% | 14.6 |
| 117 | 6x8 | 47 | 26 | fog gate honey |  | 4% | 73% | 100% | 100% | 70% | 0% | 7.1 |
| 118 | 5x6 | 33 | 15 | gate mill |  | 14% | 75% | 99% | 74% | 70% | 0% | 7.6 |
| 119 | 7x8 | 51 | 25 | leak gate mill honey |  | 4% | 70% | 100% | 41% | 70% | 0% | 9.0 |
| 120 | 7x8 | 38 | 21 | ice gate honey |  | 3% | 55% | 98% | 52% | 55% | 0% | 5.2 |
| 121 | 5x6 | 24 | 7 | count | 1+0 | 55% | 86% | 96% | 91% | 88% | 10% | 11.0 |
| 122 | 5x6 | 29 | 9 | count | 1+0 | 55% | 88% | 95% | 89% | 88% | 9% | 13.3 |
| 123 | 7x8 | 46 | 26 | ice gate honey |  | 5% | 65% | 100% | 68% | 70% | 0% | 6.7 |
| 124 | 6x6 | 70 | 33 | ice leak mill count | 2+0 | 6% | 68% | 94% | 79% | 70% | 20% | 13.7 |
| 125 | 5x7 | 47 | 23 | leak gate mill honey count | 3+0 | 7% | 63% | 88% | 70% | 60% | 25% | 9.5 |
| 126 | 7x7 | 59 | 27 | ice |  | 8% | 82% | 100% | 100% | 82% | 0% | 11.9 |
| 127 | 6x8 | 32 | 15 | gate mill honey |  | 10% | 71% | 99% | 70% | 70% | 0% | 7.3 |
| 128 | 5x6 | 33 | 17 | gate mill count | 2+0 | 34% | 66% | 92% | 87% | 70% | 18% | 10.9 |
| 129 | 7x8 | 34 | 16 | fog gate honey |  | 7% | 72% | 100% | 100% | 70% | 0% | 7.1 |
| 130 | 7x8 | 41 | 24 | ice gate mill honey |  | 3% | 59% | 99% | 57% | 55% | 0% | 5.2 |
| 131 | 5x8 | 59 | 26 | leak mill honey |  | 6% | 86% | 100% | 100% | 82% | 0% | 12.8 |
| 132 | 6x7 | 52 | 26 | ice gate count | 2+0 | 11% | 71% | 92% | 70% | 70% | 21% | 10.7 |
| 133 | 7x8 | 42 | 21 | leak gate mill honey |  | 6% | 70% | 100% | 81% | 70% | 0% | 7.7 |
| 134 | 6x6 | 45 | 19 | leak gate mill count | 2+0 | 11% | 72% | 94% | 79% | 70% | 19% | 12.3 |
| 135 | 5x7 | 36 | 20 | ice gate honey |  | 4% | 66% | 99% | 61% | 60% | 0% | 5.6 |
| 136 | 7x7 | 65 | 31 | ice leak mill |  | 4% | 80% | 100% | 81% | 82% | 0% | 11.8 |
| 137 | 6x8 | 52 | 24 | fog gate mill honey count | 2+0 | 10% | 73% | 93% | 69% | 70% | 17% | 12.7 |
| 138 | 5x6 | 39 | 21 | ice gate |  | 12% | 70% | 99% | 100% | 70% | 0% | 7.5 |
| 139 | 7x8 | 44 | 24 | ice gate mill honey |  | 5% | 74% | 100% | 98% | 70% | 0% | 7.3 |
| 140 | 7x8 | 64 | 31 | leak gate mill honey count | 3+0 | 2% | 59% | 88% | 59% | 55% | 25% | 10.7 |
| 141 | 5x8 | 47 | 23 | ice fog honey count | 1+1 | 14% | 84% | 95% | 82% | 82% | 9% | 10.5 |
| 142 | 6x7 | 61 | 28 | ice gate mill count | 2+1 | 5% | 72% | 91% | 67% | 70% | 18% | 12.5 |
| 143 | 7x8 | 66 | 33 | leak gate mill honey count | 2+2 | 6% | 68% | 93% | 95% | 70% | 19% | 12.5 |
| 144 | 6x6 | 39 | 22 | ice gate count | 1+1 | 6% | 73% | 96% | 65% | 70% | 12% | 6.7 |
| 145 | 5x7 | 31 | 17 | leak fog mill honey count | 2+2 | 10% | 63% | 92% | 34% | 60% | 18% | 6.0 |
| 146 | 7x7 | 56 | 21 | leak mill count | 1+1 | 14% | 82% | 96% | 98% | 82% | 10% | 16.3 |
| 147 | 6x8 | 53 | 29 | ice gate honey count | 1+2 | 5% | 71% | 97% | 100% | 70% | 8% | 8.3 |
| 148 | 5x6 | 40 | 22 | ice gate mill count | 2+2 | 12% | 68% | 94% | 74% | 70% | 20% | 8.0 |
| 149 | 7x8 | 60 | 28 | leak fog mill honey count | 2+1 | 6% | 71% | 92% | 92% | 70% | 17% | 12.1 |
| 150 | 7x8 | 35 | 22 | ice gate honey count | 1+3 | 3% | 56% | 95% | 55% | 55% | 9% | 4.7 |
| 151 | 5x8 | 57 | 24 | ice leak mill honey count | 1+1 | 14% | 84% | 96% | 80% | 82% | 10% | 15.2 |
| 152 | 6x7 | 58 | 28 | leak gate mill count | 1+2 | 3% | 69% | 96% | 79% | 70% | 9% | 10.0 |
| 153 | 7x8 | 44 | 23 | fog gate honey count | 2+2 | 5% | 67% | 91% | 60% | 70% | 22% | 8.7 |
| 154 | 6x6 | 33 | 17 | leak gate mill count | 2+2 | 15% | 70% | 93% | 91% | 70% | 18% | 7.7 |
| 155 | 5x7 | 33 | 19 | leak gate mill honey count | 2+2 | 6% | 60% | 93% | 69% | 60% | 20% | 5.7 |
| 156 | 7x7 | 47 | 21 | ice count | 1+1 | 23% | 81% | 98% | 81% | 82% | 10% | 12.1 |
| 157 | 6x8 | 51 | 28 | ice fog mill honey count | 2+2 | 8% | 68% | 91% | 87% | 70% | 20% | 9.9 |
| 158 | 5x6 | 32 | 14 | mill count | 1+1 | 17% | 70% | 94% | 69% | 70% | 13% | 8.0 |
| 159 | 7x8 | 46 | 25 | ice gate honey count | 1+2 | 9% | 68% | 94% | 54% | 70% | 11% | 8.0 |
| 160 | 7x8 | 50 | 27 | ice leak mill honey count | 2+2 | 2% | 61% | 92% | 66% | 55% | 15% | 6.5 |
| 161 | 5x8 | 57 | 24 | leak fog mill honey count | 1+1 | 17% | 85% | 96% | 99% | 82% | 9% | 16.2 |
| 162 | 6x7 | 42 | 22 | ice gate count | 2+1 | 10% | 69% | 90% | 79% | 70% | 19% | 8.6 |
| 163 | 7x8 | 43 | 20 | leak gate mill honey count | 2+1 | 8% | 70% | 92% | 75% | 70% | 18% | 10.7 |
| 164 | 6x6 | 46 | 24 | leak gate mill count | 2+2 | 12% | 68% | 91% | 74% | 70% | 18% | 9.2 |
| 165 | 5x7 | 29 | 19 | fog gate honey count | 2+2 | 8% | 57% | 91% | 78% | 60% | 17% | 4.4 |
| 166 | 7x7 | 88 | 39 | ice leak mill count | 1+1 | 4% | 83% | 97% | 93% | 82% | 10% | 18.1 |
| 167 | 6x8 | 47 | 23 | leak gate mill honey count | 1+1 | 5% | 69% | 97% | 55% | 70% | 10% | 8.5 |
| 168 | 5x6 | 47 | 24 | ice gate count | 1+2 | 6% | 75% | 96% | 70% | 70% | 9% | 8.7 |
| 169 | 7x8 | 53 | 24 | fog gate mill honey count | 2+2 | 4% | 66% | 90% | 76% | 70% | 23% | 11.6 |
| 170 | 7x8 | 45 | 25 | leak gate mill honey count | 2+2 | 1% | 54% | 92% | 59% | 55% | 20% | 6.3 |
| 171 | 5x8 | 56 | 25 | ice honey count | 1+1 | 13% | 84% | 94% | 81% | 82% | 9% | 14.1 |
| 172 | 6x7 | 33 | 17 | leak gate mill count | 2+2 | 18% | 72% | 91% | 85% | 70% | 22% | 7.7 |
| 173 | 7x8 | 42 | 20 | leak gate mill honey count | 2+2 | 8% | 66% | 94% | 80% | 70% | 20% | 9.7 |
| 174 | 6x6 | 56 | 29 | ice gate count | 1+1 | 6% | 75% | 97% | 97% | 70% | 7% | 9.7 |
| 175 | 5x7 | 47 | 26 | ice leak mill honey count | 2+2 | 4% | 64% | 92% | 56% | 60% | 20% | 7.7 |
| 176 | 7x7 | 51 | 19 | leak mill count | 1+1 | 16% | 82% | 96% | 93% | 82% | 12% | 15.3 |
| 177 | 6x8 | 44 | 24 | ice fog honey count | 2+1 | 6% | 72% | 92% | 71% | 70% | 18% | 7.5 |
| 178 | 5x6 | 45 | 23 | leak gate mill count | 1+1 | 5% | 71% | 96% | 86% | 70% | 10% | 7.4 |
| 179 | 7x8 | 53 | 25 | leak gate mill honey count | 2+1 | 7% | 73% | 91% | 96% | 70% | 18% | 11.9 |
| 180 | 7x8 | 43 | 25 | ice gate honey count | 2+2 | 3% | 59% | 91% | 49% | 55% | 18% | 6.6 |
| 181 | 5x8 | 55 | 25 | ice fog mill honey count | 1+1 | 12% | 84% | 98% | 88% | 82% | 8% | 13.6 |
| 182 | 6x7 | 46 | 23 | leak gate mill count | 2+2 | 9% | 69% | 93% | 76% | 70% | 18% | 9.6 |
| 183 | 7x8 | 42 | 22 | ice gate honey count | 1+1 | 10% | 77% | 95% | 72% | 70% | 8% | 8.7 |
| 184 | 6x6 | 42 | 23 | ice gate mill count | 1+2 | 7% | 74% | 96% | 83% | 70% | 10% | 7.5 |
| 185 | 5x7 | 45 | 21 | leak fog mill honey count | 2+1 | 4% | 61% | 92% | 72% | 60% | 18% | 8.5 |
| 186 | 7x7 | 59 | 26 | ice count | 1+1 | 11% | 79% | 96% | 100% | 82% | 11% | 14.4 |
| 187 | 6x8 | 74 | 37 | ice gate mill honey count | 2+1 | 3% | 66% | 93% | 79% | 70% | 20% | 13.2 |
| 188 | 5x6 | 32 | 16 | gate mill count | 2+1 | 22% | 75% | 92% | 74% | 70% | 14% | 8.3 |
| 189 | 7x8 | 69 | 35 | ice fog honey count | 2+1 | 3% | 66% | 91% | 70% | 70% | 23% | 12.3 |
| 190 | 7x8 | 32 | 20 | ice gate mill honey count | 1+2 | 5% | 60% | 95% | 78% | 55% | 11% | 4.2 |
| 191 | 5x8 | 64 | 28 | leak mill honey count | 1+1 | 12% | 83% | 97% | 88% | 82% | 10% | 16.5 |
| 192 | 6x7 | 52 | 25 | ice gate count | 2+1 | 10% | 72% | 89% | 71% | 70% | 20% | 11.7 |
| 193 | 7x8 | 60 | 30 | fog gate mill honey count | 2+2 | 6% | 71% | 92% | 55% | 70% | 20% | 11.8 |
| 194 | 6x6 | 33 | 17 | gate mill count | 1+2 | 15% | 70% | 96% | 64% | 70% | 8% | 7.1 |
| 195 | 5x7 | 38 | 22 | ice gate honey count | 2+2 | 8% | 65% | 93% | 61% | 60% | 18% | 6.1 |
| 196 | 7x7 | 63 | 28 | ice leak mill count | 1+1 | 13% | 82% | 98% | 89% | 82% | 11% | 15.8 |
| 197 | 6x8 | 45 | 25 | fog gate mill honey count | 1+2 | 7% | 74% | 96% | 84% | 70% | 8% | 8.0 |
| 198 | 5x6 | 39 | 22 | ice gate count | 2+2 | 13% | 74% | 92% | 86% | 70% | 17% | 8.1 |
| 199 | 7x8 | 66 | 34 | ice leak mill honey count | 2+1 | 6% | 74% | 91% | 99% | 70% | 18% | 12.2 |
| 200 | 7x8 | 52 | 29 | gate mill honey count | 3+2 | 4% | 60% | 87% | 53% | 55% | 28% | 8.3 |
| 201 | 7x7 | 73 | 36 | ice fog honey count | 1+2 | 7% | 82% | 96% | 88% | 82% | 10% | 15.3 |
| 202 | 7x8 | 75 | 35 | leak gate mill count | 2+1 | 4% | 69% | 93% | 84% | 70% | 23% | 15.0 |
| 203 | 6x8 | 79 | 37 | leak gate mill honey count | 2+1 | 2% | 71% | 95% | 82% | 70% | 20% | 15.5 |
| 204 | 5x8 | 52 | 26 | ice gate count | 2+1 | 7% | 75% | 92% | 71% | 70% | 15% | 10.0 |
| 205 | 5x7 | 49 | 29 | ice gate mill honey count | 3+1 | 7% | 61% | 87% | 75% | 60% | 27% | 9.3 |
| 206 | 5x6 | 36 | 16 | mill count | 1+2 | 23% | 81% | 96% | 78% | 82% | 13% | 9.8 |
| 207 | 6x8 | 61 | 32 | ice gate honey count | 2+2 | 5% | 71% | 92% | 66% | 70% | 18% | 11.1 |
| 208 | 6x6 | 45 | 24 | ice gate mill count | 2+2 | 6% | 70% | 93% | 72% | 70% | 18% | 8.3 |
| 209 | 6x7 | 65 | 31 | fog gate mill honey count | 2+2 | 4% | 73% | 92% | 59% | 70% | 17% | 13.3 |
| 210 | 7x8 | 71 | 40 | ice gate honey count | 3+2 | 0% | 56% | 89% | 87% | 55% | 28% | 9.1 |
| 211 | 7x7 | 76 | 34 | ice leak mill honey count | 1+2 | 8% | 86% | 97% | 98% | 82% | 10% | 17.8 |
| 212 | 7x8 | 74 | 35 | leak gate mill count | 2+2 | 4% | 72% | 91% | 72% | 70% | 18% | 14.2 |
| 213 | 6x8 | 71 | 36 | ice fog honey count | 2+2 | 2% | 67% | 92% | 43% | 70% | 18% | 12.5 |
| 214 | 5x8 | 51 | 27 | ice leak mill count | 2+2 | 7% | 74% | 92% | 79% | 70% | 15% | 10.1 |
| 215 | 5x7 | 46 | 24 | leak gate mill honey count | 3+1 | 5% | 59% | 88% | 76% | 60% | 28% | 8.5 |
| 216 | 5x6 | 49 | 23 | ice count | 1+2 | 21% | 83% | 94% | 85% | 82% | 12% | 12.6 |
| 217 | 6x8 | 87 | 39 | leak fog mill honey count | 2+1 | 3% | 71% | 93% | 88% | 70% | 19% | 16.3 |
| 218 | 6x6 | 44 | 22 | leak gate mill count | 2+2 | 9% | 70% | 91% | 86% | 70% | 21% | 9.8 |
| 219 | 6x7 | 63 | 31 | ice gate honey count | 2+1 | 6% | 66% | 93% | 67% | 70% | 20% | 12.9 |
| 220 | 7x8 | 77 | 38 | leak gate mill honey count | 3+2 | 0% | 62% | 88% | 72% | 55% | 24% | 12.9 |
| 221 | 7x7 | 71 | 30 | leak fog mill honey count | 1+2 | 5% | 83% | 96% | 42% | 82% | 9% | 16.4 |
| 222 | 7x8 | 83 | 40 | ice gate count | 2+2 | 2% | 72% | 95% | 75% | 70% | 18% | 14.9 |
| 223 | 6x8 | 74 | 35 | ice gate mill honey count | 2+1 | 5% | 73% | 92% | 32% | 70% | 19% | 15.4 |
| 224 | 5x8 | 60 | 29 | leak gate mill count | 2+2 | 5% | 72% | 92% | 88% | 70% | 17% | 12.2 |
| 225 | 5x7 | 40 | 22 | ice gate honey count | 2+2 | 6% | 59% | 91% | 59% | 60% | 18% | 7.5 |
| 226 | 5x6 | 44 | 20 | ice leak mill count | 1+2 | 22% | 86% | 98% | 100% | 82% | 8% | 12.1 |
| 227 | 6x8 | 69 | 34 | leak gate mill honey count | 2+2 | 2% | 69% | 94% | 92% | 70% | 20% | 13.6 |
| 228 | 6x6 | 52 | 29 | ice gate count | 2+2 | 6% | 72% | 92% | 97% | 70% | 15% | 9.4 |
| 229 | 6x7 | 71 | 33 | leak gate mill honey count | 2+1 | 3% | 70% | 91% | 80% | 70% | 18% | 15.2 |
| 230 | 7x8 | 71 | 38 | leak gate mill honey count | 3+3 | 1% | 53% | 88% | 77% | 55% | 26% | 9.2 |
| 231 | 6x8 | 68 | 32 | ice honey count | 1+2 | 7% | 81% | 96% | 99% | 82% | 12% | 14.7 |
| 232 | 7x8 | 84 | 39 | leak gate mill count | 2+1 | 2% | 71% | 94% | 71% | 70% | 15% | 15.4 |
| 233 | 5x6 | 40 | 20 | leak fog mill honey count | 2+2 | 14% | 68% | 93% | 32% | 70% | 21% | 9.8 |
| 234 | 5x7 | 49 | 26 | ice gate count | 2+1 | 6% | 70% | 92% | 89% | 70% | 22% | 9.1 |
| 235 | 7x7 | 70 | 38 | ice leak mill honey count | 3+1 | 1% | 55% | 87% | 73% | 60% | 32% | 10.8 |
| 236 | 6x7 | 68 | 31 | leak mill count | 1+2 | 9% | 80% | 96% | 86% | 82% | 11% | 14.8 |
| 237 | 5x8 | 51 | 26 | ice fog honey count | 2+2 | 6% | 72% | 93% | 85% | 70% | 20% | 10.9 |
| 238 | 6x8 | 74 | 35 | leak gate mill count | 2+2 | 3% | 70% | 91% | 79% | 70% | 18% | 14.3 |
| 239 | 6x6 | 56 | 27 | leak gate mill honey count | 2+1 | 8% | 68% | 91% | 76% | 70% | 19% | 12.6 |
| 240 | 7x8 | 69 | 38 | ice gate honey count | 3+2 | 1% | 60% | 90% | 57% | 55% | 26% | 10.1 |
| 241 | 6x8 | 61 | 29 | leak fog mill honey count | 1+2 | 11% | 83% | 96% | 92% | 82% | 8% | 13.7 |
| 242 | 7x8 | 79 | 38 | leak gate mill count | 2+2 | 1% | 71% | 92% | 68% | 70% | 20% | 12.8 |
| 243 | 5x6 | 40 | 22 | ice gate honey count | 2+2 | 13% | 72% | 90% | 87% | 70% | 18% | 7.6 |
| 244 | 5x7 | 47 | 25 | ice leak mill count | 2+2 | 10% | 74% | 94% | 89% | 70% | 18% | 9.3 |
| 245 | 7x7 | 60 | 35 | fog gate mill honey count | 2+2 | 1% | 67% | 92% | 53% | 60% | 17% | 8.2 |
| 246 | 6x7 | 62 | 28 | ice count | 1+2 | 12% | 86% | 98% | 85% | 82% | 8% | 14.9 |
| 247 | 5x8 | 61 | 31 | ice leak mill honey count | 2+2 | 4% | 71% | 92% | 89% | 70% | 19% | 12.2 |
| 248 | 6x8 | 69 | 32 | leak gate mill count | 2+2 | 5% | 67% | 91% | 99% | 70% | 20% | 14.0 |
| 249 | 6x6 | 48 | 26 | ice gate honey count | 2+1 | 11% | 75% | 94% | 71% | 70% | 18% | 9.1 |
| 250 | 7x8 | 68 | 37 | leak gate mill honey count | 3+3 | 1% | 56% | 88% | 77% | 55% | 23% | 9.6 |
| 251 | 6x8 | 77 | 36 | leak mill honey count | 1+3 | 4% | 86% | 96% | 62% | 82% | 7% | 15.7 |
| 252 | 7x8 | 70 | 38 | ice gate count | 2+3 | 4% | 69% | 88% | 25% | 70% | 21% | 11.6 |
| 253 | 5x6 | 43 | 22 | leak gate mill honey count | 2+3 | 12% | 68% | 94% | 88% | 70% | 21% | 9.7 |
| 254 | 5x7 | 53 | 26 | leak gate mill count | 2+2 | 6% | 70% | 92% | 73% | 70% | 20% | 11.2 |
| 255 | 7x7 | 69 | 34 | ice gate honey count | 3+3 | 4% | 63% | 88% | 68% | 60% | 26% | 12.3 |
| 256 | 6x7 | 64 | 31 | ice leak mill count | 1+3 | 8% | 83% | 96% | 80% | 82% | 10% | 13.8 |
| 257 | 5x8 | 59 | 29 | fog gate mill honey count | 2+3 | 5% | 77% | 92% | 19% | 70% | 16% | 13.5 |
| 258 | 6x8 | 73 | 35 | ice gate count | 2+2 | 3% | 70% | 91% | 91% | 70% | 19% | 13.2 |
| 259 | 6x6 | 46 | 24 | ice leak mill honey count | 2+3 | 8% | 70% | 90% | 76% | 70% | 20% | 9.8 |
| 260 | 7x8 | 71 | 40 | leak gate mill honey count | 3+4 | 1% | 53% | 87% | 34% | 55% | 28% | 9.3 |
| 261 | 5x8 | 56 | 29 | ice fog honey count | 1+3 | 6% | 78% | 96% | 90% | 82% | 14% | 11.7 |
| 262 | 5x7 | 62 | 32 | ice gate mill count | 2+2 | 6% | 67% | 93% | 90% | 70% | 24% | 11.4 |
| 263 | 6x7 | 55 | 27 | leak gate mill honey count | 2+2 | 8% | 70% | 91% | 76% | 70% | 21% | 11.0 |
| 264 | 6x6 | 42 | 25 | ice gate count | 1+2 | 8% | 74% | 96% | 70% | 70% | 10% | 6.3 |
| 265 | 5x6 | 35 | 17 | fog mill honey count | 3+2 | 8% | 64% | 90% | 89% | 60% | 22% | 7.5 |
| 266 | 6x8 | 69 | 31 | leak mill count | 1+3 | 8% | 85% | 95% | 86% | 82% | 11% | 15.7 |
| 267 | 6x8 | 70 | 36 | ice gate honey count | 2+2 | 4% | 72% | 91% | 77% | 70% | 18% | 12.3 |
| 268 | 7x7 | 75 | 37 | ice gate mill count | 2+2 | 3% | 73% | 92% | 39% | 70% | 20% | 14.4 |
| 269 | 7x8 | 85 | 42 | fog gate mill honey count | 2+3 | 2% | 72% | 91% | 13% | 70% | 18% | 13.7 |
| 270 | 7x8 | 67 | 40 | ice gate honey count | 3+3 | 2% | 56% | 89% | 49% | 55% | 27% | 8.8 |
| 271 | 5x8 | 66 | 31 | ice leak mill honey count | 1+3 | 14% | 82% | 97% | 89% | 82% | 10% | 15.6 |
| 272 | 5x7 | 54 | 27 | leak gate mill count | 2+3 | 10% | 72% | 94% | 87% | 70% | 18% | 12.1 |
| 273 | 6x7 | 63 | 34 | ice fog honey count | 2+4 | 2% | 72% | 92% | 82% | 70% | 17% | 10.6 |
| 274 | 6x6 | 60 | 33 | ice leak mill count | 2+2 | 10% | 73% | 93% | 91% | 70% | 18% | 11.8 |
| 275 | 5x6 | 42 | 23 | gate mill honey count | 3+2 | 4% | 60% | 88% | 63% | 60% | 29% | 8.1 |
| 276 | 6x8 | 69 | 33 | ice count | 1+3 | 6% | 82% | 97% | 96% | 82% | 9% | 15.3 |
| 277 | 6x8 | 74 | 36 | fog gate mill honey count | 2+2 | 1% | 75% | 93% | 66% | 70% | 20% | 14.5 |
| 278 | 7x7 | 71 | 35 | leak gate mill count | 2+3 | 4% | 75% | 93% | 76% | 70% | 18% | 14.1 |
| 279 | 7x8 | 81 | 39 | ice gate honey count | 2+2 | 2% | 70% | 92% | 92% | 70% | 20% | 14.7 |
| 280 | 7x8 | 77 | 43 | ice leak mill honey count | 3+3 | 0% | 55% | 90% | 66% | 55% | 28% | 9.8 |
| 281 | 5x8 | 63 | 30 | leak fog mill honey count | 1+3 | 8% | 80% | 97% | 100% | 82% | 14% | 13.8 |
| 282 | 5x7 | 50 | 27 | ice gate count | 2+3 | 8% | 72% | 88% | 88% | 70% | 17% | 9.7 |
| 283 | 6x7 | 49 | 27 | leak gate mill honey count | 2+3 | 6% | 70% | 93% | 70% | 70% | 19% | 9.0 |
| 284 | 6x6 | 49 | 26 | leak gate mill count | 2+2 | 10% | 72% | 92% | 100% | 70% | 20% | 9.5 |
| 285 | 5x6 | 35 | 21 | ice gate honey count | 2+1 | 4% | 58% | 90% | 59% | 60% | 21% | 5.4 |
| 286 | 6x8 | 70 | 33 | ice leak mill count | 1+3 | 9% | 81% | 96% | 87% | 82% | 10% | 14.5 |
| 287 | 6x8 | 69 | 34 | leak gate mill honey count | 2+2 | 4% | 70% | 91% | 77% | 70% | 22% | 13.2 |
| 288 | 7x7 | 68 | 37 | ice gate count | 2+3 | 5% | 73% | 90% | 67% | 70% | 18% | 11.8 |
| 289 | 7x8 | 76 | 40 | ice gate mill honey count | 2+3 | 5% | 71% | 96% | 88% | 70% | 20% | 12.9 |
| 290 | 7x8 | 77 | 40 | leak gate mill honey count | 3+3 | 1% | 52% | 87% | 45% | 55% | 25% | 10.6 |
| 291 | 7x7 | 75 | 39 | ice honey count | 1+3 | 6% | 84% | 94% | 10% | 82% | 9% | 13.3 |
| 292 | 7x8 | 82 | 42 | leak gate mill count | 2+3 | 2% | 68% | 94% | 80% | 70% | 20% | 13.1 |
| 293 | 6x6 | 51 | 27 | leak gate mill honey count | 2+2 | 5% | 68% | 90% | 12% | 70% | 20% | 9.0 |
| 294 | 6x8 | 75 | 37 | ice gate count | 2+2 | 2% | 74% | 92% | 89% | 70% | 16% | 13.9 |
| 295 | 6x7 | 60 | 30 | ice gate mill honey count | 3+2 | 4% | 63% | 88% | 61% | 60% | 26% | 11.0 |
| 296 | 5x8 | 68 | 29 | leak mill count | 1+3 | 10% | 83% | 96% | 95% | 82% | 11% | 15.7 |
| 297 | 5x7 | 46 | 25 | ice fog honey count | 2+3 | 5% | 71% | 92% | 72% | 70% | 20% | 8.0 |
| 298 | 6x8 | 70 | 37 | ice gate mill count | 2+3 | 5% | 73% | 93% | 65% | 70% | 21% | 13.2 |
| 299 | 5x6 | 44 | 22 | leak gate mill honey count | 2+3 | 10% | 68% | 92% | 57% | 70% | 19% | 10.0 |
| 300 | 7x8 | 76 | 43 | ice gate honey count | 3+3 | 2% | 54% | 86% | 58% | 55% | 29% | 9.8 |

Economy: 1-3 stars per win (by slack left), island = 51 stars (costs 2,4,5,6,7,8,9,10); 5 islands = 255 stars, then a star chest every 30 stars. Whole-player simulations: reports/bot_profiles.md (tools/bot_journey.py).

## Notes

Hand-written; `bot_playtest.py` keeps this section when it rewrites the tables above.

### Changes in levels 1-120 (layouts, solutions and marks are byte-identical to before; `tools/check_levels.py` holds their SHA-1)

Measured with 6000 average-bot runs (2000 for novice and strong) per budget.

| level | change | average before | average after | target | novice | strong | why |
|---|---|---|---|---|---|---|---|
| 20 | moves 29 -> 26 | 82.8% | 72.3% | 65% | 22.2% -> 13.5% | 99.7% -> 99.1% | reviewers asked for -3; it was 18 points too easy for a boss. 25 moves would give 67.6%, 24 moves 63.0% |
| 107 | moves 54 -> 51 | 82.8% | 74.1% | 70% | 7.1% -> 3.6% | 100% -> 100% | reviewers asked for -3. 50 moves would give 70.2% |
| 50 | none | 57.5% | - | 57% | 2.0% | 99.4% | the level is on its target; the 50% of the old report was 200-run noise. +2 moves would give 64.9%, 8 points too easy for a boss |
| 44, 54, 64, 74, 84, 94, 104, 114 (the 6x6 boards) | none | 77%, 71%, 72%, 65%, 72%, 68%, 73%, 67% | - | 70-72% | | | none is under 55% (3000 runs each), so the "+2 moves" rule does not apply |

### Levels 121-300

- **121 and 122 are new boards** (5x6, one pond / pond + garden, no other mechanic, one counting tile with one spare turn: `c0^2` needs 1 turn, `c2^3` needs 2). The old 121-122 were 7x8 boards with three mechanics and could not be "clean intro levels"; their layouts are gone.
- **123-200 keep their layouts** (tiles identical apart from the `^N` marks). 123-140: 7 of 18 levels carry 2-3 counting tiles, all with one spare turn. 141-200: every level, 3.1 tiles on average, 94 with a spare turn and 91 exact. Bosses 150-200 carry 4-5, except 190 (3: the path has no fourth tile that fits the rules).
- **201-300 are new** (`gen_levels2.py`): sizes rotate in a shuffled set of nine (5x6 ... 7x7, two 6x8 and one 7x8 among them) every 30 levels, bosses are 7x8; 4.2 counting tiles per level, 196 with a spare turn and 221 exact; bosses 5-7 (264 and 285, not bosses, got 3 instead of the planned 5). `need` averages 31-32 per band (36 on 201, 43 on 300): `18 + n/10` is reached only on the 7x7 and larger boards, smaller boards cap it.
- **Budgets** of 121-300 are set by the average bot (1500 runs per step of a binary search) to the `target` column; a jammed attempt counts as a lost one. The target is lowered to what the counting tiles leave reachable: every tile with a spare turn can be over-turned, so the ceiling is 0.9 per such tile (0.73 with three).
- **An exact tile (N = k) can never jam**: it locks in the right position. Only a tile with a spare turn can. So the rule "if exact tiles push the average bot under 55%, give the level a spare turn" never fires, and applying it would make the level harder, not easier. Where every counting tile has a spare turn (123-140) the number gives the answer away ("tap N-1 times"); the mix of exact and spare tiles from 141 is what makes the player think.
- **False "stuck" verdicts.** The engine calls a tile jammed by comparing it with the stored solution. On 9 levels another way through the board used a spare-turn tile one turn further, and the game would have offered a restart on a board that could still be won. `add_mechanics.py` now moves the spare turn off such tiles (it plays each level 30 times with a searcher that makes no mistakes). The Swift check itself is unchanged.
- **`need` is not par.** A searcher without mistakes solves levels 16-200 with 0.82 x `need` taps on average: about half the levels have a cheaper way than the stored solution. Stars and "moves left" are therefore a little generous on those levels; this is also why the searcher wins more often than the average bot on many levels of 30-120.
- **Where the searcher is far below the average bot** (145, 223, 233, 252, 257, 260, 269, 291, 293) it mostly gives up: its planner finds no way to every target (291: the way snakes through locked tiles). Either these levels are hard to read for people too, or the bot's planning is too weak; they are the first ones to check by hand.
- The novice column is a player who never learns (stray-tap chance 0.45 and over-turn chance 0.35, against 0.25 and 0.2 for the average bot). `reports/bot_profiles.md` uses a novice that learns.
