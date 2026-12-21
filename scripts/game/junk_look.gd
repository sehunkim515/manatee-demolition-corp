class_name JunkLook
extends Node3D

const CHUNKS := "res://assets/models/items/chunks/%s.glb"
const GRAVITY := 16.0
const HOP := 3.0
const HOP_HURT := 1.2
const DEBRIS_REACH := 2.2
const DEBRIS_REACH_HEAVY := 2.8
const BIT_SCALE := 2.0


var kind := ""
var category := "heavy"
var palette: Array[Color] = []
var debris_parent: Node
var _root: Node3D
var _chunks: Array[Node3D] = []
var _cracks: Array[Node3D] = []
var _dent_meshes: Array[MeshInstance3D] = []
var _dents := 0
var _dropped := 0
var _frac := 0.0
var _sq := 0.0
var _hop := 0.0
var _hop_v := 0.0
var _tilt := Vector2.ZERO
var _tilt_v := Vector2.ZERO
var _t := 0.0
var _size := 0.95
var _faded := false


func _ready() -> void:
	if _faded and _root != null:
		Elite.paint(_root, Elite.FADED)


func setup(k: String, size := 0.95) -> void:
	kind = k
	_size = size
	category = JunkKinds.category(k)
	var path := CHUNKS % JunkKinds.chunks(k)
	var model: Node3D
	var weapon := JunkKinds.is_weapon(k)
	if weapon:
		model = ItemCatalog.model(k.trim_prefix(JunkKinds.WEAPON))
		_faded = true
	elif ResourceLoader.exists(path):
		model = (load(path) as PackedScene).instantiate() as Node3D
		ItemCatalog._show_vertex_colours(model)
	else:
		model = ItemCatalog.prop(JunkKinds.model(k))
	_root = Node3D.new()
	_root.name = "Model"
	add_child(_root)
	_root.add_child(model)
	for mi in model.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := _aabb(model)
	var s := size / maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 0.01))
	model.scale = Vector3.ONE * s
	model.position = -box.get_center() * s
	position.y = box.size.y * s * 0.5
	var i := 0
	while true:
		var c := model.find_child("chunk_%d" % i, true, false) as Node3D
		if c == null:
			break
		_chunks.append(c)
		var cr := c.find_child("crack_%d" % i, true, false) as Node3D
		if cr != null:
			cr.visible = false
			for cm in [cr] + cr.find_children("*", "MeshInstance3D", true, false):
				if cm is MeshInstance3D:
					(cm as MeshInstance3D).material_override = _crack_mat()
					(cm as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_cracks.append(cr)
		for mi in c.find_children("*", "MeshInstance3D", true, false) + ([c] if c is MeshInstance3D else []):
			var m := (mi as MeshInstance3D).mesh
			if m is ArrayMesh and (m as ArrayMesh).get_blend_shape_count() > 0:
				_dent_meshes.append(mi)
				_dents = maxi(_dents, (m as ArrayMesh).get_blend_shape_count())
		i += 1
	if _chunks.is_empty():
		_chunks.append(model)
	if weapon:
		palette = [Color(0.62, 0.6, 0.56), Color(0.45, 0.43, 0.4)]
		return
	var plain := ItemCatalog.prop(JunkKinds.model(k))
	palette = _palette(plain)
	plain.free()


func set_damage(frac: float, _hit_dir := Vector3.ZERO) -> void:
	_frac = clampf(frac, 0.0, 1.0)
	var shown := int(ceil(_frac * _cracks.size() - 0.001))
	for i in _cracks.size():
		if is_instance_valid(_cracks[i]):
			_cracks[i].visible = i < shown
	if _dents > 0:
		for mi in _dent_meshes:
			for d in _dents:
				mi.set_blend_shape_value(d, clampf(_frac * (_dents + 1) - d, 0.0, 1.0))


func hit(dir: Vector3, strength := 1.0) -> void:
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	set_process(true)
	_sq = maxf(_sq, (0.36 + 0.14 * _frac) * strength)
	_hop_v = maxf(_hop_v, HOP + HOP_HURT * _frac)
	var local := global_transform.basis.inverse() * dir
	_tilt_v += Vector2(local.z, -local.x) * 7.0 * strength
	_chips(global_position + Vector3(0, _size * 0.25, 0) - dir * _size * 0.3, -dir, 2 + int(1.5 * strength))


func break_apart(parent: Node, dir: Vector3, r := 2.0) -> void:
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	var at := global_position
	at.y = 0.0
	var mid := at + Vector3(0.0, _size * 0.35, 0.0)
	var k := _fx_k()
	for i in _chunks.size():
		_fly(_chunks[i], parent, dir, true)
	_ring(parent, at, r, Color(0.96, 0.9, 0.74, 0.35))
	var n := func(base: int) -> int: return maxi(int(round(base * k * 0.7)), 2)
	match category:
		"heavy":
			Fx.smoke(parent, mid)
			for i in n.call(9):
				var d := _bit(parent, mid, _lump_mesh(), _flat(palette[i % palette.size()].darkened(0.15) if not palette.is_empty() else Color(0.5, 0.48, 0.45)))
				d.vel = _out(4.0, 6.5) + Vector3.UP * randf_range(2.0, 3.6)
				d.mesh_node.scale = Vector3.ONE * randf_range(0.8, 1.5) * _size * BIT_SCALE
				d.spin = _spin(6.0)
				d.thud = i < 3
				d.life = randf_range(0.7, 1.0)
		"soft":
			for i in n.call(12):
				var d := _bit(parent, mid, _blob_mesh(), _flat(palette[i % mini(palette.size(), 2)] if not palette.is_empty() else Color.WHITE))
				d.vel = _out(3.0, 5.5) + Vector3.UP * randf_range(2.5, 4.5)
				d.mesh_node.scale = Vector3.ONE * randf_range(0.7, 1.4) * _size * BIT_SCALE
				d.splat = true
				d.life = randf_range(0.7, 1.0)
		"paper":
			Fx.smoke(parent, mid)
			for i in n.call(16):
				var d := _bit(parent, mid + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.4), randf_range(-0.2, 0.2)),
					_flake_mesh(), _flat(palette[i % palette.size()] if not palette.is_empty() else Color.WHITE))
				d.vel = _out(1.4, 3.2) + Vector3.UP * randf_range(2.0, 3.5)
				d.mesh_node.scale = Vector3.ONE * randf_range(0.8, 1.3) * _size * BIT_SCALE
				d.spin = _spin(8.0)
				d.drag = 2.6
				d.gravity_k = 0.22
				d.life = randf_range(0.9, 1.3)
		"rubber":
			Fx.pop(parent, mid, 0.45)
			for i in n.call(8):
				var d := _bit(parent, mid, _blob_mesh(), _flat(palette[i % palette.size()] if not palette.is_empty() else Color.WHITE))
				d.vel = _out(2.5, 4.5) + Vector3.UP * randf_range(4.0, 6.0)
				d.mesh_node.scale = Vector3.ONE * randf_range(1.0, 1.5) * _size * BIT_SCALE
				d.spin = _spin(6.0)
				d.bounce = 0.72
				d.squish = true
				d.life = randf_range(1.1, 1.4)
		"metal":
			Fx.spark(parent, mid)
			for i in n.call(14):
				var d := _bit(parent, mid, _streak_mesh(), _flat(Color(1.0, 0.95, 0.55) if i % 3 else Color(1.0, 1.0, 0.92)))
				d.vel = _out(6.0, 10.0) + Vector3.UP * randf_range(2.0, 5.0)
				d.mesh_node.scale = Vector3.ONE * randf_range(0.8, 1.3)
				d.streak = true
				d.drag = 3.0
				d.gravity_k = 0.6
				d.life = randf_range(0.16, 0.26)
			for i in n.call(5):
				var gear: bool = i % 2 == 0
				var d := _bit(parent, mid, _gear_mesh() if gear else _bolt_mesh(),
					_flat(Color(0.72, 0.72, 0.74) if gear else Color(0.55, 0.56, 0.6)))
				d.vel = _out(3.5, 6.0) + Vector3.UP * randf_range(3.0, 4.5)
				d.mesh_node.scale = Vector3.ONE * randf_range(0.8, 1.2) * _size * BIT_SCALE
				d.spin = _spin(14.0)
				d.bounce = 0.45
				d.life = randf_range(0.7, 0.95)
		"glass":
			for i in n.call(12):
				var col: Color = palette[i % palette.size()] if not palette.is_empty() else Color(0.7, 0.9, 1.0)
				var d := _bit(parent, mid, _shard_mesh(), _flat(col.lerp(Color.WHITE, 0.45), 0.85))
				d.vel = _out(4.5, 7.0) + Vector3.UP * randf_range(1.8, 3.2)
				d.mesh_node.scale = Vector3.ONE * randf_range(0.8, 1.3) * _size * BIT_SCALE
				d.spin = _spin(12.0)
				d.life = randf_range(0.5, 0.75)
			for i in n.call(3):
				Fx.twinkle(parent, mid + Vector3(randf_range(-0.6, 0.6), randf() * 0.5, randf_range(-0.6, 0.6)))


