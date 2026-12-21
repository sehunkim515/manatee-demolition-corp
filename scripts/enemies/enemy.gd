extends Node3D

const B := EnemyType.Behavior
const OCTOPUS_BOSS := preload("res://scripts/enemies/octopus_boss.gd")

var type: EnemyType
var game: Node
var hp := 1.0
var velocity := Vector3.ZERO
var dead := false

var _push := Vector3.ZERO
var _los_t := 0.0
var _los_clear := true
var _state := 0
var _state_t := 0.0
var _dash_dir := Vector3.FORWARD
var _glide_dir := Vector3.FORWARD
var _glide_turn := 0.0
var _passed := false
var _flash_t := 0.0
var _shake_t := 0.0
var _model: Node3D
var _meshes: Array[GeometryInstance3D] = []
var _swim: AnimationPlayer
var _swim_speed := 1.0
var _overlay: Material = null
var _hold_t := 0.0
var _hold_at := Vector3.ZERO

var max_hp := 1.0
var _bob_t := 0.0
static var _wiggle_mats := {}
static var _flash_mat: StandardMaterial3D
static var _warn_mat: StandardMaterial3D
static var _ice_mat: StandardMaterial3D
static var _fire_mat: StandardMaterial3D
static var _electric_mat: StandardMaterial3D
static var _slowed_mat: StandardMaterial3D
var _burn_t := 0.0
var _burn_dps := 0.0
var _burn_spread := 0
var _ember_t := 0.0
var _burn_src := ""
var _frozen_t := 0.0
var _slow_t := 0.0
var _soft_slow_t := 0.0
var _shock_t := 0.0
var _fx_root: Node3D
var _fx_nodes := {}
var _fx_anim_t := 0.0
var _fleeing := false
var _flee_t := 0.0
var _flee_dir := Vector3.FORWARD
var sound_id := ""
var _snap_t := 0.0
var _entering := false
var _enter_t := 0.0
const GUARD_WAKE := 11.0
var _guard_on := false
var _guard_at := Vector3.ZERO
var _guard_r := 2.0
var _guard_a := 0.0
var _boss: Boss = null


var _boss_music := false
var _launching := false
var _launch_t := 0.0
var _sinking := false
var _sink_t := 0.0
var _tele_fx: Node3D = null
var _wake_cd := 0.0
var _hit_sq := 0.0
var _hit_sq_v := 0.0
const CHAIN_SPEED := 5.5
const CHAIN_DAMAGE := 3.0
const CHAIN_KEEP := 0.8
const CHAIN_CD := 0.25
const CHAIN_REACH := 0.35
var elite := false
var _chain_on := false
var _chain_cd := 0.0
var _chain: Dictionary = {}
const FLY_TIME := 0.5
const FLY_DRAG := 1.5
var _flying := false
var _fly_t := 0.0


func _exit_tree() -> void:
	_clear_tele_fx()
	if _boss_music:
		_boss_music = false
		Audio.boss_left(type.music)


func setup(t: EnemyType, g: Node, pos: Vector3) -> void:
	type = t
	game = g
	hp = t.hp
	max_hp = t.hp
	position = Vector3(pos.x, t.swim_height, pos.z)
	_model = t.model.instantiate() as Node3D
	var ids = g.get("_custom_ids")
	sound_id = ids.get(t, "") if ids is Dictionary else ""
	if sound_id == "":
		sound_id = t.resource_path.get_file().get_basename()
	if t.mid_boss or t.behavior == B.BOSS or t.behavior == B.OCTOPUS:
		_boss_music = true
		Audio.boss_appeared(t.music)
		if get_meta("boss_warned", false):
			_entering = true
		elif g.has_method("boss_warning"):
			Audio.play_sfx("whale_appear" if sound_id == "whale" else "boss_warning")
			g.boss_warning(not t.mid_boss, tr("ANNOUNCE_APPEARS") % tr(t.display_name))
	_model.scale = Vector3.ONE * t.model_scale
	_model.rotation.y = deg_to_rad(t.model_yaw)
	add_child(_model)
	_bob_t = randf() * TAU
	for n in _model.find_children("*", "GeometryInstance3D", true, false):
		_meshes.append(n as GeometryInstance3D)
	if t.wiggle_amp > 0.0 or t.vertex_colors:
		_apply_wiggle(t)
	var anim := _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation("Swim"):
		anim.get_animation("Swim").loop_mode = Animation.LOOP_LINEAR
		anim.play("Swim")
		anim.speed_scale = t.anim_speed * randf_range(0.85, 1.15)
		anim.seek(randf() * anim.current_animation_length, true)
		_swim = anim
		_swim_speed = anim.speed_scale
	_chain_on = g.get("waves_elites_chains_on") == true and not _is_big()
	if _flash_mat == null:
		_flash_mat = _overlay_mat(Color(1, 1, 1, 0.85))
		_warn_mat = _overlay_mat(Color(1, 0.15, 0.1, 0.6))
		_ice_mat = _overlay_mat(Color(0.58, 0.90, 1.0, 0.54))
		_fire_mat = _overlay_mat(Color(1.0, 0.40, 0.08, 0.42))
		_electric_mat = _overlay_mat(Color(1.0, 0.95, 0.30, 0.48))
		_slowed_mat = _overlay_mat(Color(1.0, 0.96, 0.66, 0.34))
	var to: Vector3 = game.player_position() - position
	to.y = 0.0
	rotation.y = atan2(-to.x, -to.z)
	if t.behavior == B.GLIDE:
		var aim := to + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		_glide_dir = aim.normalized()
		_glide_turn = randf_range(-0.15, 0.15)
		rotation.y = atan2(-_glide_dir.x, -_glide_dir.z)
	elif t.behavior == B.BOSS:
		_state_t = t.ram_every
	elif t.behavior == B.OCTOPUS:
		_boss = (t.boss_script.new() if t.boss_script else OCTOPUS_BOSS.new()) as Boss
		add_child(_boss)
		_boss.setup(self, game, _model)


