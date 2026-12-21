extends Node3D

const MODEL := "res://assets/models/misc/planet_%s.glb"
const KINDS := {
	"ice": {"cats": ["glass"], "cols": [Color("9cc6ec"), Color("e4f1fb"), Color("4a8fc4")]},
	"scrap": {"cats": ["metal"], "cols": [Color("8a9096"), Color("e07a34"), Color("4a4e55")]},
	"jelly": {"cats": ["soft", "rubber"], "cols": [Color("ec4f96"), Color("f59ac4"), Color("a82a6a")]},
	"rock": {"cats": ["heavy", "paper"], "cols": [Color("c8875a"), Color("e0b48a"), Color("6e3f2a")]},
	"stripe": {"cats": ["paper", "rubber"], "cols": [Color("6fd6a8"), Color("2a9a8c"), Color("f0e2c4")]},
}
const SETS := {
	"planets": {"model": MODEL, "kinds": KINDS, "spin": true, "tilt": 0.4, "yaw": PI, "sink": SINK, "mid": SINK,
		"bits": "lump"},
	"clams": {"model": "res://assets/models/misc/big_clam_%s.glb", "variants": ["b"], "sfx": "clam",
		"cats": [], "category": "heavy", "cols": [Color("a888d0"), Color("5a3f8c"), Color("f2e6cf")],
		"spin": false, "tilt": 0.0, "yaw": 0.35, "sink": 0.0, "mid": 0.3, "bits": "shell",
		"pearls": 72, "materials": Vector2i(1, 1)},
	"towers": {"model": "res://assets/models/misc/big_tower_%s.glb", "variants": ["b", "c", "d", "e", "f"], "sfx": "watchtower",
		"cats": [], "category": "heavy", "cols": [Color("9a6538"), Color("5e3d22"), Color("9a6538")],
		"spin": false, "tilt": 0.0, "yaw": 0.6, "sink": 0.0, "mid": 0.45, "bits": "plank",
		"pearls": 76, "materials": Vector2i(1, 1)},
}
const HP_MIN := 12.0
const HP_MAX := 18.0
const R_MIN := 2.3
const R_MAX := 3.1
const SINK := 0.1
const CHAIN_SHARE := 0.25
const SQUASH_FLAT := 0.3
const SQUASH_PUNCH := 0.2
const SQUASH_WOBBLE := 0.15
const BITS_MORE := 1.7
const BITS_SIZE := 0.72
const MATERIALS := Vector2i(2, 3)
const PEARLS := 6
const BLAST_R := 5.0
const BLAST_DMG := 16.0
const BLAST_PUSH := 16.0
const BOSS_CAP := 4.0
const JUNK_POWER := 3.0
const BT_PEARLS := 92
const BT_HIT_SHARE := 0.4
const BT_PILE_PEARLS := 14
const BT_MATERIALS := Vector2i(1, 2)
const BT_WEAR := 0.01

var is_planet := true
var game: Node
var kinds: Dictionary = KINDS
var model := MODEL
var look: Dictionary = SETS.planets
var pkind := "ice"
var kind := "planet:ice"
var set_id := "planets"
var category := "glass"
var radius := 2.8
var max_hp := 15.0
var hp := 15.0
var popped := false
var keep := true
var sure_drop := false
var drops: Array = []
var _body: Node3D
var _t := 0.0
var _punch := 0.0
var _spin := 0.12
var _hit_pearls := 0.0
var _paid := 0
var _ting_t := 0.0


func setup(g: Node, k: String, r: float, set_id := "planets") -> void:
	game = g
	var st: Dictionary = SETS.get(set_id, SETS.planets)
	kinds = set_kinds(set_id)
	model = st.model
	look = st
	pkind = k
	self.set_id = set_id
	kind = "planet:" + k
	category = str(st.get("category", kinds[k].cats[0] if not kinds[k].cats.is_empty() else "heavy"))
	radius = r
	max_hp = lerpf(HP_MIN, HP_MAX, clampf((r - R_MIN) / (R_MAX - R_MIN), 0.0, 1.0))
	var tough = g.get("challenge_junk_hp") if g else null
	if tough != null:
		max_hp *= float(tough)
	hp = max_hp
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_body.position.y = r * float(st.sink)
	_body.scale = Vector3.ONE * r
	var tilt := float(st.tilt)
	_body.rotation = Vector3(randf_range(-tilt, tilt), randf_range(-float(st.yaw), float(st.yaw)), randf_range(-tilt, tilt))
	_spin = randf_range(0.08, 0.16) * (1.0 if randf() < 0.5 else -1.0) if st.spin else 0.0
	var scene: PackedScene = load(model % k)
	if scene:
		var m := scene.instantiate()
		_body.add_child(m)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			_matte(mi as MeshInstance3D)