func _out(a: float, b: float) -> Vector3:
	var t := randf() * TAU
	return Vector3(cos(t), 0.0, sin(t)) * randf_range(a, b)


func _spin(x: float) -> Vector3:
	return Vector3(randf_range(-x, x), randf_range(-x, x), randf_range(-x, x))


static var _k := 1.0
static var _k_at := -99999

static func _fx_k() -> float:
	var now := Time.get_ticks_msec()
	if now - _k_at > 2000:
		_k_at = now
		_k = [0.5, 0.75, 1.0][int(Quality.tier())]
	return _k


func _bit(parent: Node, p: Vector3, mesh: Mesh, mat: Material) -> Debris:
	var d := Debris.take(parent)
	d.origin = Vector3(p.x, 0.0, p.z)
	d.reach = DEBRIS_REACH_HEAVY if category == "heavy" else DEBRIS_REACH
	d.mesh_node.mesh = mesh
	d.mesh_node.material_override = mat
	d.global_position = p
	return d


func damaged(frac: float, dir: Vector3, strength := 1.0) -> void:
	set_damage(frac, dir)
	hit(dir, strength)


func half_height() -> float:
	return position.y


func damage() -> float:
	return _frac


func _process(delta: float) -> void:
	_t += delta
	if _frac < 0.5 and _sq < 0.002 and _hop <= 0.0 and _hop_v <= 0.0 and _tilt.length() < 0.002 \
			and _tilt_v.length() < 0.01:
		set_process(false)
		return
	_sq = lerpf(_sq, 0.0, 1.0 - exp(-12.0 * delta))
	var hurt := _frac >= 0.5
	var rest := Vector2(0.12, 0.05) if hurt else Vector2.ZERO
	_tilt_v += (rest - _tilt) * (60.0 if not hurt else 38.0) * delta
	_tilt_v *= exp(-(7.0 if not hurt else 4.5) * delta)
	_tilt += _tilt_v * delta
	var rattle := Vector2.ZERO
	if hurt:
		var a := 0.03 + 0.05 * (_frac - 0.5) * 2.0
		rattle = Vector2(sin(_t * 31.0), cos(_t * 27.0)) * a
	if _root != null:
		_root.rotation = Vector3(_tilt.x + rattle.x, 0.0, _tilt.y + rattle.y)
		_root.scale = Vector3(1.0 + _sq, 1.0 - _sq * 0.7, 1.0 + _sq)
	if _hop > 0.0 or _hop_v > 0.0:
		_hop_v -= 22.0 * delta
		_hop = maxf(_hop + _hop_v * delta, 0.0)
		if _hop <= 0.0 and _hop_v < 0.0:
			_hop_v = 0.0
			_sq = maxf(_sq, 0.2 + 0.15 * _frac)
		if _root != null:
			_root.position.y = _hop