func _physics_process(delta: float) -> void:
	if _launching:
		_launch_t += delta
		var dur := 0.62
		global_position += _flee_dir * 4.2 * delta
		global_position.y = type.swim_height + 7.0 * _launch_t - 11.4 * _launch_t * _launch_t
		_model.rotation.y += delta * 20.0
		_model.rotation.x += delta * 9.5
		_model.scale = _rest_scale() * clampf(1.0 - _launch_t / dur, 0.08, 1.0)
		if _launch_t >= dur:
			Fx.foam(game.fx_root, Vector3(global_position.x, 0.15, global_position.z), maxf(type.radius * 2.2, 1.0))
			_launching = false
			_pop()
		return
	if _sinking:
		_sink_t += delta
		var dur := 0.72
		var k := clampf(_sink_t / dur, 0.0, 1.0)
		global_position.y = lerpf(type.swim_height, type.swim_height - 2.6, k * k)
		_model.rotation.z = lerpf(0.0, 0.52, k)
		_model.rotation.x = lerpf(0.0, 0.28, k)
		_model.scale = _rest_scale() * lerpf(1.0, 0.45, k)
		if _sink_t >= dur:
			Fx.foam(game.fx_root, Vector3(global_position.x, 0.18, global_position.z), maxf(type.radius * 2.2, 2.4))
			_sinking = false
			_pop()
		return
	if _flying:
		_fly_t += delta
		_push = _push.lerp(Vector3.ZERO, 1.0 - exp(-FLY_DRAG * delta))
		var fp: Vector3 = game.arena.confine(global_position + _push * delta, type.radius * 0.8)
		fp.y = type.swim_height + sin(minf(_fly_t / FLY_TIME, 1.0) * PI) * 0.6
		global_position = fp
		_model.rotation.y += delta * 22.0
		_model.rotation.z = sin(_fly_t * 30.0) * 0.4
		if _fly_t > 0.08:
			_set_overlay(null)
		if _chain_cd > 0.0:
			_chain_cd -= delta
		elif _push.length_squared() > CHAIN_SPEED * CHAIN_SPEED:
			_chain_strike()
		if _fly_t >= FLY_TIME or _push.length() < 2.5:
			_flying = false
			var tw := create_tween()
			tw.tween_property(_model, "scale", _rest_scale() * 1.35, 0.07)
			tw.tween_callback(_pop)
		return
	if _fleeing:
		_flee_t -= delta
		global_position += _flee_dir * maxf(type.speed * 2.2, 6.5) * delta
		global_position.y = type.swim_height + sin(_flee_t * 24.0) * 0.15
		_model.rotation.y += delta * 18.0
		_model.rotation.z = sin(_flee_t * 28.0) * 0.35
		_model.scale = _rest_scale() * clampf(_flee_t / 0.55, 0.05, 1.0)
		if _flee_t <= 0.0:
			_pop()
		return
	if dead:
		return
	if _burn_t > 0.0:
		_burn_t -= delta
		_count_dmg(_burn_src, _burn_dps * delta)
		hp -= _burn_dps * delta
		_ember_t -= delta
		if _ember_t <= 0.0:
			_ember_t = 0.35
			Fx.ember(game.fx_root, global_position + Vector3.UP * 0.4)
		if hp <= 0.0:
			_die()
			return
	_slow_t = maxf(0.0, _slow_t - delta)
	_soft_slow_t = maxf(0.0, _soft_slow_t - delta)
	_frozen_t = maxf(0.0, _frozen_t - delta)
	_shock_t = maxf(0.0, _shock_t - delta)
	if _hold_t > 0.0:
		_hold_t -= delta
		global_position = Vector3(_hold_at.x, type.swim_height, _hold_at.z)
		_step_hit_squash(delta)
		_model.scale = _current_base_scale() * _hit_squash()
		_model.rotation.z = sin(_hold_t * 50.0) * 0.25 if _frozen_t <= 0.0 else 0.0
		_update_overlay(delta)
		if _hold_t <= 0.0:
			_model.rotation.z = 0.0
		return
	var chase: Vector3 = game.chase_point(self)
	var to: Vector3 = chase - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	_los_t -= delta
	if _los_t <= 0.0:
		_los_t = randf_range(0.15, 0.25)
		_los_clear = not game.arena.blocks_segment(global_position, chase, type.radius * 0.5)
	var detour: Vector3 = Vector3.ZERO if _los_clear else game.arena.nav_dir(global_position, chase, dir)
	if detour != Vector3.ZERO:
		dir = detour
		dist = maxf(dist, game.arena.nav_len)
	var to_player: Vector3 = game.player_position() - global_position
	to_player.y = 0.0
	var player_dist := to_player.length()

	if _guard_on and player_dist < GUARD_WAKE:
		_guard_on = false
	if _guard_on:
		_guard_a += delta * 0.5
		var home := _guard_at + Vector3(cos(_guard_a), 0, sin(_guard_a)) * _guard_r
		var h := home - global_position
		h.y = 0.0
		_steer(h.limit_length(1.0) * minf(type.speed, 2.0), 3.0, delta)
	if _entering:
		_enter_t += delta
		if _enter_t > 3.0 or game.camera.is_position_in_frustum(global_position + Vector3.UP):
			_entering = false
		else:
			var in_dir: Vector3 = detour if detour != Vector3.ZERO else to_player / maxf(player_dist, 0.001)
			_steer(in_dir * maxf(type.speed * 1.5, 7.0), 8.0, delta)
	match -1 if (_entering or _guard_on) else type.behavior:
		B.SUMMON:
			_summon(dir, delta)
		B.BITE:
			_bite(dir, dist, delta)
		B.CHASE:
			_steer(dir * type.speed, 4.0, delta)
			if sound_id == "crab":
				_snap_t -= delta
				if _snap_t <= 0.0 and player_dist < 3.0:
					_snap_t = randf_range(1.5, 3.0)
					Audio.play_sfx("crab_snap", global_position)
		B.CHARGE:
			_charge(dir, dist, delta, false)
		B.BOSS:
			_charge(dir, dist, delta, true)
		B.OCTOPUS:
			_steer(_boss.tick_behavior(dir, dist, delta), 4.0, delta)
		B.GLIDE:
			_glide_dir = _glide_dir.rotated(Vector3.UP, _glide_turn * delta)
			velocity = _glide_dir * type.speed
			if dist < 6.0:
				_passed = true

	_push = _push.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	if _chain_on:
		if _chain_cd > 0.0:
			_chain_cd -= delta
		elif _push.length_squared() > CHAIN_SPEED * CHAIN_SPEED:
			_chain_strike()
	var sep: Vector3 = game.separation(self)
	var p: Vector3 = global_position + (velocity + _push) * delta + sep
	var fixed: Vector3 = game.arena.confine(p, type.radius * 0.8)
	if type.behavior == B.GLIDE and not fixed.is_equal_approx(p):
		_glide_dir = -_glide_dir
	p = fixed
	p.y = type.swim_height
	global_position = p

	var look := velocity
	if _state == 1 or (_boss and _boss.is_winding_up()):
		look = dir
	if look.length() > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), 1.0 - exp(-8.0 * delta))
	_step_hit_squash(delta)
	_update_overlay(delta)
	if type.bob > 0.0:
		_bob_t += delta * 2.4
		_model.position.y = sin(_bob_t) * type.bob
		if _boss == null and _state != 1:
			var base_yaw := deg_to_rad(type.model_yaw)
			match sound_id:
				"space_ufo_scout":
					_model.rotation.y += delta * 1.35
					_model.rotation.z = sin(_bob_t * 0.85) * 0.09
				"space_rocket_dash":
					_model.rotation.x = -0.06 + sin(_bob_t * 2.1) * 0.05
					_model.rotation.z = sin(_bob_t * 1.6) * 0.10
				"space_asteroid_goof":
					_model.rotation.x = sin(_bob_t * 0.85) * 0.12
					_model.rotation.z = cos(_bob_t * 0.7) * 0.12
				"space_probe_drone":
					_model.rotation.x = sin(_bob_t * 1.0) * 0.06
					_model.rotation.y = base_yaw + sin(_bob_t * 0.9) * 0.15
					_model.rotation.z = sin(_bob_t * 1.4) * 0.13
				"space_crystal_crab":
					_model.rotation.y = base_yaw + sin(_bob_t * 3.0) * 0.08
					_model.rotation.z = sin(_bob_t * 3.0) * 0.11
				"space_alien_jelly", "jellyfish":
					_model.rotation.x = sin(_bob_t * 0.95) * 0.10
					_model.rotation.z = cos(_bob_t * 0.8) * 0.10
				"pirate_deckhand", "pirate_dasher", "pirate_tricorne":
					_model.rotation.x = sin(_bob_t * 2.1) * 0.07
					_model.rotation.y = base_yaw + sin(_bob_t * 1.7) * 0.11
					_model.rotation.z = sin(_bob_t * 1.7) * 0.12
		elif _boss == null and _state == 1:
			_model.rotation.z = lerpf(_model.rotation.z, 0.0, 1.0 - exp(-10.0 * delta))
	elif _boss == null and sound_id in ["crab", "trop_crab", "trop_pufferfish"]:
		_bob_t += delta * 2.4
		var base_yaw := deg_to_rad(type.model_yaw)
		_model.position.y = sin(_bob_t) * 0.04
		_model.rotation.y = base_yaw + sin(_bob_t * 3.0) * 0.08
		_model.rotation.z = sin(_bob_t * 3.0) * 0.10

	if _boss == null:
		_model.scale = _current_base_scale() * _hit_squash()
	elif not _boss.is_winding_up():
		_model.scale = _model.scale.lerp(_rest_scale() * _hit_squash(), 1.0 - exp(-16.0 * delta))

	if player_dist < type.radius + game.player_radius():
		game.player_touched(self)
	if player_dist > game.despawn_radius and not _guard_on:
		if type.behavior == B.GLIDE:
			queue_free()
		else:
			game.relocate(self)


