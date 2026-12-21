class_name RunConfig
extends RefCounted

enum Mode { CLASSIC, STORY, ENDLESS, DAILY, CUSTOM, TUTORIAL, CHALLENGE }

const REGION_PATH := "res://data/story/region_%d.tres"
const REGION_COUNT := 3

const ENEMY_DIR := "res://data/enemies/"

static var mode := Mode.CLASSIC
static var region: Region = null
static var stage_index := -1
static var hard := false
static var hard_view := false
const HARD_SUFFIX := "h"
static var custom := {}
static var daily := {}
static var challenge_level := 0


static func clear() -> void:
	mode = Mode.CLASSIC
	region = null
	stage_index = -1
	hard = false
	daily = {}
	challenge_level = 0


static func start_custom(settings: Dictionary) -> void:
	clear()
	mode = Mode.CUSTOM
	custom = settings.duplicate(true)


static func start_daily(rules: Dictionary) -> void:
	clear()
	mode = Mode.DAILY
	daily = rules.duplicate(true)


static func start_tutorial() -> void:
	clear()
	mode = Mode.TUTORIAL


static func is_tutorial() -> bool:
	return mode == Mode.TUTORIAL


static func is_custom() -> bool:
	return mode == Mode.CUSTOM


static func is_daily() -> bool:
	return mode == Mode.DAILY and not daily.is_empty()


static func enemy_types(all := false) -> Array:
	var out := []
	for f in ResourceLoader.list_directory(ENEMY_DIR):
		if not f.ends_with(".tres"):
			continue
		var t := load(ENEMY_DIR + f) as EnemyType
		if t and (all or t.region <= 1 or _region_open(t.region)):
			out.append([f.get_basename(), t])
	out.sort_custom(func(a, b): return a[1].hp < b[1].hp if a[1].hp != b[1].hp else a[0] < b[0])
	return out


static func _region_open(n: int) -> bool:
	var r := load_region(n)
	return r != null and is_region_open(r)


static func enemy_type(id: String) -> EnemyType:
	var p := ENEMY_DIR + id + ".tres"
	return load(p) as EnemyType if ResourceLoader.exists(p) else null


static func is_boss_kind(t: EnemyType) -> bool:
	return t.mid_boss or t.behavior == EnemyType.Behavior.BOSS or t.behavior == EnemyType.Behavior.OCTOPUS


static func start_endless(r: Region = null, is_hard := false) -> void:
	clear()
	mode = Mode.ENDLESS
	region = r if r else load_region(1)
	hard = is_hard and region != null and region.hard != null


static func start_challenge(level: int) -> void:
	clear()
	mode = Mode.CHALLENGE
	challenge_level = clampi(level, 1, Challenge.LEVELS)
	region = load_region(Challenge.region_at(challenge_level, 0.0))
	hard = region != null and region.hard != null


static func is_challenge() -> bool:
	return mode == Mode.CHALLENGE and challenge_level > 0


static func start_story(r: Region, idx: int, is_hard := false) -> void:
	clear()
	mode = Mode.STORY
	region = r
	stage_index = idx
	hard = is_hard and r.hard != null


static func start_stage_id(stage_id: String) -> bool:
	var is_hard := stage_id.ends_with(HARD_SUFFIX)
	stage_id = stage_id.trim_suffix(HARD_SUFFIX)
	var r := load_region(stage_id.get_slice("-", 0).to_int())
	if r == null:
		return false
	var i := r.stage_index(stage_id)
	if i < 0:
		return false
	if is_hard and r.hard == null:
		return false
	start_story(r, i, is_hard)
	return true


static func stage() -> Stage:
	if mode != Mode.STORY or region == null or stage_index < 0 or stage_index >= region.stages.size():
		return null
	return region.stages[stage_index]


static func is_story() -> bool:
	return stage() != null


static func hard_mode() -> HardMode:
	return region.hard if hard and region != null and (stage() != null or mode == Mode.ENDLESS or mode == Mode.CHALLENGE) else null


static func stage_key(s: Stage, is_hard: bool) -> String:
	return s.id + (HARD_SUFFIX if is_hard else "")


static func current_key() -> String:
	var s := stage()
	return stage_key(s, hard) if s else ""


static func is_endless() -> bool:
	return mode == Mode.ENDLESS


static func load_region(n: int) -> Region:
	var p := REGION_PATH % n
	return load(p) as Region if ResourceLoader.exists(p) else null


static func regions() -> Array:
	var out := []
	for n in range(1, REGION_COUNT + 1):
		var r := load_region(n)
		if r:
			out.append(r)
	return out


static func _records() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root.has_node("Records"):
		return tree.root.get_node("Records")
	return null


static func stars(stage_id: String) -> int:
	var rec := _records()
	return rec.stage_stars(stage_id) if rec else 0


static func region_stars(r: Region, is_hard := false) -> int:
	var n := 0
	for s in r.stages:
		n += stars(stage_key(s, is_hard))
	return n


static func is_region_open(r: Region) -> bool:
	if r.id <= 1:
		return true
	var prev := load_region(r.id - 1)
	var rec := _records()
	return prev != null and rec != null and prev.key_item != "" and rec.has_key(prev.key_item)


static func is_stage_open(r: Region, idx: int, is_hard := false) -> bool:
	if (not is_hard and not is_region_open(r)) or (is_hard and not is_hard_open(r)):
		return false
	return idx == 0 or stars(stage_key(r.stages[idx - 1], is_hard)) > 0


static func region_cleared(r: Region) -> bool:
	if r.stages.is_empty():
		return false
	for s in r.stages:
		if stars(s.id) <= 0:
			return false
	return true


static func hard_mode_open() -> bool:
	var all := regions()
	if all.is_empty() or all.back().stages.is_empty():
		return false
	var last: Region = all.back()
	return stars(stage_key(last.stages[-1], false)) > 0


static func is_hard_open(r: Region) -> bool:
	if r.hard == null or not hard_mode_open():
		return false
	if r.id <= 1:
		return true
	var prev := load_region(r.id - 1)
	return prev != null and not prev.stages.is_empty() and stars(stage_key(prev.stages[-1], true)) > 0


const MODE_UNLOCK := {Mode.ENDLESS: "1-2", Mode.CUSTOM: "1-3", Mode.DAILY: "3-3"}


static func is_mode_open(m: Mode) -> bool:
	if m == Mode.STORY or m == Mode.CLASSIC:
		return true
	if m == Mode.CHALLENGE:
		return Challenge.is_open(1)
	return stars(unlock_stage(m)) > 0


static func unlock_stage(m: Mode) -> String:
	if m == Mode.CHALLENGE:
		return Challenge.UNLOCK
	return str(MODE_UNLOCK.get(m, ""))


static func max_stars() -> int:
	var n := 0
	for r in regions():
		n += r.stages.size() * 3
	return n


static func total_stars(is_hard := false) -> int:
	var n := 0
	for r in regions():
		n += region_stars(r, is_hard)
	return n