func _drop(c: Node3D, dir: Vector3) -> void:
	_fly(c, _debris_parent(), dir, false)


func _debris_parent() -> Node:
	return debris_parent if debris_parent != null and is_instance_valid(debris_parent) else get_tree().current_scene


func _fly(c: Node3D, parent: Node, dir: Vector3, burst: bool) -> void:
	var xf := c.global_transform
	var out := xf.origin - global_position
	out.y = 0.0
	out = out.normalized() if out.length_squared() > 0.0001 else -dir
	var d := Debris.new()
	parent.add_child(d)
	c.get_parent().remove_child(c)
	d.add_child(c)
	c.global_transform = xf
	var o := global_position
	d.origin = Vector3(o.x, 0.0, o.z)
	d.reach = DEBRIS_REACH_HEAVY if category == "heavy" else DEBRIS_REACH
	var heavy := category == "heavy"
	var sp := randf_range(3.5, 5.0) if heavy else randf_range(4.5, 6.5)
	var up := randf_range(2.0, 3.0) if heavy else randf_range(3.0, 4.2) * (1.4 if category == "rubber" else 1.0)
	if not burst:
		sp = randf_range(1.6, 2.4)
		up = 3.2
	d.vel = (out.rotated(Vector3.UP, randf_range(-0.4, 0.4)) if burst else (out * 0.7 + dir * 0.25).normalized()) * sp \
		+ Vector3.UP * up
	d.bounce = 0.7 if category == "rubber" else 0.32
	d.spin = Vector3(randf_range(-9, 9), randf_range(-6, 6), randf_range(-9, 9))
	d.life = 0.85 if burst else 1.1
	d.thud = heavy and burst
	d.flakes = category == "paper"
	d.palette = palette


