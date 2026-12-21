class_name Costumes
extends RefCounted

const DIR := "res://data/costumes/"
const SLOT_KEYS := ["head", "back"]
const STAT_CAP := 0.05

static var damage_mult := 1.0
static var speed_mult := 1.0
static var max_hp_mult := 1.0
static var dash_cut_mult := 1.0
static var magnet_mult := 1.0
static var rainbow_bullets := false
static var dash_fx: StringName = &""

static var _all: Array = []


static func _records() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root.has_node("Records"):
		return tree.root.get_node("Records")
	return null


static func all() -> Array:
	if _all.is_empty():
		for f in ResourceLoader.list_directory(DIR):
			if f.ends_with(".tres"):
				var c := load(DIR + f) as Costume
				if c:
					if c.id == "":
						c.id = f.get_basename()
					_all.append(c)
		_all.sort_custom(func(a, b):
			if a.slot != b.slot:
				return a.slot < b.slot
			if a.source != b.source:
				return a.source < b.source
			return a.price < b.price if a.price != b.price else a.id < b.id)
	return _all


static func of_slot(slot: int) -> Array:
	return all().filter(func(c): return c.slot == slot)


static func get_costume(id: String) -> Costume:
	for c in all():
		if c.id == id:
			return c
	return null


static func is_owned(c: Costume) -> bool:
	var rec := _records()
	if rec == null or c == null:
		return false
	if rec.owned_costumes.has(c.id):
		return true
	if c.source == Costume.Source.CODEX:
		var need := c.codex_kinds if c.codex_kinds > 0 else Achievements.enemy_ids().size()
		return Achievements.value("codex_seen") >= need
	return false


static func buy_problem(c: Costume) -> String:
	if is_owned(c):
		return "COSTUME_OWNED"
	if c.source != Costume.Source.SHOP or c.price <= 0:
		return "COSTUME_NOT_FOR_SALE"
	if c.endless_time > 0 and Shop.endless_best() < c.endless_time:
		return "SHOP_NEED_ENDLESS_%d" % (c.endless_time / 60)
	var rec := _records()
	if rec == null or rec.get_seaweed() < c.price:
		return "NOT_ENOUGH_SEAWEED"
	return ""


static func buy(c: Costume) -> bool:
	if buy_problem(c) != "":
		return false
	return _records().buy_costume(c.id, c.price)


static func worn(slot: int) -> Costume:
	var rec := _records()
	if rec == null:
		return null
	var c := get_costume(str(rec.worn_costumes.get(SLOT_KEYS[slot], "")))
	return c if c and c.slot == slot and is_owned(c) else null


static func is_worn(c: Costume) -> bool:
	return c != null and worn(c.slot) == c


static func toggle(c: Costume) -> void:
	var rec := _records()
	if rec == null or not is_owned(c):
		return
	rec.wear_costume(SLOT_KEYS[c.slot], "" if is_worn(c) else c.id)


static func worn_all() -> Array:
	var out := []
	for s in SLOT_KEYS.size():
		var c := worn(s)
		if c:
			out.append(c)
	return out


static func active_stat() -> Array:
	var best: Costume = null
	for c in worn_all():
		if c.stat != &"" and c.stat_value > 0.0 and (best == null or c.stat_value > best.stat_value):
			best = c
	return [best.stat, minf(best.stat_value, STAT_CAP)] if best else [&"", 0.0]


static func has_look(effect: StringName) -> bool:
	for c in worn_all():
		if c.look_effect == effect:
			return true
	return false


static func stat_text(c: Costume) -> String:
	if c == null or c.stat == &"" or c.stat_value <= 0.0:
		return ""
	var pct := clampi(roundi(minf(c.stat_value, STAT_CAP) * 100.0), 1, 5)
	var key := "COSTUME_STAT_" + String(c.stat).to_upper()
	var fmt := TranslationServer.translate(key)
	if fmt == key:
		return "%s +%d%%" % [String(c.stat), pct]
	return fmt % pct


static func apply_run(manatee: Node) -> void:
	var st := active_stat()
	var k: StringName = st[0]
	var v: float = float(st[1])
	damage_mult = 1.0 + (v if k == &"damage" else 0.0)
	speed_mult = 1.0 + (v if k == &"speed" else 0.0)
	max_hp_mult = 1.0 + (v if k == &"max_hp" else 0.0)
	dash_cut_mult = 1.0 - (v if k == &"dash_cut" else 0.0)
	magnet_mult = 1.0 + (v if k == &"magnet" else 0.0)
	rainbow_bullets = has_look(&"rainbow_bullets")
	dash_fx = &""
	for c in worn_all():
		if c.dash_fx != &"":
			dash_fx = c.dash_fx
			break
	dress(manatee)


static func dress(manatee: Node) -> void:
	if manatee == null or not manatee.has_method("wear"):
		return
	for s in SLOT_KEYS.size():
		manatee.wear(s, worn(s))
