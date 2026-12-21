class_name Challenge
extends RefCounted

const LEVELS := 5
const LENGTH := 1800.0
const UNLOCK := "3-3h"
const ROTATE_EVERY := 600.0
const ROTATION := [1, 2, 3]
const LEVEL_REGION := {1: 1, 2: 2, 3: 3}
const ELITE_FROM := 300.0
const JUNK_HP := 1.5
const ENEMY_HP := 1.1
const CHEST_GAP := 1.5
const SWARM := 1.1
const ENEMY_SPEED := 1.05
const BOSS_HP := 1.5
const BOSS_HP_TOP := 2.0
const ELITE_BOSS_HP := 1.5
const SEAWEED_X := 1.2
const REWARD_DECOR := "challenge_trophy"

const RULES := [
	["hard", 1], ["elites", 1],
	["junk_hp", 2], ["enemy_hp", 2],
	["rare_chests", 3], ["swarm", 3],
	["rotation", 4], ["no_rescue", 4], ["enemy_speed", 4],
	["elite_pairs", 5], ["boss_hp", 5],
]


static func rules(level: int) -> Array:
	var out := []
	for r in RULES:
		if int(r[1]) <= level:
			out.append(str(r[0]))
	return out


static func has(level: int, rule: String) -> bool:
	return rules(level).has(rule)


static func new_rules(level: int) -> Array:
	return RULES.filter(func(r) -> bool: return int(r[1]) == level).map(func(r) -> String: return str(r[0]))


static func region_at(level: int, t: float) -> int:
	if has(level, "rotation"):
		return ROTATION[mini(int(maxf(t, 0.0) / ROTATE_EVERY), ROTATION.size() - 1)]
	return int(LEVEL_REGION.get(level, 1))


static func final_boss_hp(level: int) -> float:
	return BOSS_HP_TOP if has(level, "boss_hp") else BOSS_HP


static func configure(g: Node3D, level: int) -> void:
	g.challenge = level
	g.run_length = LENGTH
	g.challenge_hp = ENEMY_HP if has(level, "enemy_hp") else 1.0
	g.challenge_swarm = SWARM if has(level, "swarm") else 1.0
	g.challenge_speed = ENEMY_SPEED if has(level, "enemy_speed") else 1.0
	g.challenge_junk_hp = JUNK_HP if has(level, "junk_hp") else 1.0
	g.challenge_chest_gap = CHEST_GAP if has(level, "rare_chests") else 1.0
	print("CHALLENGE level=%d region=%d rules=%s" % [level, region_at(level, 0.0), ",".join(rules(level))])


static func _records() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root.has_node("Records"):
		return tree.root.get_node("Records")
	return null


static func is_open(level: int) -> bool:
	if level < 1 or level > LEVELS:
		return false
	if Shop.unlock_all:
		return true
	if level == 1:
		return RunConfig.stars(UNLOCK) > 0
	return cleared(level - 1)


static func cleared(level: int) -> bool:
	var rec := _records()
	return rec != null and bool(rec.challenge.get(str(level), {}).get("cleared", false))


static func best_time(level: int) -> float:
	var rec := _records()
	return float(rec.challenge.get(str(level), {}).get("time", 0.0)) if rec else 0.0


static func top_cleared() -> int:
	var n := 0
	for lv in range(1, LEVELS + 1):
		if cleared(lv):
			n = lv
	return n


static func top_open() -> int:
	var n := 1
	for lv in range(1, LEVELS + 1):
		if is_open(lv):
			n = lv
	return n