func _chips(at: Vector3, dir: Vector3, n: int, parent: Node = null, glint := false) -> void:
	if palette.is_empty():
		return
	var p := parent if parent != null else _debris_parent()
	for i in n:
		var col: Color = palette[0] if i % 3 != 2 or palette.size() == 1 else palette[1 + (i / 3) % (palette.size() - 1)]
		var d := _bit(p, at, _chip_mesh(), _flat(col.lerp(Color.WHITE, 0.4)) if glint else _flat(col))
		var spread := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.8
		d.vel = (dir + spread).normalized() * randf_range(2.0, 3.8) + Vector3.UP * randf_range(2.2, 4.0)
		d.spin = Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14))
		d.life = randf_range(0.45, 0.7)
		d.mesh_node.scale = Vector3.ONE * randf_range(0.7, 1.3) * _size


func _ring(parent: Node, at: Vector3, r: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	tm.rings = 28
	tm.ring_segments = 4
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = Vector3(at.x, 0.06, at.z)
	mi.scale = Vector3(0.3, 0.1, 0.3) * r
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(1.0, 0.1, 1.0) * r, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.36)
	tw.chain().tween_callback(mi.queue_free)


static var _chip: Mesh
static var _mats := {}


static var _crack: StandardMaterial3D


static func _crack_mat() -> StandardMaterial3D:
	if _crack == null:
		_crack = StandardMaterial3D.new()
		_crack.albedo_color = Color(0.05, 0.03, 0.06)
		_crack.roughness = 1.0
		_crack.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _crack


static func _chip_mesh() -> Mesh:
	if _chip == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(0, 0.06, 0)
		var b := Vector3(0.055, -0.03, 0.03)
		var c := Vector3(-0.055, -0.03, 0.03)
		var d := Vector3(0, -0.03, -0.06)
		for tri in [[a, b, c], [a, c, d], [a, d, b], [b, d, c]]:
			for v in tri:
				st.add_vertex(v)
		st.generate_normals()
		_chip = st.commit()
	return _chip


static func _flat(c: Color, alpha := 1.0) -> StandardMaterial3D:
	var key := "f" + c.to_html() + str(alpha)
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(c.r, c.g, c.b, alpha)
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


static var _meshes := {}


