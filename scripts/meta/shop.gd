class_name Shop
extends RefCounted

const STARTER := ["bomb_duck", "sticky_bomb", "foam_ball"]

const UPGRADES := [
	{"id": "max_hp", "group": "body", "name": "SHOP_MAX_HP", "icon": "stat_max_hp", "prices": [120, 210, 600, 770, 1120],
		"tiers": [1, 2, 3, 4, 5]},
	{"id": "speed", "group": "body", "name": "SHOP_SPEED", "icon": "stat_move_speed", "prices": [100, 180, 500, 620, 910],
		"tiers": [1, 2, 3, 4, 5]},
	{"id": "dash", "group": "body", "name": "SHOP_DASH", "icon": "stat_dash", "prices": [110, 200, 520, 640, 950],
		"tiers": [1, 2, 3, 4, 5]},
	{"id": "rescue", "group": "body", "name": "SHOP_RESCUE", "icon": "swim_tube", "prices": [1200, 1500, 2000, 2100],
		"tiers": [1, 2, 3, 4]},
	{"id": "start_pick", "group": "start", "name": "SHOP_START_PICK", "icon": "dice", "prices": [1200], "tiers": [1]},
	{"id": "pistols", "group": "start", "name": "SHOP_PISTOLS", "icon": "pipe_pistol", "prices": [80, 160, 450, 630],
		"tiers": [1, 2, 3, 4]},
	{"id": "hammer", "group": "junk", "name": "SHOP_HAMMER", "icon": "hammer_t5", "prices": [250, 500, 1500, 2500, 4000],
		"tiers": [1, 2, 3, 4, 5]},
	{"id": "absorb", "group": "junk", "name": "SHOP_ABSORB", "icon": "blackhole_orb", "prices": [80, 160, 450, 560, 840],
		"tiers": [1, 2, 3, 4, 5]},
	{"id": "chest", "group": "run", "name": "SHOP_CHEST", "icon": "shop_chest_mat", "prices": [200, 500], "tiers": [2, 3]},
	{"id": "start_mat", "group": "start", "name": "SHOP_START_MAT", "icon": "soda_six_pack", "prices": [80, 160, 400, 450, 660],
		"tiers": [1, 2, 3, 4, 5]},
	{"id": "slot", "group": "run", "name": "SHOP_SLOT", "icon": "plunger", "prices": [300, 840], "tiers": [3, 5]},
	{"id": "charm_slot", "group": "run", "name": "SHOP_CHARM_SLOT", "icon": "shop_charm_slot", "prices": [300, 840], "tiers": [3, 5]},
	{"id": "reroll", "group": "run", "name": "SHOP_REROLL", "icon": "mat_rope", "prices": [120, 210, 600, 630, 910],
		"tiers": [1, 2, 3, 4, 5]},
	{"id": "pull", "group": "junk", "name": "SHOP_PULL", "icon": "horseshoe_magnet", "prices": [90, 180, 500, 560, 840],
		"tiers": [1, 2, 3, 4, 5]},
	{"id": "compass", "group": "junk", "name": "SHOP_COMPASS", "icon": "pirate_compass", "prices": [300], "tiers": [1]},
]
const GROUPS := [
	["body", "SHOP_GROUP_BODY"],
	["junk", "SHOP_GROUP_JUNK"],
	["start", "SHOP_GROUP_START"],
	["run", "SHOP_GROUP_RUN"],
]
const ENDLESS_TIER := {4: 300, 5: 600}
const TOOLBOX_TOP_NEEDS := "3-3"
const HP_PER_LEVEL := 20
const SPEED_PER_LEVEL := 0.04
const DASH_PER_LEVEL := 0.3
const TOOLBOX_NEED := 5
const TOOLBOX_PRICES := [120, 400]
const TOOLBOX_ICON := "mat_scrap"
const PULL_PER_LEVEL := 0.2
const ABSORB_PER_LEVEL := 0.15

static var unlock_all := false


static func _records() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root.has_node("Records"):
		return tree.root.get_node("Records")
	return null


static func seaweed() -> int:
	var rec := _records()
	return rec.get_seaweed() if rec else 0


static func is_recipe_open(id: String) -> bool:
	if unlock_all or STARTER.has(id) or Recipes.get_recipe(id).is_empty():
		return true
	var rec := _records()
	if rec == null:
		return false
	return rec.recipes_found.has(id) or (id == Tutorial.RECIPE and rec.flag("tutorial_done"))


static func open_recipes() -> Array:
	var pool := material_pool()
	var story := RunConfig.is_story()
	var stage_set := stage_recipes(RunConfig.stage(), RunConfig.region) if story else []
	var out := []
	for r in Recipes.RECIPES:
		var ok: bool = stage_set.has(r.id) if story else is_recipe_open(r.id)
		if ok and Recipes.cost(r).keys().all(func(m): return pool.has(m)):
			out.append(r.id)
	return out


static func stage_recipes(st: Stage, reg: Region) -> Array:
	if st != null and not st.recipes.is_empty():
		return Array(st.recipes)
	return Recipes.recipes_for_region(reg.id if reg else 1)


static func found_in(id: String) -> Array:
	var out := []
	for reg in RunConfig.regions():
		for st in reg.stages:
			if stage_recipes(st, reg).has(id):
				out.append(st.id)
	return out


