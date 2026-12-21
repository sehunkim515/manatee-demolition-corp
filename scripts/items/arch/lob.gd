extends "res://scripts/items/arch/arch_weapon.gd"

const Pack := preload("res://scripts/items/arch/pack.gd")

var _flying: Array = []


func _fire() -> bool:
	var reach := float(p("range", 11.0))
	var first := target(reach)
	if first == null:
		return false
	var near: Array = game.enemies_in(me(), reach)
	var spots: Array[Vector3] = []
	for k in int(s("count")):
		var e: Node3D = first if k == 0 or near.is_empty() else near.pick_random()
		if p("aim", "") == "pack":
			e = _pack_spot(reach, spots)
			if e == null:
				e = first
		var b: Vector3 = e.global_position
		b.y = 0.3
		spots.append(b)
		var a := me()
		if p("drop", false):
			a = b + Vector3(randf_range(-0.6, 0.6), float(p("height", 9.0)), randf_range(-0.6, 0.6))
		var n := own(prop(p("proj", "bowling_ball"), float(p("proj_size", 0.5)))) as Node3D
		n.global_position = a
		var f := {"n": n, "a": a, "b": b, "t": -k * 0.12, "k": 0, "h": float(p("height", 3.5)),
			"fl": float(p("flight", 0.7))}
		if p("aim", "") == "pack":
			f.shadow = own(_shadow(b))
		_flying.append(f)
	fire_sfx()
	return true


func _pack_spot(reach: float, taken: Array[Vector3]) -> Node3D:
	var r := s("radius")
	var e := Pack.densest(game, me(), reach, r)
	if e == null:
		return null
	for t in taken:
		if Vector3(t.x, 0, t.z).distance_to(Vector3(e.global_position.x, 0, e.global_position.z)) < r:
			var others: Array = game.enemies_in(me(), reach).filter(func(o: Node3D) -> bool:
				return Vector3(t.x, 0, t.z).distance_to(Vector3(o.global_position.x, 0, o.global_position.z)) >= r)
			return others.pick_random() if not others.is_empty() else e
	return e


func _shadow(at: Vector3) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 24
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.05, 0.08, 0.2, 0.35)
	cm.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	game.fx_root.add_child(mi)
	mi.global_position = Vector3(at.x, 0.12, at.z)
	mi.scale = Vector3.ONE * 0.3
	return mi


func _arch_tick(delta: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		var f: Dictionary = _flying[i]
		f.t += delta / float(f.fl)
		var n: Node3D = f.n
		var sh: Node3D = f.get("shadow")
		if sh and is_instance_valid(sh):
			var r := s("radius")
			sh.scale = Vector3(r, 1.0, r) * clampf(0.3 + maxf(f.t, 0.0) * 0.7, 0.3, 1.0)
		if f.t < 0.0:
			continue
		if p("drop", false):
			n.global_position = (f.a as Vector3).lerp(f.b, f.t * f.t)
		else:
			n.global_position = arc(f.a, f.b, minf(f.t, 1.0), float(f.h))
		n.rotation += Vector3(5.0, 3.0, 0.0) * delta
		if f.t < 1.0:
			continue
		var k := int(f.k)
		_land(f.b, pow(float(p("hop_dmg", 0.6)), k), pow(0.85, k))
		if sh:
			free_owned(sh)
		var way: Vector3 = (f.b as Vector3) - (f.a as Vector3)
		way.y = 0.0
		way = way.normalized() if way.length() > 0.05 else _face
		if k < int(p("bounces", 0)):
			var nb: Vector3 = (f.b as Vector3) + way * float(p("hop_len", 2.6))
			if game.arena:
				nb = game.arena.confine(nb, 0.4)
			nb.y = 0.3
			f.a = f.b
			f.b = nb
			f.t = 0.0
			f.k = k + 1
			f.h = float(f.h) * 0.6
			f.fl = 0.32
			continue
		free_owned(n)
		_flying.remove_at(i)
		if p("roll_len", 0.0) > 0.0:
			_roll(f.b, way)


func _roll(from: Vector3, way: Vector3) -> void:
	var spd := float(p("roll_speed", 9.0))
	var m := prop(p("proj", "bowling_ball"), float(p("proj_size", 0.5)))
	shot(m, Vector3(from.x, 0.45, from.z), way * spd, 0.7, {"life": float(p("roll_len", 5.0)) / spd,
		"pierce": 999, "push": 7.0, "dmg": s("damage") * float(p("roll_dmg", 0.5)), "steer": _rolling})


func _rolling(d: Dictionary, delta: float) -> void:
	var v: Vector3 = d.vel
	(d.n as Node3D).rotate_object_local(Vector3.RIGHT, -v.length() * delta / 0.5)


func _arch_retire() -> void:
	_flying.clear()


func _land(at: Vector3, mult := 1.0, rmult := 1.0) -> void:
	var r := s("radius") * rmult
	match p("burst", "pop"):
		"foam":
			Fx.foam(game.fx_root, at, r)
		"squeak":
			Fx.squeak_pop(game.fx_root, at, r)
		_:
			Fx.pop(game.fx_root, at, r * 0.5)
			Fx.smoke(game.fx_root, at)
	ring_fx(at, r, Color(1, 1, 1, 0.6))
	var hits := blast(at, r, s("damage") * mult, 8.0)
	game.camera.shake(0.1 + 0.02 * r)
	if mult < 1.0:
		sfx("weapon_%s_fire" % id, at)
	var chain := int(p("chain", 0))
	if chain > 0 and hits > 0:
		var src := at + Vector3.UP * 0.4
		var n := 0
		for e in game.enemies_in(at, r + 4.0):
			if e.dead:
				continue
			Fx.zap(game.fx_root, src, e.global_position + Vector3.UP * 0.3)
			hit(e, s("damage") * 0.5, Vector3.ZERO, 0.0)
			n += 1
			if n >= chain:
				break