func _rest_scale() -> Vector3:
	var s := type.model_scale
	if type.swells_when_hit > 0.0:
		s *= 1.0 + type.swells_when_hit * (1.0 - clampf(hp / max_hp, 0.0, 1.0))
	return Vector3.ONE * s


func _current_base_scale() -> Vector3:
	var sc := _rest_scale()
	if type.bob > 0.0:
		var sq := 1.0 + 0.10 * cos(_bob_t)
		sc = Vector3(sq, 2.0 - sq, sq) * sc
	return sc


func _step_hit_squash(delta: float) -> void:
	if _hit_sq == 0.0 and _hit_sq_v == 0.0:
		return
	_hit_sq_v += (-_hit_sq * 260.0 - _hit_sq_v * 20.0) * delta
	_hit_sq = clampf(_hit_sq + _hit_sq_v * delta, -0.18, 0.34)
	if absf(_hit_sq) < 0.002 and absf(_hit_sq_v) < 0.01:
		_hit_sq = 0.0
		_hit_sq_v = 0.0


func _hit_squash() -> Vector3:
	if _hit_sq == 0.0:
		return Vector3.ONE
	return Vector3(1.0 + _hit_sq, 1.0 - _hit_sq * 0.72, 1.0 + _hit_sq)


func _apply_wiggle(t: EnemyType) -> void:
	if not _wiggle_mats.has(t):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/creature.gdshader")
		m.set_shader_parameter("wiggle_amp", t.wiggle_amp)
		m.set_shader_parameter("wiggle_freq", t.wiggle_freq)
		m.set_shader_parameter("wiggle_speed", t.wiggle_speed)
		m.set_shader_parameter("wiggle_start", t.wiggle_start)
		m.set_shader_parameter("wiggle_end", t.wiggle_end)
		_wiggle_mats[t] = m
	var phase := randf() * TAU
	for g in _meshes:
		var mi := g as MeshInstance3D
		if mi:
			mi.material_override = _wiggle_mats[t]
			mi.set_instance_shader_parameter("phase_offset", phase)


