extends Node3D

@export var half_size := Vector2(48.0, 30.0)
@export var world_seed := 7
@export var prop_scale := 1.3
@export var clear_radius := 6.0
@export var wall_gap := 2.4
@export var theme := "sea"
@export var layout := "scatter"

const P := "res://assets/models/misc/seafloor/"
const PIRATE := "res://assets/models/misc/workshop/pirate/"
const PIRATE_ISLANDS := "res://assets/models/misc/pirate_islands/"
const PIRATE_ISLAND_NAMES := ["island_palm_a", "island_cannon_fort", "island_wreck_cove"]
const SPACE := "res://assets/models/misc/workshop/space/"
const SPACE_COSMOS := "res://assets/models/misc/space_cosmos/"
const SPACE_COSMOS_NAMES := ["meteor_1", "meteor_2", "meteor_3"]
const SWAY := preload("res://shaders/prop_sway.gdshader")
const SWAYING := {"seaweed_tall": 0.16, "seaweed_bush": 0.12, "kelp": 0.22, "sea_anemone": 0.05, "coral_fan": 0.03}
const SEA_NAMES := ["coral_branch", "coral_brain", "coral_fan", "coral_tube", "sea_anemone",
	"seaweed_tall", "seaweed_bush", "kelp", "sea_rock_big", "sea_rock_small", "sea_arch",
	"starfish", "clam_shell", "conch_shell", "shipwreck_hull", "ship_anchor", "ship_wheel",
	"barrel", "treasure_chest", "amphora"]
const PIRATE_NAMES := ["rocks_sand_a", "rocks_sand_b", "rocks_a", "rocks_b", "ship_wreck", "mast",
	"flag_pirate", "barrel", "crate", "crate_bottles", "chest", "cannon_ball", "platform_planks",
	"patch_sand", "bottle", "bottle_large", "tool_paddle", "tool_shovel"]
const PIRATE_SEA := ["shipwreck_hull", "ship_wheel", "ship_anchor", "treasure_chest", "starfish",
	"clam_shell", "seaweed_bush"]
const SPACE_NAMES := ["rock_crystals", "rocks_smalla", "satellitedish", "gate_complex", "gate_simple",
	"machine_generator", "machine_generatorlarge", "machine_barrel", "machine_wireless",
	"barrels", "pipe_straight", "pipe_corner", "pipe_cornerround", "pipe_end",
	"pipe_supporthigh", "pipe_supportlow", "structure_closed", "structure_detailed", "supports_low"]

const EDGE_SEA := ["sea_rock_big"]
const EDGE_PIRATE := ["rocks_sand_a", "rocks_sand_b", "rocks_a", "rocks_b"]

var obstacles: Array = []
var start := Vector2.ZERO
var _layout := {}

const NAV_CELL := 1.5
const NAV_INFLATE := 0.6
const NAV_EVERY := 10
var nav_len := 0.0
var _nav_w := 0
var _nav_h := 0
var _nav_free := PackedByteArray()
var _nav_dist := PackedInt32Array()
var _nav_target := Vector2i(-9999, -9999)
var _nav_frame := -100

const OB_CELL := 6.0
var _ob_grid := {}
var _ob_max_r := 0.0

var _parts := {}
var _part_xforms := {}
var _rng := RandomNumberGenerator.new()
var _is_hard := false


func _ready() -> void:
	_rng.seed = world_seed
	_is_hard = get_parent() != null and get_parent().get("hard") != null
	_layout = MapLayouts.get_layout(layout)
	start = _layout.get("start", Vector2.ZERO)
	match theme:
		"pirate":
			_load_pack(PIRATE_ISLANDS, PIRATE_ISLAND_NAMES)
			_load_pack(PIRATE, EDGE_PIRATE)
		"space":
			_load_pack(SPACE_COSMOS, SPACE_COSMOS_NAMES)
		_:
			_load_pack(P, EDGE_SEA)
	_build_obstacles()
	_build_obstacle_grid()
	_build_nav()
	_build_walls()
	_flush()


