extends Camera3D

@export var target: Node3D
@export var offset := Vector3(0, 12, 6)
@export var follow_speed := 7.0
@export var shake_decay := 5.0

var _shake := 0.0
var bounds := Rect2()
var _kick := Vector2.ZERO
var _kick_v := Vector2.ZERO
var _base_fov := 50.0
var _zoom := 0.0
var _zoom_v := 0.0


func _ready() -> void:
	_base_fov = fov
	if target:
		global_position = target.global_position + offset
		look_at(target.global_position)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func kick(world_dir: Vector3, amount: float) -> void:
	var d := Vector2(world_dir.x, world_dir.z)
	if d.length() < 0.01:
		d = Vector2(0, 1)
	_kick_v += d.normalized() * amount * 25.0


func zoom_punch(deg: float) -> void:
	_zoom_v += deg * 14.0


func _process(delta: float) -> void:
	if not target:
		return
	var focus := target.global_position
	if bounds.size != Vector2.ZERO:
		focus.x = clampf(focus.x, bounds.position.x, bounds.end.x)
		focus.z = clampf(focus.z, bounds.position.y, bounds.end.y)
	var goal := focus + offset
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	look_at(global_position - offset)
	var left := minf(delta, 0.25)
	while left > 0.0:
		var dt := minf(left, 1.0 / 60.0)
		_kick_v += (-_kick * 320.0 - _kick_v * 22.0) * dt
		_kick += _kick_v * dt
		left -= dt
	h_offset = _kick.x
	v_offset = -_kick.y * 0.6
	if _shake > 0.001:
		h_offset += randf_range(-1.0, 1.0) * _shake
		v_offset += randf_range(-1.0, 1.0) * _shake
		_shake = lerpf(_shake, 0.0, 1.0 - exp(-shake_decay * delta))
	_zoom_v += (-_zoom * 180.0 - _zoom_v * 16.0) * delta
	_zoom += _zoom_v * delta
	fov = clampf(_base_fov + _zoom, 36.0, 72.0)
