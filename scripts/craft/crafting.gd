class_name Crafting
extends RefCounted

signal changed
signal material_gained(id: String, n: int)

const SAVE_PATH := "user://crafting.cfg"
const SKIP_MATERIALS := 3

var bag := {}
var inventory := {}
var grid: Array = ["", "", "", "", "", "", "", "", ""]
var known: Array = []
var unlocked: Array = []
var crafted: Array = []
var weapons: Node
var from_chest := false
var read_only := false
var skipped := false
var reward: Array = []
var evolved: Array = []
var open_recipes: Array = []
var hidden: Array = []
var found_now: Array = []
var story_set := false
var drop_target := ""
var dropped: Array = []
var chest_crafts_left := 0
var found_items := {}
var no_save := false


func _save_path() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root.has_node("Records"):
		var rec: Node = tree.root.get_node("Records")
		if rec.path != "user://records.json":
			return rec.path.get_basename() + "_crafting_slot_%d.cfg" % rec.active_slot
		return "user://crafting_slot_%d.cfg" % rec.active_slot
	return SAVE_PATH


func _init() -> void:
	bag = Recipes.START_BAG.duplicate()
	for r in Recipes.RECIPES:
		known.append(r.id)
	var cfg := ConfigFile.new()
	if cfg.load(_save_path()) == OK:
		for id in cfg.get_value("crafting", "unlocked", []):
			if not Recipes.get_recipe(id).is_empty():
				unlocked.append(id)
	sync()


func open(chest := false) -> void:
	crafted.clear()
	from_chest = chest
	read_only = not chest
	skipped = false
	drop_target = ""
	dropped.clear()
	chest_crafts_left = 1 if chest else 0
	sync()


func used() -> bool:
	return not crafted.is_empty()


func crafts_left() -> int:
	return chest_crafts_left


static func bag_ids() -> Array:
	return Recipes.MATERIALS.keys()


static func display_name(id: String) -> String:
	return TranslationServer.translate(Recipes.MATERIALS[id].name)


static func icon_of(id: String) -> String:
	return Recipes.MATERIALS[id].icon


func add(id: String, n := 1) -> void:
	bag[id] = int(bag.get(id, 0)) + n
	found_items[id] = true
	if n > 0:
		material_gained.emit(id, n)
	sync()


func sync() -> void:
	inventory.clear()
	for id in bag_ids():
		inventory[id] = int(bag.get(id, 0))
	for m in grid:
		if m != "":
			inventory[m] -= 1
	changed.emit()


func add_materials(list: Array) -> void:
	for m in list:
		bag[m] = int(bag.get(m, 0)) + 1
		found_items[m] = true
		material_gained.emit(m, 1)
	sync()


func place(i: int, mat: String) -> bool:
	if read_only:
		return false
	if inventory.get(mat, 0) <= 0:
		return false
	take(i)
	inventory[mat] -= 1
	grid[i] = mat
	changed.emit()
	return true


func take(i: int) -> String:
	var m: String = grid[i]
	if m != "":
		inventory[m] = inventory.get(m, 0) + 1
		grid[i] = ""
		changed.emit()
	return m


func clear_grid() -> void:
	for i in 9:
		take(i)


func current_match() -> Dictionary:
	return Recipes.find_match(grid)


func preview() -> Dictionary:
	var r := current_match()
	if r.is_empty():
		return {}
	var have: int = weapons.weapon_level(r.item) if weapons else 0
	return {"recipe": r, "level": have + 1, "upgrade": have > 0,
		"drop": drop_target if have == 0 and weapons and not weapons.has_free_slot() else ""}


func craft_problem() -> String:
	if read_only:
		return "CRAFT_READ_ONLY"
	if crafts_left() <= 0:
		return "CRAFT_NO_CHEST_LEFT"
	var r := current_match()
	if r.is_empty():
		return "CRAFT_NO_MATCH"
	if not is_open(r.id):
		return "CRAFT_NOT_HERE" if story_set or Shop.is_recipe_open(r.id) else "CRAFT_LOCKED"
	if weapons:
		var lv: int = weapons.weapon_level(r.item)
		if lv > 0:
			return "CRAFT_ALREADY_OWNED"
		if lv == 0 and not weapons.has_free_slot() and weapons.weapon_level(drop_target) <= 0:
			return "CRAFT_PICK_DROP"
	return ""


