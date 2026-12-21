extends Node3D

const MOVE_INPUT := preload("res://scripts/player/move_input.gd")

@export_group("Movement")
@export var speed := 5.0
@export var acceleration := 40.0
@export var drag := 6.0
@export var turn_speed := 11.0

@export_group("Tail wave")
@export var wave_strength := 0.2
@export var idle_wave_strength := 0.07
@export var wave_period := 0.7
@export var idle_wave_period := 2.2

@export_group("Bobbing")
@export var bob_height := 0.06
@export var bob_pitch_deg := 3.5

@export_group("Hat")
@export var hat_scene: PackedScene = null

@export_group("Costumes")
@export var back_socket_pos := Vector3(0.0, 0.34, 0.1)
@export var cape_sway_deg := 8.0

@export_group("Headband knot")
@export var knot_sway_deg := 6.0
@export var knot_sway_move_deg := 14.0
@export var knot_flutter_speed := 3.2

@export_group("Front flippers")
@export var flipper_stroke_deg := 12.0

@export_group("Health")
@export var max_hp := 100
@export var invuln_time := 0.8
@export var knockback_speed := 7.0
@export var hit_radius := 0.8

@export_group("Dash")
@export var dash_distance := 3.0
@export var dash_time := 0.25
@export var dash_cooldown := 4.0

signal hp_changed(hp: int, max_hp: int)
signal died
signal dashed(from: Vector3, dir: Vector3)

const SHADER := preload("res://shaders/manatee.gdshader")

var velocity := Vector3.ZERO
var _move_input: Node
var _sting := 0.0
var arena: Node3D
var hp := 100
var base_max_hp := 100
var heal_mult := 1.0
var bonus_speed := 0.0
var bonus_hp := 0
var bonus_invuln := 0.0
var buff_speed := 0.0
var damage_taken := 1.0
var dash_cut := 0.0
var shield := false
const DASH_MIN := 1.5
var alive := true
var _invuln := 0.0
var _knock := Vector3.ZERO
var _dead_t := 0.0
var _phase := 0.0
var _move_amount := 0.0
var _mat: ShaderMaterial
var _knot: Node3D
var _hat: Node3D
var _back: Node3D
var _back_socket: Node3D
var _back_sway: Node3D
var _back_sway_basis := Basis.IDENTITY
var _vc_mat: StandardMaterial3D
var _knot_basis := Basis.IDENTITY
var _knot_time := 0.0
var _flippers: Array = []
var _sq := 0.0
var _sq_v := 0.0
var dash_left := 0.0
var _dash_t := 0.0
var _dash_dir := Vector3.ZERO
var _prev_spd := 0.0
var _ripple_cd := 0.0
var _bank := 0.0
var _dead_spin := 1.0
var _dead_puffs := 0
var _dead_landed := false
var _dizzy_halo: Node3D
const DEATH_FLY_TIME := 0.58
const DEATH_HEIGHT := 1.45
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	_add_keys("move_up", [KEY_W, KEY_UP])
	_add_keys("move_down", [KEY_S, KEY_DOWN])
	_move_input = MOVE_INPUT.new()
	_move_input.name = "MoveInput"
	add_child(_move_input)
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	hp = max_hp
	base_max_hp = max_hp
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	var body := _visual.find_child("Manatee", true, false) as MeshInstance3D
	if body:
		body.material_override = _mat
	set_hat(hat_scene)
	var flip_mat := ShaderMaterial.new()
	flip_mat.shader = SHADER
	flip_mat.set_shader_parameter("wave_strength", 0.0)
	for n in [["FlipperL", 0.3], ["FlipperR", 0.3]]:
		var f := _visual.find_child(n[0], true, false) as Node3D
		if f:
			if f is GeometryInstance3D:
				(f as GeometryInstance3D).material_override = flip_mat
			_flippers.append([f, f.basis, n[1]])


func set_hat(scene: PackedScene) -> void:
	_mount_head(scene.instantiate() as Node3D if scene else null)