func damage_frac() -> float:
	return clampf(1.0 - hp / max_hp, 0.0, 1.0)


func hit(power: float, dir := Vector3.ZERO) -> bool:
	if popped or power <= 0.0:
		return false
	var melee: Node = game.get("melee") if game else null
	if melee != null and melee.get("chaining"):
		power *= CHAIN_SHARE
	var chained: bool = melee != null and melee.get("chaining")
	if game.get("big_targets_on") and not chained:
		_hit_pearls += _bt_pearls() * BT_HIT_SHARE * minf(power, maxf(hp, 0.0)) / max_hp
	hp -= power
	if hp <= 0.0:
		_burst()
		return true
	_hit_fx(dir, power)
	_drop_hit_pearls(dir)
	return false


func damage(amount: float, dir: Vector3, _strength := 1.0) -> bool:
	if not game.get("big_targets_on"):
		return hit(amount, dir)
	if popped:
		return false
	hp -= amount
	if hp <= 0.0:
		_burst()
		return true
	if _t - _ting_t > 0.12:
		_ting_t = _t
		var parent := _fx_parent()
		var n := _surface_dir(dir)
		if parent != null:
			Fx.ting(parent, _center() + n * radius)
		Audio.play_sfx("junk_hit_metal", global_position)
	return false


func _drop_hit_pearls(dir: Vector3) -> void:
	if _hit_pearls < 1.0 or not game.has_method("_spawn_pearl"):
		return
	var n := 1 if _hit_pearls < 3.0 or randf() < 0.5 else 2
	var each := maxi(int(_hit_pearls / n), 1)
	var face := _surface_dir(dir)
	for i in n:
		game._spawn_pearl(_center() + Vector3(face.x, 0.0, face.z) * (radius + 0.4) + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4)), each)
		_hit_pearls -= each
		_paid += each


func _process(delta: float) -> void:
	_t += delta
	_body.rotation.y += _spin * delta
	_punch = maxf(_punch - delta * 5.0, 0.0)
	var f := damage_frac()
	var from := SQUASH_WOBBLE
	var hy := 1.0 - SQUASH_FLAT * f - SQUASH_PUNCH * _punch
	var hx := 1.0 + 0.5 * SQUASH_FLAT * f + 0.6 * SQUASH_PUNCH * _punch
	_body.scale = Vector3(hx, hy, hx) * radius
	var w := 0.0
	if f >= from:
		w = 0.05 + 0.1 * (f - from) / (1.0 - from)
	var wob := w * sin(_t * 9.0) + 0.12 * _punch * sin(_t * 40.0)
	_body.position.x = wob * 0.6
	_body.rotation.z = lerpf(_body.rotation.z, wob, 1.0 - exp(-20.0 * delta))


func _surface_dir(dir: Vector3) -> Vector3:
	var flat := -Vector3(dir.x, 0.0, dir.z)
	flat = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD
	return (flat * 0.72 + Vector3.UP * 0.69 + Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2))).normalized()


func _center() -> Vector3:
	return global_position + Vector3(0.0, radius * float(look.mid), 0.0)


func _hit_fx(dir: Vector3, power: float) -> void:
	_punch = 1.0
	var n := _surface_dir(dir)
	var at := _center() + n * radius
	var cols: Array = kinds[pkind].cols
	var parent := _fx_parent()
	if parent != null:
		var k := JunkLook._fx_k()
		for i in maxi(int(round(5 * BITS_MORE * k)), 3):
			var d := JunkLook.Debris.take(parent)
			d.origin = Vector3(at.x, 0.0, at.z)
			d.reach = 2.4
			d.mesh_node.mesh = _bit_mesh(i)
			d.mesh_node.material_override = JunkLook._flat(cols[i % 3])
			d.global_position = at
			var out := Vector3(n.x, 0.0, n.z).normalized() if Vector2(n.x, n.z).length() > 0.01 else Vector3.FORWARD
			d.vel = (out * randf_range(2.5, 4.5) + Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))) + Vector3.UP * randf_range(2.5, 4.5)
			d.mesh_node.scale = Vector3.ONE * randf_range(2.2, 3.6) * BITS_SIZE
			d.mesh_node.scale *= _bit_scale()
			d.spin = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
			d.thud = i == 0
			d.life = randf_range(0.6, 0.9)
		Fx.smoke(parent, at)
	Audio.play_sfx(sfx_base() + "_hit", at)
	if game.get("camera") != null:
		game.camera.shake(minf(0.2, 0.08 + 0.03 * power))


