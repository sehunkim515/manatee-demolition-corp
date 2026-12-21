class_name Daily
extends RefCounted

const LENGTH := 480.0
const LEVELS := Vector2i(1, 3)
const ENEMY_KINDS := Vector2i(3, 5)
const BOSS_KINDS := Vector2i(1, 2)
const BOSS_TIMES := {1: [240.0], 2: [150.0, 330.0]}
const FIRST_CLEAR_SEAWEED := 30

const VARIANTS := {
	"fast": {"weight": 1, "icon": "daily_fast", "num": "×1.3"},
	"pearls2": {"weight": -1, "icon": "daily_pearls2", "num": "×2"},
	"half_hp": {"weight": 1, "icon": "daily_half_hp", "num": "½"},
	"mats_only": {"weight": 0, "icon": "daily_mats_only", "num": ""},
	"chests2": {"weight": -1, "icon": "daily_chests2", "num": "×2"},
}
const ENEMY_SPEED := 1.3
const HEAL_MULT := 2.0


static func today() -> int:
	var d := Time.get_date_dict_from_system()
	return int(d.year) * 10000 + int(d.month) * 100 + int(d.day)


static func prev_date(date: int) -> int:
	var t := Time.get_unix_time_from_datetime_dict({"year": date / 10000, "month": date / 100 % 100,
		"day": date % 100, "hour": 12, "minute": 0, "second": 0})
	var d := Time.get_date_dict_from_unix_time(t - 86400)
	return int(d.year) * 10000 + int(d.month) * 100 + int(d.day)


static func short_date(date: int) -> String:
	return "%02d/%02d" % [date / 100 % 100, date % 100]


static func rules(date: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = date
	var regions := []
	for r in RunConfig.regions():
		if RunConfig.is_region_open(r):
			regions.append(r)
	var region: Region = regions[rng.randi_range(0, regions.size() - 1)] if not regions.is_empty() else null
	var recipe: Dictionary = Recipes.RECIPES[rng.randi_range(0, Recipes.RECIPES.size() - 1)]
	var level := rng.randi_range(LEVELS.x, mini(LEVELS.y, ItemCatalog.MAX_LEVEL))
	var pool: Array = region.pool() if region else []
	var enemies := _draw(rng, pool, rng.randi_range(ENEMY_KINDS.x, ENEMY_KINDS.y))
	var boss_pool: Array = region.bosses() if region else []
	var boss_n := rng.randi_range(BOSS_KINDS.x, BOSS_KINDS.y)
	var keys := VARIANTS.keys()
	var variant: String = keys[rng.randi_range(0, keys.size() - 1)]
	var weight := int(VARIANTS[variant].weight)
	if weight > 0:
		level += 1
		boss_n = 1
	elif weight < 0:
		level -= 1
	level = clampi(level, 1, ItemCatalog.MAX_LEVEL)
	var bosses := _draw(rng, boss_pool, boss_n)
	return {
		"date": date,
		"region": region.id if region else 1,
		"weapon": {"recipe": recipe.id, "level": level},
		"enemies": enemies,
		"bosses": bosses,
		"variant": variant,
		"length": LENGTH,
	}


static func _draw(rng: RandomNumberGenerator, pool: Array, n: int) -> Array:
	var ids := []
	for e in pool:
		ids.append(e[0])
	var out := []
	while out.size() < mini(n, ids.size()):
		var id: String = ids[rng.randi_range(0, ids.size() - 1)]
		if not out.has(id):
			out.append(id)
	var sorted := []
	for id in ids:
		if out.has(id):
			sorted.append(id)
	return sorted


static func variant_icon(r: Dictionary) -> String:
	return VARIANTS.get(str(r.get("variant", "")), {}).get("icon", "")


static func variant_number(r: Dictionary) -> String:
	return VARIANTS.get(r.get("variant", ""), {}).get("num", "")