func _mount_head(hat: Node3D) -> void:
	if _hat:
		_hat.queue_free()
		_hat = null
	_knot = null
	var socket := _visual.find_child("HatSocket", true, false) as Node3D
	if hat == null or socket == null:
		if hat:
			hat.queue_free()
		return
	_hat = hat
	socket.add_child(_hat)
	_knot = _hat.find_child("HeadbandKnot", true, false) as Node3D
	if _knot:
		_knot_basis = _knot.basis


func wear(slot: int, costume: Resource) -> void:
	var node: Node3D = null
	var c := costume as Costume
	if c and c.model != "" and ResourceLoader.exists(c.model):
		node = (load(c.model) as PackedScene).instantiate() as Node3D
		node.position = c.offset
		node.rotation_degrees = c.rotation_deg
		node.scale = c.scale
		if c.vertex_colours:
			if _vc_mat == null:
				_vc_mat = StandardMaterial3D.new()
				_vc_mat.vertex_color_use_as_albedo = true
				_vc_mat.roughness = 0.8
			for mi in node.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = _vc_mat
	if slot == Costume.Slot.HEAD:
		_mount_head(node)
		return
	if _back:
		_back.queue_free()
	_back = null
	_back_sway = null
	if node == null:
		return
	_back = node
	_back_socket_node().add_child(_back)
	if c.sway:
		_back_sway = _back.find_child("Sway", true, false) as Node3D
		if _back_sway == null:
			_back_sway = _back
		_back_sway_basis = _back_sway.basis


func _back_socket_node() -> Node3D:
	if _back_socket == null:
		var model := _visual.get_node_or_null("Model") as Node3D
		_back_socket = Node3D.new()
		_back_socket.name = "BackSocket"
		_back_socket.position = back_socket_pos
		(model if model else _visual).add_child(_back_socket)
	return _back_socket


func sting(t: float) -> void:
	_sting = maxf(_sting, t)


func take_hit(damage: int, from: Vector3) -> bool:
	if not alive or _invuln > 0.0:
		return false
	if shield:
		shield = false
		_invuln = 0.5
		return false
	if damage_taken < 1.0:
		damage = maxi(int(round(damage * damage_taken)), 1)
	hp = maxi(hp - damage, 0)
	_invuln = invuln_time + bonus_invuln
	Audio.play_sfx("player_hit")
	var away := global_position - from
	away.y = 0.0
	_knock = away.normalized() * knockback_speed
	_sq = 0.28
	_sq_v = -1.6
	hp_changed.emit(hp, max_hp)
	if hp == 0:
		alive = false
		_start_death()
		died.emit()
	return true


func _physics_process(delta: float) -> void:
	var input: Vector2 = _move_input.vector()
	var dir := Vector3(input.x, 0.0, input.y) if alive else Vector3.ZERO

	velocity += dir * acceleration * delta
	velocity -= velocity * drag * delta
	if _sting > 0.0:
		_sting -= delta
	velocity = velocity.limit_length((speed + bonus_speed + buff_speed) * (0.5 if _sting > 0.0 else 1.0))
	_knock = _knock.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * delta))
	_tick_dash(delta)
	position += (velocity + _knock) * delta
	if _dash_t > 0.0:
		var step := minf(delta, _dash_t)
		position += _dash_dir * (dash_distance / dash_time) * step
		_dash_t -= step
	if arena:
		var fixed: Vector3 = arena.confine(position, hit_radius)
		var push := fixed - position
		if push.length_squared() > 0.000001:
			var nrm := push.normalized()
			velocity -= nrm * minf(velocity.dot(nrm), 0.0)
			_knock -= nrm * minf(_knock.dot(nrm), 0.0)
			position = fixed

	if alive and _invuln > 0.0:
		_invuln -= delta
		_visual.visible = _invuln <= 0.0 or fmod(_invuln, 0.16) > 0.08
	if not alive:
		_tick_death(delta)

	var flat := Vector2(velocity.x, velocity.z)
	var target_bank := 0.0
	if alive and flat.length() > 0.15:
		var target_yaw := atan2(-velocity.x, -velocity.z)
		var turn_diff := angle_difference(rotation.y, target_yaw)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))
		if flat.length() > 0.8:
			target_bank = clampf(-turn_diff * 0.42, -0.18, 0.18)
	_bank = lerpf(_bank, target_bank, 1.0 - exp(-12.0 * delta))
	if absf(_bank) < 0.002 and target_bank == 0.0:
		_bank = 0.0

	_ripple_cd = maxf(_ripple_cd - delta, 0.0)
	if alive and (_dash_t > 0.0 or flat.length() > 1.0):
		if _ripple_cd <= 0.0:
			_ripple_cd = 0.11 if _dash_t > 0.0 else 0.22
			var g := get_parent()
			var fx_root: Node = g.get("fx_root") if g else null
			if fx_root != null and is_instance_valid(fx_root):
				var reg: Variant = g.get("region")
				var is_space: bool = reg != null and reg.get("id") == 3
				var rdir := _dash_dir if _dash_t > 0.0 else Vector3(velocity.x, 0.0, velocity.z).normalized()
				Fx.swim_ripple(fx_root, global_position, rdir, is_space)

	_animate(delta)


