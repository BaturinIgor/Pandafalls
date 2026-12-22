#!/usr/bin/env python3
"""Player-journey simulation: whole players over 30 days through levels 1-300 with the real economy
(Core/Player.swift, Core/Expedition.swift, Services/Store.swift). Writes reports/bot_profiles.md.

A profile = skill (novice / average / strong: the bots of tools/bot_playtest.py)
          x habit (sessions a day x minutes)
          x spending (free, ads, small spender, regular spender).

 python3 tools/bot_journey.py            PLAYERS=24 players per profile (the report)
 PLAYERS=6 python3 tools/bot_journey.py  a quick look
 JOBS=4                                  processes

Every number in the first two blocks is either a fact copied from the Swift code (ECONOMY) or an
assumption about how people behave (BEHAVIOUR). Change them here, nowhere else."""
import json, os, random, statistics, sys, hashlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bot_playtest as bot

# ------------------------------------------------------------------ ECONOMY (facts from the Swift code)
MAX_LIVES = 5                    # Player.maxLives
LIFE_SECONDS = 30 * 60           # Player.lifeSeconds
START_COINS, START_GEMS = 200, 100                       # PlayerSave defaults
START_BOOSTERS = {"compass": 3, "hammer": 1, "turn": 1}
BOOSTER_FROM = {"compass": 5, "turn": 8, "hammer": 12}   # LevelKind.boosterLessonLevels: greyed until the lesson
PRICE_BOOSTER = {"compass": 150, "turn": 200, "hammer": 300}   # coins (Prices.booster)
PLUS5_LADDER = [50, 90, 150]; PLUS5_MAX = 150            # gems for +5 moves, within one attempt (Prices.plus5)
PLUS5_MOVES = 5
AD_CONTINUE_MOVES = 3            # LevelView.movesForAd: +3 moves for a video, once per attempt
PRICE_LIFE = 12                  # gems per missing life (Prices.refill)
AD_LIVES_PER_DAY = 3             # Player.adLivesPerDay, one life per video
AD_BOOSTERS_PER_DAY = 5          # Player.adBoostersPerDay, one booster per video
SAFETY_MOVES = 3                 # Player.bonusMoves: +3 moves from the 2nd loss in a row on a level
SAFETY_COMPASS_AT = 3            # a free compass at the 3rd loss in a row
TUTORIAL_LEVELS = (1, 2)         # cannot be lost: +4 moves when the moves run out
ISLAND_COSTS = [2, 4, 5, 6, 7, 8, 9, 10]; ISLANDS = 5    # stars per step; +3 gems a step, +30 an island
BUILD_GEMS, ISLAND_GEMS = 3, 30
STAR_CHEST = 30                  # stars per chest after the 5th island
CHEST_COINS = [150, 200, 250, 300, 400]; CHEST_GEMS = [5, 8, 10, 15, 20]   # + a booster 1 time in 3
DAILY_GIFT = [(50, 0, None), (0, 0, "compass"), (100, 0, None), (0, 5, None), (0, 0, "turn"), (150, 0, None), (200, 15, "hammer")]
PIGGY_FROM, PIGGY_PER_WIN, PIGGY_OPEN, PIGGY_CAP, PIGGY_USD = 8, 10, 300, 500, 1.99   # Piggy.perWin / cap (1.1)
EXP_UNLOCK, EXP_DAYS, EXP_PAUSE = 8, 14, 2
EXP_GOALS = [40, 100, 180, 280, 400]
EXP_REWARDS = [(300, 0, "compass"), (0, 20, "turn"), (500, 0, "hammer"), (0, 40, "compass"), (1000, 50, None)]
EXP_REPEAT_FOUNTAIN_GEMS = 100
STARTER = {"usd": 1.99, "gems": 150, "coins": 1500, "boosters": 2, "unlimited_h": 1}   # offered after level 10 or at 0 lives
STUCK = {"usd": 0.99, "gems": 100, "boosters": 3}       # on the lose popup at the 3rd loss in a row (once a day, once per level)
GEMS_SMALL = (0.99, 100); GEMS_MID = (4.99, 550)
LAST_LEVEL = 300

