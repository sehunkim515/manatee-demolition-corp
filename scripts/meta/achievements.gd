class_name Achievements
extends RefCounted

const CATEGORIES := ["combat", "craft", "demolition", "etc"]
const CATEGORY_NAMES := {"combat": "ACH_CAT_COMBAT", "craft": "ACH_CAT_CRAFT", "demolition": "ACH_CAT_DEMOLITION",
	"etc": "ACH_CAT_ETC"}

const LIST := [
	{"id": "shark_hunter", "category": "combat", "name": "ACH_SHARK_HUNTER", "icon": "pipe_pistol",
		"stat": "kills:shark", "goal": 10, "costume": "headband"},
	{"id": "kills_100", "category": "combat", "name": "ACH_KILLS_100", "icon": "bottle_cap",
		"stat": "kills", "goal": 100, "seaweed": 30},
	{"id": "kills_1000", "category": "combat", "name": "ACH_KILLS_1000", "icon": "bottle_cap",
		"stat": "kills", "goal": 1000, "seaweed": 40, "skin": "welding_mask"},
	{"id": "kills_10000", "category": "combat", "name": "ACH_KILLS_10000", "icon": "bottle_cap",
		"stat": "kills", "goal": 10000, "seaweed": 140},
	{"id": "run_500", "category": "combat", "name": "ACH_RUN_500", "icon": "bowling_ball",
		"stat": "best_run_kills", "goal": 500, "seaweed": 40},
	{"id": "midboss_all", "category": "combat", "name": "ACH_MIDBOSS_ALL", "icon": "plunger",
		"stat": "killed_all:shark,blue_marlin,anglerfish", "goal": 3, "seaweed": 50},
	{"id": "octopus_down", "category": "combat", "name": "ACH_OCTOPUS_DOWN", "icon": "plunger",
		"stat": "kills:giant_octopus", "goal": 1, "seaweed": 80},
	{"id": "whale_down", "category": "combat", "name": "ACH_WHALE_DOWN", "icon": "plunger",
		"stat": "kills:whale", "goal": 1, "seaweed": 50},
	{"id": "no_hit_3min", "category": "combat", "name": "ACH_NO_HIT_3MIN", "icon": "rubber_duck",
		"stat": "best_no_hit_time", "goal": 180, "seaweed": 30},
	{"id": "boss_fast", "category": "combat", "name": "ACH_BOSS_FAST", "icon": "gem_electric",
		"stat": "fast_mid_boss", "goal": 1, "seaweed": 30},
	{"id": "first_craft", "category": "craft", "name": "ACH_FIRST_CRAFT", "icon": "mat_tape",
		"stat": "crafts", "goal": 1, "seaweed": 30},
	{"id": "all_recipes", "category": "craft", "name": "ACH_ALL_RECIPES", "icon": "duct_tape",
		"stat": "recipes_crafted", "goal": 0, "seaweed": 60, "skin": "back_tool_bag"},
	{"id": "weapon_lv5", "category": "craft", "name": "ACH_WEAPON_LV5", "icon": "soda_six_pack",
		"stat": "best_weapon_level", "goal": 5, "seaweed": 40},
	{"id": "full_slots", "category": "craft", "name": "ACH_FULL_SLOTS", "icon": "horseshoe_magnet",
		"stat": "best_slots_full", "goal": 1, "seaweed": 30},
	{"id": "crafts_100", "category": "craft", "name": "ACH_CRAFTS_100", "icon": "mat_scrap",
		"stat": "crafts", "goal": 100, "seaweed": 60},
	{"id": "no_craft_clear", "category": "craft", "name": "ACH_NO_CRAFT_CLEAR", "icon": "pipe_pistol",
		"stat": "no_craft_clears", "goal": 1, "seaweed": 60},
	{"id": "first_clear", "category": "etc", "name": "ACH_FIRST_CLEAR", "icon": "seaweed_bundle",
		"stat": "clears", "goal": 1, "seaweed": 50, "skin": "back_safety_vest"},
	{"id": "endless_20", "category": "etc", "name": "ACH_ENDLESS_20", "icon": "bottle_cap",
		"stat": "best_endless_time", "goal": 1200, "costume": "back_pickaxe"},
	{"id": "codex_full", "category": "etc", "name": "ACH_CODEX_FULL", "icon": "pretty_shell",
		"stat": "codex_seen", "goal": 0, "seaweed": 140},
	{"id": "dizzy", "category": "etc", "name": "ACH_DIZZY", "icon": "seaweed",
		"stat": "pet_spins", "goal": 10, "seaweed": 40},
	{"id": "region1_clear", "category": "etc", "name": "ACH_REGION1_CLEAR", "icon": "pretty_shell",
		"stat": "regions_cleared", "goal": 1, "seaweed": 80},
	{"id": "stars_27", "category": "etc", "name": "ACH_STARS_27", "icon": "pretty_shell",
		"stat": "stars", "goal": 27, "seaweed": 60, "skin": "back_company_flag"},
	{"id": "hard_clear", "category": "etc", "name": "ACH_HARD_CLEAR", "icon": "gem_poison",
		"stat": "hard_clears", "goal": 1, "seaweed": 60, "skin": "headlamp"},
	{"id": "daily_7", "category": "etc", "name": "ACH_DAILY_7", "icon": "soda_can",
		"stat": "daily_streak", "goal": 7, "seaweed": 60},
	{"id": "misfire_100", "category": "etc", "name": "ACH_MISFIRE_100", "icon": "mat_can",
		"stat": "misfires", "goal": 100, "seaweed": 20},
	{"id": "decor_all", "category": "etc", "name": "ACH_DECOR_ALL", "icon": "seaweed",
		"stat": "decor_placed", "goal": 3, "seaweed": 20},
	{"id": "seaweed_1000", "category": "etc", "name": "ACH_SEAWEED_1000", "icon": "seaweed_bundle",
		"stat": "seaweed_earned", "goal": 1000, "seaweed": 60},
	{"id": "story_all", "category": "etc", "name": "ACH_STORY_ALL", "icon": "seaweed_bundle",
		"stat": "story_cuts", "goal": StoryCuts.COUNT, "seaweed": 60},
	{"id": "challenge_1", "category": "etc", "name": "ACH_CHALLENGE_1", "icon": "mission_fast_boss",
		"stat": "challenge_1", "goal": 1, "seaweed": 60},
	{"id": "quick_fins", "category": "demolition", "name": "ACH_QUICK_FINS", "icon": "hammer_t1",
		"stat": "upgrade:hammer", "goal": 1, "seaweed": 60},
	{"id": "long_tail", "category": "demolition", "name": "ACH_LONG_TAIL", "icon": "hammer_t3",
		"stat": "upgrade:hammer", "goal": 3, "seaweed": 60},
	{"id": "hard_head", "category": "demolition", "name": "ACH_HARD_HEAD", "icon": "hammer_t5",
		"stat": "upgrade:hammer", "goal": 5, "seaweed": 60},
	{"id": "junk_magnet", "category": "demolition", "name": "ACH_JUNK_MAGNET", "icon": "blackhole_orb",
		"stat": "upgrade:absorb", "goal": 5, "seaweed": 60, "skin": "junk_backpack"},
	{"id": "junk_100", "category": "demolition", "name": "ACH_JUNK_100", "icon": "mat_scrap",
		"stat": "junk_broken", "goal": 100, "seaweed": 30, "skin": "cone_hat"},
	{"id": "junk_5000", "category": "demolition", "name": "ACH_JUNK_5000", "icon": "mat_scrap",
		"stat": "junk_broken", "goal": 5000, "seaweed": 80},
	{"id": "big_first", "category": "demolition", "name": "ACH_BIG_FIRST", "icon": "hammer_t1",
		"stat": "big_broken", "goal": 1, "seaweed": 40},
	{"id": "big_100", "category": "demolition", "name": "ACH_BIG_100", "icon": "hammer_t4",
		"stat": "big_broken", "goal": 100, "seaweed": 80, "skin": "white_hard_hat"},
	{"id": "clams_30", "category": "demolition", "name": "ACH_CLAMS_30", "icon": "pretty_shell",
		"stat": "big_broken:clams", "goal": 30, "seaweed": 50},
	{"id": "towers_30", "category": "demolition", "name": "ACH_TOWERS_30", "icon": "hammer_t2",
		"stat": "big_broken:towers", "goal": 30, "seaweed": 50},
	{"id": "planets_30", "category": "demolition", "name": "ACH_PLANETS_30", "icon": "blackhole_orb",
		"stat": "big_broken:planets", "goal": 30, "seaweed": 50},
	{"id": "chain_10", "category": "demolition", "name": "ACH_CHAIN_10", "icon": "pirate_bomb",
		"stat": "best_junk_chain", "goal": 10, "seaweed": 60, "skin": "back_beacon"},
]

