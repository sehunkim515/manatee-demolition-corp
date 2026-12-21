class_name TempBoss
extends Boss

const CANNON := preload("res://scripts/hazards/cannonball_hazard.gd")
const METEOR := preload("res://scripts/hazards/meteor_hazard.gd")
const WAVE := preload("res://scripts/hazards/wave_hazard.gd")

const STRIKE_R := 2.2
const STRIKE_SPREAD := 3.5
const SHOCK_R_MULT := 1.7

var _list: PackedStringArray
var _aim := Vector3.FORWARD
var _spots: Array[Vector3] = []
var _turn := 0
var _slammed := false

var _is_space := false
var _is_ghost := false
var _is_drill := false
var _is_mothership := false
var _is_broadside := false
var _base_scale := Vector3.ONE
var _base_y := 0.0
var _pose_spin := 0.0
var _wake_t := 0.0
var _wu_progress := 0.0


func _setup() -> void:
	var ty: EnemyType = enemy.type
	_list = ty.boss_patterns if not ty.boss_patterns.is_empty() else PackedStringArray(["ram"])
	phase_at = [0.5]
	var sid: String = enemy.sound_id
	_is_space = ty.region == 3 or sid.begins_with("space_")
	_is_ghost = sid == "ship_ghost"
	_is_drill = sid == "space_midboss_drill"
	_is_mothership = sid == "space_boss_mothership"
	_is_broadside = sid == "ship_pirate_medium" or sid == "space_cruiser_carrier"
	_base_scale = Vector3.ONE * ty.model_scale
	_base_y = _model.position.y


func pattern_count() -> int:
	return _list.size()


func _choose_pattern(_dir: Vector3, dist: float) -> int:
	if enemy.type.close_slam and dist < enemy.type.bite_radius + 1.5 and not _slammed:
		_slammed = true
		return -1
	_slammed = false
	var p := _turn % _list.size()
	_turn += 1
	return p


func _name(p: int) -> String:
	return "slam" if p < 0 else _list[p]


func _tick(delta: float) -> void:
	if _dash_t > 0.0:
		if _is_drill:
			_model.rotation.y = deg_to_rad(enemy.type.model_yaw) + sin(_t * 22.0) * 0.25
		_model.rotation.x = lerpf(_model.rotation.x, -0.18, 1.0 - exp(-16.0 * delta))
		_model.rotation.z = sin(_t * 36.0) * (0.06 if _is_drill else 0.03)
		_model.scale = _model.scale.lerp(Vector3(_base_scale.x * 0.94, _base_scale.y * 0.94, _base_scale.z * 1.12), 1.0 - exp(-14.0 * delta))
		_wake_t -= delta
		if _wake_t <= 0.0:
			_wake_t = 0.11
			var t_wake: EnemyType = enemy.type
			var back_pos: Vector3 = enemy.global_position - _dash_dir * (t_wake.radius * 0.8)
			if _is_space:
				Fx.spark(game.fx_root, Vector3(back_pos.x, 0.5, back_pos.z))
				Fx.wake_plume(game.fx_root, back_pos, _dash_dir, t_wake.radius * 0.72, Color(0.62, 0.92, 1.0, 0.76))
			else:
				Fx.wake_plume(game.fx_root, back_pos, _dash_dir, t_wake.radius * 0.85)


func _approach_tick(delta: float) -> void:
	_animate_cruise(1.0, delta)


func _rest_tick(delta: float) -> void:
	_animate_cruise(0.45, delta)