func _load_pack(base: String, list: Array) -> void:
	for n in list:
		var path: String = base + str(n) + ".glb"
		if not ResourceLoader.exists(path):
			continue
		var scene := load(path) as PackedScene
		var inst := scene.instantiate()
		var collected: Array = []
		_collect_meshes(inst, Transform3D.IDENTITY, str(n), collected)
		inst.free()
		_parts[str(n)] = collected
		for i in collected.size():
			var key := "%s:%d" % [str(n), i]
			_part_xforms[key] = {"mesh": collected[i][0], "list": []}


func _collect_meshes(node: Node, xf: Transform3D, prop_name: String, out: Array) -> void:
	var cur := xf
	if node is Node3D and node.get_parent() != null:
		cur = xf * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		var m: Mesh = (node as MeshInstance3D).mesh
		if SWAYING.has(prop_name):
			m = _sway_mesh(m, prop_name)
		elif PIRATE_ISLAND_NAMES.has(prop_name):
			m = _vcol_mesh(m)
		out.append([m, cur])
	for c in node.get_children():
		_collect_meshes(c, cur, prop_name, out)


func confine(p: Vector3, r: float) -> Vector3:
	var q := Vector2(p.x, p.z)
	for pass_i in 3:
		var moved := false
		for i in _obstacles_near(Vector3(q.x, 0, q.y), Vector3(q.x, 0, q.y), r):
			var out := _push_out(obstacles[i], q, r)
			if out != q:
				q = out
				moved = true
		var cl := Vector2(clampf(q.x, -half_size.x + r, half_size.x - r), clampf(q.y, -half_size.y + r, half_size.y - r))
		if cl != q:
			q = cl
		if not moved:
			break
	p.x = q.x
	p.z = q.y
	return p


func _core_point(o: Dictionary, q: Vector2) -> Vector2:
	var c: Vector2 = o.c
	if not o.has("i"):
		return c
	var i: Vector2 = o.i
	return Vector2(clampf(q.x, c.x - i.x, c.x + i.x), clampf(q.y, c.y - i.y, c.y + i.y))


func solid_distance(o: Dictionary, q: Vector2) -> float:
	var k := _core_point(o, q)
	if o.has("i") and k == q:
		var c: Vector2 = o.c
		var i: Vector2 = o.i
		return -(minf(i.x - absf(q.x - c.x), i.y - absf(q.y - c.y)) + float(o.r))
	return q.distance_to(k) - float(o.r)


func _push_out(o: Dictionary, q: Vector2, r: float) -> Vector2:
	var need: float = float(o.r) + r
	var k := _core_point(o, q)
	var d := q - k
	var l2 := d.length_squared()
	if l2 >= need * need:
		return q
	if l2 > 0.000001:
		return k + d / sqrt(l2) * need
	if not o.has("i"):
		return k + Vector2.RIGHT * need
	var c: Vector2 = o.c
	var i: Vector2 = o.i
	var fx := i.x - absf(q.x - c.x)
	var fz := i.y - absf(q.y - c.y)
	if fx < fz:
		var sx := signf(q.x - c.x) if q.x != c.x else 1.0
		return Vector2(c.x + sx * (i.x + need), q.y)
	var sz := signf(q.y - c.y) if q.y != c.y else 1.0
	return Vector2(q.x, c.y + sz * (i.y + need))


func is_free(p: Vector3, margin: float) -> bool:
	if absf(p.x) > half_size.x - margin or absf(p.z) > half_size.y - margin:
		return false
	var q := Vector2(p.x, p.z)
	for i in _obstacles_near(p, p, margin):
		if solid_distance(obstacles[i], q) < margin:
			return false
	return true


func segment_hit(a: Vector3, b: Vector3, r: float) -> Dictionary:
	var a2 := Vector2(a.x, a.z)
	var d := Vector2(b.x, b.z) - a2
	var len2 := d.length_squared()
	var best_t := INF
	var best := -1
	for i in _obstacles_near(a, b, r):
		var o: Dictionary = obstacles[i]
		var rr: float = o.r + r
		if solid_distance(o, a2) < r:
			if 0.0 < best_t:
				best_t = 0.0
				best = i
			continue
		if len2 < 0.000001:
			continue
		var t := _box_entry(o, a2, d, rr) if o.has("i") else _circle_entry(o.c, a2, d, len2, rr)
		if t <= 1.0 and t < best_t:
			best_t = t
			best = i
	if best < 0:
		return {}
	var p := a2 + d * best_t
	var n := p - _core_point(obstacles[best], p)
	n = n.normalized() if n.length_squared() > 0.000001 else -d.normalized()
	return {"t": best_t, "pos": Vector3(p.x, a.y + (b.y - a.y) * best_t, p.y), "normal": Vector3(n.x, 0.0, n.y)}