func _set_wiggle_scale(s: float) -> void:
	if _swim:
		_swim.speed_scale = _swim_speed * s
	if type.wiggle_amp <= 0.0:
		return
	for g in _meshes:
		g.set_instance_shader_parameter("wiggle_scale", s)


func _summon(dir: Vector3, delta: float) -> void:
	_state_t -= delta
	match _state:
		0:
			_steer(dir * type.speed, 3.0, delta)
			if _state_t <= 0.0:
				_state = 1
				_state_t = type.windup_time
		1:
			_steer(Vector3.ZERO, 8.0, delta)
			if _tele_fx == null and game and game.fx_root:
				_tele_fx = Fx.curved_ripple_ring(game.fx_root, global_position, type.radius * 1.75, Color(0.45, 0.88, 1.0, 0.72), Color(0.92, 0.98, 1.0, 0.88))
			if _tele_fx and is_instance_valid(_tele_fx):
				_tele_fx.global_position = Vector3(global_position.x, 0.10, global_position.z)
				_tele_fx.rotation.y += delta * 1.8
			_shake_t += delta
			_model.position.x = sin(_shake_t * 40.0) * 0.1
			_set_wiggle_scale(2.0)
			if _state_t <= 0.0:
				_clear_tele_fx()
				_model.position.x = 0.0
				_set_wiggle_scale(1.0)
				Fx.wave_crown_fx(game.fx_root, Vector3(global_position.x, 0.20, global_position.z), type.radius * 2.1, Color(0.75, 0.96, 1.0, 0.85), Color(0.40, 0.86, 0.98, 0.75))
				game.summon_ring(type.summon_type, type.summon_count, type.summon_ring)
				Audio.play_sfx("coelacanth_call", global_position)
				_state = 3
				_state_t = type.rest_time
		_:
			_steer(dir * type.speed * 0.5, 2.0, delta)
			if _state_t <= 0.0:
				_state = 0
				_state_t = type.ram_every


