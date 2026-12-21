extends "res://scripts/items/float_item.gd"

const SHOT_Y := 0.9
const RETRY := 0.25
const PROP_SCALE := 2.2

var _cool := 0.6
var _face := Vector3.FORWARD
var _shots: Array = []
var _owned: Array = []
var _last_hit := {}


func p(key: String, default: Variant = null) -> Variant:
	return ItemCatalog.ITEMS[id].get("arch", {}).get(key, default)


func _ready_item() -> void:
	element = p("element", "")
	_arch_ready()


func tint(default := "#ffffffaa") -> Color:
	return Color(p("color", default))


func element_sparks(at: Vector3) -> void:
	match element:
		"fire":
			Fx.ember(game.fx_root, at)
		"ice":
			Fx.ice_chips(game.fx_root, at)


func go_off() -> void:
	_cool = 0.0


func _tick(delta: float) -> void:
	var v: Vector3 = game.player.velocity
	v.y = 0.0
	if v.length() > 0.5:
		_face = v.normalized()
	_move_shots(delta)
	_arch_tick(delta)
	if p("loop", false):
		loop_sfx("weapon_%s_loop" % id, _sounding(), _loop_at())
	_cool -= delta
	if _cool <= 0.0:
		_cool = s("cooldown") if _fire() else RETRY


func _retire() -> void:
	for d in _shots:
		if is_instance_valid(d.n):
			d.n.queue_free()
	_shots.clear()
	for n in _owned:
		if is_instance_valid(n):
			n.queue_free()
	_owned.clear()
	_arch_retire()


func _arch_ready() -> void:
	pass


func _arch_tick(_delta: float) -> void:
	pass


func _arch_retire() -> void:
	pass


func _fire() -> bool:
	return false


func me() -> Vector3:
	var q: Vector3 = game.player_position()
	return Vector3(q.x, SHOT_Y, q.z)


func target(reach: float) -> Node3D:
	var from := me()
	if p("aim", "") == "strongest":
		var best: Node3D = null
		for e in game.enemies_in(from, reach):
			if best == null or e.hp > best.hp:
				best = e
		return best
	return game.nearest_enemy(from, reach, func(at: Vector3) -> bool:
		return game.arena == null or not game.arena.blocks_segment(from, at, 0.1))


func dir_to(e: Node3D) -> Vector3:
	if e == null:
		return _face
	var d: Vector3 = e.global_position - me()
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else _face


func flat_away(from: Vector3, e: Node3D) -> Vector3:
	var d: Vector3 = e.global_position - from
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else _face


func fire_sfx(at: Variant = null) -> void:
	_fired_t = _t
	if not p("loop", false):
		sfx("weapon_%s_fire" % id, at)


var _fired_t := -100.0

func _sounding() -> bool:
	return _t - _fired_t < 0.6 or not _shots.is_empty() or not _owned.is_empty()


func _loop_at() -> Node3D:
	return self


func hit(e: Node3D, dmg: float, dir: Vector3, push: float) -> void:
	if e == null or not is_instance_valid(e) or e.dead:
		return
	if randf() < float(p("crit", 0.0)):
		dmg *= float(p("crit_mult", 4.0))
		Fx.twinkle(game.fx_root, e.global_position + Vector3.UP * 0.6)
		game.camera.shake(0.08)
	strike(e, dmg, dir, push)
	if e.dead:
		sfx("weapon_%s_kill" % id, e.global_position)


func blast(at: Vector3, r: float, dmg: float, push: float) -> int:
	var n := 0
	for e in game.enemies_in(at, r):
		hit(e, dmg, flat_away(at, e), push)
		n += 1
	return n


func touched_lately(e: Node3D, every: float) -> bool:
	var now := _t
	var key: int = e.get_instance_id()
	if now - float(_last_hit.get(key, -100.0)) < every:
		return true
	_last_hit[key] = now
	if _last_hit.size() > 300:
		_last_hit.clear()
	return false


func prop(name: String, size: float) -> Node3D:
	var n: Node3D
	if name == "self":
		n = ItemCatalog.model(id)
	elif name.begins_with("box:"):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 0.25, 1.0)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(name.trim_prefix("box:"))
		m.roughness = 0.9
		bm.material = m
		mi.mesh = bm
		n = Node3D.new()
		n.add_child(mi)
	else:
		n = ItemCatalog.prop(name)
	n.scale = Vector3.ONE * size * PROP_SCALE
	game.fx_root.add_child(n)
	return n


func own(n: Node) -> Node:
	_owned.append(n)
	return n


func free_owned(n: Node) -> void:
	_owned.erase(n)
	if is_instance_valid(n):
		n.queue_free()


func shot(n: Node3D, from: Vector3, vel: Vector3, r: float, opts := {}) -> Dictionary:
	var d := {"n": n, "pos": from, "vel": vel, "r": r, "life": float(opts.get("life", 1.5)),
		"pierce": int(opts.get("pierce", 0)), "dmg": float(opts.get("dmg", s("damage"))),
		"push": float(opts.get("push", 4.0)), "spin": float(opts.get("spin", 0.0)),
		"bounce": bool(opts.get("bounce", false)), "hit": {}, "on_hit": opts.get("on_hit", Callable()),
		"on_end": opts.get("on_end", Callable()), "steer": opts.get("steer", Callable()), "t": 0.0}
	n.global_position = from
	_face_along(n, vel)
	_shots.append(d)
	return d