func _circle_entry(c: Vector2, a2: Vector2, d: Vector2, len2: float, rr: float) -> float:
	var f: Vector2 = a2 - c
	var cc := f.length_squared() - rr * rr
	var bb := f.dot(d)
	var disc := bb * bb - len2 * cc
	if bb >= 0.0 or disc < 0.0:
		return INF
	return (-bb - sqrt(disc)) / len2


func _box_entry(o: Dictionary, a2: Vector2, d: Vector2, rr: float) -> float:
	var c: Vector2 = o.c
	var h: Vector2 = (o.i as Vector2) + Vector2(rr, rr)
	var t0 := -INF
	var t1 := INF
	for ax in 2:
		var lo := c[ax] - h[ax]
		var hi := c[ax] + h[ax]
		if absf(d[ax]) < 0.000001:
			if a2[ax] < lo or a2[ax] > hi:
				return INF
			continue
		var ta := (lo - a2[ax]) / d[ax]
		var tb := (hi - a2[ax]) / d[ax]
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	if t0 > t1 or t1 < 0.0 or t0 > 1.0:
		return INF
	var t := maxf(t0, 0.0)
	var p := a2 + d * t
	var k := _core_point(o, p)
	if p.distance_to(k) <= rr + 0.01:
		return t
	return _circle_entry(k, a2, d, d.length_squared(), rr)


func blocks_segment(a: Vector3, b: Vector3, r: float) -> bool:
	return not segment_hit(a, b, r).is_empty()


func obstacle_height_at(p: Vector3, r := 0.0, soft := 0.9) -> float:
	var h := 0.0
	for i in _obstacles_near(p, p, r + soft):
		var o: Dictionary = obstacles[i]
		var dist := solid_distance(o, Vector2(p.x, p.z)) + float(o.r)
		var k := smoothstep(o.r + r + soft, o.r + r, dist)
		h = maxf(h, float(o.h) * k)
	return h


func _obstacles_near(a: Vector3, b: Vector3, r: float) -> Array:
	var m := r
	var c0 := Vector2i(floori((minf(a.x, b.x) - m) / OB_CELL), floori((minf(a.z, b.z) - m) / OB_CELL))
	var c1 := Vector2i(floori((maxf(a.x, b.x) + m) / OB_CELL), floori((maxf(a.z, b.z) + m) / OB_CELL))
	if c0 == c1:
		return _ob_grid.get(c0, [])
	var seen := {}
	for x in range(c0.x, c1.x + 1):
		for z in range(c0.y, c1.y + 1):
			for i in _ob_grid.get(Vector2i(x, z), []):
				seen[i] = true
	return seen.keys()


func _build_obstacle_grid() -> void:
	for o in obstacles:
		_ob_max_r = maxf(_ob_max_r, o.r)
	for i in obstacles.size():
		var o: Dictionary = obstacles[i]
		var c: Vector2 = o.c
		var ext := Vector2(o.r, o.r) + (o.i as Vector2 if o.has("i") else Vector2.ZERO)
		for x in range(floori((c.x - ext.x) / OB_CELL), floori((c.x + ext.x) / OB_CELL) + 1):
			for z in range(floori((c.y - ext.y) / OB_CELL), floori((c.y + ext.y) / OB_CELL) + 1):
				var key := Vector2i(x, z)
				if not _ob_grid.has(key):
					_ob_grid[key] = []
				(_ob_grid[key] as Array).append(i)