static func _lump_mesh() -> Mesh:
	if not _meshes.has("lump"):
		var m := SphereMesh.new()
		m.radius = 0.07
		m.height = 0.12
		m.radial_segments = 5
		m.rings = 2
		_meshes.lump = m
	return _meshes.lump


static func _blob_mesh() -> Mesh:
	if not _meshes.has("blob"):
		var m := SphereMesh.new()
		m.radius = 0.05
		m.height = 0.1
		m.radial_segments = 6
		m.rings = 3
		_meshes.blob = m
	return _meshes.blob


static func _flake_mesh() -> Mesh:
	if not _meshes.has("flake"):
		var m := QuadMesh.new()
		m.size = Vector2(0.09, 0.07)
		_meshes.flake = m
	return _meshes.flake


static func _gear_mesh() -> Mesh:
	if not _meshes.has("gear"):
		var m := CylinderMesh.new()
		m.top_radius = 0.06
		m.bottom_radius = 0.06
		m.height = 0.025
		m.radial_segments = 6
		m.rings = 1
		_meshes.gear = m
	return _meshes.gear


static func _streak_mesh() -> Mesh:
	if not _meshes.has("streak"):
		var m := BoxMesh.new()
		m.size = Vector3(0.035, 0.035, 0.34)
		_meshes.streak = m
	return _meshes.streak


static func _bolt_mesh() -> Mesh:
	if not _meshes.has("bolt"):
		var m := CylinderMesh.new()
		m.top_radius = 0.018
		m.bottom_radius = 0.018
		m.height = 0.11
		m.radial_segments = 4
		m.rings = 1
		_meshes.bolt = m
	return _meshes.bolt