func craft() -> Dictionary:
	if craft_problem() != "":
		return {}
	var r := current_match()
	for i in 9:
		if grid[i] != "":
			bag[grid[i]] -= 1
			grid[i] = ""
	crafted.append(r.id)
	evolved.append(r.id)
	if hidden.has(r.id):
		mark_found(r.id)
	chest_crafts_left = maxi(chest_crafts_left - 1, 0)
	if not unlocked.has(r.id) and not no_save:
		unlocked.append(r.id)
		_save()
	if weapons:
		if not weapons.has_free_slot() and weapons.weapon_level(drop_target) > 0:
			weapons.drop(drop_target)
			dropped.append(drop_target)
		drop_target = ""
		weapons.craft(r)
	sync()
	return r


func swap_needed() -> bool:
	return weapons != null and not read_only and crafts_left() > 0 and not weapons.has_free_slot() 		and not swap_choices().is_empty()


func swap_choices() -> Array:
	var out := []
	if weapons:
		for f in weapons.floats:
			if f:
				out.append(f.id)
	return out


func pick_drop(item_id: String) -> void:
	drop_target = "" if drop_target == item_id else item_id
	changed.emit()


func skip() -> Array:
	if not from_chest or skipped:
		return []
	skipped = true
	clear_grid()
	var got := []
	for i in SKIP_MATERIALS:
		got.append(Recipes.random_material(bag, open_recipes))
	for id in got:
		bag[id] = int(bag.get(id, 0)) + 1
		found_items[id] = true
	reward = got
	sync()
	return got


func is_open(recipe_id: String) -> bool:
	return open_recipes.is_empty() or open_recipes.has(recipe_id)


func is_known(recipe_id: String) -> bool:
	return not hidden.has(recipe_id)


func hint_ready(recipe_id: String) -> bool:
	return hidden.has(recipe_id) and is_open(recipe_id) and has_materials(Recipes.get_recipe(recipe_id))


func mark_found(recipe_id: String) -> void:
	if not hidden.has(recipe_id):
		return
	hidden.erase(recipe_id)
	found_now.append(recipe_id)
	var tree := Engine.get_main_loop() as SceneTree
	if not no_save and tree and tree.root.has_node("Records"):
		tree.root.get_node("Records").find_recipe(recipe_id)
	changed.emit()


func autofill(recipe_id: String) -> bool:
	if read_only:
		return false
	if not unlocked.has(recipe_id) or not is_open(recipe_id) or hidden.has(recipe_id):
		return false
	var r := Recipes.get_recipe(recipe_id)
	if not has_materials(r):
		return false
	clear_grid()
	var cells := Recipes.pattern_cells(r)
	for i in 9:
		if cells[i] != "":
			place(i, cells[i])
	return true


func has_materials(r: Dictionary) -> bool:
	var need := Recipes.cost(r)
	for m in need:
		if int(bag.get(m, 0)) < need[m]:
			return false
	return true


func can_make_any() -> bool:
	for r in Recipes.RECIPES:
		if not has_materials(r) or not is_open(r.id):
			continue
		if weapons:
			var lv: int = weapons.weapon_level(r.item)
			if lv > 0 or not weapons.has_free_slot():
				continue
		return true
	return false


func glowing() -> Array:
	var on_grid := grid.filter(func(m): return m != "")
	var out := []
	for r in Recipes.RECIPES:
		if not has_materials(r) or not is_open(r.id):
			continue
		var need := Recipes.cost(r)
		var fits := true
		for m in on_grid:
			if not need.has(m):
				fits = false
		if not fits:
			continue
		for m in need:
			if inventory.get(m, 0) > 0 and not out.has(m):
				out.append(m)
	return out


func close() -> void:
	clear_grid()


func _save() -> void:
	var p := _save_path()
	var cfg := ConfigFile.new()
	cfg.load(p)
	cfg.set_value("crafting", "unlocked", unlocked)
	cfg.save(p)
