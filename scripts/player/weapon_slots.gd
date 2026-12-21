extends Node3D

const PISTOL := preload("res://scripts/player/junk_pistol.gd")
const PISTOL_MODEL := preload("res://assets/models/items/weapons/junk_pistol.glb")

@export var hand_right := Vector3(1.05, -0.33, -0.35)
@export var hand_left := Vector3(-1.05, -0.33, -0.35)
@export var turn_gap := 0.12
@export var float_slot_count := 3
const CHARM_SLOTS := 4
var charm_slot_count := CHARM_SLOTS + Shop.level("charm_slot")

const Economy := preload("res://scripts/game/levelup_economy.gd")

var game: Node
var hands: Array = [null, null]
const ONE_GUN_RATE := 2.0
var floats: Array = []
var charms: Array = []
var levels := {"pistols": 1}
var materials_only := false
var _turn := 0
var _gap := 0.0


func _ready() -> void:
	floats.resize(float_slot_count)
	var player := get_parent()
	var model := player.get_node("Visual/Model") as Node3D
	var scene: PackedScene = PISTOL_MODEL
	hands[0] = _make_hand(model, scene, -1.0, hand_left)
	hands[0].aim_inner_deg = 180.0
	hands[0].fire_rate *= ONE_GUN_RATE


func set_pistol(on: bool) -> void:
	for h in hands:
		if h:
			h.visible = on
			h.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func has_pistol() -> bool:
	return hands.any(func(h): return h != null and h.visible)


func _make_hand(model: Node3D, scene: PackedScene, side: float, at: Vector3) -> Node3D:
	var h: Node3D = PISTOL.new()
	h.name = "HandL" if side < 0.0 else "HandR"
	h.side = side
	h.game = game
	h.position = at
	model.add_child(h)
	h.setup(scene.instantiate() as Node3D)
	return h


func _physics_process(delta: float) -> void:
	_gap -= delta
	if _gap > 0.0:
		return
	for k in 2:
		var i := (_turn + k) % 2
		var h: Node3D = hands[i]
		if h and h.visible and h.can_fire():
			h.fire()
			_turn = (i + 1) % 2
			_gap = turn_gap
			return


func level_options(n: int) -> Array:
	var buffs := []
	if not materials_only:
		for id in ItemCatalog.ITEMS:
			if ItemCatalog.ITEMS[id].kind != "charm":
				continue
			var lv: int = levels.get(id, 0)
			if lv == 0 and charm_slots_full():
				continue
			if lv < ItemCatalog.MAX_LEVEL:
				buffs.append(ItemCatalog.option(id, lv + 1))
	buffs.shuffle()
	var ups := []
	for id in upgradable():
		ups.append(upgrade_option(id))
	ups.shuffle()
	var out := []
	while out.size() < n and (not buffs.is_empty() or not ups.is_empty()):
		var want_up := out.size() >= Economy.MIN_BUFF_CARDS and randf() < Economy.UPGRADE_CARD_CHANCE
		if (want_up and not ups.is_empty()) or buffs.is_empty():
			out.append(ups.pop_back())
		else:
			out.append(buffs.pop_back())
	out.shuffle()
	return out


static func recipe_of(item_id: String) -> Dictionary:
	for r in Recipes.RECIPES:
		if r.item == item_id:
			return r
	return {}


func upgrade_need(item_id: String) -> int:
	var lv := weapon_level(item_id)
	if lv <= 0 or lv >= ItemCatalog.MAX_LEVEL:
		return 0
	return Economy.upgrade_cost(lv)


func upgrade_stock(item_id: String) -> Dictionary:
	var out := {}
	var bag: Dictionary = game.crafting.bag if game and game.crafting else {}
	for m in Recipes.cost(recipe_of(item_id)):
		out[m] = int(bag.get(m, 0))
	return out


func can_upgrade(item_id: String) -> bool:
	var need := upgrade_need(item_id)
	if need <= 0:
		return false
	var have := 0
	for m in upgrade_stock(item_id):
		have += upgrade_stock(item_id)[m]
	return have >= need


func upgradable() -> Array:
	var out := []
	for f in floats:
		if f and can_upgrade(f.id):
			out.append(f.id)
	return out


