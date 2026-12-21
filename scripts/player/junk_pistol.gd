extends Node3D

@export var side := 1.0
@export var fire_rate := 2.5
@export var damage := 1.0
@export var target_range := 11.0
@export var bullet_speed := 18.0
@export var bullet_life := 0.75
@export var bullet_radius := 0.2
@export var knockback := 6.0
@export var spread_deg := 3.0
@export var crooked_chance := 0.12
@export var crooked_deg := 11.0
@export var misfire_chance := 0.03
@export var aim_speed := 16.0
@export var aim_inner_deg := 25.0
@export var fire_cone_deg := 25.0
@export var grip_roll_deg := 75.0
@export var recoil := 0.09

var game: Node
var gun: Node3D
var cool := 0.0
var target: Node3D

var _muzzle: Node3D
var _rest := Basis.IDENTITY
var _yaw := 0.0
var _kick := 0.0
var _bullets: Array = []


func setup(model: Node3D) -> void:
	gun = model
	add_child(gun)
	_muzzle = gun.find_child("Muzzle", true, false) as Node3D
	_rest = gun.basis
	for mi in gun.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _vc_mat()


static var _mat: StandardMaterial3D
static func _vc_mat() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.85
	return _mat


func _physics_process(delta: float) -> void:
	_update_bullets(delta)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-18.0 * delta))
	cool -= delta
	if game.over or not game.player.alive:
		target = null
	elif target == null or not is_instance_valid(target) or target.dead or not _can_aim(target.global_position):
		target = game.nearest_enemy(global_position, target_range, _can_aim)
	var want := 0.0
	if target:
		var t_hit := _muzzle_pos().distance_to(target.global_position) / bullet_speed
		want = _clamp_yaw(_local_yaw(target.global_position + target.velocity * t_hit - global_position))
	_swing(want, delta)


func can_fire() -> bool:
	if target == null or cool > 0.0:
		return false
	var want := _clamp_yaw(_local_yaw(_lead() - global_position))
	return absf(angle_difference(_yaw, want)) < deg_to_rad(fire_cone_deg)


func fire() -> void:
	cool = 1.0 / fire_rate
	_kick = recoil
	var from := _muzzle_pos()
	if randf() < misfire_chance:
		Fx.smoke(game.fx_root, from)
		Audio.play_sfx("gun_misfire", from)
		game.misfires += 1
		return
	var aim := _lead() - from
	aim.y = 0.0
	var spread := deg_to_rad(randf_range(-spread_deg, spread_deg))
	if randf() < crooked_chance:
		spread += deg_to_rad(crooked_deg) * (1.0 if randf() < 0.5 else -1.0)
	var dir := aim.normalized().rotated(Vector3.UP, spread)
	Fx.muzzle_flash(game.fx_root, from)
	Audio.play_sfx("gun_fire", from)
	var tint := Color(0, 0, 0, 0)
	if Costumes.rainbow_bullets:
		tint = Color.from_hsv(fmod(Time.get_ticks_msec() * 0.0007 + randf() * 0.15, 1.0), 0.75, 1.0)
	var b := Fx.pooled(game.fx_root, Fx.bullet_mesh(), tint)
	b.global_position = from
	b.rotation = Vector3(-PI / 2.0, atan2(-dir.x, -dir.z), 0.0)
	_bullets.append({"node": b, "vel": dir * bullet_speed, "life": bullet_life})


func _lead() -> Vector3:
	var t_hit := _muzzle_pos().distance_to(target.global_position) / bullet_speed
	return target.global_position + target.velocity * t_hit


func _can_aim(p: Vector3) -> bool:
	return _covers(p) and not (game.arena and game.arena.blocks_segment(global_position, p, bullet_radius))


func _covers(p: Vector3) -> bool:
	var y := _local_yaw(p - global_position) * side
	return y <= deg_to_rad(aim_inner_deg)


func _clamp_yaw(y: float) -> float:
	if side > 0.0:
		return clampf(y, -PI, deg_to_rad(aim_inner_deg))
	return clampf(y, -deg_to_rad(aim_inner_deg), PI)


func _swing(yaw: float, delta: float) -> void:
	_yaw = lerp_angle(_yaw, yaw, 1.0 - exp(-aim_speed * delta))
	if gun == null:
		return
	var back := smoothstep(deg_to_rad(100.0), deg_to_rad(140.0), -_yaw * side)
	var roll := deg_to_rad(grip_roll_deg) * side * lerpf(1.0, -1.0, back)
	var b := Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, roll)
	gun.basis = b * _rest
	gun.position = b * Vector3(0.0, 0.0, _kick)


func _local_yaw(world_dir: Vector3) -> float:
	var d := get_parent_node_3d().global_basis.inverse() * world_dir
	return atan2(-d.x, -d.z)


func _muzzle_pos() -> Vector3:
	return _muzzle.global_position if _muzzle else global_position


func _update_bullets(delta: float) -> void:
	for i in range(_bullets.size() - 1, -1, -1):
		var b: Dictionary = _bullets[i]
		var n: Node3D = b.node
		var from := n.global_position
		n.global_position += b.vel * delta
		b.life -= delta
		var wall: Dictionary = game.arena.segment_hit(from, n.global_position, bullet_radius) if game.arena else {}
		if not wall.is_empty():
			Fx.spark(game.fx_root, wall.pos)
			n.hide()
			_bullets.remove_at(i)
			continue
		var hit: Node3D = game.enemy_hit_by(n.global_position, bullet_radius)
		if hit:
			game.set("dmg_src", "pistols")
			hit.take_damage(damage, (b.vel as Vector3).normalized(), knockback)
			game.set("dmg_src", "")
			Fx.spark(game.fx_root, n.global_position)
			Audio.play_sfx("gun_hit", n.global_position)
		var junk_hit := false
		if not hit and game.get("melee") != null:
			game.set("dmg_src", "")
			junk_hit = game.melee.weapon_wear(n.global_position, damage, bullet_radius)
			if junk_hit:
				Fx.spark(game.fx_root, n.global_position)
		if hit or junk_hit or b.life <= 0.0:
			n.hide()
			_bullets.remove_at(i)