const ENEMY_DIR := "res://data/enemies/"

static var _enemy_ids: Array = []


static func _records() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root.has_node("Records"):
		return tree.root.get_node("Records")
	return null


static func get_achievement(id: String) -> Dictionary:
	for a in LIST:
		if a.id == id:
			return a
	return {}


static func enemy_ids() -> Array:
	if _enemy_ids.is_empty():
		for f in ResourceLoader.list_directory(ENEMY_DIR):
			if f.ends_with(".tres"):
				_enemy_ids.append(f.get_basename())
	return _enemy_ids


static func goal(a: Dictionary) -> int:
	var g := int(a.get("goal", 1))
	if g > 0:
		return g
	match str(a.stat):
		"recipes_crafted": return Recipes.RECIPES.size()
		"codex_seen": return enemy_ids().size()
	return 1


static func of_category(cat: String) -> Array:
	return LIST.filter(func(a): return a.get("category", "etc") == cat)


static func _count_filled(v: Variant) -> int:
	var n := 0
	if v is Dictionary:
		for k in v:
			if v[k] != null and str(v[k]) != "":
				n += 1
	elif v is Array:
		for x in v:
			if x != null and str(x) != "":
				n += 1
	return n


static func value(stat: String, run := {}, run_kills := {}) -> int:
	var rec := _records()
	if rec == null:
		return 0
	if stat.begins_with("kills:"):
		var id := stat.trim_prefix("kills:")
		return rec.kills_of(id) + int(run_kills.get(id, 0))
	if stat.begins_with("upgrade:"):
		return int(rec.upgrades.get(stat.trim_prefix("upgrade:"), 0))
	if stat.begins_with("killed_all:"):
		var n := 0
		for id in stat.trim_prefix("killed_all:").split(","):
			if rec.kills_of(id) + int(run_kills.get(id, 0)) > 0:
				n += 1
		return n
	match stat:
		"elements_used":
			var n := 0
			for el in Elements.ALL:
				if rec.stat("element:" + el) + int(run.get("element:" + el, 0)) > 0:
					n += 1
			return n
		"regions_cleared":
			return rec.story_keys.size()
		"story_cuts":
			return StoryAlbum.open_list(rec).size()
		"stars":
			var n := 0
			for k in rec.story_stars:
				if not str(k).ends_with(RunConfig.HARD_SUFFIX):
					n += int(rec.story_stars[k])
			return n
		"daily_streak":
			return rec.daily_streak(Daily.today())
		"decor_placed":
			return _count_filled(rec.get("decor_placed"))
		"codex_seen":
			var n := 0
			for id in enemy_ids():
				if rec.kills_of(id) + int(run_kills.get(id, 0)) > 0:
					n += 1
			return n
		"recipes_crafted":
			var n := 0
			for r in Recipes.RECIPES:
				if rec.stat("craft:" + r.id) + int(run.get("craft:" + r.id, 0)) > 0:
					n += 1
			return n
	if stat.begins_with("best_"):
		return maxi(rec.stat(stat), int(run.get(stat, 0)))
	return rec.stat(stat) + int(run.get(stat, 0))


static func is_done(id: String) -> bool:
	var rec := _records()
	return rec != null and rec.achievements.has(id)


static func check(run := {}, run_kills := {}) -> Array:
	var rec := _records()
	var out := []
	if rec == null:
		return out
	Shop.grant_hammer_skins()
	for a in LIST:
		if rec.achievements.has(a.id):
			_give_skin(rec, a)
			continue
		if value(a.stat, run, run_kills) < goal(a):
			continue
		rec.complete_achievement(a.id)
		if int(a.get("seaweed", 0)) > 0:
			rec.add_seaweed(int(a.seaweed))
		if str(a.get("costume", "")) != "":
			rec.give_costume(str(a.costume))
		_give_skin(rec, a)
		out.append(a)
	return out


static func _give_skin(rec: Node, a: Dictionary) -> void:
	var skin := str(a.get("skin", ""))
	if skin != "" and not rec.owned_costumes.has(skin) and Costumes.get_costume(skin) != null:
		rec.give_costume(skin)


static func reward_icon(a: Dictionary) -> String:
	for key in ["costume", "skin"]:
		if str(a.get(key, "")) == "":
			continue
		var c := Costumes.get_costume(str(a[key]))
		if c and c.icon != "":
			return c.icon
	return "seaweed"