func _move_shots(delta: float) -> void:
	for i in range(_shots.size() - 1, -1, -1):
		var d: Dictionary = _shots[i]
		var n: Node3D = d.n
		if not is_instance_valid(n):
			_shots.remove_at(i)
			continue
		d.t += delta
		d.life -= delta
		if (d.steer as Callable).is_valid():
			d.steer.call(d, delta)
		var a: Vector3 = d.pos
		var b: Vector3 = a + (d.vel as Vector3) * delta
		var stop: bool = d.life <= 0.0
		if game.arena and not stop:
			var h: Dictionary = game.arena.segment_hit(a, b, d.r * 0.5)
			if not h.is_empty():
				if d.bounce:
					var v: Vector3 = d.vel
					d.vel = v - 2.0 * v.dot(h.normal) * h.normal
					b = h.pos + (h.normal as Vector3) * 0.05
				else:
					b = h.pos
					stop = true
			var c: Vector3 = game.arena.confine(b, d.r * 0.5)
			if not c.is_equal_approx(b) and d.bounce:
				var v2: Vector3 = d.vel
				if absf(c.x - b.x) > 0.001:
					v2.x = -v2.x
				if absf(c.z - b.z) > 0.001:
					v2.z = -v2.z
				d.vel = v2
				b = c
		d.pos = b
		n.global_position = b
		if d.spin != 0.0:
			n.rotate_y(float(d.spin) * delta)
		elif (d.vel as Vector3).length() > 0.1:
			_face_along(n, d.vel)
		for e in game.enemies_in(b, d.r):
			var key: int = e.get_instance_id()
			if d.hit.has(key):
				continue
			d.hit[key] = true
			if (d.on_hit as Callable).is_valid():
				d.on_hit.call(d, e)
			else:
				hit(e, d.dmg, (d.vel as Vector3).normalized(), d.push)
			d.pierce -= 1
			if d.pierce < 0:
				stop = true
				break
		if stop:
			if (d.on_end as Callable).is_valid():
				d.on_end.call(d)
			_shots.remove_at(i)
			n.queue_free()


func _face_along(n: Node3D, v: Vector3) -> void:
	var f := Vector3(v.x, 0.0, v.z)
	if f.length() > 0.01:
		n.rotation.y = atan2(-f.x, -f.z)


func bar(a: Vector3, b: Vector3, width: float, c: Color, life := 0.22) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var seg_len := maxf(a.distance_to(b), 0.01)
	var bm := Fx.curved_ribbon_mesh(width * 1.15, seg_len, 2.5, width * 0.20, 22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	mi.mesh = bm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.fx_root.add_child(mi)
	mi.global_position = Vector3(a.x, (a.y + b.y) * 0.5, a.z)
	var f := b - a
	mi.rotation.y = atan2(-f.x, -f.z)
	if life > 0.0:
		var tw := mi.create_tween().set_parallel()
		tw.tween_property(m, "albedo_color:a", 0.0, life)
		tw.tween_property(mi, "scale:x", 0.25, life)
		tw.chain().tween_callback(mi.queue_free)
	return mi


func ring_fx(at: Vector3, r: float, c: Color, time := 0.35) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 32
	t.ring_segments = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	t.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = t
	game.fx_root.add_child(mi)
	mi.global_position = Vector3(at.x, 0.25, at.z)
	mi.scale = Vector3(r * 0.2, 0.1, r * 0.2)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(r, 0.1, r), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, time * 1.2)
	tw.chain().tween_callback(mi.queue_free)


func fan_fx(at: Vector3, dir: Vector3, r: float, half_deg: float, c: Color, time := 0.25) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	var a0 := -deg_to_rad(half_deg)
	var step := deg_to_rad(half_deg) * 2.0 / n
	for i in n:
		var a := a0 + step * i
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(sin(a + step), 0, -cos(a + step)) * r)
		st.add_vertex(Vector3(sin(a), 0, -cos(a)) * r)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	game.fx_root.add_child(mi)
	mi.global_position = Vector3(at.x, 0.3, at.z)
	mi.rotation.y = atan2(-dir.x, -dir.z)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, time)
	tw.tween_callback(mi.queue_free)


func in_fan(e: Node3D, at: Vector3, dir: Vector3, r: float, half_deg: float) -> bool:
	var d: Vector3 = e.global_position - at
	d.y = 0.0
	if d.length() > r + e.type.radius:
		return false
	if d.length() < 0.6:
		return true
	return rad_to_deg(dir.angle_to(d.normalized())) <= half_deg


func along(a: Vector3, b: Vector3, w: float) -> Array:
	var out := []
	var mid := (a + b) * 0.5
	var half := a.distance_to(b) * 0.5
	var seg := b - a
	seg.y = 0.0
	for e in game.enemies_in(mid, half + w):
		var q: Vector3 = e.global_position - a
		q.y = 0.0
		var t := clampf(q.dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
		var closest := seg * t
		if (q - closest).length() <= w + e.type.radius:
			out.append(e)
	return out