func _tick_dash(delta: float) -> void:
	dash_left = maxf(dash_left - delta, 0.0)
	if not alive or dash_left > 0.0 or not InputMap.has_action(&"dash") or not Input.is_action_just_pressed(&"dash"):
		return
	dash()


func dash() -> bool:
	if not alive or dash_left > 0.0:
		return false
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var input: Vector2 = _move_input.vector()
	if input.length() > 0.1:
		_dash_dir = Vector3(input.x, 0.0, input.y).normalized()
	elif flat.length() > 0.3:
		_dash_dir = flat.normalized()
	else:
		_dash_dir = -global_transform.basis.z
		_dash_dir.y = 0.0
		_dash_dir = _dash_dir.normalized()
	_dash_t = dash_time
	dash_left = dash_wait()
	rotation.y = atan2(-_dash_dir.x, -_dash_dir.z)
	_sq_v -= 2.2
	dashed.emit(global_position, _dash_dir)
	return true


func dash_ready_ratio() -> float:
	return 1.0 - dash_left / dash_wait() if dash_wait() > 0.0 else 1.0


func dash_wait() -> float:
	return maxf(dash_cooldown - dash_cut, minf(DASH_MIN, dash_cooldown))


func _animate(delta: float) -> void:
	if not alive:
		return
	var target := clampf(velocity.length() / maxf(speed + bonus_speed + buff_speed, 0.01), 0.0, 1.0)
	_move_amount = lerpf(_move_amount, target, 1.0 - exp(-4.0 * delta))

	var period := lerpf(idle_wave_period, wave_period, _move_amount)
	_phase = fmod(_phase + TAU / maxf(period, 0.1) * delta, TAU * 1000.0)
	var strength := lerpf(idle_wave_strength, wave_strength, _move_amount)
	_mat.set_shader_parameter("wave_phase", _phase)
	_mat.set_shader_parameter("wave_strength", strength)

	_visual.position.y = sin(_phase + 0.8) * bob_height
	_visual.rotation.x = deg_to_rad(cos(_phase + 0.8) * bob_pitch_deg)
	_visual.rotation.z = _bank
	var spd := velocity.length()
	var accel := maxf(0.0, spd - _prev_spd)
	_prev_spd = spd
	_sq_v -= clampf(accel * 0.14, 0.0, 0.9)
	_sq_v += (-_sq * 190.0 - _sq_v * 15.0) * delta
	_sq = clampf(_sq + _sq_v * delta, -0.25, 0.40)
	_visual.scale = Vector3(1.0 + _sq, 1.0 - _sq * 0.72, 1.0 + _sq * 0.5)

	for f in _flippers:
		var a: float = sin(_phase + 1.2) * deg_to_rad(flipper_stroke_deg) * lerpf(0.6, 1.0, _move_amount) * f[2]
		(f[0] as Node3D).basis = (f[1] as Basis) * Basis(Vector3.UP, a)

	if _back_sway:
		var sw := sin(_phase - 0.6) * deg_to_rad(cape_sway_deg) * lerpf(0.5, 1.0, _move_amount)
		_back_sway.basis = _back_sway_basis * Basis(Vector3.RIGHT, sw)

	if _knot:
		_knot_time += delta * knot_flutter_speed * lerpf(1.0, 1.8, _move_amount)
		var amp := deg_to_rad(knot_sway_deg + knot_sway_move_deg * _move_amount)
		var yaw := sin(_knot_time) * amp
		var lift := (0.5 + 0.5 * sin(_knot_time * 1.7 + 1.0)) * amp * 0.6
		_knot.basis = _knot_basis * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -lift)


