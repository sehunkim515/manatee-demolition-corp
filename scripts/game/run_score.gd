class_name RunScore
extends RefCounted

const PTS_PER_SEC := 2
const PTS_PER_PEARL := 5
const PTS_PER_BOSS := 300
const PTS_PER_MATERIAL := 20
const PTS_CLEAR_BONUS := 1000
const PTS_PER_SEAWEED := 143

const MIN_SECONDS := 30.0
const REGION_MULT := {1: 1.0, 2: 1.3, 3: 1.6}
const HARD_MULT := 1.5
const ENDLESS_PER_MIN := 0.05
const STORY_CAP_PER_MIN := 14.0
const FIRST_CLEAR_X := 1.5
const DAILY_CAP := 140
const CHEST_SEAWEED := 10
const FAIL_FLOOR := 20


static func compute(seconds: float, kills: int, boss_kills: int, pearls: int, leftover_materials: int, survived: bool) -> Dictionary:
	var t_sec := maxi(0, int(seconds))
	var time_pts := t_sec * PTS_PER_SEC
	var boss_pts := maxi(0, boss_kills) * PTS_PER_BOSS
	var pearl_pts := maxi(0, pearls) * PTS_PER_PEARL
	var mat_pts := maxi(0, leftover_materials) * PTS_PER_MATERIAL
	var clear_pts := PTS_CLEAR_BONUS if survived else 0
	var total := time_pts + boss_pts + pearl_pts + mat_pts + clear_pts
	var seaweed := 0 if total <= 0 or seconds < MIN_SECONDS else maxi(1, int(floor(float(total) / PTS_PER_SEAWEED)))
	return {
		"seconds": t_sec,
		"kills": kills,
		"boss_kills": boss_kills,
		"pearls": pearls,
		"leftover_materials": leftover_materials,
		"survived": survived,
		"time_pts": time_pts,
		"boss_pts": boss_pts,
		"pearl_pts": pearl_pts,
		"mat_pts": mat_pts,
		"clear_pts": clear_pts,
		"total": total,
		"seaweed": seaweed,
		"mult": 1.0,
		"cap": -1,
		"first_clear": 0,
	}


static func story_mult(region_id: int, hard: bool) -> float:
	return float(REGION_MULT.get(region_id, 1.0)) * (HARD_MULT if hard else 1.0)


static func chest_seaweed(region_id: int, hard: bool) -> int:
	return int(roundf(CHEST_SEAWEED * story_mult(region_id, hard)))


static func endless_mult(seconds: float) -> float:
	return 1.0 + ENDLESS_PER_MIN * floorf(maxf(seconds, 0.0) / 60.0)


static func story_cap(length_s: float, region_id: int, hard: bool) -> int:
	return int(roundf(length_s / 60.0 * STORY_CAP_PER_MIN * story_mult(region_id, hard) / 10.0)) * 10


static func story_first_clear(length_s: float, region_id: int, hard: bool) -> int:
	return int(roundf(story_cap(length_s, region_id, hard) * FIRST_CLEAR_X / 10.0)) * 10


static func apply_rules(score: Dictionary, kind: String, ctx := {}) -> Dictionary:
	var base := float(score.total) / PTS_PER_SEAWEED
	if float(score.seconds) < MIN_SECONDS:
		score.seaweed = 0
		return score
	match kind:
		"story":
			var hard := bool(ctx.get("hard", false))
			var reg := int(ctx.get("region", 1))
			score.mult = story_mult(reg, hard)
			var chest_part := int(ctx.get("big_chests", 0)) * chest_seaweed(reg, hard)
			score.cap = maxi(story_cap(float(ctx.get("length", 600.0)), reg, hard) - chest_part, 10)
			if bool(ctx.get("first_clear", false)):
				score.first_clear = maxi(story_first_clear(float(ctx.get("length", 600.0)), reg, hard) - chest_part, 10)
				score.seaweed = score.first_clear
			else:
				score.seaweed = mini(int(floor(base * score.mult)), score.cap)
				if not bool(score.survived):
					_apply_floor(score, story_mult(reg, hard))
		"endless":
			score.mult = endless_mult(float(score.seconds)) 				* story_mult(int(ctx.get("region", 1)), bool(ctx.get("hard", false)))
			score.seaweed = int(floor(base * score.mult))
			_apply_floor(score, story_mult(int(ctx.get("region", 1)), bool(ctx.get("hard", false))))
		"challenge":
			var cm := story_mult(int(ctx.get("region", 1)), bool(ctx.get("hard", true)))
			score.mult = endless_mult(float(score.seconds)) * cm * Challenge.SEAWEED_X
			score.seaweed = int(floor(base * score.mult))
			_apply_floor(score, cm)
		"daily":
			score.cap = DAILY_CAP
			score.seaweed = mini(int(floor(base)), DAILY_CAP)
			if bool(ctx.get("daily_repeat", false)):
				score.daily_repeat = true
				score.seaweed = 0
		_:
			score.seaweed = int(floor(base))
	score.seaweed = maxi(score.seaweed, 0)
	return score


static func _apply_floor(score: Dictionary, mult: float) -> void:
	var f := fail_floor(mult)
	if score.seaweed < f:
		score.seaweed = f
		score.floor = f


static func fail_floor(mult: float) -> int:
	return int(roundf(FAIL_FLOOR * mult))


static func count_bag(bag: Dictionary) -> int:
	var n := 0
	for k in bag:
		n += maxi(0, int(bag[k]))
	return n