func sfx_base() -> String:
	return str(look.get("sfx", "planet_" + pkind))


static func _matte(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
		if m:
			m.metallic = 0.0
			m.roughness = ArtLook.ROUGHNESS
			m.metallic_specular = ArtLook.SPECULAR
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
			m.emission_enabled = false
			m.albedo_color = Color.WHITE


func _fx_parent() -> Node:
	var root: Node = game.get("fx_root") if game != null else null
	return root if root != null and is_instance_valid(root) else get_parent()


func _burst() -> void:
	popped = true
	var at := global_position
	at.y = 0.0
	var mid := _center()
	var parent := _fx_parent()
	var cols: Array = kinds[pkind].cols
	if parent != null:
		var k := JunkLook._fx_k()
		for i in maxi(int(round(30 * BITS_MORE * k)), 17):
			var d := JunkLook.Debris.take(parent)
			d.origin = at
			d.reach = radius + randf_range(1.0, 3.5)
			d.mesh_node.mesh = _bit_mesh(i)
			d.mesh_node.material_override = JunkLook._flat(cols[i % 3] if i % 4 else (cols[0] as Color).lightened(0.15))
			var a := randf() * TAU
			var out := Vector3(cos(a), 0.0, sin(a))
			d.global_position = mid + out * radius * randf_range(0.2, 0.7) + Vector3.UP * randf_range(-0.3, 0.6) * radius
			d.vel = out * randf_range(4.0, 8.0) + Vector3.UP * randf_range(3.0, 7.0)
			d.mesh_node.scale = Vector3.ONE * randf_range(5.0, 10.0) * BITS_SIZE
			d.mesh_node.scale *= _bit_scale()
			d.spin = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
			d.thud = i < 4
			d.bounce = 0.4
			d.life = randf_range(0.9, 1.3)
		Fx.pop(parent, mid, 4.0)
		Fx.smoke(parent, mid)
		Fx.spark(parent, mid + Vector3.UP * 0.5)
		_shock_ring(parent, at, radius + BLAST_R)
	Audio.play_sfx(sfx_base() + "_break", at)
	if game.get("camera") != null:
		game.camera.shake(0.42)
	if game.has_method("hitstop"):
		game.hitstop(0.08)
	if game.has_method("on_junk_broken"):
		game.on_junk_broken(kind, category)
	if game.has_method("on_big_broken"):
		game.on_big_broken(set_id)
	_blast(at)
	var melee: Node = game.get("melee")
	if melee != null:
		melee.stats.broken = int(melee.stats.get("broken", 0)) + 1
		melee.stats["planets"] = int(melee.stats.get("planets", 0)) + 1
		melee.chain(at, radius + 2.0, JUNK_POWER)
	_shower(at)
	var dir: Node = game.get("planets")
	if dir != null and dir.has_method("on_broken"):
		dir.on_broken(self)
	set_process(false)
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3.ONE * radius * 1.18, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_callback(queue_free)
	if parent != null:
		_flash(parent, mid)


func _blast(at: Vector3) -> void:
	var src = game.get("dmg_src")
	if src != null:
		game.dmg_src = ""
	for e in game.enemies_in(at, radius + BLAST_R):
		if e.get("dead"):
			continue
		var away: Vector3 = e.global_position - at
		away.y = 0.0
		var d := away.normalized() if away.length_squared() > 0.0001 else Vector3.FORWARD
		var boss: bool = e.type.mid_boss or e.type.behavior == EnemyType.Behavior.BOSS
		e.take_damage(minf(BLAST_DMG, BOSS_CAP) if boss else BLAST_DMG, d, 0.0 if boss else BLAST_PUSH)
	if src != null:
		game.dmg_src = src


func _shower(at: Vector3) -> void:
	var mats: Vector2i = (look.get("materials", BT_MATERIALS) as Vector2i) if game.get("big_targets_on") else MATERIALS
	var n: int = mats.y if radius >= (R_MIN + R_MAX) * 0.5 else mats.x
	var got := pick_materials(game, pkind, n, kinds)
	var to_p: Vector3 = game.player_position() - at
	to_p.y = 0.0
	var toward := to_p.normalized() if to_p.length_squared() > 0.01 else Vector3.FORWARD
	for i in got.size():
		var a := TAU * float(i) / float(got.size())
		var off := Vector3(cos(a), 0.0, sin(a)) * radius * 0.5 + toward * radius * 0.4
		var d: Node3D = (load("res://scripts/game/material_drop.gd") as GDScript).spawn(game, str(got[i]), at + Vector3(0.0, 0.6, 0.0) + off)
		d.set("pull_any", true)
	if game.has_method("_spawn_pearl"):
		var count := PEARLS
		var value := 1
		if game.get("big_targets_on"):
			var left := maxi(_bt_pearls() - _paid, BT_PILE_PEARLS)
			count = BT_PILE_PEARLS
			value = maxi(roundi(float(left) / count), 1)
		for i in count:
			var a := randf() * TAU
			game._spawn_pearl(at + Vector3(cos(a), 0.0, sin(a)) * radius * randf_range(0.3, 0.8) + Vector3.UP * 0.35, value)
		if game.has_method("pull_pearls_in"):
			game.pull_pearls_in(at, radius + 2.0)


static func pick_materials(g: Node, k: String, n: int, sk: Dictionary = KINDS) -> Array:
	var cats: Array = sk[k].cats
	if cats.is_empty():
		var melee: Node = g.get("melee")
		var any := []
		for i in n:
			any.append(melee.pick_kind() if melee != null else "bowling_ball")
		return any
	var pool: Array = Shop.material_pool().filter(func(m): return JunkKinds.has(m) and cats.has(JunkKinds.category(m)))
	var out := []
	var bag: Dictionary = g.crafting.bag if g.get("crafting") != null else {}
	var open: Array = g.crafting.open_recipes if g.get("crafting") != null else []
	for i in n:
		if pool.is_empty():
			var melee: Node = g.get("melee")
			out.append(melee.pick_kind() if melee != null else "bowling_ball")
			continue
		var want := Recipes.random_material(bag, open)
		out.append(want if pool.has(want) and randf() < 0.5 else str(pool.pick_random()))
	return out


static func has_pool(k: String, sk: Dictionary = KINDS) -> bool:
	var cats: Array = sk[k].cats
	if cats.is_empty():
		return true
	return not Shop.material_pool().filter(func(m): return JunkKinds.has(m) and cats.has(JunkKinds.category(m))).is_empty()


static func set_kinds(set_id: String) -> Dictionary:
	var st: Dictionary = SETS.get(set_id, SETS.planets)
	if st.has("kinds"):
		return st.kinds
	var out := {}
	for v in st.variants:
		out[str(v)] = {"cats": st.cats, "cols": st.cols}
	return out


func _bit_mesh(i: int) -> Mesh:
	match str(look.bits):
		"shell":
			return JunkLook._gear_mesh() if i % 3 else JunkLook._chip_mesh()
		"plank":
			return JunkLook._streak_mesh() if i % 2 else JunkLook._bolt_mesh()
	return JunkLook._lump_mesh()


func _bt_pearls() -> int:
	return int(look.get("pearls", BT_PEARLS))


func _bit_scale() -> float:
	return 0.45 if str(look.bits) == "plank" else 1.0


func _flash(parent: Node, mid: Vector3) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 5
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.98, 0.9, 0.85)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = mid
	mi.scale = Vector3.ONE * radius * 1.05
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * radius * 1.9, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.28).set_delay(0.06)
	tw.chain().tween_callback(mi.queue_free)


func _shock_ring(parent: Node, at: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 4
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.95, 0.75, 0.8)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = Vector3(at.x, 0.2, at.z)
	mi.scale = Vector3(0.4, 0.12, 0.4) * r
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(1.0, 0.12, 1.0) * r, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(mi.queue_free)