# ------------------------------------------------------------------ BEHAVIOUR (assumptions)
DAYS = 30
SEC_PER_TAP = 2.2                # look, tap, watch the water
LEVEL_OVERHEAD_S = 20            # start a level + the result popup
AD_SECONDS = 30
HABITS = {"2x10": ([8.0, 20.0], 10), "3x20": ([8.0, 13.0, 20.5], 20)}   # session start hours, minutes per session
# the novice learns: its mistake rates move toward the average bot's, halfway every LEARN_HALF levels passed
# (0 = a novice stays a novice for ever; the playtest report's novice column is that static bot)
LEARN_HALF = int(os.environ.get("LEARN_HALF", "60"))
BOOSTER_AFTER_LOSSES = 1         # stock boosters are saved until the level was lost this many times in a row
BOOSTER_AT_MOVES = 3             # ... and used when this few moves are left and they do not cover the taps still needed
COMPASS_AFTER_LOSSES = 2         # a compass at the start of an attempt after this many losses in a row
JAM_USE_TURN = 0.5               # a jammed counting tile: chance to spend a "turn" booster instead of the free restart
COIN_BOOSTER_AFTER_LOSSES = 2    # coins buy a booster (hammer > turn > compass) once a level was lost this often in a row
AD_CONTINUE_MAX_WRONG = 3        # a video for +3 moves when at most this many tiles are wrong
AD_X2_CHANCE = 0.5               # a video doubles the win coins
PAY_MOMENT_MAX_WRONG = 2         # "lost with 1-2 tiles to go": the moment +5 moves is worth paying for
INTEREST_MAX_LOSSES = 8          # after this many losses in a row on one level a player no longer cares to pay
REFILL_MIN_SESSION_LEFT_S = 240  # a spender refills lives only with this much of the session left
PIGGY_BUY_BELOW_GEMS = 150       # the regular spender breaks the full jug only when the wallet no longer covers +5 twice
SPEND = {
    # ads: watches videos. plus5: how many +5 for gems in one attempt. plus5_wrong: tiles wrong at most.
    # starter: buys the starter pack once. gem_pack: (usd, gems) bought when gems are short at a pay moment,
    # at most once per pack_days. refill: refills lives for gems. piggy: buys the jug when full. stuck: chance to take the stuck offer.
    "free":    {"ads": False, "plus5": 1, "plus5_wrong": 2, "starter": False, "gem_pack": None, "pack_days": 0, "refill": False, "piggy": False, "stuck": 0.0},
    "ads":     {"ads": True,  "plus5": 1, "plus5_wrong": 2, "starter": False, "gem_pack": None, "pack_days": 0, "refill": False, "piggy": False, "stuck": 0.0},
    "small":   {"ads": True,  "plus5": 1, "plus5_wrong": 2, "starter": True,  "gem_pack": GEMS_SMALL, "pack_days": 7, "refill": False, "piggy": False, "stuck": 0.0},
    "regular": {"ads": True,  "plus5": 2, "plus5_wrong": 3, "starter": True,  "gem_pack": GEMS_MID, "pack_days": 3, "refill": True, "piggy": True, "stuck": 0.5},
}
SKILLS = ["novice", "average", "strong"]
# What-if coin sinks (0 = off: they are NOT in the Swift code yet; round 17, A6 plans them). WHATIF=1 turns on:
WHATIF = os.environ.get("WHATIF") == "1"
COIN_PLUS5 = int(os.environ.get("COIN_PLUS5", "2500"))   # Prices.plus5Coins (1.1; 0 = off):   # the first +5 moves of an attempt for coins (second button on the lose popup)
COIN_PLUS5_PER_DAY = int(os.environ.get("COIN_PLUS5_PER_DAY", "99"))     # ... at most this often a day
COIN_LIFE = int(os.environ.get("COIN_LIFE", "300")) if WHATIF else 0     # one life for coins when out of lives ...
COIN_LIVES_PER_DAY = 2                   # ... at most this often a day
# What-if safety net: SAFETY_CAP=9 lets the bonus grow by 3 moves with every further loss in a row (3, 6, 9) instead of staying at 3
SAFETY_CAP = int(os.environ.get("SAFETY_CAP", "9"))   # Player.safetyMoves (1.1): 3, 6, 9
# What-if jug (Remote Config piggy_per_win / piggy_cap): PIGGY="10,500"
if os.environ.get("PIGGY"): PIGGY_PER_WIN, PIGGY_CAP = map(int, os.environ["PIGGY"].split(","))
# Left out: the expedition backpack ($2.99), coin packs (switched off by Remote Config), unlimited-lives hour for
# gems, replays of old levels for stars, cloud saves, push notifications, churn (nobody quits: a stuck player keeps coming).