func _animate_cruise(intensity: float, delta: float) -> void:
	var spd := (1.35 if phase > 0 else 1.0) * intensity
	if _is_mothership:
		_pose_spin += delta * 0.65 * (1.4 if phase > 0 else 1.0)
		_model.rotation.y = deg_to_rad(enemy.type.model_yaw) + _pose_spin
		_model.position.y = lerpf(_model.position.y, _base_y + sin(_t * 2.2) * 0.16, 1.0 - exp(-8.0 * delta))
		_model.rotation.x = lerpf(_model.rotation.x, sin(_t * 1.7) * 0.06 * spd, 1.0 - exp(-7.0 * delta))
		_model.rotation.z = lerpf(_model.rotation.z, cos(_t * 1.4) * 0.06 * spd, 1.0 - exp(-7.0 * delta))
	elif _is_broadside:
		_model.rotation.y = lerpf(_model.rotation.y, deg_to_rad(enemy.type.model_yaw) + PI * 0.45, 1.0 - exp(-5.0 * delta))
		_model.position.y = lerpf(_model.position.y, _base_y + (0.18 if _is_space else 0.04) + sin(_t * 2.4) * 0.09, 1.0 - exp(-8.0 * delta))
		_model.rotation.x = lerpf(_model.rotation.x, sin(_t * 1.6) * 0.05 * spd, 1.0 - exp(-6.0 * delta))
		_model.rotation.z = lerpf(_model.rotation.z, cos(_t * 2.1) * 0.10 * spd, 1.0 - exp(-6.0 * delta))
	elif _is_space:
		_model.position.y = lerpf(_model.position.y, _base_y + sin(_t * 3.1) * 0.12, 1.0 - exp(-9.0 * delta))
		_model.rotation.x = lerpf(_model.rotation.x, -0.05 * spd + sin(_t * 2.4) * 0.04, 1.0 - exp(-8.0 * delta))
		var bank := sin(_t * 2.1) * (0.09 if not _is_drill else 0.06)
		_model.rotation.z = lerpf(_model.rotation.z, bank, 1.0 - exp(-8.0 * delta))
	elif _is_ghost:
		_model.position.y = lerpf(_model.position.y, _base_y + 0.14 + sin(_t * 2.6) * 0.15, 1.0 - exp(-8.0 * delta))
		_model.rotation.x = lerpf(_model.rotation.x, sin(_t * 1.8) * 0.075 * spd, 1.0 - exp(-6.0 * delta))
		_model.rotation.z = lerpf(_model.rotation.z, cos(_t * 2.0) * 0.11 * spd, 1.0 - exp(-6.0 * delta))
	else:
		_model.position.y = lerpf(_model.position.y, _base_y + sin(_t * 2.5) * 0.07, 1.0 - exp(-8.0 * delta))
		_model.rotation.x = lerpf(_model.rotation.x, sin(_t * 1.9) * 0.065 * spd, 1.0 - exp(-7.0 * delta))
		_model.rotation.z = lerpf(_model.rotation.z, sin(_t * 2.4) * 0.115 * spd, 1.0 - exp(-7.0 * delta))
	_model.scale = _model.scale.lerp(_base_scale, 1.0 - exp(-9.0 * delta))


func _telegraph(p: int, dir: Vector3) -> void:
	_aim = dir
	_wu_progress = 0.0
	var t: EnemyType = enemy.type
	match _name(p):
		"ram":
			_add_line_marker(enemy.global_position, dir, t.dash_speed * t.dash_time)
		"strike":
			_spots.clear()
			var at: Vector3 = game.player_position()
			_spots.append(at)
			for i in 2:
				var a := randf() * TAU
				_spots.append(game.arena.confine(at + Vector3(cos(a), 0, sin(a)) * STRIKE_SPREAD, 1.0))
			for s in _spots:
				_add_ring_marker(s, STRIKE_R)
		"shockwave":
			_add_ring_marker(enemy.global_position, t.bite_radius * SHOCK_R_MULT)
		"slam":
			_add_ring_marker(enemy.global_position + dir * 2.2, t.bite_radius)
		_:
			_add_ring_marker(enemy.global_position, t.radius + 1.2)


func _telegraph_tick(dir: Vector3, delta: float) -> void:
	var kind := _name(_pattern)
	if kind == "slam":
		_aim = dir
	_wu_progress = clampf(_wu_progress + delta / maxf(windup(), 0.1), 0.0, 1.0)
	var vib := sin(_t * 52.0) * 0.05 * _wu_progress
	match kind:
		"ram":
			if _is_drill:
				_model.rotation.x = lerpf(_model.rotation.x, -0.14, 1.0 - exp(-8.0 * delta))
				_model.position.x = vib * 1.4
				_model.scale = _base_scale * Vector3(1.0 + 0.08 * _wu_progress, 1.0 - 0.06 * _wu_progress, 1.0 - 0.10 * _wu_progress)
			else:
				_model.rotation.x = lerpf(_model.rotation.x, 0.24, 1.0 - exp(-8.0 * delta))
				_model.position.x = vib
				_model.scale = _base_scale * Vector3(1.0, 1.0 + 0.06 * _wu_progress, 1.0 - 0.10 * _wu_progress)
		"summon":
			_model.position.y = lerpf(_model.position.y, _base_y + 0.45 * _wu_progress, 1.0 - exp(-7.0 * delta))
			_model.rotation.z = sin(_t * 14.0) * 0.14
			_model.scale = _base_scale * (1.0 + 0.08 * sin(_t * 18.0))
		"strike", "cannon":
			var side := 1.0 if (_turn % 2 == 0) else -1.0
			_model.rotation.z = lerpf(_model.rotation.z, side * 0.30 * _wu_progress, 1.0 - exp(-9.0 * delta))
			_model.rotation.x = lerpf(_model.rotation.x, 0.14, 1.0 - exp(-7.0 * delta))
			_model.position.x = vib * 0.8
		"shockwave", "slam":
			_model.position.y = lerpf(_model.position.y, _base_y + 0.72 * _wu_progress, 1.0 - exp(-8.0 * delta))
			_model.rotation.x = lerpf(_model.rotation.x, 0.32 * _wu_progress, 1.0 - exp(-8.0 * delta))
			_model.position.x = vib * 1.1
		_:
			_model.position.y = lerpf(_model.position.y, _base_y + 0.38 * _wu_progress, 1.0 - exp(-7.0 * delta))
			_model.rotation.x = lerpf(_model.rotation.x, 0.22, 1.0 - exp(-7.0 * delta))
	if _is_mothership:
		_pose_spin += delta * (1.2 + 2.5 * _wu_progress)
		_model.rotation.y = deg_to_rad(enemy.type.model_yaw) + _pose_spin


