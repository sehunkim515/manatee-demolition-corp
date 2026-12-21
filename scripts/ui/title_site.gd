class_name TitleSite
extends Node3D

const MOVES := preload("res://scripts/player/manatee_moves.gd")
const CITY := "res://assets/models/misc/city/"
const SEA := "res://assets/models/misc/seafloor/"
const MANATEE_AT := Vector3(-2.3, 1.38, 1.2)
const MANATEE_YAW := 35.0
const CAM_AT := Vector3(-0.4, 3.1, -6.2)
const CAM_LOOK := Vector3(-1.0, 1.0, 1.6)
const SMASH_EVERY := Vector2(3.2, 5.0)
const HITS_TO_BREAK := 3
const JUNK_KINDS := ["toaster", "wheel", "alarm_clock", "desk_fan", "soda_can", "bowling_ball"]

var title: Node3D
var _manatee: Node3D
var _moves: Node
var _junk: JunkLook
var _junk_at := Vector3.ZERO
var _hits := 0
var _next := 1.5
var _respawn := -1.0
var _debris: Node3D
var _kind := 0


func setup(t: Node3D) -> void:
	title = t
	name = "TitleSite"
	process_priority = 10
	t.add_child(self)
	_manatee = t.get_node("Manatee")
	_debris = Node3D.new()
	_debris.name = "Debris"
	add_child(_debris)
	var floor_deco := t.get_node_or_null("Seafloor")
	if floor_deco:
		floor_deco.queue_free()
	_manatee.set("weed_spots", [] as Array[Vector3])
	_manatee.position = MANATEE_AT
	_manatee.rotation.y = deg_to_rad(MANATEE_YAW)
	_manatee.set("_base_yaw", _manatee.rotation.y)
	var cam := t.get_node("Camera") as Camera3D
	cam.position = CAM_AT
	cam.look_at(CAM_LOOK)
	_sea()
	_props()
	_hammer.call_deferred()


func _env() -> Environment:
	return (title.get_node("WorldEnvironment") as WorldEnvironment).environment


func _sea() -> void:
	var e := _env()
	e.fog_depth_begin = 9.0
	e.fog_depth_end = 40.0


func _put(path: String, at: Vector3, h: float, yaw := 0.0, lean := Vector3.ZERO) -> Node3D:
	var ps := load(path) as PackedScene
	if ps == null:
		push_warning("TitleSite: no " + path)
		return null
	var n := ps.instantiate() as Node3D
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(n)
	var box := _aabb(n)
	var k := h / maxf(box.size.y, 0.01)
	n.scale = Vector3.ONE * k
	n.position = Vector3(-(box.position.x + box.size.x * 0.5) * k, -box.position.y * k, -(box.position.z + box.size.z * 0.5) * k)
	holder.position = at
	holder.rotation_degrees = Vector3(lean.x, yaw, lean.z)
	ArtLook.apply_tree(holder)
	return holder


static func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var t := n.global_transform.affine_inverse() * m.global_transform if n.is_inside_tree() else _rel(n, m)
		var b := t * m.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


static func _rel(root: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _props() -> void:
	seed(11)
	var C := CITY + "kenney_commercial/"
	var I := CITY + "kenney_industrial/"
	var R := CITY + "kenney_roads/"
	_put(C + "building_skyscraper_e.glb", Vector3(-7.5, -1.0, 15.0), 11.0, 15.0, Vector3(0, 0, 9))
	_put(C + "building_d.glb", Vector3(3.5, -1.5, 12.0), 6.5, -10.0, Vector3(-11, 0, -6))
	_put(C + "building_skyscraper_b.glb", Vector3(10.0, 0, 20.0), 13.0, 0.0, Vector3(0, 0, -5))
	_put(C + "low_detail_building_c.glb", Vector3(-1.0, 0, 24.0), 9.0)
	_put(I + "shipping_container_a.glb", Vector3(-4.5, 0, 7.0), 1.3, 35.0)
	_site_fence(7.5, ["construction_fence", "construction_barrier"])
	_rubble(Vector3(0.5, 0, 9.0), 6)
	for p in [Vector3(1.4, 0, 1.0), Vector3(-0.4, 0, 3.4), Vector3(-4.9, 0, 0.3), Vector3(3.4, 0, -0.8)]:
		_put(R + "construction_cone.glb", p, 0.75, randf() * 360.0)
	_put(R + "road_sign_object_warning.glb", Vector3(4.6, 0, 3.2), 1.9, -25.0)
	randomize()


func _site_fence(z: float, kinds: Array) -> void:
	for i in 9:
		var x := -9.0 + i * 2.6
		var k: String = kinds[i % kinds.size()]
		_put(CITY + "kenney_roads/" + k + ".glb", Vector3(x, 0, z + sin(i * 1.7) * 0.4), 1.4, randf_range(-6, 6))


func _rubble(at: Vector3, n: int) -> void:
	for i in n:
		var p := at + Vector3(randf_range(-4.0, 4.0), 0, randf_range(-1.5, 1.5))
		var path := SEA + ("sea_rock_big.glb" if i % 3 == 0 else "sea_rock_small.glb")
		_put(path, p, randf_range(0.6, 1.6), randf() * 360.0, Vector3(randf_range(-20, 20), 0, randf_range(-20, 20)))


func _hammer() -> void:
	var vis := _manatee.get("_visual") as Node3D
	if vis == null:
		return
	vis.name = "Visual"
	var model := vis.get_child(0) as Node3D
	if model:
		model.name = "Model"
	_moves = MOVES.new()
	_moves.name = "Moves"
	_moves.hammer_tier = 4
	_manatee.add_child(_moves)
	_moves.set_physics_process(false)
	_moves.hit.connect(_on_hit)
	_junk_at = _manatee.global_transform * Vector3(0, 0, -1.3)
	_junk_at.y = 0.0
	_spawn_junk()


func _spawn_junk() -> void:
	_junk = JunkLook.new()
	_junk.debris_parent = _debris
	add_child(_junk)
	_junk.setup(JUNK_KINDS[_kind % JUNK_KINDS.size()], 0.85)
	_kind += 1
	_junk.global_position = _junk_at + Vector3(0, 0.42, 0)
	_hits = 0
	_junk.scale = Vector3.ONE * 0.01
	create_tween().tween_property(_junk, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _moves == null:
		return
	_moves._physics_process(delta)
	if _respawn >= 0.0:
		_respawn -= delta
		if _respawn < 0.0:
			_spawn_junk()
		return
	_next -= delta
	if _next <= 0.0 and not _moves.busy() and _junk != null:
		_moves.play(MOVES.SLAMS[_hits % MOVES.SLAMS.size()])
		_next = randf_range(SMASH_EVERY.x, SMASH_EVERY.y) if _hits + 1 >= HITS_TO_BREAK else 0.75


func _on_hit(_move: StringName, at: Vector3, _r: float) -> void:
	if _junk == null:
		return
	var dir := (_junk.global_position - _manatee.global_position)
	_hits += 1
	var cat := _junk.category
	if _hits >= HITS_TO_BREAK:
		_junk.break_apart(_debris, dir, 1.6)
		Audio.play_sfx(JunkKinds.break_sfx(cat), at)
		_junk.queue_free()
		_junk = null
		_respawn = 1.4
	else:
		_junk.hit(dir, 1.0)
		Audio.play_sfx(JunkKinds.hit_sfx(cat), at)