func _top(n: String, s: float, y: float) -> float:
	var pts: Array = _parts.get(n, [])
	if pts.is_empty():
		return 2.0
	var max_y := 0.0
	for p in pts:
		var a := (p[1] as Transform3D) * (p[0] as Mesh).get_aabb()
		max_y = maxf(max_y, a.end.y)
	return max_y * s * prop_scale * 1.08 + y


func random_point(margin: float) -> Vector3:
	return Vector3(_rng.randf_range(-half_size.x + margin, half_size.x - margin), 0.0,
		_rng.randf_range(-half_size.y + margin, half_size.y - margin))


func _build_obstacles() -> void:
	for sd in _layout.get("solids", []):
		_build_solid(sd)


func _build_solid(sd: Dictionary) -> void:
	var c: Vector2 = sd.c
	var r: float = sd.r
	var o := {"c": c, "r": r, "h": 0.0}
	var top := 0.0
	if not sd.has("e"):
		top = _wall_rock(c, r / 0.85, false)
	else:
		var e: Vector2 = sd.e
		o["i"] = Vector2(maxf(e.x - r, 0.0), maxf(e.y - r, 0.0))
		var piece := 1.7
		var inset := Vector2(maxf(e.x - piece * 0.8, 0.0), maxf(e.y - piece * 0.8, 0.0))
		for p in _rect_ring(c, inset, 1.6):
			top = maxf(top, _wall_rock(p, piece, false))
		if inset.x > 1.0 and inset.y > 1.0:
			var inner := Vector2(maxf(inset.x - 1.8, 0.0), maxf(inset.y - 1.8, 0.0))
			var nx := int(ceil(inner.x * 2.0 / 3.2))
			var nz := int(ceil(inner.y * 2.0 / 3.2))
			for ix in nx + 1:
				for iz in nz + 1:
					var p := c - inner + Vector2(inner.x * 2.0 * ix / maxi(nx, 1), inner.y * 2.0 * iz / maxi(nz, 1))
					p += Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6))
					top = maxf(top, _wall_rock(p, 2.3, true))
	o["h"] = maxf(top, 1.5)
	obstacles.append(o)


func _rect_ring(c: Vector2, h: Vector2, step: float) -> Array:
	var out: Array = []
	var corners := [c + Vector2(-h.x, -h.y), c + Vector2(h.x, -h.y), c + Vector2(h.x, h.y), c + Vector2(-h.x, h.y)]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var l := a.distance_to(b)
		if l < 0.01:
			if out.is_empty() or (out[-1] as Vector2).distance_to(a) > 0.01:
				out.append(a)
			continue
		var n := maxi(int(ceil(l / step)), 1)
		for j in n:
			out.append(a.lerp(b, float(j) / n))
	return out


func _wall_rock(p: Vector2, rr: float, inner: bool) -> float:
	var at := Vector3(p.x, 0, p.y)
	var yaw := _rng.randf() * TAU
	var n := "sea_rock_big"
	var y := -0.15
	match theme:
		"pirate":
			if inner and _rng.randf() < 0.5:
				n = PIRATE_ISLAND_NAMES[_rng.randi() % PIRATE_ISLAND_NAMES.size()]
				y = 0.0
			else:
				n = ["rocks_a", "rocks_b", "rocks_sand_a", "rocks_sand_b"][_rng.randi() % 4]
				y = -0.1
		"space":
			n = ["meteor_1", "meteor_2", "meteor_3"][_rng.randi() % 3]
			y = 0.75
	var s := rr / (maxf(_foot(n), 0.1) * prop_scale)
	_add(n, at, yaw, s, y)
	return _top(n, s, y)


func _foot(n: String) -> float:
	var pts: Array = _parts.get(n, [])
	var box := AABB()
	var first := true
	for pt in pts:
		var a := (pt[1] as Transform3D) * (pt[0] as Mesh).get_aabb()
		box = a if first else box.merge(a)
		first = false
	return (box.size.x + box.size.z) * 0.25


