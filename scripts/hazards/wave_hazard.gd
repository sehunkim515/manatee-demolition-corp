class_name WaveHazard
extends Hazard

@export var width := 4.0
@export var speed := 14.0
@export var wall_thickness := 2.5
@export var wall_height := 1.8
@export var aim_spread := 1.5
@export var wall_model := "res://assets/models/hazards/wave_wall.glb"

var _length := 0.0
var _band: MeshInstance3D
var _band_mat: StandardMaterial3D
var _rail_mats: Array[StandardMaterial3D] = []
var _flow_bars: Array[MeshInstance3D] = []
var _wall: Node3D
var _z := 0.0


func _init() -> void:
	telegraph_time = 1.5
	damage = 15
	push = 6.0
	sounds = {"strike": ["wave_rush"]}


func _place() -> void:
	var half: Vector2 = game.arena.half_size
	var p: Vector3 = game.player_position()
	var across := randf() < 0.5
	var dir_sign := 1.0 if randf() < 0.5 else -1.0
	var off := randf_range(-aim_spread, aim_spread)
	if across:
		_length = half.x * 2.0
		global_position = Vector3(0.0, 0.0, clampf(p.z + off, -half.y, half.y))
		rotation.y = atan2(-dir_sign, 0.0)
	else:
		_length = half.y * 2.0
		global_position = Vector3(clampf(p.x + off, -half.x, half.x), 0.0, 0.0)
		rotation.y = atan2(0.0, dir_sign)


func _telegraph() -> void:
	_band_mat = warn_material(Color(0.55, 0.88, 1.0, 0.0))
	_band = floor_rect(Vector2(width, _length), _band_mat)
	_rail_mats.clear()
	_flow_bars.clear()
	var rail_mesh := Fx.curved_ribbon_mesh(0.24, _length, 9.0, 0.16, 48)
	for sxi in 2:
		var sx := -1.0 if sxi == 0 else 1.0
		var rmat := warn_material(Color(0.85, 0.98, 1.0, 0.72))
		var rail := MeshInstance3D.new()
		rail.mesh = rail_mesh
		rail.material_override = rmat
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rail.position = Vector3(sx * width * 0.5, FLOOR_Y + 0.015, _length * 0.5)
		add_child(rail)
		_rail_mats.append(rmat)
	var bmat := warn_material(Color(0.92, 0.99, 1.0, 0.68))
	_rail_mats.append(bmat)
	var crest_m := Fx.wave_crest_mesh(width * 0.62, 0.65, 0.16)
	for i in 5:
		var bar := MeshInstance3D.new()
		bar.mesh = crest_m
		bar.material_override = bmat
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.position = Vector3(0.0, FLOOR_Y + 0.02, 0.0)
		bar.scale = Vector3(width * 0.25, 0.25, 0.75)
		add_child(bar)
		bar.set_meta("phase", float(i) / 5.0)
		_flow_bars.append(bar)


func _telegraph_tick(k: float) -> void:
	_band_mat.albedo_color.a = 0.16 + 0.28 * absf(sin(k * k * 14.0))
	for rm in _rail_mats:
		rm.albedo_color.a = 0.50 + 0.40 * absf(sin(k * 12.0))
	for bar in _flow_bars:
		var u := fposmod(float(bar.get_meta("phase")) + k * 2.2, 1.0)
		bar.position.z = lerpf(_length * 0.46, -_length * 0.46, u)


func _strike() -> void:
	_band_mat.albedo_color.a = 0.18
	for bar in _flow_bars:
		bar.visible = false
	_wall = prop(wall_model, true)
	_wall.scale = Vector3(width / 3.96, wall_height / 1.813, wall_thickness / 2.61)
	add_child(_wall)
	_z = _length * 0.5 + wall_thickness
	_wall.position = Vector3(0.0, 0.0, _z)


func _strike_tick(delta: float) -> bool:
	_z -= speed * delta
	_wall.position.z = _z
	return _z > -_length * 0.5 - wall_thickness


func _hits(pos: Vector3, r: float) -> bool:
	var l := to_local(Vector3(pos.x, 0.0, pos.z))
	return absf(l.x) < width * 0.5 + r and absf(l.z - _z) < wall_thickness * 0.5 + r


func _push_dir(_pos: Vector3) -> Vector3:
	return -global_transform.basis.z


func _reach() -> float:
	return _length * 0.5
