class_name Sandbox
extends RefCounted

const START_TIMES := [0.0, 120.0, 300.0, 600.0, 900.0]
const SPEEDS := [0.5, 1.0, 1.5, 2.0]
const MAX_MATERIAL := 9
const BOSS_FIRST := 60.0
const BOSS_EVERY := 120.0


static func _records() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root.has_node("Records"):
		return tree.root.get_node("Records")
	return null


static func enemy_found(id: String) -> bool:
	var rec := _records()
	return rec != null and rec.kills_of(id) > 0


static func recipe_found(id: String) -> bool:
	return Crafting.new().unlocked.has(id)


static func found_recipes() -> Array:
	return Crafting.new().unlocked


static func material_found(id: String) -> bool:
	if Shop.unlock_all or Recipes.START_BAG.has(id):
		return true
	var rec := _records()
	return rec != null and rec.has_seen(id)


static func region_found(r: Region) -> bool:
	return RunConfig.is_region_open(r)


static func max_weapons() -> int:
	return 3 + Shop.level("slot")


static func settings() -> Dictionary:
	var s: Dictionary = RunConfig.custom.duplicate(true)
	if s.is_empty():
		var enemies := []
		for e in RunConfig.enemy_types() + Elite.entries():
			if enemy_found(e[0]):
				enemies.append(e[0])
		s = {"weapons": [], "materials": Recipes.START_BAG.duplicate(), "enemies": enemies, "region": 1,
			"start": 0.0, "god": false, "speed": 1.0}
	var found := found_recipes()
	s.weapons = s.get("weapons", []).filter(func(w): return found.has(w.recipe))
	s.enemies = s.get("enemies", []).filter(func(id): return enemy_found(id))
	var r := RunConfig.load_region(int(s.get("region", 1)))
	if r == null or not region_found(r):
		s.region = 1
	var mats := {}
	var m: Dictionary = s.get("materials", {})
	for id in m:
		if Recipes.MATERIALS.has(id) and material_found(id):
			mats[id] = clampi(int(m[id]), 0, MAX_MATERIAL)
	s.materials = mats
	return s