func _build_walls() -> void:
	var hx := half_size.x
	var hz := half_size.y
	var edges := [[Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(0, -1)],
		[Vector2(hx, -hz), Vector2(hx, hz), Vector2(1, 0)],
		[Vector2(hx, hz), Vector2(-hx, hz), Vector2(0, 1)],
		[Vector2(-hx, hz), Vector2(-hx, -hz), Vector2(-1, 0)]]
	for e in edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var out: Vector2 = e[2]
		var n := int(a.distance_to(b) / wall_gap) + 1
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			for row in 2:
				var q := p + out * (1.4 + row * 2.2) + Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6)) * (row + 1)
				if theme == "pirate":
					var rname: String = ["rocks_sand_a", "rocks_sand_b", "rocks_a", "rocks_b"][_rng.randi() % 4]
					_add(rname, Vector3(q.x, 0, q.y), _rng.randf() * TAU, _rng.randf_range(0.45, 0.68), -0.1)
				elif theme == "space":
					var mwall: String = ["meteor_1", "meteor_2", "meteor_3"][_rng.randi() % 3]
					_add(mwall, Vector3(q.x, 0, q.y), _rng.randf() * TAU, _rng.randf_range(0.95, 1.45), 0.75)
				else:
					_add("sea_rock_big", Vector3(q.x, 0, q.y), _rng.randf() * TAU, _rng.randf_range(1.6, 2.4), -0.15)


func _add(n: String, at: Vector3, yaw: float, s: float, y := 0.0) -> void:
	_add_basis(n, at, Basis(Vector3.UP, yaw), s, y, true)


func _add_basis(n: String, at: Vector3, rot: Basis, s: float, y := 0.0, jitter := true) -> void:
	var pts: Array = _parts.get(n, [])
	if pts.is_empty():
		return
	var sc := s * prop_scale * (_rng.randf_range(0.92, 1.08) if jitter else 1.0)
	var base := Transform3D(rot.scaled(Vector3.ONE * sc), Vector3(at.x, y, at.z))
	for i in pts.size():
		var key := "%s:%d" % [n, i]
		(_part_xforms[key].list as Array).append(base * (pts[i][1] as Transform3D))


func _flush() -> void:
	for key in _part_xforms:
		var entry: Dictionary = _part_xforms[key]
		var list: Array = entry.list
		if list.is_empty():
			continue
		_multi(key.replace(":", "_"), entry.mesh, list)


func _multi(n: String, mesh: Mesh, list: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = n
	mmi.multimesh = mm
	add_child(mmi)
	return mmi


func _vcol_mesh(src: Mesh) -> Mesh:
	var mesh := src.duplicate() as Mesh
	for i in mesh.get_surface_count():
		var base := mesh.surface_get_material(i)
		var mat := (base.duplicate() if base else StandardMaterial3D.new()) as StandardMaterial3D
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.80
		mesh.surface_set_material(i, mat)
	return mesh


func _sway_mesh(src: Mesh, n: String) -> Mesh:
	var mesh := src.duplicate() as Mesh
	var h := maxf(mesh.get_aabb().end.y, 0.1)
	for i in mesh.get_surface_count():
		var base := mesh.surface_get_material(i) as BaseMaterial3D
		var sm := ShaderMaterial.new()
		sm.shader = SWAY
		sm.set_shader_parameter("albedo", base.albedo_color if base else Color(0.3, 0.6, 0.3))
		sm.set_shader_parameter("height", h)
		sm.set_shader_parameter("sway", SWAYING[n] * h)
		mesh.surface_set_material(i, sm)
	return mesh


const _NAV_BIG := 1 << 30
var _nav_pw := 0
var _nav_step := PackedInt32Array()
var _nav_side_a := PackedInt32Array()
var _nav_side_b := PackedInt32Array()


func _build_nav() -> void:
	_nav_w = int(ceil(half_size.x * 2.0 / NAV_CELL))
	_nav_h = int(ceil(half_size.y * 2.0 / NAV_CELL))
	_nav_pw = _nav_w + 2
	var n := _nav_pw * (_nav_h + 2)
	_nav_free.resize(n)
	_nav_free.fill(0)
	_nav_dist.resize(n)
	for z in _nav_h:
		for x in _nav_w:
			_nav_free[(z + 1) * _nav_pw + x + 1] = 1 if is_free(nav_center(Vector2i(x, z)), NAV_INFLATE) else 0
	var w := _nav_pw
	_nav_step = PackedInt32Array([1, -1, w, -w, w + 1, w - 1, -w + 1, -w - 1])
	_nav_side_a = PackedInt32Array([0, 0, 0, 0, 1, -1, 1, -1])
	_nav_side_b = PackedInt32Array([0, 0, 0, 0, w, w, -w, -w])
	_nav_target = Vector2i(-9999, -9999)


func nav_cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(floori((p.x + half_size.x) / NAV_CELL), 0, _nav_w - 1),
		clampi(floori((p.z + half_size.y) / NAV_CELL), 0, _nav_h - 1))