static func material_pool() -> Array:
	if RunConfig.region and RunConfig.is_story():
		return RunConfig.region.material_pool()
	var top := 1
	for r in RunConfig.regions():
		if r.id > top and RunConfig.is_region_open(r):
			top = r.id
	var all := Recipes.materials_up_to(top)
	if RunConfig.is_endless() or RunConfig.is_custom():
		var got := all.filter(func(m): return Sandbox.material_found(m))
		if got.size() >= 3:
			return got
	return all


static func upgrade(id: String) -> Dictionary:
	for u in UPGRADES:
		if u.id == id:
			return u
	return {}


static func level(id: String) -> int:
	var max_lv: int = upgrade(id).get("prices", []).size()
	if unlock_all:
		return max_lv
	var rec := _records()
	return mini(int(rec.upgrades.get(id, 0)), max_lv) if rec else 0


static func toolbox_level() -> int:
	if unlock_all:
		return 1 + TOOLBOX_PRICES.size()
	var rec := _records()
	return 1 + mini(int(rec.upgrades.get("toolbox", 0)), TOOLBOX_PRICES.size()) if rec else 1


static func toolbox_next_price() -> int:
	var lv := toolbox_level()
	return int(TOOLBOX_PRICES[lv - 1]) if lv - 1 < TOOLBOX_PRICES.size() else -1


static func toolbox_problem() -> String:
	var p := toolbox_next_price()
	if p < 0:
		return "SHOP_MAX"
	if toolbox_level() + 1 >= 1 + TOOLBOX_PRICES.size() and not story_cleared(TOOLBOX_TOP_NEEDS):
		return "SHOP_NEED_3_3"
	if toolbox_bought() < toolbox_need():
		return "SHOP_TOOLBOX_NEED"
	if seaweed() < p:
		return "NOT_ENOUGH_SEAWEED"
	return ""


static func toolbox_bought() -> int:
	var tlv := toolbox_level()
	var n := 0
	for u in UPGRADES:
		var lv := level(u.id)
		for i in lv:
			if int(u.tiers[i]) == tlv:
				n += 1
	return n


static func toolbox_need() -> int:
	var tlv := toolbox_level()
	var there := 0
	for u in UPGRADES:
		for t in u.tiers:
			if int(t) == tlv:
				there += 1
	return mini(TOOLBOX_NEED, there)


static func buy_toolbox() -> bool:
	var rec := _records()
	if rec == null or toolbox_problem() != "":
		return false
	return rec.buy_upgrade("toolbox", toolbox_next_price())


static func next_price(id: String) -> int:
	var prices: Array = upgrade(id).get("prices", [])
	var lv := level(id)
	return int(prices[lv]) if lv < prices.size() else -1


static func next_tier(id: String) -> int:
	var tiers: Array = upgrade(id).get("tiers", [])
	var lv := level(id)
	return int(tiers[lv]) if lv < tiers.size() else 1


static func upgrade_problem(id: String) -> String:
	var p := next_price(id)
	if p < 0:
		return "SHOP_MAX"
	var tier := next_tier(id)
	if ENDLESS_TIER.has(tier):
		if endless_best() < float(ENDLESS_TIER[tier]):
			return "SHOP_NEED_ENDLESS_%d" % (int(ENDLESS_TIER[tier]) / 60)
		if toolbox_level() < 1 + TOOLBOX_PRICES.size():
			return "SHOP_NEED_TOOLBOX_%d" % (1 + TOOLBOX_PRICES.size())
	elif tier > toolbox_level():
		return "SHOP_NEED_3_3" if tier == 3 and not story_cleared(TOOLBOX_TOP_NEEDS) else "SHOP_NEED_TOOLBOX_%d" % tier
	if seaweed() < p:
		return "NOT_ENOUGH_SEAWEED"
	return ""


static func buy_upgrade(id: String) -> bool:
	var rec := _records()
	if rec == null or upgrade_problem(id) != "":
		return false
	if not rec.buy_upgrade(id, next_price(id)):
		return false
	grant_hammer_skins()
	return true


const HAMMER_SKINS := {1: "boxing_gloves", 3: "tail_ribbon", 5: "hard_hat"}


static func grant_hammer_skins() -> Array:
	var out := []
	var rec := _records()
	if rec == null:
		return out
	var lv := mini(int(rec.upgrades.get("hammer", 0)), upgrade("hammer").get("prices", []).size())
	for need in HAMMER_SKINS:
		var skin: String = HAMMER_SKINS[need]
		if lv >= int(need) and not rec.owned_costumes.has(skin) and Costumes.get_costume(skin) != null:
			rec.give_costume(skin)
			out.append(skin)
	return out


static func endless_best() -> float:
	if unlock_all:
		return INF
	var rec := _records()
	return float(rec.endless_best.get("time", 0.0)) if rec else 0.0


static func story_cleared(stage_id: String) -> bool:
	if unlock_all:
		return true
	var rec := _records()
	return rec != null and int(rec.story_stars.get(stage_id, 0)) > 0


static func lock_text(problem: String) -> String:
	if problem.begins_with("SHOP_NEED_ENDLESS_") or problem.begins_with("SHOP_NEED_CHALLENGE_") \
			or problem.begins_with("SHOP_NEED_TOOLBOX_") or problem == "SHOP_NEED_3_3":
		return problem
	return ""
