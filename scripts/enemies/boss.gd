class_name Boss
extends Node

enum State { APPROACH, TELEGRAPH, REST }

@export var phase_at: Array[float] = []
@export var phase_speedup := 0.8
@export var first_wait := 2.2
@export var rest_move := 0.35

const REGION_PHASES: Array[float] = [0.66, 0.33]
const REGION_WINDUP := 0.8
const REGION_WINDUP_LATE := 0.85
const REGION_GAP := 0.85
const REGION_COMBO_REST := 0.35

var enemy: Node3D
var game: Node
var _model: Node3D
var _t := 0.0
var _state: State = State.APPROACH
var _state_t := 0.0
var _pattern := 0
var _next_cycle := 0
var phase := 0
var _markers: Array[Node3D] = []
var _dash_t := 0.0
var _dash_dir := Vector3.FORWARD
var region_boss := false
var _combo := false

func setup(e: Node3D, g: Node, model_root: Node3D) -> void:
	enemy = e
	game = g
	_model = model_root
	_state_t = first_wait
	_setup()


func tick_behavior(dir: Vector3, dist: float, delta: float) -> Vector3:
	_t += delta
	if not region_boss and enemy.has_meta("region_boss"):
		region_boss = true
		phase_at = REGION_PHASES.duplicate()
	_tick(delta)
	_check_phase()
	if _dash_t > 0.0:
		_dash_t -= delta
		return _dash_dir * enemy.type.dash_speed
	_state_t -= delta
	match _state:
		State.APPROACH:
			_approach_tick(delta)
			if _state_t <= 0.0:
				_begin(dir, dist)
			return dir * enemy.type.speed
		State.TELEGRAPH:
			_telegraph_tick(dir, delta)
			if _state_t <= 0.0:
				_clear_markers()
				_attack(_pattern)
				_state = State.REST
				_state_t = enemy.type.rest_time * _gap()
				if region_boss and phase >= 1:
					_combo = not _combo
					if _combo:
						_state_t = REGION_COMBO_REST
			return Vector3.ZERO
		_:
			_rest_tick(delta)
			if _state_t <= 0.0:
				_state = State.APPROACH
				_state_t = 0.0 if _combo else enemy.type.ram_every * pow(phase_speedup, phase) * _gap()
			return dir * enemy.type.speed * rest_move


func is_winding_up() -> bool:
	return _state == State.TELEGRAPH


func cleanup() -> void:
	_clear_markers()
	_cleanup()


func _begin(dir: Vector3, dist: float) -> void:
	_state = State.TELEGRAPH
	_state_t = windup()
	_pattern = _choose_pattern(dir, dist)
	_clear_markers()
	_telegraph(_pattern, dir)


func windup() -> float:
	if not region_boss:
		return enemy.type.windup_time
	return enemy.type.windup_time * REGION_WINDUP * (REGION_WINDUP_LATE if phase >= 2 else 1.0)


func _gap() -> float:
	return REGION_GAP if region_boss else 1.0


func _check_phase() -> void:
	if phase >= phase_at.size() or enemy.max_hp <= 0.0:
		return
	if enemy.hp / enemy.max_hp < phase_at[phase]:
		phase += 1
		if region_boss:
			print("BOSS_PHASE %s phase=%d t=%.1f" % [enemy.sound_id, phase, game.time])
		_phase_changed(phase)


func _setup() -> void:
	pass


func pattern_count() -> int:
	push_error("%s: pattern_count() is required (Boss is abstract)" % get_script().resource_path)
	return 1


func _choose_pattern(_dir: Vector3, _dist: float) -> int:
	var p := _next_cycle % maxi(pattern_count(), 1)
	_next_cycle += 1
	return p


func _telegraph(_p: int, _dir: Vector3) -> void:
	push_error("%s: _telegraph() is required (Boss is abstract)" % get_script().resource_path)


func _telegraph_tick(_dir: Vector3, _delta: float) -> void:
	pass


func _attack(_p: int) -> void:
	push_error("%s: _attack() is required (Boss is abstract)" % get_script().resource_path)


func _approach_tick(_delta: float) -> void:
	pass


func _rest_tick(_delta: float) -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _phase_changed(_p: int) -> void:
	pass


func _cleanup() -> void:
	pass


func _hit_player(dmg: int, from: Vector3) -> void:
	if game.player.take_hit(dmg, from):
		game.camera.shake(0.18)
		game.camera.kick((game.player_position() - from).normalized(), 0.22)
		game.hud.flash_damage()


func _ring_hit(center: Vector3, r: float, dmg: int) -> bool:
	var is_space: bool = enemy != null and enemy.get("type") != null and enemy.type.region == 3
	var c_out := Color(0.68, 0.94, 1.0, 0.84) if is_space else Color(0.92, 0.99, 1.0, 0.85)
	var c_in := Color(0.84, 0.56, 1.0, 0.78) if is_space else Color(0.55, 0.92, 0.98, 0.78)
	Fx.wave_crown_fx(game.fx_root, Vector3(center.x, 0.24, center.z), r, c_out, c_in)
	Fx.foam(game.fx_root, Vector3(center.x, 0.4, center.z), r)
	game.camera.shake(0.38)
	var d: Vector3 = game.player_position() - center
	d.y = 0.0
	if d.length() <= r + game.player_radius() and game.player.take_hit(dmg, center):
		game.camera.kick(d.normalized(), 0.35)
		game.hitstop(0.07)
		game.hud.flash_damage()
		return true
	return false


func _add_ring_marker(at: Vector3, r: float) -> void:
	var m := Fx.curved_ripple_ring(game.fx_root, at, r, Color(0.96, 0.30, 0.22, 0.76), Color(1.0, 0.76, 0.48, 0.88))
	_markers.append(m)


func _add_line_marker(from: Vector3, dir: Vector3, length: float) -> void:
	var m := Fx.curved_wave_lane(game.fx_root, from, dir, length, Color(0.96, 0.32, 0.22, 0.44), Color(1.0, 0.74, 0.46, 0.88), 0.54)
	_markers.append(m)


func _clear_markers() -> void:
	for m in _markers:
		if is_instance_valid(m):
			m.queue_free()
	_markers.clear()


func _dash(dir: Vector3) -> void:
	_dash_dir = dir
	_dash_t = enemy.type.dash_time


func _hazard(script: Script, values := {}) -> void:
	if game.hazards:
		game.hazards.spawn(HazardSpec.make(script, 0.0, 0.0, 0.0, values))


static func _flat_dist(a: Vector3, b: Vector3) -> float:
	var d := a - b
	d.y = 0.0
	return d.length()


static func _unlit(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