func nav_center(c: Vector2i) -> Vector3:
	return Vector3(-half_size.x + (c.x + 0.5) * NAV_CELL, 0.0, -half_size.y + (c.y + 0.5) * NAV_CELL)


func _nav_i(c: Vector2i) -> int:
	return (c.y + 1) * _nav_pw + c.x + 1


func nav_is_free(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < _nav_w and c.y < _nav_h and _nav_free[_nav_i(c)] == 1


func nav_cost(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= _nav_w or c.y >= _nav_h:
		return _NAV_BIG
	return _nav_dist[_nav_i(c)]


func nav_fill(tc: Vector2i) -> void:
	_nav_target = tc
	_nav_frame = Engine.get_physics_frames()
	_nav_dist.fill(_NAV_BIG)
	var src := tc
	if not nav_is_free(src):
		var found := false
		for ring in range(1, 4):
			for dz in range(-ring, ring + 1):
				for dx in range(-ring, ring + 1):
					if not found and nav_is_free(tc + Vector2i(dx, dz)):
						src = tc + Vector2i(dx, dz)
						found = true
		if not found:
			return
	var si := _nav_i(src)
	_nav_dist[si] = 0
	var buckets: Array = [PackedInt32Array([si]), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var cost := 0
	var pending := 1
	while pending > 0:
		var b: PackedInt32Array = buckets[cost & 3]
		buckets[cost & 3] = PackedInt32Array()
		pending -= b.size()
		var nb2: PackedInt32Array = buckets[(cost + 2) & 3]
		var nb3: PackedInt32Array = buckets[(cost + 3) & 3]
		for idx in b:
			if _nav_dist[idx] != cost:
				continue
			for k in 8:
				var ni: int = idx + _nav_step[k]
				if _nav_free[ni] == 0:
					continue
				var nc := cost + 2
				if k >= 4:
					if _nav_free[idx + _nav_side_a[k]] == 0 or _nav_free[idx + _nav_side_b[k]] == 0:
						continue
					nc = cost + 3
				if nc < _nav_dist[ni]:
					_nav_dist[ni] = nc
					if k >= 4:
						nb3.append(ni)
					else:
						nb2.append(ni)
					pending += 1
		buckets[(cost + 2) & 3] = nb2
		buckets[(cost + 3) & 3] = nb3
		cost += 1


func nav_dir(from: Vector3, target: Vector3, prefer: Vector3) -> Vector3:
	if _nav_w == 0:
		return Vector3.ZERO
	var tc := nav_cell(target)
	if tc != _nav_target:
		if _nav_target.x < -9000 or Engine.get_physics_frames() - _nav_frame >= NAV_EVERY:
			nav_fill(tc)
		elif absi(tc.x - _nav_target.x) + absi(tc.y - _nav_target.y) > 4:
			return Vector3.ZERO
	var c := nav_cell(from)
	var here := _NAV_BIG
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			here = mini(here, nav_cost(c + Vector2i(dx, dz)))
	if here >= _NAV_BIG:
		return Vector3.ZERO
	nav_len = here * NAV_CELL * 0.5
	var best := Vector3.ZERO
	var best_key := INF
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var n := c + Vector2i(dx, dz)
			var d := nav_cost(n)
			if d >= _NAV_BIG or d > here + 3:
				continue
			var to: Vector3 = nav_center(n) - from
			to.y = 0.0
			if to.length_squared() < 0.09:
				continue
			var key := d * 10.0 - to.normalized().dot(prefer)
			if key < best_key and not blocks_segment(from, from + to, 0.15):
				best_key = key
				best = to.normalized()
	return best