static func _shard_mesh() -> Mesh:
	if not _meshes.has("shard"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(0, 0.12, 0)
		var b := Vector3(0.03, -0.03, 0.015)
		var c := Vector3(-0.03, -0.03, 0.015)
		var d := Vector3(0, -0.03, -0.03)
		for tri in [[a, b, c], [a, c, d], [a, d, b], [b, d, c]]:
			for v in tri:
				st.add_vertex(v)
		_meshes.shard = st.commit()
	return _meshes.shard


static func _glint_mat(c: Color) -> StandardMaterial3D:
	var key := "g" + c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c.lerp(Color.WHITE, 0.35)
		m.metallic = 0.4
		m.roughness = 0.15
		m.emission_enabled = true
		m.emission = c.lerp(Color.WHITE, 0.6)
		m.emission_energy_multiplier = 0.6
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


static func _mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


static func _palette(n: Node) -> Array[Color]:
	var count := {}
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null or not (mi as MeshInstance3D).visible or str(mi.name).begins_with("crack"):
			continue
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var cols = arr[Mesh.ARRAY_COLOR]
			if cols != null and (cols as PackedColorArray).size() > 0:
				for c in cols:
					var key := Color(snappedf(c.r, 0.04), snappedf(c.g, 0.04), snappedf(c.b, 0.04)).to_html(false)
					count[key] = count.get(key, 0) + 1
			else:
				var mat := m.surface_get_material(s)
				if (mi as MeshInstance3D).get_surface_override_material(s) != null:
					mat = (mi as MeshInstance3D).get_surface_override_material(s)
				if mat is BaseMaterial3D:
					var key := (mat as BaseMaterial3D).albedo_color.to_html(false)
					count[key] = count.get(key, 0) + (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var keys := count.keys()
	keys.sort_custom(func(a, b): return count[a] > count[b])
	var out: Array[Color] = []
	for k in keys.slice(0, 3):
		if count[k] >= count[keys[0]] * 0.15:
			out.append(Color.html(k))
	return out


static func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if str(mi.name).begins_with("crack"):
			continue
		var t := _rel(n, mi)
		var a: AABB = t * (mi as MeshInstance3D).get_aabb()
		out = a if first else out.merge(a)
		first = false
	return out


static func _rel(root: Node3D, n: Node3D) -> Transform3D:
	var t := n.transform
	var cur := n.get_parent()
	while cur != root and cur is Node3D:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


class Debris extends Node3D:
	static var _pool: Array = []
	const POOL_MAX := 400
	static var max_reach := 0.0
	var pooled := false
	var mesh_node: MeshInstance3D
	var origin := Vector3.INF
	var reach := 2.2
	var vel := Vector3.ZERO
	var spin := Vector3.ZERO
	var life := 1.0
	var drag := 0.4
	var gravity_k := 1.0
	var thud := false
	var flakes := false
	var splat := false
	var streak := false
	var squish := false
	var bounce := 0.32
	var palette: Array[Color] = []
	var _age := 0.0
	var _landed := false

	static func take(parent: Node) -> Debris:
		while not _pool.is_empty():
			var d = _pool.pop_back()
			if is_instance_valid(d) and d.get_parent() == parent:
				d._reset()
				return d
			if is_instance_valid(d):
				d.queue_free()
		var n := Debris.new()
		n.pooled = true
		n.mesh_node = MeshInstance3D.new()
		n.mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(n.mesh_node)
		parent.add_child(n)
		return n

	func _reset() -> void:
		vel = Vector3.ZERO
		spin = Vector3.ZERO
		life = 1.0
		drag = 0.4
		gravity_k = 1.0
		thud = false
		flakes = false
		splat = false
		streak = false
		squish = false
		bounce = 0.32
		_age = 0.0
		_landed = false
		origin = Vector3.INF
		rotation = Vector3.ZERO
		scale = Vector3.ONE
		mesh_node.scale = Vector3.ONE
		visible = true
		set_process(true)

	func _done() -> void:
		if pooled and _pool.size() < POOL_MAX:
			visible = false
			set_process(false)
			_pool.append(self)
		else:
			queue_free()

	func _process(delta: float) -> void:
		_age += delta
		vel.y -= GRAVITY * gravity_k * delta
		vel *= exp(-drag * delta)
		position += vel * delta
		if streak:
			if vel.length_squared() > 0.01:
				look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT)
		else:
			rotation += spin * delta
		if origin != Vector3.INF:
			var off := Vector3(global_position.x - origin.x, 0.0, global_position.z - origin.z)
			var dist := off.length()
			if dist > reach * 0.6:
				var flat := Vector3(vel.x, 0.0, vel.z)
				var out := flat.dot(off / maxf(dist, 0.001))
				if out > 0.0:
					var k := clampf((dist - reach * 0.6) / (reach * 0.4), 0.0, 1.0)
					flat -= (off / maxf(dist, 0.001)) * out * k
					vel.x = flat.x
					vel.z = flat.z
			if dist > reach:
				var back := origin + off / dist * reach
				global_position = Vector3(back.x, global_position.y, back.z)
				dist = reach
			max_reach = maxf(max_reach, dist)
		if position.y < 0.05 and vel.y < 0.0:
			position.y = 0.05
			if splat and not _landed:
				_landed = true
				vel = Vector3.ZERO
				spin = Vector3.ZERO
				rotation = Vector3.ZERO
				scale = Vector3(1.8, 0.25, 1.8)
				gravity_k = 0.0
				life += 0.4
			if squish and vel.y < -1.0:
				scale = Vector3(1.35, 0.6, 1.35)
			vel.y = -vel.y * bounce
			vel.x *= 0.6
			vel.z *= 0.6
			spin *= 0.5
			if thud and not _landed:
				_landed = true
				Fx.pop(get_parent(), global_position + Vector3.UP * 0.1, 0.5)
		var k := (_age - life) / 0.3
		var base := Vector3(1.8, 0.25, 1.8) if splat and _landed else Vector3.ONE
		if squish:
			scale = scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
			base = scale
		if flakes and _age > life * 0.5:
			scale = base * clampf(1.0 - (_age - life * 0.5) / (life * 0.5 + 0.3), 0.0, 1.0)
		elif k > 0.0:
			scale = base * clampf(1.0 - k, 0.0, 1.0)
		if _age > life + 0.3:
			_done()
