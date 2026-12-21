extends Node3D

@export var target: Node3D
@export var floor_mesh: Node3D
@export var chunk_size := 12.0
@export var view_chunks := 2
@export var gardens_per_chunk := Vector2i(0, 2)
@export var loose_per_chunk := Vector2i(2, 4)
@export var landmark_chance := 0.07
@export var arch_chance := 0.05
@export var prop_scale := 1.3
@export var world_seed := 7
@export var clear_radius := 4.0

const P := "res://assets/models/misc/seafloor/"
const SWAY := preload("res://shaders/prop_sway.gdshader")
const WEED := preload("res://shaders/seaweed.gdshader")

const SWAYING := {"seaweed_tall": 0.16, "seaweed_bush": 0.12, "kelp": 0.22, "sea_anemone": 0.05, "coral_fan": 0.03}

var _scenes := {}
var _sway_mats := {}
var _chunks := {}
var _weed_mat: ShaderMaterial


func _ready() -> void:
	if target == null:
		target = get_node_or_null("../Manatee")
	if floor_mesh == null:
		floor_mesh = get_node_or_null("../Floor")
	for n in ["coral_branch", "coral_brain", "coral_fan", "coral_tube", "sea_anemone",
			"seaweed_tall", "seaweed_bush", "kelp", "sea_rock_big", "sea_rock_small", "sea_arch",
			"starfish", "clam_shell", "conch_shell", "shipwreck_hull", "ship_anchor", "ship_wheel",
			"barrel", "treasure_chest", "amphora"]:
		_scenes[n] = load(P + n + ".glb")
	_weed_mat = ShaderMaterial.new()
	_weed_mat.shader = WEED
	_update(true)


func _process(_delta: float) -> void:
	_update(false)


func _update(force: bool) -> void:
	var c := _center_chunk()
	if floor_mesh and target:
		floor_mesh.global_position = Vector3(snappedf(target.global_position.x, 1.0), 0.0,
			snappedf(target.global_position.z, 1.0))
	if not force and _chunks.has(c) and _chunks.size() == (view_chunks * 2 + 1) * (view_chunks * 2 + 1):
		return
	var keep := {}
	for dz in range(-view_chunks, view_chunks + 1):
		for dx in range(-view_chunks, view_chunks + 1):
			var k := c + Vector2i(dx, dz)
			keep[k] = true
			if not _chunks.has(k):
				_chunks[k] = _build_chunk(k)
	for k in _chunks.keys():
		if not keep.has(k):
			_chunks[k].queue_free()
			_chunks.erase(k)


func _center_chunk() -> Vector2i:
	var p := target.global_position if target else Vector3.ZERO
	return Vector2i(floori(p.x / chunk_size), floori(p.z / chunk_size))


func _build_chunk(k: Vector2i) -> Node3D:
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [k.x, k.y]
	add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(k.x, k.y, world_seed))
	var origin := Vector3(k.x * chunk_size, 0.0, k.y * chunk_size)

	var r := rng.randf()
	if r < landmark_chance:
		_wreck_corner(root, rng, origin + _inner(rng, 3.0))
	elif r < landmark_chance + arch_chance:
		var at := origin + _inner(rng, 3.0)
		_put(root, "sea_arch", at, rng.randf() * TAU, rng.randf_range(1.1, 1.3), rng)
		_put(root, "seaweed_bush", at + Vector3(1.6, 0, 0.6), rng.randf() * TAU, 1.0, rng)

	for i in rng.randi_range(gardens_per_chunk.x, gardens_per_chunk.y):
		_garden(root, rng, origin + _inner(rng, 2.0))

	for i in rng.randi_range(loose_per_chunk.x, loose_per_chunk.y):
		var at := origin + _inner(rng, 0.5)
		var pick := rng.randf()
		if pick < 0.3:
			_put(root, "sea_rock_small", at, rng.randf() * TAU, rng.randf_range(0.7, 1.4), rng)
		elif pick < 0.45:
			_put(root, "starfish", at, rng.randf() * TAU, rng.randf_range(0.9, 1.2), rng)
		elif pick < 0.58:
			_put(root, ["clam_shell", "conch_shell"][rng.randi() % 2], at, rng.randf() * TAU, 0.9, rng)
		else:
			_weed_tuft(root, rng, at)
	return root