func _bite(dir: Vector3, dist: float, delta: float) -> void:
	_state_t -= delta
	match _state:
		0:
			_steer(dir * type.speed, 3.0, delta)
			if dist < type.charge_range and _state_t <= 0.0:
				_state = 1
				_state_t = type.windup_time
		1:
			_steer(Vector3.ZERO, 8.0, delta)
			_dash_dir = dir
			if _tele_fx == null and game and game.fx_root:
				var j_pos := global_position + dir * (type.radius + 0.6)
				_tele_fx = Fx.curved_ripple_ring(game.fx_root, j_pos, type.bite_radius, Color(0.96, 0.30, 0.22, 0.76), Color(1.0, 0.76, 0.48, 0.88))
			if _tele_fx and is_instance_valid(_tele_fx):
				var jp := global_position + _dash_dir * (type.radius + 0.6)
				_tele_fx.global_position = Vector3(jp.x, 0.10, jp.z)
			_shake_t += delta
			_model.position.x = sin(_shake_t * 55.0) * 0.08
			_model.rotation.x = lerpf(_model.rotation.x, 0.35, 1.0 - exp(-10.0 * delta))
			if _state_t <= 0.0:
				_clear_tele_fx()
				_state = 2
				_state_t = type.dash_time
				_model.position.x = 0.0
		2:
			velocity = _dash_dir * type.dash_speed
			if _state_t <= 0.0:
				_snap()
				_state = 3
				_state_t = type.rest_time
		3:
			_model.rotation.x = lerpf(_model.rotation.x, 0.0, 1.0 - exp(-14.0 * delta))
			_steer(dir * type.speed * 0.3, 2.0, delta)
			if _state_t <= 0.0:
				_state = 0
				_state_t = type.ram_every


func _snap() -> void:
	velocity = Vector3.ZERO
	_model.rotation.x = -0.15
	var jaw := global_position + _dash_dir * (type.radius + 0.6)
	var to_p: Vector3 = game.player_position() - jaw
	to_p.y = 0.0
	game.camera.shake(0.25)
	Fx.wave_crown_fx(game.fx_root, Vector3(jaw.x, 0.22, jaw.z), type.bite_radius * 0.85, Color(0.92, 0.99, 1.0, 0.84), Color(0.45, 0.88, 0.98, 0.74))
	Fx.spark(game.fx_root, jaw + Vector3.UP * 0.5)
	Audio.play_sfx("dunk_bite", jaw)
	if to_p.length() < type.bite_radius:
		game.player_bitten(self, int(type.contact_damage * 1.5))
	for e in game.enemies_in(jaw, type.bite_radius * 0.8):
		if e != self and not e.type.mid_boss:
			e.take_damage(5.0, _dash_dir, 8.0)


