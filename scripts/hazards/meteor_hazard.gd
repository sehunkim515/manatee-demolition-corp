class_name MeteorHazard
extends Hazard

@export var width := 0.8
@export var speed := 30.0
@export var length := 44.0
@export var aim_spread := 1.2
@export var fly_height := 1.3
@export var rock_model := "res://assets/models/hazards/meteor.glb"
@export var rock_scale := 0.95
@export var rock_color := Color(1.0, 0.45, 0.15)

var _line_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D
var _edge_mats: Array[StandardMaterial3D] = []
var _rock: Node3D
var _z := 0.0
var _prev_z := 0.0


func _init() -> void:
	telegraph_time = 0.6
	damage = 8
	sounds = {"strike": ["meteor_whoosh"], "hit": ["meteor_impact"]}


func _place() -> void:
	var p: Vector3 = game.player_position()
	var a := randf() * TAU
	var d := Vector3(cos(a), 0.0, sin(a))
	var side := Vector3(-d.z, 0.0, d.x)
	global_position = Vector3(p.x, 0.0, p.z) + side * randf_range(-aim_spread, aim_spread)
	rotation.y = atan2(-d.x, -d.z)


func _telegraph() -> void:
	_line_mat = warn_material(Color(1.0, 0.48, 0.14, 0.0))
	floor_rect(Vector2(width * 0.62, length), _line_mat)
	_core_mat = warn_material(Color(1.0, 0.92, 0.52, 0.0))
	var core := floor_rect(Vector2(width * 0.16, length), _core_mat)
	core.position.y = FLOOR_Y + 0.015
	_edge_mats.clear()
	for sx in [-1.0, 1.0]:
		var em := warn_material(Color(1.0, 0.72, 0.24, 0.0))
		var edge := floor_rect(Vector2(0.08, length), em)
		edge.position = Vector3(sx * width * 0.34, FLOOR_Y + 0.01, 0.0)
		_edge_mats.append(em)


func _telegraph_tick(k: float) -> void:
	var pulse := 0.72 + 0.28 * absf(sin(k * 20.0))
	_line_mat.albedo_color.a = lerpf(0.28, 0.68, k) * pulse
	_core_mat.albedo_color.a = lerpf(0.35, 0.95, k * k) * pulse
	for em in _edge_mats:
		em.albedo_color.a = lerpf(0.45, 0.92, k)


func _strike() -> void:
	_core_mat.albedo_color.a = 0.0
	for em in _edge_mats:
		em.albedo_color.a = 0.25
	_rock = prop(rock_model, true)
	_rock.scale = Vector3.ONE * rock_scale
	add_child(_rock)
	_z = length * 0.5
	_prev_z = _z
	_rock.position = Vector3(0.0, fly_height, _z)


func _strike_tick(delta: float) -> bool:
	_prev_z = _z
	_z -= speed * delta
	_rock.position.z = _z
	_rock.rotate_x(-delta * 12.0)
	_line_mat.albedo_color.a = 0.85 * clampf((_z + length * 0.5) / length, 0.0, 1.0)
	return _z > -length * 0.5


func _hits(pos: Vector3, r: float) -> bool:
	var a := to_global(Vector3(0.0, 0.0, _prev_z))
	var b := to_global(Vector3(0.0, 0.0, _z))
	return flat_segment_distance(pos, a, b) < width * 0.5 + r


func _push_dir(_pos: Vector3) -> Vector3:
	return -global_transform.basis.z


func _reach() -> float:
	return length * 0.5