func _garden(root: Node3D, rng: RandomNumberGenerator, at: Vector3) -> void:
	var rock: String = ["sea_rock_big", "sea_rock_small", "sea_rock_small"][rng.randi() % 3]
	_put(root, rock, at, rng.randf() * TAU, rng.randf_range(0.4, 0.55) if rock == "sea_rock_big" else rng.randf_range(0.8, 1.2), rng)
	var corals := ["coral_branch", "coral_brain", "coral_fan", "coral_tube", "sea_anemone",
		"sea_anemone", "seaweed_bush", "seaweed_tall", "kelp"]
	for i in rng.randi_range(2, 4):
		var a := rng.randf() * TAU
		var d := rng.randf_range(1.0, 2.4)
		var n: String = corals[rng.randi() % corals.size()]
		var s := 0.55 if n == "kelp" else rng.randf_range(0.8, 1.15)
		_put(root, n, at + Vector3(cos(a) * d, 0, sin(a) * d), rng.randf() * TAU, s, rng)
	if rng.randf() < 0.5:
		var a := rng.randf() * TAU
		_put(root, "starfish", at + Vector3(cos(a), 0, sin(a)) * 2.8, rng.randf() * TAU, 1.0, rng)
	if rng.randf() < 0.4:
		_weed_tuft(root, rng, at + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)))


func _wreck_corner(root: Node3D, rng: RandomNumberGenerator, at: Vector3) -> void:
	var yaw := rng.randf() * TAU
	var hull := _put(root, "shipwreck_hull", at, yaw, 1.15, rng)
	if hull:
		hull.position.y = -0.35
		hull.rotation.z = rng.randf_range(-0.12, 0.12)
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	_put(root, "barrel", at + side * 2.6 + fwd * 0.8, rng.randf() * TAU, 1.0, rng)
	var extra: String = ["ship_anchor", "treasure_chest", "amphora", "ship_wheel"][rng.randi() % 4]
	var e := _put(root, extra, at - side * 2.4 - fwd * 0.6, rng.randf() * TAU, 1.0, rng)
	if e and extra in ["ship_anchor", "ship_wheel"]:
		e.rotation.x = -PI / 2.0 + 0.15
		e.position.y = 0.08
	_put(root, "amphora", at + fwd * 2.4, rng.randf() * TAU, 0.9, rng)
	_put(root, "seaweed_bush", at - fwd * 2.2 + side * 1.0, rng.randf() * TAU, 1.0, rng)


func _weed_tuft(root: Node3D, rng: RandomNumberGenerator, at: Vector3) -> void:
	for j in rng.randi_range(2, 4):
		var h := rng.randf_range(0.5, 1.1)
		var blade := BoxMesh.new()
		blade.size = Vector3(0.1, h, 0.04)
		blade.subdivide_height = 6
		var m := MeshInstance3D.new()
		m.mesh = blade
		m.material_override = _weed_mat
		m.set_instance_shader_parameter("height", h)
		m.position = at + Vector3(rng.randf_range(-0.3, 0.3), h * 0.5, rng.randf_range(-0.3, 0.3))
		m.rotation.y = rng.randf() * TAU
		root.add_child(m)


func _put(root: Node3D, n: String, at: Vector3, yaw: float, s: float, rng: RandomNumberGenerator) -> Node3D:
	if Vector2(at.x, at.z).length() < clear_radius:
		return null
	var node := (_scenes[n] as PackedScene).instantiate() as Node3D
	node.position = Vector3(at.x, 0.0, at.z)
	node.rotation.y = yaw
	node.scale = Vector3.ONE * s * prop_scale * rng.randf_range(0.92, 1.08)
	root.add_child(node)
	if SWAYING.has(n):
		_make_sway(node, n)
	return node


func _make_sway(node: Node3D, n: String) -> void:
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var h := maxf(m.mesh.get_aabb().end.y, 0.1)
		for i in m.mesh.get_surface_count():
			var key := "%s:%d" % [n, i]
			if not _sway_mats.has(key):
				var src := m.mesh.surface_get_material(i) as BaseMaterial3D
				var sm := ShaderMaterial.new()
				sm.shader = SWAY
				sm.set_shader_parameter("albedo", src.albedo_color if src else Color(0.3, 0.6, 0.3))
				sm.set_shader_parameter("height", h)
				sm.set_shader_parameter("sway", SWAYING[n] * h)
				_sway_mats[key] = sm
			m.set_surface_override_material(i, _sway_mats[key])


func _inner(rng: RandomNumberGenerator, margin: float) -> Vector3:
	return Vector3(rng.randf_range(margin, chunk_size - margin), 0.0, rng.randf_range(margin, chunk_size - margin))