LV = bot.load()["levels"]
_first = {}
for _lv in LV:
    for _m in _lv.get("mech", []): _first.setdefault(_m, _lv["id"])
INTRO_MECH = set(_first.values())

def coin_factor(n):
    """LevelKind.of: bosses pay x2, golden levels x3"""
    if n >= 10 and n % 10 == 0: return 2
    if n > 8 and n % 8 == 4 and n not in INTRO_MECH and n not in (5, 8, 12) and "honey" not in LV[n - 1].get("mech", []): return 3
    return 1

def win_stars(left, total, need):
    slack = max(1, total - need); f = min(left, slack) / slack
    return 3 if f >= 0.5 else (2 if f >= 0.2 else 1)

def rates(skill, level):
    if skill != "novice" or not LEARN_HALF: return bot.SKILL[skill]
    k = 0.5 ** ((level - 1) / LEARN_HALF)
    a, n = bot.SKILL["average"], bot.SKILL["novice"]
    return (a[0] + (n[0] - a[0]) * k, a[1] + (n[1] - a[1]) * k)

class Player:
    def __init__(self, skill, habit, spend, seed):
        self.skill, self.habit, self.spend_name = skill, habit, spend
        self.sp = SPEND[spend]; self.rng = random.Random(seed)
        self.level = 1; self.stars = 0; self.coins = START_COINS; self.gems = START_GEMS
        self.lives = MAX_LIVES; self.stamp = 0.0; self.unlimited_until = -1.0
        self.b = dict(START_BOOSTERS)
        self.loss_level = 0; self.loss_count = 0
        self.gift_day = -9; self.gift_streak = 0
        self.island = 1; self.step = 0
        self.piggy = 0
        self.exp_start = None; self.exp_shells = 0; self.exp_claimed = 0; self.fountain = False
        self.starter = False; self.last_pack_day = -99; self.stuck_day = -1; self.stuck_levels = set()
        self.ad_lives = 0; self.ad_boost = 0; self.coin_lives = 0
        self.coin_plus5 = 0; self.coin5_today = 0; self.longest = (0.0, 0)
        self.first_pay = None; self.pay_levels = {}; self.jugs = 0
        # --- what the report reads
        self.day_level = []; self.attempts = {}; self.lives_lost = {}; self.jams = 0
        self.first_dry = None            # (day, level) of the first session cut short by 0 lives
        self.dry_sessions = 0
        self.coins_in = 0; self.coins_out = 0; self.gems_in = 0; self.gems_out = 0
        self.coin_days = []; self.gem_days = []
        self.pay_moments = [0] * DAYS; self.plus5_bought = 0; self.gems_short = 0; self.first_gems_short = None
        self.level_start = {}; self.stuck = []      # (level, hours) passed after more than a day
        self.usd = 0.0; self.ads = 0; self.play_s = 0.0
        self.done_day = None; self.boosters_used = 0; self.boosters_bought = 0

    # ---- lives
    def refill(self, now):
        if self.lives >= MAX_LIVES: return
        n = int((now - self.stamp) // LIFE_SECONDS)
        if n > 0:
            self.lives = min(MAX_LIVES, self.lives + n); self.stamp += n * LIFE_SECONDS
    def lose_life(self, now):
        if now < self.unlimited_until: return
        if self.lives >= MAX_LIVES: self.stamp = now
        self.lives = max(0, self.lives - 1)

    # ---- wallet
    def earn(self, coins=0, gems=0, booster=None):
        self.coins += coins; self.coins_in += coins; self.gems += gems; self.gems_in += gems
        if booster: self.b[booster] += 1
    def build(self):
        while True:
            if self.island <= ISLANDS and self.step < len(ISLAND_COSTS):
                c = ISLAND_COSTS[self.step]
                if self.stars < c: return
                self.stars -= c; self.step += 1; self.earn(gems=BUILD_GEMS)
                if self.step >= len(ISLAND_COSTS):
                    self.earn(gems=ISLAND_GEMS)
                    if self.island < ISLANDS: self.island += 1; self.step = 0
                    else: self.island = ISLANDS + 1
            else:
                if self.stars < STAR_CHEST: return
                self.stars -= STAR_CHEST
                self.earn(self.rng.choice(CHEST_COINS), self.rng.choice(CHEST_GEMS),
                          self.rng.choice(["compass", "turn", "hammer"]) if self.rng.randrange(3) == 0 else None)
    def gift(self, day):
        if day <= self.gift_day: return
        self.gift_streak = self.gift_streak % 7 + 1 if day == self.gift_day + 1 else 1
        self.gift_day = day
        c, g, bst = DAILY_GIFT[self.gift_streak - 1]; self.earn(c, g, bst)
    def expedition(self, now):
        if self.level < EXP_UNLOCK: return False
        if self.exp_start is None or now >= self.exp_start + (EXP_DAYS + EXP_PAUSE) * 86400:
            self.claim_chapters()
            self.exp_start = now; self.exp_shells = 0; self.exp_claimed = 0
        return self.exp_start <= now < self.exp_start + EXP_DAYS * 86400
    def claim_chapters(self):
        while self.exp_claimed < len(EXP_GOALS) and self.exp_shells >= EXP_GOALS[self.exp_claimed]:
            c, g, bst = EXP_REWARDS[self.exp_claimed]
            if self.exp_claimed == len(EXP_GOALS) - 1:
                if self.fountain: g += EXP_REPEAT_FOUNTAIN_GEMS
                self.fountain = True
            self.earn(c, g, bst); self.exp_claimed += 1
    def buy(self, usd, gems=0, coins=0, boosters=0):
        self.usd += usd; self.earn(coins, gems)
        for k in self.b: self.b[k] += boosters

    # ---- one attempt; returns the seconds it took
    def attempt(self, now, day):
        n = self.level; lv = LV[n - 1]; sp = self.sp; rng = self.rng
        self.level_start.setdefault(n, now)
        self.attempts[n] = self.attempts.get(n, 0) + 1
        secs = LEVEL_OVERHEAD_S
        streak = self.loss_count if self.loss_level == n else 0
        bonus = min(SAFETY_CAP, SAFETY_MOVES * (streak - 1)) if streak >= 2 else 0
        # a booster for coins (and, for ad watchers, for a video) once the level keeps beating the player
        if streak >= COIN_BOOSTER_AFTER_LOSSES and n >= BOOSTER_FROM["hammer"] and self.b["hammer"] + self.b["turn"] == 0:
            for k in ("hammer", "turn"):
                if self.coins >= PRICE_BOOSTER[k]:
                    self.coins -= PRICE_BOOSTER[k]; self.coins_out += PRICE_BOOSTER[k]; self.b[k] += 1; self.boosters_bought += 1; break
            else:
                if sp["ads"] and self.ad_boost < AD_BOOSTERS_PER_DAY:
                    self.ad_boost += 1; self.ads += 1; secs += AD_SECONDS; self.b["hammer"] += 1
        a = bot.Attempt(lv, self.skill, rng, bonus, rates(self.skill, n))
        if streak >= COMPASS_AFTER_LOSSES and self.b["compass"] > 0 and n >= BOOSTER_FROM["compass"]:
            if a.compass(): self.b["compass"] -= 1; self.boosters_used += 1
        if streak >= BOOSTER_AFTER_LOSSES:
            def hook(a):
                if a.moves > BOOSTER_AT_MOVES: return
                short = a.taps_needed() - a.moves
                while short > 0 and a.state == 'playing':
                    if self.b["hammer"] > 0 and n >= BOOSTER_FROM["hammer"] and (short >= 3 or self.b["turn"] == 0): self.b["hammer"] -= 1; a.hammer()
                    elif self.b["turn"] > 0 and n >= BOOSTER_FROM["turn"]: self.b["turn"] -= 1; a.fix_one()
                    else: break
                    self.boosters_used += 1
                    short = a.taps_needed() - a.moves
            a.hook = hook
        extra = bonus; ad_used = False; bought = 0; coin5 = False
        while True:
            st = a.run()
            if st == 'won': break
            if st == 'jam':
                self.jams += 1
                if self.b["turn"] > 0 and n >= BOOSTER_FROM["turn"] and rng.random() < JAM_USE_TURN:
                    self.b["turn"] -= 1; self.boosters_used += 1; a.fix_one(); continue
                break                                           # the free restart: no life lost, the loss streak stays
            # out of moves
            if n in TUTORIAL_LEVELS: a.add_moves(4); extra += 4; continue
            wrong = len(a.wrong()); need = a.taps_needed()
            if sp["ads"] and not ad_used and wrong <= AD_CONTINUE_MAX_WRONG:
                ad_used = True; self.ads += 1; secs += AD_SECONDS; a.add_moves(AD_CONTINUE_MOVES); extra += AD_CONTINUE_MOVES; continue
            if wrong <= PAY_MOMENT_MAX_WRONG and streak < INTEREST_MAX_LOSSES and bought == 0 and not coin5:
                self.pay_moments[day] += 1; self.pay_levels[n] = self.pay_levels.get(n, 0) + 1
                if self.first_pay is None: self.first_pay = (day, n)
            if (COIN_PLUS5 and bought == 0 and not coin5 and self.coins >= COIN_PLUS5 and wrong <= PAY_MOMENT_MAX_WRONG
                    and self.coin5_today < COIN_PLUS5_PER_DAY
                    and need <= PLUS5_MOVES and streak < INTEREST_MAX_LOSSES):
                coin5 = True; self.coin5_today += 1; self.coins -= COIN_PLUS5; self.coins_out += COIN_PLUS5; self.coin_plus5 += 1
                a.add_moves(PLUS5_MOVES); extra += PLUS5_MOVES; continue
            if bought < sp["plus5"] and wrong <= sp["plus5_wrong"] and need <= PLUS5_MOVES * (sp["plus5"] - bought) and streak < INTEREST_MAX_LOSSES:
                price = min(PLUS5_MAX, PLUS5_LADDER[min(bought, 2)])
                if self.gems < price:
                    self.gems_short += 1
                    if self.first_gems_short is None: self.first_gems_short = (day, n)
                    if sp["gem_pack"] and day - self.last_pack_day >= sp["pack_days"]:
                        self.last_pack_day = day; self.buy(sp["gem_pack"][0], gems=sp["gem_pack"][1])
                if self.gems >= price:
                    self.gems -= price; self.gems_out += price; bought += 1; self.plus5_bought += 1
                    a.add_moves(PLUS5_MOVES); extra += PLUS5_MOVES; continue
            break
        secs += a.taps * SEC_PER_TAP
        if a.state == 'won':
            left = max(0, a.moves - extra)
            coins = (10 + 2 * left) * coin_factor(n)
            if sp["ads"] and rng.random() < AD_X2_CHANCE: coins *= 2; self.ads += 1; secs += AD_SECONDS
            self.earn(coins)
            self.stars += win_stars(left, lv["moves"], lv["need"])
            if n >= PIGGY_FROM: self.piggy = min(PIGGY_CAP, self.piggy + PIGGY_PER_WIN)
            if sp["piggy"] and self.piggy >= PIGGY_CAP and self.gems < PIGGY_BUY_BELOW_GEMS:
                self.usd += PIGGY_USD; self.earn(gems=self.piggy); self.piggy = 0; self.jugs += 1
            self.level += 1
            if self.expedition(now):
                self.exp_shells += (3 + min(max(0, left), 9) // 3) * (2 if (n >= 10 and n % 10 == 0) else 1)
                self.claim_chapters()
            self.build()
            self.loss_level = 0; self.loss_count = 0
            hours = (now + secs - self.level_start[n]) / 3600
            if hours > 24: self.stuck.append((n, hours))
            if hours > self.longest[0]: self.longest = (hours, n)
            if self.level > LAST_LEVEL and self.done_day is None: self.done_day = day
        elif a.state == 'lost':
            if self.loss_level == n: self.loss_count += 1
            else: self.loss_level = n; self.loss_count = 1
            if self.loss_count == SAFETY_COMPASS_AT: self.b["compass"] += 1
            self.lives_lost[n] = self.lives_lost.get(n, 0) + 1
            self.lose_life(now + secs)
            # the stuck offer on the lose popup
            if self.loss_count >= 3 and self.stuck_day != day and n not in self.stuck_levels:
                self.stuck_day = day; self.stuck_levels.add(n)
                if rng.random() < sp["stuck"]: self.buy(STUCK["usd"], gems=STUCK["gems"], boosters=STUCK["boosters"])
        return secs

    def starter_offer(self, now):
        if self.sp["starter"] and not self.starter and (self.level > 10 or self.lives == 0):
            self.starter = True
            self.buy(STARTER["usd"], STARTER["gems"], STARTER["coins"], STARTER["boosters"])
            self.unlimited_until = now + STARTER["unlimited_h"] * 3600

    def run(self):
        hours, minutes = HABITS[self.habit]
        for day in range(DAYS):
            self.ad_lives = 0; self.ad_boost = 0; self.coin_lives = 0; self.coin5_today = 0
            for hr in hours:
                now = day * 86400 + hr * 3600; end = now + minutes * 60
                self.gift(day)
                while now < end and self.level <= LAST_LEVEL:
                    self.refill(now); self.starter_offer(now)
                    if self.lives == 0 and now >= self.unlimited_until:
                        sp = self.sp
                        if sp["ads"] and self.ad_lives < AD_LIVES_PER_DAY:
                            self.ad_lives += 1; self.ads += 1; self.lives += 1; now += AD_SECONDS; continue
                        if COIN_LIFE and self.coin_lives < COIN_LIVES_PER_DAY and self.coins >= COIN_LIFE:
                            self.coin_lives += 1; self.coins -= COIN_LIFE; self.coins_out += COIN_LIFE; self.lives += 1; continue
                        if sp["refill"] and end - now >= REFILL_MIN_SESSION_LEFT_S:
                            price = PRICE_LIFE * MAX_LIVES
                            if self.gems < price and sp["gem_pack"] and day - self.last_pack_day >= sp["pack_days"]:
                                self.last_pack_day = day; self.buy(sp["gem_pack"][0], gems=sp["gem_pack"][1])
                            if self.gems >= price:
                                self.gems -= price; self.gems_out += price; self.lives = MAX_LIVES; continue
                        self.dry_sessions += 1
                        if self.first_dry is None: self.first_dry = (day, self.level)
                        break
                    s = self.attempt(now, day); now += s; self.play_s += s
            self.day_level.append(self.level); self.coin_days.append(self.coins); self.gem_days.append(self.gems)
        return self

def simulate(args):
    skill, habit, spend, i = args
    p = Player(skill, habit, spend, f"journey/{skill}/{habit}/{spend}/{i}").run()
    keys = ("skill habit spend_name day_level attempts lives_lost jams first_dry dry_sessions coins_in coins_out gems_in gems_out "
            "coin_days gem_days pay_moments plus5_bought gems_short first_gems_short stuck usd ads play_s done_day boosters_used boosters_bought b level coin_plus5 longest first_pay pay_levels jugs piggy").split()
    return {k: getattr(p, k) for k in keys}

# ------------------------------------------------------------------ the report
def med(v): return statistics.median(v) if v else None
def fmt(v, d=0): return "-" if v is None else (f"{v:.{d}f}")

def main():
    players = int(os.environ.get("PLAYERS", "24"))
    jobs = [(s, h, sp, i) for s in SKILLS for h in HABITS for sp in SPEND for i in range(players)]
    res = bot.pool_map(simulate, jobs)
    by = {}
    for r in res: by.setdefault((r["skill"], r["habit"], r["spend_name"]), []).append(r)
    digest = hashlib.sha1(open(bot.LEVELS, "rb").read()).hexdigest()[:12]
    out = [f"# Player journeys: {DAYS} days, levels 1-{LAST_LEVEL}, {players} players per profile", "",
           f"levels.json sha1: {digest}. Made by `tools/bot_journey.py`; every assumption is a constant at the top of that script.", "",
           "Profiles: skill (the bots of `bot_playtest.py`; the novice learns, halfway to the average bot every "
           f"{LEARN_HALF} levels) x habit (`2x10` = two sessions of 10 minutes a day, `3x20` = three of 20) x spending "
           "(`free`: no ads, no purchases; `ads`: every rewarded video; `small`: ads + the starter pack once + a $0.99 gem pack at most once a week; "
           "`regular`: ads + starter + $4.99 gems when short (at most every 3 days) + life refills + the jug when full + half of the stuck offers).", "",
           "All numbers are medians over the players of a profile unless said otherwise.", ""]
    if WHATIF or os.environ.get("PIGGY") or os.environ.get("LEVELS_JSON") or os.environ.get("SAFETY_CAP") or os.environ.get("COIN_PLUS5"):
        out += [f"**What-if run**: +5 for {COIN_PLUS5} coins (at most {COIN_PLUS5_PER_DAY} a day), a life for {COIN_LIFE} coins (at most {COIN_LIVES_PER_DAY} a day), "
                f"jug {PIGGY_PER_WIN} gems a win up to {PIGGY_CAP}, safety net up to +{SAFETY_CAP} moves, levels from {bot.LEVELS}.", ""]
    out += [
           "## Where players are", "",
           "| skill | habit | spending | day 1 | day 3 | day 7 | day 14 | day 30 | all 300 done on day | attempts / level | min played / active day | first session cut by 0 lives (day, level) | sessions cut by 0 lives |",
           "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for key, rs in by.items():
        lv = lambda d: fmt(med([min(r["day_level"][d - 1], LAST_LEVEL + 1) - 1 for r in rs]))
        att = statistics.mean(sum(r["attempts"].values()) / max(1, len(r["attempts"])) for r in rs)
        dry = [r["first_dry"] for r in rs if r["first_dry"]]
        fd = f"day {fmt(med([d[0] + 1 for d in dry]))}, level {fmt(med([d[1] for d in dry]))} ({len(dry)}/{len(rs)})" if dry else "never"
        active = lambda r: (r["done_day"] + 1) if r["done_day"] is not None else DAYS
        done = [r["done_day"] + 1 for r in rs if r["done_day"] is not None]
        dd = f"{fmt(med(done))} ({len(done)}/{len(rs)})" if done else "-"
        out.append(f"| {key[0]} | {key[1]} | {key[2]} | {lv(1)} | {lv(3)} | {lv(7)} | {lv(14)} | {lv(30)} | {dd} | {att:.2f} | "
                   f"{statistics.mean(r['play_s'] / 60 / active(r) for r in rs):.0f} | {fd} | "
                   f"{statistics.mean(r['dry_sessions'] / (active(r) * len(HABITS[key[1]][0])) for r in rs):.0%} |")
    out += ["", "Levels passed by the end of the day (0 = still on level 1; 300 = finished everything).", "",
            "## Money, coins, gems, pay moments", "",
            "A **pay moment** = out of moves with 1-2 tiles still wrong (after the video continue, if the profile watches videos), "
            f"fewer than {INTEREST_MAX_LOSSES} losses in a row on the level. `gems short` = pay moments where the player wanted +5 and could not afford it.", "",
            "| skill | habit | spending | first pay moment (day, level) | pay moments / day (week 1, 2, 3-4) | +5 bought for gems" + (" + for coins" if COIN_PLUS5 else "") + " (30 d) | gems short (30 d) | first gems short (day, level) | gems day 7 / 14 / 30 | coins day 7 / 14 / 30 | coins spent / earned | boosters used / bought for coins | videos / day | $ in 30 days |",
            "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for key, rs in by.items():
        fp = [r["first_pay"] for r in rs if r["first_pay"]]
        fpm = f"day {fmt(med([d[0] + 1 for d in fp]))}, level {fmt(med([d[1] for d in fp]))} ({len(fp)}/{len(rs)})" if fp else "never"
        pm = lambda a, b: statistics.mean(sum(r["pay_moments"][a:b]) / (b - a) for r in rs)
        gs = [r["first_gems_short"] for r in rs if r["first_gems_short"]]
        fg = f"day {fmt(med([d[0] + 1 for d in gs]))}, level {fmt(med([d[1] for d in gs]))} ({len(gs)}/{len(rs)})" if gs else "never"
        m = lambda k, d: fmt(med([r[k][d - 1] for r in rs]))
        cin = statistics.mean(r["coins_in"] for r in rs); cout = statistics.mean(r["coins_out"] for r in rs)
        out.append(f"| {key[0]} | {key[1]} | {key[2]} | {fpm} | {pm(0, 7):.1f}, {pm(7, 14):.1f}, {pm(14, 30):.1f} | {statistics.mean(r['plus5_bought'] for r in rs):.1f}"
                   + (f" + {statistics.mean(r['coin_plus5'] for r in rs):.1f}" if COIN_PLUS5 else "") + " | "
                   f"{statistics.mean(r['gems_short'] for r in rs):.1f} | {fg} | {m('gem_days', 7)} / {m('gem_days', 14)} / {m('gem_days', 30)} | "
                   f"{m('coin_days', 7)} / {m('coin_days', 14)} / {m('coin_days', 30)} | {cout:.0f} / {cin:.0f} ({cout / max(1, cin):.0%}) | "
                   f"{statistics.mean(r['boosters_used'] for r in rs):.0f} / {statistics.mean(r['boosters_bought'] for r in rs):.0f} | "
                   f"{statistics.mean(r['ads'] for r in rs) / DAYS:.1f} | {statistics.mean(r['usd'] for r in rs):.2f}"
                   + (f" ({statistics.mean(r['jugs'] for r in rs):.1f} jugs)" if SPEND[key[2]]["piggy"] else "") + " |")
    out += ["", "## Stuck for more than a day", "",
            "A level is a wall for a player when more than 24 hours pass between the first attempt and the win.", "",
            "| skill | habit | spending | players with a wall | first wall (level) | walls per player | most common walls (level: players) | longest time on one level (hours; level it was most often) |",
            "|---|---|---|---|---|---|---|---|"]
    for key, rs in by.items():
        firsts = [r["stuck"][0][0] for r in rs if r["stuck"]]
        common = {}
        for r in rs:
            for l, _ in r["stuck"]: common[l] = common.get(l, 0) + 1
        top = ", ".join(f"{l}: {c}" for l, c in sorted(common.items(), key=lambda x: (-x[1], x[0]))[:6])
        out.append(f"| {key[0]} | {key[1]} | {key[2]} | {len(firsts)}/{len(rs)} | {fmt(med(firsts))} | {statistics.mean(len(r['stuck']) for r in rs):.1f} | {top or '-'} | "
                   f"{fmt(med([r['longest'][0] for r in rs]), 1)}; {statistics.mode([r['longest'][1] for r in rs])} |")
    out += ["", "## The ten worst levels per skill (attempts to pass, mean over every player of that skill who passed it)", ""]
    for s in SKILLS:
        att = {}
        for r in res:
            if r["skill"] != s: continue
            for l, a in r["attempts"].items():
                if l < r["level"]: att.setdefault(l, []).append(a)
        worst = sorted(((statistics.mean(v), l, len(v)) for l, v in att.items() if len(v) >= max(4, players // 2)), reverse=True)[:10]
        out.append(f"- **{s}**: " + ", ".join(f"{l} ({a:.1f} attempts, {n} players)" for a, l, n in worst))
    out += ["", "## Attempts per level by band (free players; mean attempts to pass / lives lost / jam restarts / pay moments, each per level passed)", "",
            "| levels | " + " | ".join(SKILLS) + " |", "|---|" + "---|" * len(SKILLS)]
    for a in range(1, LAST_LEVEL + 1, 20):
        cells = []
        for s in SKILLS:
            at = []; ll = []; pl = []
            for r in res:
                if r["skill"] != s or r["spend_name"] != "free": continue
                for l in range(a, a + 20):
                    if l < r["level"]: at.append(r["attempts"].get(l, 0)); ll.append(r["lives_lost"].get(l, 0)); pl.append(r["pay_levels"].get(l, 0))
            cells.append(f"{statistics.mean(at):.2f} / {statistics.mean(ll):.2f} / {max(0.0, statistics.mean(at) - 1 - statistics.mean(ll)):.2f} / {statistics.mean(pl):.2f}" if len(at) >= 40 else "-")
        out.append(f"| {a}-{a + 19} | " + " | ".join(cells) + " |")
    path = os.environ.get("OUT") or os.path.join(bot.ROOT, "reports/bot_profiles.md")
    extra = ""
    if os.path.exists(path):
        old = open(path).read()
        if "\n## Findings" in old: extra = old[old.index("\n## Findings"):]
    open(path, "w").write("\n".join(out) + "\n" + extra)
    print("\n".join(out[10:10 + 3 + len(by)]))
    return res

if __name__ == "__main__":
    main()