func heal(amount: int) -> void:
	if not alive or amount <= 0:
		return
	hp = mini(hp + int(round(amount * heal_mult)), max_hp)
	hp_changed.emit(hp, max_hp)


func _start_death() -> void:
	_dead_t = 0.0
	_dead_puffs = 0
	_dead_landed = false
	_dead_spin = 1.0 if randf() >= 0.5 else -1.0
	_sq = -0.32
	_sq_v = 1.6
	if _dizzy_halo != null and is_instance_valid(_dizzy_halo):
		_dizzy_halo.queue_free()
		_dizzy_halo = null
	var g := get_parent()
	var fx_root: Node = g.get("fx_root") if g else null
	if fx_root != null and is_instance_valid(fx_root):
		Fx.pop(fx_root, global_position + Vector3(0.0, 0.45, 0.0), 0.75)


func _tick_death(delta: float) -> void:
	_dead_t += delta
	_visual.visible = true
	var g := get_parent()
	var fx_root: Node = g.get("fx_root") if g else null

	if _dead_t < DEATH_FLY_TIME:
		var u := clampf(_dead_t / DEATH_FLY_TIME, 0.0, 1.0)
		var spin_u := 1.0 - pow(1.0 - u, 1.8)
		_visual.position.y = sin(u * PI) * DEATH_HEIGHT
		_visual.rotation.y = _dead_spin * spin_u * TAU * 2.0
		_visual.rotation.z = smoothstep(0.12, 0.92, u) * PI
		_visual.rotation.x = sin(u * TAU) * 0.48
		var stretch := lerpf(0.28, -0.08, u)
		_visual.scale = Vector3(1.0 - stretch * 0.45, 1.0 + stretch, 1.0 - stretch * 0.45)
		_mat.set_shader_parameter("wave_strength", 0.0)
		_mat.set_shader_parameter("tail_side", sin(_dead_t * 36.0) * 0.42 * (1.0 - u * 0.35))
		_mat.set_shader_parameter("tail_lift", cos(_dead_t * 28.0) * 0.24)
		for i in _flippers.size():
			var f: Array = _flippers[i]
			var flap := sin(_dead_t * 38.0 + float(i) * PI) * 0.85
			(f[0] as Node3D).basis = (f[1] as Basis) * Basis(Vector3.UP, flap) * Basis(Vector3.BACK, 0.45)
		if fx_root != null and is_instance_valid(fx_root):
			if _dead_puffs == 0 and _dead_t >= 0.14:
				_dead_puffs = 1
				Fx.pop(fx_root, global_position + Vector3(0.0, _visual.position.y + 0.3, 0.0), 0.55)
			elif _dead_puffs == 1 and _dead_t >= 0.34:
				_dead_puffs = 2
				Fx.pop(fx_root, global_position + Vector3(0.0, _visual.position.y + 0.25, 0.0), 0.55)
	else:
		if not _dead_landed:
			_dead_landed = true
			if fx_root != null and is_instance_valid(fx_root):
				Fx.swim_ripple(fx_root, global_position, -global_transform.basis.z, false)
				Fx.pop(fx_root, global_position + Vector3(0.0, 0.25, 0.0), 0.85)
			Audio.play_sfx("thud", global_position)
			_spawn_dizzy_halo()
		var lt := _dead_t - DEATH_FLY_TIME
		var bounce := exp(-9.5 * lt) * cos(lt * 22.0) * 0.30
		_visual.position.y = maxf(0.0, sin(minf(lt / 0.16, 1.0) * PI) * 0.08 * exp(-8.0 * lt)) + 0.05
		_visual.rotation.y = _dead_spin * TAU * 2.0 + sin(lt * 2.5) * 0.08
		_visual.rotation.z = PI
		_visual.rotation.x = sin(lt * 3.0) * 0.06
		_visual.scale = Vector3(1.06 + bounce, 0.86 - bounce * 0.6, 1.04 + bounce * 0.7)
		_mat.set_shader_parameter("tail_side", lerpf(0.0, sin(lt * 4.0) * 0.08, minf(lt * 2.0, 1.0)))
		_mat.set_shader_parameter("tail_lift", 0.0)
		for f in _flippers:
			(f[0] as Node3D).basis = (f[1] as Basis) * Basis(Vector3.BACK, -0.35)
		if _dizzy_halo != null and is_instance_valid(_dizzy_halo):
			_dizzy_halo.rotation.y += delta * 4.4
			_dizzy_halo.position.y = 1.05 + sin(lt * 5.0) * 0.05


