class_name Decor
extends Resource

enum Spot { FLOOR, BG, AIR }
const SPOT_KEYS := ["floor", "bg", "air"]
const DIR := "res://data/decor/"

@export var id := ""
@export var display_name := ""
@export var spot: Spot = Spot.FLOOR
@export_file("*.glb", "*.tscn") var model := ""
@export var price := 20
@export var endless_time := 0
@export var challenge_level := 0
@export var offset := Vector3.ZERO
@export var rotation_deg := Vector3.ZERO
@export var scale := 1.0
@export var vertex_colours := false

static var _cache: Array = []


static func all() -> Array:
	if _cache.is_empty():
		for f in ResourceLoader.list_directory(DIR):
			if f.ends_with(".tres"):
				var d := load(DIR + f) as Decor
				if d:
					if d.id == "":
						d.id = f.get_basename()
					_cache.append(d)
		_cache.sort_custom(func(a: Decor, b: Decor) -> bool:
			return a.price < b.price if a.spot == b.spot else a.spot < b.spot)
	return _cache


static func of(id: String) -> Decor:
	for d in all():
		if d.id == id:
			return d
	return null


static func for_spot(spot: int) -> Array:
	return all().filter(func(d: Decor) -> bool: return d.spot == spot)


static func _records() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root.has_node("Records"):
		return tree.root.get_node("Records")
	return null


static func owned(id: String) -> bool:
	var rec := _records()
	return rec != null and rec.decor_owned.has(id)


static func placed(spot: int) -> String:
	var rec := _records()
	return str(rec.decor_placed.get(SPOT_KEYS[spot], "")) if rec else ""


static func buy(id: String) -> bool:
	var d := of(id)
	var rec := _records()
	if d == null or rec == null or owned(id) or buy_problem(d) != "":
		return false
	return rec.buy_decor(id, d.price)


static func buy_problem(d: Decor) -> String:
	if d.challenge_level > 0:
		return "SHOP_NEED_CHALLENGE_%d" % d.challenge_level
	if d.endless_time > 0 and Shop.endless_best() < d.endless_time:
		return "SHOP_NEED_ENDLESS_%d" % (d.endless_time / 60)
	if Shop.seaweed() < d.price:
		return "NOT_ENOUGH_SEAWEED"
	return ""


static func place(spot: int, id: String) -> void:
	var rec := _records()
	if rec and (id == "" or owned(id)):
		rec.place_decor(SPOT_KEYS[spot], id)


static func all_spots_filled() -> bool:
	for s in SPOT_KEYS.size():
		if placed(s) == "":
			return false
	return true