func _steer(want: Vector3, accel: float, delta: float) -> void:
	if _slow_t > 0.0 or _soft_slow_t > 0.0:
		want *= Elements.ICE_SLOW
	velocity = velocity.lerp(want, 1.0 - exp(-accel * delta))


func _charge(dir: Vector3, dist: float, delta: float, boss: bool) -> void:
	_state_t -= delta
	match _state:
		0:
			_steer(dir * type.speed, 3.0, delta)
			if dist < type.charge_range and _state_t <= 0.0:
				_state = 1
				_state_t = type.windup_time
				if boss or type.mid_boss:
					Audio.play_sfx("shark_warn", global_position)
		1:
			_steer(Vector3.ZERO, 8.0, delta)
			_dash_dir = dir
			if (boss or type.mid_boss) and _tele_fx == null and game and game.fx_root:
				var dash_len := maxf(type.dash_speed * type.dash_time, 3.0)
				_tele_fx = Fx.curved_wave_lane(game.fx_root, global_position + dir * (type.radius * 0.6), dir, dash_len, Color(0.96, 0.32, 0.22, 0.44), Color(1.0, 0.76, 0.48, 0.88), maxf(type.radius * 0.45, 0.48))
			if _tele_fx and is_instance_valid(_tele_fx):
				var from_p := global_position + _dash_dir * (type.radius * 0.6)
				_tele_fx.global_position = Vector3(from_p.x, 0.10, from_p.z)
				_tele_fx.rotation.y = atan2(-_dash_dir.x, -_dash_dir.z)
			_shake_t += delta
			_model.position.x = sin(_shake_t * 55.0) * (0.12 if boss else 0.07)
			if _state_t <= 0.0:
				_clear_tele_fx()
				_wake_cd = 0.0
				_state = 2
				_state_t = type.dash_time
				_model.position.x = 0.0
				if boss or type.mid_boss:
					Audio.play_sfx("shark_dash", global_position)
		2:
			velocity = _dash_dir * type.dash_speed
			if boss or type.mid_boss:
				_wake_cd -= delta
				if _wake_cd <= 0.0:
					_wake_cd = 0.11
					Fx.wake_plume(game.fx_root, global_position - _dash_dir * (type.radius * 0.65), _dash_dir, maxf(type.radius * 0.8, 0.65))
			if _state_t <= 0.0:
				_state = 3
				_state_t = type.rest_time
		3:
			_steer(dir * type.speed * 0.3, 2.0, delta)
			if _state_t <= 0.0:
				_state = 0
				_state_t = type.ram_every if boss else 0.4


func hold(at: Vector3, t: float) -> bool:
	if dead or type.mid_boss or type.behavior == B.BOSS or type.behavior == B.OCTOPUS:
		return false
	_hold_at = at
	_hold_t = t
	velocity = Vector3.ZERO
	_push = Vector3.ZERO
	return true


func freeze(t: float) -> void:
	if dead:
		return
	if hold(global_position, t):
		_frozen_t = t
		_flash_t = 0.0
	else:
		_slow_t = Elements.ICE_SLOW_TIME
	Fx.ice_chips(game.fx_root, global_position + Vector3.UP * 0.4)


func burn(dps: float, t: float, spread := 0) -> void:
	if dead:
		return
	_burn_spread = maxi(spread, _burn_spread if _burn_t > 0.0 else 0)
	_burn_dps = maxf(dps, _burn_dps if _burn_t > 0.0 else 0.0)
	_burn_t = maxf(t, _burn_t)
	var src = game.get("dmg_src") if game else null
	if src != null and str(src) != "":
		_burn_src = str(src)


