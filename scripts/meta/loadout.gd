class_name Loadout
extends RefCounted


static func give(game: Node, ids: Array) -> void:
	for g in ids:
		var s := str(g)
		var el := s.get_slice(":", 0) if s.contains(":") else ""
		var id := s.get_slice(":", 1) if s.contains(":") else s
		if el != "" and el != "none":
			push_warning("--give %s: element gems are cut (2026-12-10), only none: is kept" % s)
		if Recipes.MATERIALS.has(id):
			game.crafting.add(id)
		elif ItemCatalog.ITEMS.get(id, {}).get("kind", "") == "crafted":
			for r in Recipes.RECIPES:
				if r.item == id:
					game.weapons.craft(r)
			if el == "none":
				var w: Node = game.weapons._float_item(id)
				if w:
					w.element = ""
		elif ItemCatalog.ITEMS.has(id):
			game.weapons.apply(ItemCatalog.option(id, 1))


static func give_weapon(game: Node, recipe_id: String, level := 1) -> void:
	var r := Recipes.get_recipe(recipe_id)
	if r.is_empty():
		return
	game.weapons.craft(r)
	for i in clampi(level, 1, ItemCatalog.MAX_LEVEL) - 1:
		game.weapons.level_up(str(r.item))


static func give_materials(game: Node, counts: Dictionary) -> void:
	for id in counts:
		if int(counts[id]) > 0 and Recipes.MATERIALS.has(str(id)):
			game.crafting.add(str(id), int(counts[id]))


static func set_god(game: Node) -> void:
	game.player.base_max_hp = 99999
	game.player.max_hp = 99999
	game.player.hp = 99999
	game.player.hp_changed.emit(game.player.hp, game.player.max_hp)
