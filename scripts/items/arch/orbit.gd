extends "res://scripts/items/arch/arch_weapon.gd"

var _bodies: Array[Node3D] = []
var _wires: Array[MeshInstance3D] = []
var _wire_mat: StandardMaterial3D
var _orbit := 0.0
var _zap_next := 0.0


func _arch_ready() -> void:
	_on_level()
	if p("style", "") == "fence" and game:
		_crackle(global_position)


func _on_level() -> void:
	if game == null:
		return
	while _bodies.size() < int(s("count")):
		var b := own(prop(p("proj", "self"), float(p("proj_size", 0.4)))) as Node3D
		_bodies.append(b)
	if p("style", "") == "fence":
		while _wires.size() < _bodies.size():
			_wires.append(own(_wire()) as MeshInstance3D)


func _wire() -> MeshInstance3D:
	if _wire_mat == null:
		_wire_mat = StandardMaterial3D.new()
		_wire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_wire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_wire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_wire_mat.albedo_color = Color(1.0, 0.93, 0.35, 0.85)
	var mi := MeshInstance3D.new()
	mi.mesh = Fx.curved_ribbon_mesh(1.0, 1.0, 3.0, 0.22, 16)
	mi.material_override = _wire_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.fx_root.add_child(mi)
	return mi


func _fire() -> bool:
	return true


func _arch_tick(delta: float) -> void:
	_orbit += delta * float(p("speed", 2.6))
	var q := me()
	var n := _bodies.size()
	var r := s("radius")
	var push := float(p("push", 4.0))
	var spots: Array[Vector3] = []
	for i in n:
		var a := _orbit + i * TAU / n
		var b := _bodies[i]
		var at := q + Vector3(cos(a) * r, sin(_t * 3.0 + i) * 0.1, sin(a) * r)
		spots.append(at)
		if game.arena:
			at.y = maxf(at.y, game.arena.obstacle_height_at(at, 0.2) + 0.3)
		b.global_position = at
		if p("flat", false):
			b.rotation.y += delta * 2.0
		else:
			b.rotation += Vector3(2.0, 3.0, 1.0) * delta
		for e in game.enemies_in(at, float(p("hit_r", 0.55))):
			if touched_lately(e, s("cooldown")):
				continue
			hit(e, s("damage"), flat_away(q, e), push)
			if push > 10.0:
				Fx.squeak_pop(game.fx_root, at, 0.8)
				fire_sfx(at)
			else:
				Fx.spark(game.fx_root, at)
				if p("style", "") == "fence":
					_crackle(at)
	if p("style", "") == "fence":
		_fence(spots, q, push)


func _fence(spots: Array[Vector3], q: Vector3, push: float) -> void:
	var n := spots.size()
	var w := float(p("fence_w", 0.3))
	_wire_mat.albedo_color.a = 0.55 + 0.4 * absf(sin(_t * 23.0))
	for i in n:
		var a: Vector3 = spots[i]
		var b: Vector3 = spots[(i + 1) % n]
		var mi := _wires[i]
		mi.visible = true
		mi.global_position = a
		var f := b - a
		mi.rotation = Vector3(0.0, atan2(-f.x, -f.z), 0.0)
		mi.scale = Vector3((0.14 + 0.06 * absf(sin(_t * 31.0 + i))) * (1.0 if i % 2 == 0 else -1.0), 1.0, maxf(f.length(), 0.01))
		for e in along(a, b, w):
			if touched_lately(e, s("cooldown")):
				continue
			hit(e, s("damage"), flat_away(q, e), push)
			Fx.spark(game.fx_root, e.global_position + Vector3.UP * 0.4)
			_crackle(e.global_position)
	for i in range(n, _wires.size()):
		_wires[i].visible = false


func _sounding() -> bool:
	if p("style", "") == "fence":
		return false
	return super()


func _crackle(at: Vector3) -> void:
	if _t < _zap_next:
		return
	_zap_next = _t + randf_range(2.5, 4.5)
	sfx("elem_electric", at)


func _zap_sfx(at: Vector3) -> void:
	if p("style", "") == "fence":
		_crackle(at)
	else:
		super(at)