func _spread_fire() -> void:
	var n := _burn_spread
	_burn_spread = 0
	if n <= 0 or game == null:
		return
	var at := global_position
	var near := []
	for e in game.enemies_in(at, Elements.FIRE_SPREAD_RANGE):
		if e != self and not e.dead and e._burn_t <= 0.0:
			near.append(e)
	near.sort_custom(func(a, b): return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	for i in mini(n, near.size()):
		var o: Node3D = near[i]
		o.burn(_burn_dps * Elements.FIRE_SPREAD_KEEP, Elements.FIRE_TIME, n)
		if _burn_src != "":
			o._burn_src = _burn_src
		Fx.fire_jump(game.fx_root, at + Vector3.UP * 0.4, o.global_position + Vector3.UP * 0.4)
	if not near.is_empty():
		Audio.play_sfx("elem_fire", at)


func slow(t: float) -> void:
	if not dead:
		_soft_slow_t = maxf(t, _soft_slow_t)


func shock(t: float) -> void:
	if not dead:
		_shock_t = maxf(t, _shock_t)


func is_held() -> bool:
	return _hold_t > 0.0


func guard(at: Vector3, r: float) -> void:
	_guard_on = true
	_guard_at = Vector3(at.x, 0.0, at.z)
	_guard_r = maxf(r, 1.0)
	var o := global_position - _guard_at
	_guard_a = atan2(o.z, o.x)


func take_damage(amount: float, push_dir: Vector3, push: float) -> void:
	if dead:
		return
	_guard_on = false
	if elite and not has_meta("elite_hit"):
		set_meta("elite_hit", game.time)
	var buff = game.get("buff_damage") if game else null
	amount *= float(buff) if buff != null else 1.0
	var src = game.get("dmg_src") if game else null
	if src != null:
		_count_dmg(str(src), amount * Costumes.damage_mult)
	hp -= amount * Costumes.damage_mult
	_flash_t = 0.04 if type.mid_boss or type.behavior == B.BOSS or type.behavior == B.OCTOPUS else 0.1
	_push += push_dir * push * (1.0 - type.knockback_resist)
	var big_hit := type.mid_boss or type.behavior == B.BOSS or type.behavior == B.OCTOPUS
	_hit_sq = 0.14 if big_hit else 0.28
	_hit_sq_v = -1.5 if big_hit else -2.4
	if _boss == null:
		_model.scale = _current_base_scale() * _hit_squash()
	if amount >= 0.05 and game and game.has_method("on_enemy_hit"):
		game.on_enemy_hit(self, amount * Costumes.damage_mult, push_dir)
	if hp <= 0.0:
		_die()
	elif amount >= 0.05:
		Audio.play_sfx("hit_" + sound_id, global_position)


func _count_dmg(src: String, amount: float) -> void:
	if src != "" and game and game.has_method("add_weapon_damage"):
		game.add_weapon_damage(src, minf(amount, maxf(hp, 0.0)))


func _die() -> void:
	dead = true
	if _burn_t > 0.0:
		_spread_fire()
	var big := type.mid_boss or type.behavior == B.BOSS or type.behavior == B.OCTOPUS
	if _boss_music:
		_boss_music = false
		Audio.boss_gone(type.music)
	if big:
		Audio.play_sfx("boss_defeat")
	if type.bursts_on_touch:
		Audio.play_sfx("puffer_burst", global_position)
	Audio.play_sfx("enemy_pop_big" if big or type.pop_size >= 1.8 else "enemy_pop", global_position)
	_set_overlay(_flash_mat)
	_clear_tele_fx()
	if _fx_root:
		_fx_root.hide()
	game.enemy_died(self)
	game.hitstop(0.05 if type.mid_boss or type.behavior == EnemyType.Behavior.BOSS or type.behavior == EnemyType.Behavior.OCTOPUS else 0.03)
	game.camera.kick(_push, 0.05 + 0.04 * type.pop_size)
	if _chain_on and type.death_blast <= 0.0 and _push.length_squared() > CHAIN_SPEED * CHAIN_SPEED:
		_flying = true
		_fly_t = 0.0
		return
	if type.comic_launch:
		_launching = true
		_launch_t = 0.0
		var away: Vector3 = global_position - game.player_position()
		away.y = 0.0
		_flee_dir = away.normalized() if away.length() > 0.05 else Vector3.RIGHT
		_set_overlay(null)
		Audio.play_sfx("enemy_flee", global_position)
		return
	if type.sink_on_death:
		_sinking = true
		_sink_t = 0.0
		_set_overlay(null)
		Fx.foam(game.fx_root, Vector3(global_position.x, 0.18, global_position.z), maxf(type.radius * 2.0, 2.0))
		return
	if not type.mid_boss and type.behavior != EnemyType.Behavior.BOSS and type.behavior != EnemyType.Behavior.OCTOPUS and type.death_blast <= 0.0 and randf() < 0.25:
		_fleeing = true
		_flee_t = 0.55
		var away: Vector3 = global_position - game.player_position()
		away.y = 0.0
		_flee_dir = away.normalized() if away.length() > 0.05 else Vector3.RIGHT
		_set_overlay(null)
		Audio.play_sfx("enemy_flee", global_position)
		return
	var tw := create_tween()
	tw.tween_property(_model, "scale", _rest_scale() * 1.35, 0.07)
	tw.tween_callback(_pop)


func _clear_tele_fx() -> void:
	if _tele_fx and is_instance_valid(_tele_fx):
		_tele_fx.queue_free()
	_tele_fx = null


const BLAST_PUSH := 12.0


func _pop() -> void:
	_clear_tele_fx()
	if _boss:
		_boss.cleanup()
	if type.death_blast > 0.0:
		for e in game.enemies_in(global_position, type.death_blast):
			if e != self:
				var away: Vector3 = e.global_position - global_position
				away.y = 0.0
				e.take_damage(type.death_blast_damage, away.normalized(), BLAST_PUSH)
		Fx.foam(game.fx_root, global_position + Vector3.UP * 0.4, type.death_blast)
	Fx.pop(game.fx_root, global_position + Vector3.UP * 0.3 * type.pop_size, type.pop_size)
	queue_free()


func _update_overlay(delta: float) -> void:
	_update_status_meshes(delta)
	if _flash_t > 0.0:
		_flash_t -= delta
		_set_overlay(_flash_mat)
	elif _shock_t > 0.0 and fmod(_shock_t, 0.09) < 0.05:
		_set_overlay(_electric_mat)
	elif _frozen_t > 0.0 or _slow_t > 0.0:
		_set_overlay(_ice_mat)
	elif _burn_t > 0.0 and fmod(_burn_t, 0.34) < 0.21:
		_set_overlay(_fire_mat)
	elif _soft_slow_t > 0.0:
		_set_overlay(_slowed_mat)
	elif _state == 1 and fmod(_shake_t, 0.2) < 0.1:
		_set_overlay(_warn_mat)
	else:
		_set_overlay(null)


func _ensure_status_node(key: String, mesh: Mesh) -> MeshInstance3D:
	if _fx_nodes.has(key):
		return _fx_nodes[key]
	if _fx_root == null:
		_fx_root = Node3D.new()
		add_child(_fx_root)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_root.add_child(mi)
	_fx_nodes[key] = mi
	return mi


func _update_status_meshes(delta: float) -> void:
	var has_fire := _burn_t > 0.0
	var has_ice := _frozen_t > 0.0 or _slow_t > 0.0
	var has_elec := _shock_t > 0.0
	if not (has_fire or has_ice or has_elec):
		if _fx_root:
			_fx_root.hide()
		return
	_fx_anim_t += delta
	var s := maxf(type.radius * 1.15, 0.65)
	if has_fire:
		var fn := _ensure_status_node("fire", Fx.status_fire_mesh())
		fn.show()
		fn.rotation.y += delta * 2.8
		fn.scale = Vector3(s, s * (1.0 + 0.18 * sin(_fx_anim_t * 14.0)), s)
	elif _fx_nodes.has("fire"):
		_fx_nodes["fire"].hide()

	if has_ice:
		var cn := _ensure_status_node("ice", Fx.status_ice_mesh())
		cn.show()
		var ice_s := s * (0.95 if _frozen_t > 0.0 else 0.70)
		cn.scale = Vector3.ONE * ice_s
	elif _fx_nodes.has("ice"):
		_fx_nodes["ice"].hide()

	if has_elec:
		var en := _ensure_status_node("electric", Fx.status_electric_mesh())
		en.visible = fmod(_shock_t, 0.08) < 0.055
		en.rotation.y = floor(_fx_anim_t * 22.0) * 1.1
		en.scale = Vector3.ONE * s * 0.95
	elif _fx_nodes.has("electric"):
		_fx_nodes["electric"].hide()

	if _fx_root:
		_fx_root.show()


func _set_overlay(m: Material) -> void:
	if m == _overlay:
		return
	_overlay = m
	for g in _meshes:
		g.material_overlay = m


static func _overlay_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


func _is_big() -> bool:
	return type.mid_boss or type.behavior == B.BOSS or type.behavior == B.OCTOPUS


func _chain_strike() -> void:
	var sp := _push.length()
	var dir := _push / sp
	for e in game.enemies_in(global_position, type.radius + CHAIN_REACH + 1.2):
		if e == self or e.dead or not e._chain_on or (not _chain.is_empty() and e._chain == _chain):
			continue
		var d: Vector3 = e.global_position - global_position
		d.y = 0.0
		if d.length() > type.radius + e.type.radius + CHAIN_REACH or d.dot(dir) < 0.0:
			continue
		var hit_dir := (dir + d.normalized()).normalized()
		if _chain.is_empty():
			_chain = {"n": 0, "last": -INF}
		e._chain = _chain
		e._chain_cd = 0.0
		_chain_cd = CHAIN_CD
		_push *= 0.5
		game.chain_hit(e, _chain)
		e.take_damage(CHAIN_DAMAGE, hit_dir, sp * CHAIN_KEEP)
		return


func make_elite() -> void:
	elite = true
	Elite.paint(_model)