func upgrade_option(item_id: String) -> Dictionary:
	var lv := weapon_level(item_id)
	var o := ItemCatalog.option(item_id, lv + 1)
	o["id"] = "up:" + item_id
	o["upgrade"] = item_id
	o["new"] = false
	o["need"] = upgrade_need(item_id)
	o["stock"] = upgrade_stock(item_id)
	o["badge"] = "LVUP_UPGRADE_BADGE"
	return o


func default_pay(item_id: String) -> Dictionary:
	var need := upgrade_need(item_id)
	var left := upgrade_stock(item_id)
	var pay := {}
	while need > 0:
		var best := ""
		for m in left:
			if left[m] > 0 and (best == "" or left[m] > left[best]):
				best = m
		if best == "":
			return {}
		left[best] -= 1
		pay[best] = int(pay.get(best, 0)) + 1
		need -= 1
	return pay


func pay_ok(item_id: String, pay: Dictionary) -> bool:
	var need := upgrade_need(item_id)
	if need <= 0:
		return false
	var stock := upgrade_stock(item_id)
	var sum := 0
	for m in pay:
		var k := int(pay[m])
		if k < 0 or (k > 0 and (not stock.has(m) or stock[m] < k)):
			return false
		sum += k
	return sum == need


func upgrade(item_id: String, pay: Dictionary) -> bool:
	if not pay_ok(item_id, pay):
		return false
	for m in pay:
		if int(pay[m]) > 0:
			game.crafting.bag[m] = int(game.crafting.bag[m]) - int(pay[m])
	game.crafting.sync()
	level_up(item_id)
	return true


func level_up(item_id: String) -> bool:
	var item := _float_item(item_id)
	if item == null or item.level >= ItemCatalog.MAX_LEVEL:
		return false
	item.set_level(item.level + 1)
	levels[item_id] = item.level
	return true


func material_option(m: String) -> Dictionary:
	var have: int = game.crafting.bag.get(m, 0) if game and game.crafting else 0
	return {"id": "mat:" + m, "icon": Recipes.MATERIALS[m].icon, "name": Recipes.MATERIALS[m].name,
		"new": false, "level": 1, "badge": "LVUP_MAT_BADGE", "desc": tr("LVUP_MAT_DESC") % have, "stats": []}


func max_weapons() -> int:
	return 1 + float_slot_count


func has_free_slot() -> bool:
	return floats.has(null)


func charm_slots_full() -> bool:
	return charms.size() >= charm_slot_count


func weapon_level(item_id: String) -> int:
	var f := _float_item(item_id)
	return f.level if f else 0


func craft(r: Dictionary) -> void:
	var res_id: String = r.item
	var item := _float_item(res_id)
	if item == null:
		var slot := floats.find(null)
		if slot < 0:
			return
		item = (load(ItemCatalog.ITEMS[res_id].script) as GDScript).new()
		item.name = res_id
		add_child(item)
		item.setup(game, res_id, slot)
		floats[slot] = item
		item.set_level(1)
		item.evolve(r)
		Audio.play_sfx("toast_new_weapon")
	levels[res_id] = item.level


func drop(item_id: String) -> bool:
	var f := _float_item(item_id)
	var i := floats.find(f)
	if f == null or i < 0:
		return false
	floats[i] = null
	levels.erase(item_id)
	f.retire()
	return true


func fire_crafted(ids: Array) -> void:
	for id in ids:
		var f := _float_item(Recipes.get_recipe(id).get("item", ""))
		if f:
			f.go_off()


func _float_item(id: String) -> Node3D:
	for f in floats + charms:
		if f and f.id == id:
			return f
	return null


func apply(option: Dictionary) -> void:
	var id: String = option.id
	if option.has("upgrade"):
		var w: String = option.upgrade
		var pay: Dictionary = option.get("pay", {})
		if not pay_ok(w, pay):
			pay = default_pay(w)
		upgrade(w, pay)
		return
	if id.begins_with("mat:"):
		game.crafting.add(id.trim_prefix("mat:"))
		return
	var lv: int = option.level
	levels[id] = lv
	if id == "pistols":
		for h in hands:
			if h:
				h.fire_rate = ItemCatalog.stat(id, "fire_rate", lv) * ONE_GUN_RATE
				h.damage = ItemCatalog.stat(id, "damage", lv)
		return
	var item := _float_item(id)
	if item == null:
		item = (load(ItemCatalog.ITEMS[id].script) as GDScript).new()
		item.name = id
		add_child(item)
		item.setup(game, id, float_slot_count + charms.size())
		item.holder.visible = false
		charms.append(item)
	item.set_level(lv)
