class_name Fx
extends RefCounted

static var _pearl: Mesh
static var _gold: Mesh
static var _bullet: Mesh
static var _bubble: Mesh
static var _spark: Mesh
static var _ting: Mesh
static var _puff: Mesh
static var _muzzle: Mesh
static var _star: Mesh
static var _foam: Mesh
static var _ring: Mesh
static var _pop_ring: Mesh
static var _pop_petals: Mesh
static var _pop_star: Mesh
static var _swim_arc: Mesh
static var _swim_bead: Mesh
static var _swim_stardust: Mesh
const POOL_CAP := 24
static var _pools := {}
static var _shrink: Curve
static var _balls := {}
static var _unit: Mesh


static func pearl_mesh(gold: bool) -> Mesh:
	if _pearl == null:
		_pearl = _ico(0.2, _lit(Color(1.0, 0.95, 0.98), Color(1.0, 0.78, 0.92), 1.8))
		_gold = _ico(0.28, _lit(Color(1.0, 0.80, 0.25), Color(1.0, 0.70, 0.15), 1.6))
	return _gold if gold else _pearl


static func bullet_mesh() -> Mesh:
	if _bullet == null:
		var c := CapsuleMesh.new()
		c.radius = 0.13
		c.height = 0.6
		c.radial_segments = 6
		c.rings = 1
		c.material = _unlit(Color(1.0, 0.62, 0.12))
		_bullet = c
	return _bullet