func _attack(p: int) -> void:
	_model.position.x = 0.0
	var t: EnemyType = enemy.type
	var pos := enemy.global_position
	match _name(p):
		"ram":
			_wake_t = 0.0
			_dash(_aim)
		"summon":
			_model.position.y = _base_y
			_model.scale = _base_scale * Vector3(1.18, 0.84, 1.18)
			Fx.pop(game.fx_root, Vector3(pos.x, 0.6, pos.z), t.radius * 1.1)
			if t.summon_type:
				game.summon_ring(t.summon_type, t.summon_count, t.summon_ring)
				Audio.play_sfx("coelacanth_call", pos)
		"strike":
			_model.rotation.z = -_model.rotation.z * 0.4
			_model.scale = _base_scale * Vector3(1.12, 0.90, 1.12)
			for s in _spots:
				if _is_space:
					Fx.zap(game.fx_root, pos + Vector3(0.0, 1.1, 0.0), s + Vector3(0.0, 0.4, 0.0))
				Fx.spark(game.fx_root, s + Vector3.UP * 0.5)
				_ring_hit(s, STRIKE_R, t.pattern_damage)
		"shockwave":
			_model.position.y = _base_y
			_model.rotation.x = -0.18
			_model.scale = _base_scale * Vector3(1.26, 0.74, 1.26)
			Fx.pop(game.fx_root, Vector3(pos.x, 0.4, pos.z), t.bite_radius * 0.9)
			_ring_hit(pos, t.bite_radius * SHOCK_R_MULT, t.pattern_damage)
		"slam":
			_model.position.y = _base_y
			_model.rotation.x = -0.30
			_model.scale = _base_scale * Vector3(1.22, 0.78, 1.22)
			var impact: Vector3 = pos + _aim * 2.2
			Fx.pop(game.fx_root, Vector3(impact.x, 0.5, impact.z), t.bite_radius * 0.85)
			_ring_hit(impact, t.bite_radius, t.pattern_damage + 6)
		"cannon":
			_model.rotation.x = -0.22
			_model.scale = _base_scale * Vector3(1.16, 0.86, 1.12)
			Fx.spark(game.fx_root, pos + Vector3.UP * 0.9)
			game.camera.shake(0.14)
			_hazard(CANNON, {"count": 3 + phase})
		"meteor":
			_model.rotation.x = -0.16
			_model.scale = _base_scale * Vector3(1.14, 0.88, 1.14)
			Fx.spark(game.fx_root, pos + Vector3.UP * 1.0)
			game.camera.shake(0.14)
			for i in 2 + phase:
				_hazard(METEOR)
		"wave":
			_model.rotation.x = -0.24
			_model.scale = _base_scale * Vector3(1.18, 0.85, 1.18)
			Fx.wave_crown_fx(game.fx_root, Vector3(pos.x, 0.25, pos.z), t.radius * 1.35)
			_hazard(WAVE)


const REGION_EXTRA := {
	"ship_ghost": [["shockwave"], ["summon"]],
	"space_boss_mothership": [["meteor"], ["ram"]],
}


func _phase_changed(p: int) -> void:
	var extra: Array = REGION_EXTRA.get(enemy.sound_id, [])
	if region_boss and p - 1 < extra.size():
		_list.append_array(PackedStringArray(extra[p - 1]))
	if _model:
		_model.scale = _base_scale * 1.28
	Fx.pop(game.fx_root, enemy.global_position + Vector3.UP * 0.6, enemy.type.radius * 1.2)
	game.camera.shake(0.26)
