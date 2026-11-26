class_name LoopTuning
extends Object






const WALKER_BASE: = 10

const BREATHER_START_FRAC: = 0.4
const BREATHER_SECONDS: = 20.0


const CLEANUP_FRAC: = 0.8

const FIRST_SPAWN_DELAY: = 0.6

const BREATHER_BANNER: = "Breather. The wave eases — catch your breath."
const CLEANUP_BANNER: = "Cleanup. No more incoming — clear the field."



const START_COINS: = 40

const REVOLVER_DMG: = 11
const REVOLVER_CD: = 0.7

const UPGRADE_DMG_PER_TIER: = 0.25
const UPGRADE_CLIP_PER_TIER: = 0.25
const UPGRADE_RELOAD_PER_TIER: = 0.15

const FIELD_DEFENSES_ENABLED: = true



const EXTRA_WALKERS_PER_PLAYER: = 6

const DOWNED_SECONDS: = 20.0
const REVIVE_SECONDS: = 3.0
const REVIVE_CASH: = 25
const REVIVE_MEDICINE: = 1
const REVIVE_HP: = 40.0
const REVIVE_RANGE: = 3.0



const SCOPE_PRICE: = 70
const SCOPE_SPREAD_MULT: = 0.4
const SCOPE_PELLET_START: = 8.0
const SCOPE_DMG_MULT: = 1.1
const LIGHT_PRICE: = 45
const LIGHT_NIGHT_SPREAD_MULT: = 0.65
const LIGHT_NIGHT_DMG_MULT: = 1.08
const SMOKE_PRICE: = 15
const SMOKE_FUSE: = 0.8
const SMOKE_RADIUS: = 5.0
const SMOKE_DURATION: = 8.0
const SMOKE_SNARE: = 1.0
const SMOKE_DMG: = 0
const COVER_PRICE: = 40
const COVER_MAX: = 4
const COVER_HP: = 80.0
const COVER_RANGE: = 2.2
const COVER_SPACING: = 3.0



const PISTOL_UNLOCK_DAY: = 10

const THEME_EXTRA: = 3


const ELITE_HP_MULT: = 1.5
const ELITE_CASH_MULT: = 2.0

const JOB_XP_PAYOUT_FRAC: = 0.1

const LIVE_ZOMBIE_CAP: = 32


static func walker_count(day: int) -> int:
	return mini(36, WALKER_BASE + day)


static func extra_walkers(player_count: int) -> int:
	return EXTRA_WALKERS_PER_PLAYER * maxi(0, player_count - 1)


static func spawn_window_seconds() -> float:
	return DayNightCycle.NIGHT_SECONDS * CLEANUP_FRAC - BREATHER_SECONDS


static func breather_start() -> float:
	return DayNightCycle.NIGHT_SECONDS * BREATHER_START_FRAC


static func breather_end() -> float:
	return breather_start() + BREATHER_SECONDS


static func cleanup_start() -> float:
	return DayNightCycle.NIGHT_SECONDS * CLEANUP_FRAC


static func in_breather(night_t: float) -> bool:
	return night_t >= breather_start() and night_t < breather_end()


static func in_cleanup(night_t: float) -> bool:
	return night_t >= cleanup_start()



static func active_spawn_time(up_to: float) -> float:
	var end: = minf(up_to, cleanup_start())
	var b0: = breather_start()
	var b1: = breather_end()
	if end <= b0:
		return maxf(0.0, end)
	if end <= b1:
		return b0
	return b0 + (end - b1)