static func pop(parent: Node, pos: Vector3, size: float) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if _bubble == null:
		_bubble = _ico(0.07, _unlit(Color(0.84, 0.97, 1.0, 0.88)))
	if _pop_star == null:
		_pop_star = _star_burst_mesh(0.055, _unlit(Color(0.96, 0.99, 1.0, 0.94)))
	if _pop_ring == null:
		_pop_ring = _pop_ring_mesh()
	if _pop_petals == null:
		_pop_petals = _pop_petals_mesh()
	var sz := clampf(snappedf(size, 0.5), 0.5, 4.0)
	var s := maxf(size, 0.35)
	var p := _burst(parent, pos, _bubble, int(8 + 6 * sz), 0.65, 1.6 * sz, 3.4 * sz, "pop_b%.1f" % sz)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.24 * s
	p.direction = Vector3.UP
	p.gravity = Vector3(0, 2.6, 0)
	p.damping_max = 4.0
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.35 * sqrt(sz)

	var p2 := _burst(parent, pos, _pop_star, int(5 + 3 * sz), 0.30, 2.4 * sz, 4.6 * sz, "pop_s%.1f" % sz)
	p2.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p2.emission_sphere_radius = 0.18 * s
	p2.flatness = 0.55
	p2.damping_min = 4.0
	p2.damping_max = 6.0
	p2.scale_amount_min = 0.65
	p2.scale_amount_max = 1.25 * sqrt(sz)

	var rm := _ball(parent, _pop_ring, Color(0.88, 0.99, 1.0, 0.88))
	var rmat := rm.material_override as StandardMaterial3D
	rm.global_position = pos
	rm.rotation = Vector3(0.0, randf() * TAU, 0.0)
	rm.scale = Vector3(0.28, 0.60, 0.28) * s
	var tw := rm.create_tween().set_parallel()
	tw.tween_property(rm, "scale", Vector3(1.28, 1.0, 1.28) * s, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(rm.hide)

	if size >= 1.4:
		var pm := _ball(parent, _pop_petals, Color(0.56, 0.92, 1.0, 0.72))
		var pmat := pm.material_override as StandardMaterial3D
		pm.global_position = Vector3(pos.x, maxf(pos.y * 0.55, 0.16), pos.z)
		pm.rotation = Vector3(0.0, randf() * TAU, 0.0)
		pm.scale = Vector3(0.32, 0.45, 0.32) * s
		var tw2 := pm.create_tween().set_parallel()
		tw2.tween_property(pm, "scale", Vector3(1.18, 0.88, 1.18) * s, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw2.tween_property(pm, "rotation:y", pm.rotation.y + 0.35, 0.28)
		tw2.tween_property(pmat, "albedo_color:a", 0.0, 0.28)
		tw2.chain().tween_callback(pm.hide)


static func swim_ripple(parent: Node, pos: Vector3, dir: Vector3, is_space := false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if _swim_arc == null:
		_swim_arc = _swim_arc_mesh()
	var fd := Vector3(dir.x, 0.0, dir.z)
	fd = fd.normalized() if fd.length_squared() > 0.0001 else Vector3.FORWARD

	var arc_col := Color(0.68, 0.94, 1.0, 0.30) if is_space else Color(0.86, 0.98, 1.0, 0.36)
	var m := _ball(parent, _swim_arc, arc_col)
	var mat := m.material_override as StandardMaterial3D
	m.global_position = Vector3(pos.x, 0.12, pos.z) - fd * 0.25
	m.rotation = Vector3(0.0, atan2(-fd.x, -fd.z), 0.0)
	m.scale = Vector3(0.55, 1.0, 0.55)
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(1.42, 1.0, 1.42), 0.40).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.40)
	tw.chain().tween_callback(m.hide)

	if is_space:
		if _swim_stardust == null:
			_swim_stardust = _star_burst_mesh(0.044, _unlit(Color(0.80, 0.97, 1.0, 0.85)))
		var p := _burst(parent, Vector3(pos.x, 0.24, pos.z) - fd * 0.45, _swim_stardust, 2, 0.40, 0.25, 0.65, "swim_space")
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.24
		p.direction = Vector3.UP
		p.spread = 60.0
		p.gravity = Vector3(0, 0.7, 0)
		p.scale_amount_min = 0.55
		p.scale_amount_max = 1.05
	else:
		if _swim_bead == null:
			_swim_bead = _ico(0.042, _unlit(Color(0.92, 0.99, 1.0, 0.72)))
		var p := _burst(parent, Vector3(pos.x, 0.16, pos.z) - fd * 0.45, _swim_bead, 2, 0.36, 0.22, 0.58, "swim_foam")
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.22
		p.direction = Vector3.UP
		p.spread = 48.0
		p.gravity = Vector3(0, 1.6, 0)
		p.scale_amount_min = 0.60
		p.scale_amount_max = 1.10


static func pooled(parent: Node, mesh: Mesh, tint := Color(0, 0, 0, 0)) -> MeshInstance3D:
	return _ball(parent, mesh, tint)


static func _ball(parent: Node, mesh: Mesh, tint := Color(0, 0, 0, 0)) -> MeshInstance3D:
	var key := mesh.get_instance_id()
	var pool: Array = _balls.get(key, [])
	_balls[key] = pool
	var m: MeshInstance3D = null
	for i in range(pool.size() - 1, -1, -1):
		var f = pool[i]
		if not is_instance_valid(f) or not f.is_inside_tree():
			pool.remove_at(i)
		elif not f.visible:
			m = f
			break
	if m == null:
		m = MeshInstance3D.new()
		m.mesh = mesh
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(m)
		pool.append(m)
	if tint.a > 0.0:
		if m.material_override == null:
			m.material_override = _unlit(tint)
		(m.material_override as StandardMaterial3D).albedo_color = tint
	m.visible = true
	return m


static func spark(parent: Node, pos: Vector3) -> void:
	if _spark == null:
		_spark = _ico(0.12, _unlit(Color(1.0, 0.8, 0.35)))
	var p := _burst(parent, pos, _spark, 8, 0.25, 4.0, 7.0)
	p.damping_min = 0.0
	p.damping_max = 0.0


static func ting(parent: Node, pos: Vector3) -> void:
	if _ting == null:
		_ting = _ico(0.09, _unlit(Color(0.82, 0.84, 0.86)))
	var p := _burst(parent, pos, _ting, 5, 0.18, 4.0, 7.0)
	p.damping_min = 0.0
	p.damping_max = 0.0


static func smoke(parent: Node, pos: Vector3) -> void:
	if _puff == null:
		_puff = _ico(0.12, _unlit(Color(0.78, 0.80, 0.80, 0.75)))
	var p := _burst(parent, pos, _puff, 7, 0.7, 0.4, 1.2)
	p.gravity = Vector3(0, 1.2, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.6


static func muzzle_flash(parent: Node, pos: Vector3) -> void:
	if _muzzle == null:
		_muzzle = _ico(0.26, _unlit(Color(1.0, 0.88, 0.4, 0.9)))
	var m := _ball(parent, _muzzle)
	m.global_position = pos
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * 0.2, 0.07).from(Vector3.ONE * 1.2)
	tw.tween_callback(m.hide)


static func twinkle(parent: Node, pos: Vector3) -> void:
	if _star == null:
		_star = _ico(0.06, _unlit(Color(1.0, 0.92, 0.97)))
	var p := _burst(parent, pos, _star, 5, 0.35, 1.2, 2.2)
	p.gravity = Vector3(0, 1.5, 0)


static func foam(parent: Node, pos: Vector3, radius: float) -> void:
	if _foam == null:
		_foam = _ico(0.09, _unlit(Color(1.0, 0.97, 0.94, 0.9)))
	var p := _burst(parent, pos, _foam, int(14 + radius * 6), 0.7, radius * 1.4, radius * 2.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.gravity = Vector3(0, 2.0, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.0
	_swell(parent, pos, radius, Color(1.0, 0.98, 0.95, 0.55), 0.28)


static func squeak_pop(parent: Node, pos: Vector3, radius: float) -> void:
	if _ring == null:
		_ring = _ico(0.1, _unlit(Color(1.0, 0.85, 0.2)))
	var p := _burst(parent, pos, _ring, 16, 0.5, radius * 2.0, radius * 3.0)
	p.direction = Vector3.RIGHT
	p.spread = 180.0
	p.flatness = 0.85
	_swell(parent, pos, radius, Color(1.0, 0.95, 0.6, 0.5), 0.22)


static func net_sweep(parent: Node, pos: Vector3, radius: float) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.94
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 4
	var m := MeshInstance3D.new()
	m.mesh = t
	var mat := _unlit(Color(0.85, 0.66, 0.38, 0.0))
	m.material_override = mat
	parent.add_child(m)
	m.global_position = pos + Vector3(0, -0.9, 0)
	m.scale = Vector3(radius, 0.05, radius)
	var tw := m.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.7, 0.15)
	tw.tween_property(m, "scale", Vector3(0.6, 0.05, 0.6), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.15)
	tw.tween_callback(m.queue_free)


static func _swell(parent: Node, pos: Vector3, radius: float, c: Color, time: float) -> void:
	if _unit == null:
		_unit = _ico(1.0, null)
	var m := _ball(parent, _unit, c)
	var mat := m.material_override as StandardMaterial3D
	m.global_position = pos
	m.scale = Vector3(0.3, 0.15, 0.3) * radius
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(1.0, 0.45, 1.0) * radius, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, time * 1.3)
	tw.chain().tween_callback(m.hide)


static var _ember: Mesh
static var _chip: Mesh
static var _bolt: Mesh
static var _st_fire: Mesh
static var _st_ice: Mesh
static var _st_electric: Mesh


static func fire_jump(parent: Node, a: Vector3, b: Vector3) -> void:
	for k in 4:
		var t := (k + 1) / 5.0
		var p := a.lerp(b, t) + Vector3.UP * (sin(t * PI) * 0.9)
		ember(parent, p)


static func ember(parent: Node, pos: Vector3) -> void:
	if _ember == null:
		_ember = _flame_cone_mesh(0.06, 0.16)
	var p := _burst(parent, pos, _ember, 2, 0.42, 0.35, 0.85)
	p.direction = Vector3.UP
	p.spread = 32.0
	p.gravity = Vector3(0, 2.4, 0)


static func ice_chips(parent: Node, pos: Vector3) -> void:
	if _chip == null:
		_chip = _shard_mesh(0.042, 0.14, _unlit(Color(0.78, 0.97, 1.0, 0.90)))
	_burst(parent, pos, _chip, 5, 0.34, 1.6, 3.0)


static func zap(parent: Node, a: Vector3, b: Vector3) -> void:
	if _bolt == null:
		_bolt = _zigzag_bolt_mesh(0.052, 0.08)
	var m := _ball(parent, _bolt)
	var d := b - a
	if d.length() < 0.05:
		m.hide()
		return
	m.global_position = a
	m.look_at(b, Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT)
	m.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	m.scale = Vector3(1.0, 1.0, d.length())
	var tw := m.create_tween()
	tw.tween_property(m, "scale:x", 1.55, 0.04)
	tw.tween_property(m, "scale:x", 0.25, 0.09)
	tw.tween_callback(m.hide)


static func status_fire_mesh() -> Mesh:
	if _st_fire == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 2:
			var ang := k * PI + 0.5
			var off := Vector3(cos(ang) * 0.20, 0.24 + k * 0.06, sin(ang) * 0.20)
			_add_prism(st, off, Vector3(0, 1, 0), Vector3(1, 0, 0), 0.085, 0.26, 4)
		st.set_material(_unlit(Color(1.0, 0.40, 0.08, 0.92)))
		var m := st.commit()
		var st2 := SurfaceTool.new()
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 2:
			var ang := k * PI + 0.5
			var off := Vector3(cos(ang) * 0.20, 0.25 + k * 0.06, sin(ang) * 0.20)
			_add_prism(st2, off, Vector3(0, 1, 0), Vector3(1, 0, 0), 0.048, 0.16, 4)
		st2.set_material(_unlit(Color(1.0, 0.92, 0.28, 0.96)))
		m = st2.commit(m)
		_st_fire = m
	return _st_fire


static func status_ice_mesh() -> Mesh:
	if _st_ice == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var dirs := [
			Vector3(0.45, 0.88, 0.20),
			Vector3(-0.42, 0.85, -0.25),
		]
		var bases := [
			Vector3(0.24, 0.08, 0.14),
			Vector3(-0.24, 0.08, -0.14),
		]
		for i in dirs.size():
			_add_crystal(st, bases[i], dirs[i].normalized(), 0.095, 0.34)
		st.set_material(_unlit(Color(0.62, 0.94, 1.0, 0.72)))
		var m := st.commit()
		var st2 := SurfaceTool.new()
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in dirs.size():
			var d: Vector3 = dirs[i].normalized()
			_add_prism(st2, bases[i] + d * 0.19, d, Vector3(0, 1, 0), 0.055, 0.16, 5)
		st2.set_material(_unlit(Color(0.95, 0.99, 1.0, 0.85)))
		m = st2.commit(m)
		_st_ice = m
	return _st_ice


static func status_electric_mesh() -> Mesh:
	if _st_electric == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var arc := [
			Vector3(-0.32, 0.28, -0.12),
			Vector3(-0.08, 0.48, 0.06),
			Vector3(0.10, 0.32, -0.08),
			Vector3(0.32, 0.46, 0.14),
		]
		for i in arc.size() - 1:
			_add_segment_box(st, arc[i], arc[i + 1], 0.036)
		st.set_material(_unlit(Color(1.0, 0.95, 0.28, 0.96)))
		var m := st.commit()
		var st2 := SurfaceTool.new()
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in arc.size() - 1:
			_add_segment_box(st2, arc[i] + Vector3.UP * 0.01, arc[i + 1] + Vector3.UP * 0.01, 0.018)
		st2.set_material(_unlit(Color(1.0, 1.0, 0.92, 1.0)))
		m = st2.commit(m)
		_st_electric = m
	return _st_electric


static func _flame_cone_mesh(r: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_prism(st, Vector3.ZERO, Vector3.UP, Vector3.RIGHT, r, h, 4)
	st.set_material(_unlit(Color(1.0, 0.42, 0.08, 0.95)))
	var m := st.commit()
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_prism(st2, Vector3.ZERO, Vector3.UP, Vector3.RIGHT, r * 0.58, h * 0.62, 4)
	st2.set_material(_unlit(Color(1.0, 0.92, 0.28, 0.98)))
	return st2.commit(m)


static func _shard_mesh(r: float, length: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_crystal(st, Vector3(0, -length * 0.4, 0), Vector3.UP, r, length)
	st.set_material(mat)
	return st.commit()


static func _zigzag_bolt_mesh(w: float, jag: float) -> ArrayMesh:
	var pts := [
		Vector3(0.0, 0.0, 0.0),
		Vector3(jag, jag * 0.4, -0.26),
		Vector3(-jag * 0.9, -jag * 0.3, -0.52),
		Vector3(jag * 0.8, jag * 0.25, -0.78),
		Vector3(0.0, 0.0, -1.0),
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		_add_segment_box(st, pts[i], pts[i + 1], w)
	st.set_material(_unlit(Color(1.0, 0.95, 0.28, 1.0)))
	var m := st.commit()
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		_add_segment_box(st2, pts[i], pts[i + 1], w * 0.46)
	st2.set_material(_unlit(Color(1.0, 1.0, 0.92, 1.0)))
	return st2.commit(m)


static func _add_prism(st: SurfaceTool, base: Vector3, dir: Vector3, ref: Vector3, r: float, h: float, sides: int) -> void:
	var u := dir.cross(ref)
	if u.length() < 0.01:
		u = dir.cross(Vector3.FORWARD)
	u = u.normalized()
	var v := dir.cross(u).normalized()
	var tip := base + dir * h
	for i in sides:
		var a0 := i * TAU / sides
		var a1 := (i + 1) * TAU / sides
		var p0 := base + (u * cos(a0) + v * sin(a0)) * r
		var p1 := base + (u * cos(a1) + v * sin(a1)) * r
		var n := (p0 - base + p1 - base).normalized()
		st.set_normal(n)
		st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(tip)


static func _add_crystal(st: SurfaceTool, base: Vector3, dir: Vector3, r: float, length: float) -> void:
	var u := dir.cross(Vector3.RIGHT)
	if u.length() < 0.01:
		u = dir.cross(Vector3.FORWARD)
	u = u.normalized()
	var v := dir.cross(u).normalized()
	var mid := base + dir * (length * 0.62)
	var tip := base + dir * length
	var sides := 5
	for i in sides:
		var a0 := i * TAU / sides
		var a1 := (i + 1) * TAU / sides
		var b0 := base + (u * cos(a0) + v * sin(a0)) * (r * 0.72)
		var b1 := base + (u * cos(a1) + v * sin(a1)) * (r * 0.72)
		var m0 := mid + (u * cos(a0) + v * sin(a0)) * r
		var m1 := mid + (u * cos(a1) + v * sin(a1)) * r
		var n := ((m0 + m1) * 0.5 - mid).normalized()
		st.set_normal(n)
		st.add_vertex(b0); st.add_vertex(b1); st.add_vertex(m1)
		st.add_vertex(b0); st.add_vertex(m1); st.add_vertex(m0)
		st.add_vertex(m0); st.add_vertex(m1); st.add_vertex(tip)


static func _add_octa(st: SurfaceTool, center: Vector3, r: float) -> void:
	var pts := [
		center + Vector3(0, r, 0), center + Vector3(0, -r, 0),
		center + Vector3(r, 0, 0), center + Vector3(-r, 0, 0),
		center + Vector3(0, 0, r), center + Vector3(0, 0, -r),
	]
	var tris := [
		[0, 4, 2], [0, 2, 5], [0, 5, 3], [0, 3, 4],
		[1, 2, 4], [1, 5, 2], [1, 3, 5], [1, 4, 3],
	]
	for tr in tris:
		var a: Vector3 = pts[tr[0]]; var b: Vector3 = pts[tr[1]]; var c: Vector3 = pts[tr[2]]
		st.set_normal(((a + b + c) / 3.0 - center).normalized())
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)


static func _add_segment_box(st: SurfaceTool, a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.001:
		return
	var z := d / length
	var x := z.cross(Vector3.UP)
	if x.length() < 0.01:
		x = z.cross(Vector3.RIGHT)
	x = x.normalized() * (w * 0.5)
	var y := z.cross(x).normalized() * (w * 0.5)
	var p := [
		a - x - y, a + x - y, a + x + y, a - x + y,
		b - x - y, b + x - y, b + x + y, b - x + y,
	]
	var quads := [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
	for q in quads:
		var n: Vector3 = ((p[q[0]] + p[q[2]]) * 0.5 - (a + b) * 0.5).normalized()
		st.set_normal(n)
		st.add_vertex(p[q[0]]); st.add_vertex(p[q[1]]); st.add_vertex(p[q[2]])
		st.add_vertex(p[q[0]]); st.add_vertex(p[q[2]]); st.add_vertex(p[q[3]])


static var _dash_meshes := {}
const DASH_COLOURS := {
	&"": [Color(0.85, 0.97, 1.0, 0.85)],
	&"yellow": [Color(1.0, 0.88, 0.25, 0.9)],
	&"rainbow": [Color(1.0, 0.35, 0.35), Color(1.0, 0.75, 0.2), Color(0.4, 0.95, 0.4), Color(0.35, 0.65, 1.0),
		Color(0.8, 0.45, 1.0)],
}


static func dash_bubbles(parent: Node, pos: Vector3, look: StringName = &"", n := 6) -> void:
	var colours: Array = DASH_COLOURS.get(look, DASH_COLOURS[&""])
	var per := maxi(1, int(ceil(float(n) / colours.size())))
	for i in colours.size():
		var key := "%s%d" % [look, i]
		if not _dash_meshes.has(key):
			_dash_meshes[key] = _ico(0.06 if look == &"rainbow" else 0.075, _unlit(colours[i]))
		var p := _burst(parent, pos, _dash_meshes[key], per, 0.7, 0.3, 0.9)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.35
		p.direction = Vector3.UP
		p.spread = 60.0
		p.gravity = Vector3(0, 2.2, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.3


static func _burst(parent: Node, pos: Vector3, mesh: Mesh, n: int, life: float, v0: float, v1: float, key := "") -> CPUParticles3D:
	if key == "":
		key = "%d_%d_%.2f" % [mesh.get_instance_id(), n, life]
	var pool: Array = _pools.get(key, [])
	_pools[key] = pool
	var now := Time.get_ticks_msec()
	var p: CPUParticles3D = null
	var oldest := -1
	for i in range(pool.size() - 1, -1, -1):
		var q = pool[i]
		if not is_instance_valid(q) or not q.is_inside_tree():
			pool.remove_at(i)
			continue
		if int(q.get_meta("until")) <= now:
			p = q
			break
		if oldest < 0 or int(q.get_meta("until")) < int(pool[oldest].get_meta("until")):
			oldest = i
	if p == null and pool.size() >= POOL_CAP:
		p = pool[oldest]
	if p == null:
		if _shrink == null:
			_shrink = Curve.new()
			_shrink.add_point(Vector2(0, 1))
			_shrink.add_point(Vector2(1, 0))
		p = CPUParticles3D.new()
		p.amount = n
		p.lifetime = life
		p.one_shot = true
		p.explosiveness = 1.0
		p.mesh = mesh
		p.scale_amount_curve = _shrink
		parent.add_child(p)
		pool.append(p)
	p.spread = 180.0
	p.direction = Vector3.RIGHT
	p.flatness = 0.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
	p.set_meta("until", now + int((life + 0.1) * 1000.0))
	p.global_position = pos
	p.restart()
	return p


static var _drop_unit: Mesh
static var _blob_unit: Mesh
static var _petal_unit: Mesh
static var _crest_unit: Mesh
static var _ink_splat_meshes: Array[Mesh] = []


static func curved_droplet_mesh(r: float, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stacks := 7
	var segs := 10
	var ring_pts: Array = []
	for s in stacks + 1:
		var u := float(s) / stacks
		var z := -length * 0.42 + u * length
		var prof := sin(pow(u, 0.58) * PI)
		if u < 0.08:
			prof = sin((u / 0.08) * PI * 0.5) * 0.65
		var rad := r * maxf(prof, 0.04 if s < stacks else 0.0)
		var ring: Array[Vector3] = []
		for i in segs:
			var a := float(i) * TAU / segs
			ring.append(Vector3(cos(a) * rad, sin(a) * rad * 0.62, z))
		ring_pts.append(ring)
	for s in stacks:
		var r0: Array = ring_pts[s]
		var r1: Array = ring_pts[s + 1]
		for i in segs:
			var j := (i + 1) % segs
			st.set_normal(Vector3.UP)
			st.add_vertex(r0[i]); st.add_vertex(r1[i]); st.add_vertex(r1[j])
			st.add_vertex(r0[i]); st.add_vertex(r1[j]); st.add_vertex(r0[j])
	return st.commit()


static func organic_splat_mesh(r: float, seed_ph: float, segs := 48) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ctr := Vector3(0, 0.015, 0)
	for i in segs:
		var a0 := float(i) * TAU / segs
		var a1 := float(i + 1) * TAU / segs
		var w0 := 0.78 + 0.16 * sin(a0 * 2.0 + seed_ph) + 0.13 * cos(a0 * 3.0 - seed_ph * 1.3) + 0.07 * sin(a0 * 5.0 + seed_ph * 0.6)
		var w1 := 0.78 + 0.16 * sin(a1 * 2.0 + seed_ph) + 0.13 * cos(a1 * 3.0 - seed_ph * 1.3) + 0.07 * sin(a1 * 5.0 + seed_ph * 0.6)
		var p0 := Vector3(cos(a0) * r * w0, 0.0, sin(a0) * r * w0)
		var p1 := Vector3(cos(a1) * r * w1, 0.0, sin(a1) * r * w1)
		st.set_normal(Vector3.UP)
		st.add_vertex(ctr); st.add_vertex(p0); st.add_vertex(p1)
	return st.commit()


static func wave_petal_mesh(length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 6
	for i in steps:
		var t0 := float(i) / steps
		var t1 := float(i + 1) / steps
		var y0 := sin(t0 * PI * 0.82) * length * 0.50
		var y1 := sin(t1 * PI * 0.82) * length * 0.50
		var z0 := -t0 * length * 0.85
		var z1 := -t1 * length * 0.85
		var w0 := width * sin((0.12 + t0 * 0.86) * PI)
		var w1 := width * sin((0.12 + t1 * 0.86) * PI)
		var a := Vector3(-w0, y0, z0); var b := Vector3(w0, y0, z0)
		var c := Vector3(w1, y1, z1); var d := Vector3(-w1, y1, z1)
		st.set_normal(Vector3.UP)
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
	return st.commit()


static func curved_ribbon_mesh(width: float, length: float, cycles := 2.5, amp := 0.14, segs := 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var z0 := -t0 * length
		var z1 := -t1 * length
		var x0 := sin(t0 * PI * cycles) * amp
		var x1 := sin(t1 * PI * cycles) * amp
		var hw0 := width * 0.5 * sin(clampf(t0, 0.02, 0.98) * PI)
		var hw1 := width * 0.5 * sin(clampf(t1, 0.02, 0.98) * PI)
		var a := Vector3(x0 - hw0, 0.0, z0); var b := Vector3(x0 + hw0, 0.0, z0)
		var c := Vector3(x1 + hw1, 0.0, z1); var d := Vector3(x1 - hw1, 0.0, z1)
		st.set_normal(Vector3.UP)
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
	return st.commit()


static func wave_crest_mesh(width: float, depth: float, height: float) -> ArrayMesh:
	if _crest_unit == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps_x := 10
		var steps_z := 5
		for ix in steps_x:
			var u0 := float(ix) / steps_x * 2.0 - 1.0
			var u1 := float(ix + 1) / steps_x * 2.0 - 1.0
			var x0 := u0 * 0.5 * width
			var x1 := u1 * 0.5 * width
			var edge0 := sqrt(maxf(0.05, 1.0 - u0 * u0 * 0.72))
			var edge1 := sqrt(maxf(0.05, 1.0 - u1 * u1 * 0.72))
			for iz in steps_z:
				var v0 := float(iz) / steps_z
				var v1 := float(iz + 1) / steps_z
				var z0 := (0.45 - v0 * 0.90) * depth - (1.0 - edge0) * 0.15
				var z1 := (0.45 - v1 * 0.90) * depth - (1.0 - edge1) * 0.15
				var y0 := sin(v0 * PI * 0.82) * height * edge0
				var y1 := sin(v1 * PI * 0.82) * height * edge1
				var a := Vector3(x0, y0, z0); var b := Vector3(x1, y0, z0)
				var c := Vector3(x1, y1, z1); var d := Vector3(x0, y1, z1)
				st.set_normal(Vector3(0, 0.7, -0.7).normalized())
				st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
				st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
		_crest_unit = st.commit()
	return _crest_unit


static func curved_ripple_ring(parent: Node, at: Vector3, r: float, outer_col: Color, bead_col: Color) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = Vector3(at.x, 0.10, at.z)
	for layer in [[r, 0.12, 1.0, outer_col], [r * 0.74, 0.075, -1.0, Color(outer_col.r, outer_col.g, outer_col.b, outer_col.a * 0.58)]]:
		var rad: float = layer[0]
		var w: float = layer[1]
		var ph: float = layer[2]
		var col: Color = layer[3]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var segs := 52
		for i in segs:
			var a0 := float(i) * TAU / segs
			var a1 := float(i + 1) * TAU / segs
			var r0 := rad + sin(a0 * 7.0 + ph) * (0.11 * minf(rad * 0.45, 1.2))
			var r1 := rad + sin(a1 * 7.0 + ph) * (0.11 * minf(rad * 0.45, 1.2))
			var p0i := Vector3(cos(a0) * (r0 - w), 0.0, sin(a0) * (r0 - w))
			var p0o := Vector3(cos(a0) * (r0 + w), 0.0, sin(a0) * (r0 + w))
			var p1o := Vector3(cos(a1) * (r1 + w), 0.0, sin(a1) * (r1 + w))
			var p1i := Vector3(cos(a1) * (r1 - w), 0.0, sin(a1) * (r1 - w))
			st.set_normal(Vector3.UP)
			st.add_vertex(p0i); st.add_vertex(p0o); st.add_vertex(p1o)
			st.add_vertex(p0i); st.add_vertex(p1o); st.add_vertex(p1i)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _unlit(col)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	if _blob_unit == null:
		_blob_unit = _ico(1.0, null)
	for i in 7:
		var a := float(i) * TAU / 7.0
		var rr := r + sin(a * 7.0 + 1.0) * (0.11 * minf(r * 0.45, 1.2))
		var bm := MeshInstance3D.new()
		bm.mesh = _blob_unit
		bm.material_override = _unlit(bead_col)
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bm)
		bm.position = Vector3(cos(a) * rr, 0.04, sin(a) * rr)
		bm.scale = Vector3(0.11, 0.055, 0.11)
	return root


static func curved_wave_lane(parent: Node, from: Vector3, dir: Vector3, length: float, fill_col: Color, dot_col: Color, width := 0.56) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var flat_d := Vector3(dir.x, 0.0, dir.z).normalized()
	if flat_d.length() < 0.01:
		flat_d = Vector3.FORWARD
	root.global_position = Vector3(from.x, 0.10, from.z)
	root.rotation.y = atan2(-flat_d.x, -flat_d.z)
	var rib := MeshInstance3D.new()
	rib.mesh = curved_ribbon_mesh(width, length, 3.0, width * 0.34, 30)
	rib.material_override = _unlit(fill_col)
	rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rib)
	if _drop_unit == null:
		_drop_unit = curved_droplet_mesh(1.0, 2.2)
	var count := clampi(int(length / 1.55), 3, 7)
	for k in count:
		var t := (float(k) + 0.6) / (float(count) + 0.3)
		var sx := sin(t * PI * 3.0) * (width * 0.34)
		var dm := MeshInstance3D.new()
		dm.mesh = _drop_unit
		dm.material_override = _unlit(dot_col)
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(dm)
		dm.position = Vector3(sx, 0.03, -t * length)
		var sc := 0.18 if k == count - 1 else 0.13
		dm.scale = Vector3(sc, sc * 0.7, sc * 1.1)
	return root


static func wave_crown_fx(parent: Node, pos: Vector3, r: float, outer_c := Color(0.92, 0.99, 1.0, 0.85), inner_c := Color(0.55, 0.92, 0.98, 0.78)) -> void:
	if _petal_unit == null:
		_petal_unit = wave_petal_mesh(1.0, 0.78)
	var crown := Node3D.new()
	parent.add_child(crown)
	crown.global_position = Vector3(pos.x, 0.16, pos.z)
	var n := 10
	for i in n:
		var a := float(i) * TAU / n + 0.15
		var d := Vector3(cos(a), 0.0, sin(a))
		var pm := MeshInstance3D.new()
		pm.mesh = _petal_unit
		pm.material_override = _unlit(outer_c if i % 2 == 0 else inner_c)
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crown.add_child(pm)
		pm.position = d * (r * 0.56)
		pm.rotation.y = atan2(-d.x, -d.z)
		pm.scale = Vector3.ONE * maxf(r * 0.42, 0.35)
	crown.scale = Vector3(0.45, 0.55, 0.45)
	var tw := crown.create_tween().set_parallel()
	tw.tween_property(crown, "scale", Vector3(1.12, 0.95, 1.12), 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(crown, "rotation:y", 0.32, 0.34)
	tw.chain().tween_callback(crown.queue_free)


static func wake_plume(parent: Node, pos: Vector3, fwd: Vector3, scale_r: float, c := Color(0.94, 0.99, 1.0, 0.76)) -> void:
	if _petal_unit == null:
		_petal_unit = wave_petal_mesh(1.0, 0.72)
	var fd := Vector3(fwd.x, 0.0, fwd.z).normalized()
	if fd.length() < 0.01:
		fd = Vector3.FORWARD
	var right := Vector3.UP.cross(fd).normalized()
	for sxi in 2:
		var sx := -1.0 if sxi == 0 else 1.0
		var pm := MeshInstance3D.new()
		pm.mesh = _petal_unit
		var mat := _unlit(c)
		pm.material_override = mat
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(pm)
		pm.global_position = Vector3(pos.x, 0.14, pos.z) + right * (sx * 0.38 * scale_r)
		var cd := (-fd + right * (sx * 0.55)).normalized()
		pm.rotation.y = atan2(-cd.x, -cd.z)
		pm.scale = Vector3.ONE * (0.28 * scale_r)
		var tw := pm.create_tween().set_parallel()
		tw.tween_property(pm, "scale", Vector3.ONE * (0.48 * scale_r), 0.32)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.34)
		tw.chain().tween_callback(pm.queue_free)


static func ink_splat_mesh(variant := 0) -> Mesh:
	if _ink_splat_meshes.is_empty():
		for k in 4:
			_ink_splat_meshes.append(organic_splat_mesh(1.0, float(k) * 1.65 + 0.35))
	return _ink_splat_meshes[posmod(variant, _ink_splat_meshes.size())]


static func _pop_ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 32
	for i in segs:
		var a0 := float(i) * TAU / segs
		var a1 := float(i + 1) * TAU / segs
		var w0 := 1.0 + 0.14 * sin(a0 * 6.0)
		var w1 := 1.0 + 0.14 * sin(a1 * 6.0)
		var i0 := Vector3(cos(a0) * 0.58 * w0, 0.0, sin(a0) * 0.58 * w0)
		var o0 := Vector3(cos(a0) * 1.00 * w0, 0.09, sin(a0) * 1.00 * w0)
		var o1 := Vector3(cos(a1) * 1.00 * w1, 0.09, sin(a1) * 1.00 * w1)
		var i1 := Vector3(cos(a1) * 0.58 * w1, 0.0, sin(a1) * 0.58 * w1)
		st.set_normal(Vector3.UP)
		st.add_vertex(i0); st.add_vertex(o0); st.add_vertex(o1)
		st.add_vertex(i0); st.add_vertex(o1); st.add_vertex(i1)
	return st.commit()


static func _pop_petals_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lobes := 6
	var steps := 5
	for k in lobes:
		var ang := float(k) * TAU / lobes
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-d.z, 0.0, d.x)
		for i in steps:
			var t0 := float(i) / steps
			var t1 := float(i + 1) / steps
			var r0 := 0.36 + t0 * 0.62
			var r1 := 0.36 + t1 * 0.62
			var y0 := sin(t0 * PI * 0.80) * 0.28
			var y1 := sin(t1 * PI * 0.80) * 0.28
			var w0 := 0.24 * sin((0.15 + t0 * 0.82) * PI)
			var w1 := 0.24 * sin((0.15 + t1 * 0.82) * PI)
			var a := d * r0 - side * w0 + Vector3.UP * y0
			var b := d * r0 + side * w0 + Vector3.UP * y0
			var c := d * r1 + side * w1 + Vector3.UP * y1
			var e := d * r1 - side * w1 + Vector3.UP * y1
			st.set_normal(Vector3.UP)
			st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
			st.add_vertex(a); st.add_vertex(c); st.add_vertex(e)
	return st.commit()


static func _swim_arc_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 22
	var span := PI * 0.68
	for i in segs:
		var u0 := float(i) / segs
		var u1 := float(i + 1) / segs
		var a0 := lerpf(-span, span, u0)
		var a1 := lerpf(-span, span, u1)
		var hw0 := lerpf(0.008, 0.068, sin(u0 * PI))
		var hw1 := lerpf(0.008, 0.068, sin(u1 * PI))
		var r0 := 0.78 + 0.03 * sin(a0 * 4.0)
		var r1 := 0.78 + 0.03 * sin(a1 * 4.0)
		var d0 := Vector3(sin(a0), 0.0, -cos(a0))
		var d1 := Vector3(sin(a1), 0.0, -cos(a1))
		var i0 := d0 * (r0 - hw0)
		var o0 := d0 * (r0 + hw0)
		var o1 := d1 * (r1 + hw1)
		var i1 := d1 * (r1 - hw1)
		st.set_normal(Vector3.UP)
		st.add_vertex(i0); st.add_vertex(o0); st.add_vertex(o1)
		st.add_vertex(i0); st.add_vertex(o1); st.add_vertex(i1)
	return st.commit()


static func _star_burst_mesh(r: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [
		Vector3(0, r * 1.4, 0), Vector3(0, -r * 1.4, 0),
		Vector3(r * 1.1, 0, 0), Vector3(-r * 1.1, 0, 0),
		Vector3(0, 0, r * 1.1), Vector3(0, 0, -r * 1.1),
	]
	var tris := [
		[0, 4, 2], [0, 2, 5], [0, 5, 3], [0, 3, 4],
		[1, 2, 4], [1, 5, 2], [1, 3, 5], [1, 4, 3],
	]
	for tr in tris:
		var a: Vector3 = pts[tr[0]]; var b: Vector3 = pts[tr[1]]; var c: Vector3 = pts[tr[2]]
		st.set_normal((a + b + c).normalized())
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
	if mat:
		st.set_material(mat)
	return st.commit()


static func _ico(radius: float, mat: Material) -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4],
		[11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		var a: Vector3 = (v[f[0]] as Vector3).normalized() * radius
		var b: Vector3 = (v[f[1]] as Vector3).normalized() * radius
		var c: Vector3 = (v[f[2]] as Vector3).normalized() * radius
		st.set_normal((a + b + c).normalized())
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
	if mat:
		st.set_material(mat)
	return st.commit()


static func _lit(albedo: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = 0.3
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _unlit(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