func _spawn_dizzy_halo() -> void:
	if _dizzy_halo != null and is_instance_valid(_dizzy_halo):
		_dizzy_halo.queue_free()
	_dizzy_halo = Node3D.new()
	_dizzy_halo.name = "DizzyHalo"
	_dizzy_halo.position = Vector3(0.0, 1.05, -0.35)
	_dizzy_halo.rotation = Vector3(0.18, 0.0, 0.12)
	add_child(_dizzy_halo)

	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.06
	sm.radial_segments = 4
	sm.rings = 1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.88, 0.22)
	sm.material = mat

	for i in 3:
		var a := float(i) * TAU / 3.0
		var star := Node3D.new()
		star.position = Vector3(cos(a) * 0.52, sin(a * 2.0) * 0.05, sin(a) * 0.52)
		star.rotation.y = -a
		var p1 := MeshInstance3D.new()
		p1.mesh = sm
		p1.scale = Vector3(1.5, 0.7, 0.55)
		p1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var p2 := MeshInstance3D.new()
		p2.mesh = sm
		p2.scale = Vector3(0.55, 0.7, 1.5)
		p2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.add_child(p1)
		star.add_child(p2)
		_dizzy_halo.add_child(star)


func revive(hp_frac: float, t: float) -> void:
	alive = true
	_dead_t = 0.0
	_dead_puffs = 0
	_dead_landed = false
	_bank = 0.0
	hp = maxi(int(round(max_hp * hp_frac)), 1)
	_invuln = t
	_visual.position = Vector3.ZERO
	_visual.rotation = Vector3.ZERO
	_visual.scale = Vector3.ONE
	_sq = 0.24
	_sq_v = -1.2
	_mat.set_shader_parameter("tail_side", 0.0)
	_mat.set_shader_parameter("tail_lift", 0.0)
	for f in _flippers:
		(f[0] as Node3D).basis = f[1] as Basis
	if _dizzy_halo != null and is_instance_valid(_dizzy_halo):
		_dizzy_halo.queue_free()
		_dizzy_halo = null
	hp_changed.emit(hp, max_hp)


func set_max_hp_bonus(bonus: int, heal_gain := true) -> void:
	var diff := bonus - bonus_hp
	bonus_hp = bonus
	max_hp = base_max_hp + bonus_hp
	if diff > 0 and alive and heal_gain:
		hp = mini(hp + diff, max_hp)
	else:
		hp = mini(hp, max_hp)
	hp_changed.emit(hp, max_hp)


func _add_keys(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	elif not InputMap.action_get_events(action).is_empty():
		return
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
