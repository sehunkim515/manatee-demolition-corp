extends Boss

enum Pattern { THROW, INK, SLAM }

const THROW_ITEMS := ["soda_can", "bowling_ball", "plunger", "rubber_duck"]

var _head: Node3D
var _tentacles: Array[Node3D] = []
var _rest_rot: Array[Vector3] = []
var _aim_dir := Vector3.FORWARD
var _skel: Skeleton3D
var _bones: Array = []
const HIT_X := 0.75
const CURL := 0.55

var _held_props: Array = []
var _proj: Array = []
var _puddles: Array = []
var _ducks: Array = []

static var _vc_mat: StandardMaterial3D
static var _ink_mat: StandardMaterial3D
static var _ink_hi_mat: StandardMaterial3D
static var _ink_ball_mesh: Mesh
static var _ink_drop_mesh: Mesh


func _setup() -> void:
	if _vc_mat == null:
		_vc_mat = StandardMaterial3D.new()
		_vc_mat.vertex_color_use_as_albedo = true
		_vc_mat.roughness = 0.8
		_ink_mat = _unlit(Color(0.22, 0.06, 0.35, 0.88))
		_ink_hi_mat = _unlit(Color(0.46, 0.16, 0.62, 0.62))
		_ink_ball_mesh = Fx.curved_droplet_mesh(0.32, 0.95)
		_ink_drop_mesh = Fx.curved_droplet_mesh(0.14, 0.30)
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if not _textured(mi):
			mi.material_override = _vc_mat
	var sk := _model.find_children("*", "Skeleton3D", true, false)
	if not sk.is_empty() and (sk[0] as Skeleton3D).find_bone("Head") >= 0:
		_bind_bones(sk[0] as Skeleton3D)
		return
	_head = _model.find_child("Head", true, false) as Node3D
	for i in 8:
		var tent := _model.find_child("Tentacle_%d" % i, true, false) as Node3D
		if tent:
			_tentacles.append(tent)
			_rest_rot.append(tent.rotation)


static func _textured(mi: MeshInstance3D) -> bool:
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i) as BaseMaterial3D
		if m and m.albedo_texture:
			return true
	return false


func _bind_bones(skel: Skeleton3D) -> void:
	_skel = skel
	var names := ["Head"]
	for i in 8:
		names.append("Tentacle_%d" % i)
	for nm in names:
		var b := skel.find_bone(nm)
		if b < 0:
			continue
		var rest := skel.get_bone_global_rest(b)
		var p := Node3D.new()
		p.name = nm
		skel.add_child(p)
		if nm == "Head":
			p.transform = Transform3D(Basis(), rest.origin)
			_head = p
		else:
			var out := Vector3(rest.origin.x, 0.0, rest.origin.z).normalized()
			p.transform = Transform3D(Basis(Vector3.UP, atan2(-out.z, out.x)), rest.origin)
			_tentacles.append(p)
			_rest_rot.append(p.rotation)
		var par := skel.get_bone_parent(b)
		var e := {"bone": b, "proxy": p, "rest": rest, "proxy_rest": p.transform,
			"parent_inv": skel.get_bone_global_rest(par).affine_inverse() if par >= 0 else Transform3D(), "kids": []}
		for k in [1, 2]:
			var c := skel.find_bone("%s_%d" % [nm, k])
			if c >= 0:
				e.kids.append({"bone": c, "local": skel.get_bone_rest(c), "basis": skel.get_bone_global_rest(c).basis})
		_bones.append(e)


func _sync_bones() -> void:
	if _skel == null:
		return
	for e in _bones:
		var p: Node3D = e.proxy
		var pr: Transform3D = e.proxy_rest
		var rest: Transform3D = e.rest
		var q := p.transform.basis * pr.basis.inverse()
		var g := Transform3D(q * rest.basis, rest.origin + (p.position - pr.origin))
		var local: Transform3D = e.parent_inv * g
		_skel.set_bone_pose_position(e.bone, local.origin)
		_skel.set_bone_pose_rotation(e.bone, local.basis.get_rotation_quaternion())
		_skel.set_bone_pose_scale(e.bone, local.basis.get_scale())
		if e.kids.is_empty():
			continue
		var lift := p.rotation.z - pr.basis.get_euler().z
		var bend := Basis(pr.basis.z.normalized(), lift * CURL)
		for c in e.kids:
			var cb: Basis = c.basis
			var lb: Basis = (c.local as Transform3D).basis * (cb.inverse() * bend * cb)
			_skel.set_bone_pose_rotation(c.bone, lb.get_rotation_quaternion())


func pattern_count() -> int:
	return 3


func _tick(delta: float) -> void:
	_tick_projectiles(delta)
	_tick_puddles(delta)
	_tick_ducks(delta)
	_sync_bones()


func _approach_tick(delta: float) -> void:
	_animate_idle(delta)


func _telegraph_tick(dir: Vector3, delta: float) -> void:
	_aim_dir = dir
	_animate_windup(delta)


func _rest_tick(delta: float) -> void:
	_animate_idle(delta)
	if _head:
		_head.scale = _head.scale.lerp(Vector3.ONE, 1.0 - exp(-8.0 * delta))


func _choose_pattern(_dir: Vector3, dist: float) -> int:
	if dist < 4.8:
		return Pattern.SLAM
	var p := _next_cycle % 3
	_next_cycle += 1
	return p


func _telegraph(p: int, dir: Vector3) -> void:
	_aim_dir = dir
	match p:
		Pattern.THROW:
			_prepare_throw(dir)
		Pattern.INK:
			_prepare_ink(dir)
		Pattern.SLAM:
			_prepare_slam(dir)


func _prepare_throw(dir: Vector3) -> void:
	var pool := THROW_ITEMS.duplicate()
	pool.shuffle()
	var n := 4 if region_boss and phase >= 2 else 3
	var picks := pool.slice(0, n)
	var arm_indices := range(mini(n, _tentacles.size()))
	var p_pos: Vector3 = game.player_position()
	var right := dir.cross(Vector3.UP).normalized()
	var offsets := [Vector3.ZERO, right * 3.0, -right * 3.0, -dir * 3.0]
	for k in mini(picks.size(), arm_indices.size()):
		var kind: String = picks[k]
		var arm_idx: int = arm_indices[k]
		var prop := ItemCatalog.model(kind)
		prop.scale = Vector3.ONE * 0.85
		_tentacles[arm_idx].add_child(prop)
		prop.position = Vector3(1.55, 0.0, 0.65)
		var target: Vector3 = game.arena.confine(p_pos + offsets[k], 1.2)
		target.y = 0.1
		var to_t: Vector3 = target - enemy.global_position
		to_t.y = 0.0
		var throw_dir := to_t.normalized() if to_t.length() > 0.1 else dir
		_held_props.append({"node": prop, "kind": kind, "arm": arm_idx, "target": target, "dir": throw_dir})
		if kind == "bowling_ball":
			_add_line_marker(enemy.global_position, throw_dir, 14.0)
		else:
			_add_ring_marker(target, 2.6 if kind == "soda_can" else 2.0)


func _prepare_ink(dir: Vector3) -> void:
	for k in [-2, -1, 0, 1, 2]:
		var d := dir.rotated(Vector3.UP, k * 0.24)
		_add_line_marker(enemy.global_position, d, 10.0)


func _prepare_slam(dir: Vector3) -> void:
	var center: Vector3 = enemy.global_position + dir * 2.2
	center.y = 0.12
	_add_ring_marker(center, enemy.type.bite_radius)


func _attack(p: int) -> void:
	match p:
		Pattern.THROW:
			_release_throws()
		Pattern.INK:
			_release_ink()
		Pattern.SLAM:
			_release_slam()


func _release_throws() -> void:
	Audio.play_sfx("octopus_throw", enemy.global_position)
	for h in _held_props:
		var prop: Node3D = h.node
		if not is_instance_valid(prop):
			continue
		var start: Vector3 = prop.global_position
		prop.get_parent().remove_child(prop)
		game.fx_root.add_child(prop)
		prop.global_position = start
		var kind: String = h.kind
		var target: Vector3 = h.target
		var dir: Vector3 = h.dir
		if kind == "bowling_ball":
			prop.global_position.y = 0.0
			prop.look_at(prop.global_position + dir, Vector3.UP)
			_proj.append({"node": prop, "kind": kind, "dir": dir, "dist": 0.0, "hit": false})
		elif kind == "plunger":
			prop.look_at(prop.global_position + dir, Vector3.UP)
			_proj.append({"node": prop, "kind": kind, "dir": dir, "dist": 0.0, "hit": false})
		else:
			_proj.append({"node": prop, "kind": kind, "from": start, "to": target, "t": 0.0})
	_held_props.clear()


func _release_ink() -> void:
	var start: Vector3 = enemy.global_position + Vector3.UP * 1.0
	Audio.play_sfx("octopus_ink", start)
	var fan := [-3, -2, -1, 0, 1, 2, 3] if region_boss and phase >= 1 else [-2, -1, 0, 1, 2]
	for k in fan:
		var d := _aim_dir.rotated(Vector3.UP, k * 0.24)
		var ball := MeshInstance3D.new()
		ball.mesh = _ink_ball_mesh
		ball.material_override = _ink_mat
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.fx_root.add_child(ball)
		ball.global_position = start
		var target: Vector3 = game.arena.confine(enemy.global_position + d * randf_range(5.5, 10.5), 1.5)
		target.y = 0.1
		ball.rotation.y = atan2(-d.x, -d.z)
		_proj.append({"node": ball, "kind": "ink", "from": start, "to": target, "t": 0.0})
	game.camera.shake(0.15)


func _release_slam() -> void:
	var center: Vector3 = enemy.global_position + _aim_dir * 2.2
	center.y = 0.4
	Audio.play_sfx("octopus_slam", center)
	Fx.wave_crown_fx(game.fx_root, Vector3(center.x, 0.24, center.z), enemy.type.bite_radius)
	Fx.foam(game.fx_root, center, enemy.type.bite_radius)
	game.camera.shake(0.38)
	var p: Vector3 = game.player_position()
	var d: Vector3 = p - center
	d.y = 0.0
	if d.length() <= enemy.type.bite_radius + game.player_radius():
		if game.player.take_hit(roundi(28 * HIT_X), center):
			game.camera.kick(d.normalized(), 0.35)
			game.hitstop(0.07)
			game.hud.flash_damage()
	for i in mini(3, _tentacles.size()):
		_tentacles[i].rotation.z = _rest_rot[i].z - 0.18


func _tick_projectiles(delta: float) -> void:
	var p_pos: Vector3 = game.player_position()
	var pr: float = game.player_radius()
	for i in range(_proj.size() - 1, -1, -1):
		var p: Dictionary = _proj[i]
		var n: Node3D = p.node
		if not is_instance_valid(n):
			_proj.remove_at(i)
			continue
		var kind: String = p.kind
		if kind == "bowling_ball":
			var step := 11.5 * delta
			n.global_position += p.dir * step
			p.dist += step
			var ball := n.find_child("BowlingBall", true, false) as Node3D
			if ball:
				ball.rotation.x -= step / 0.65
			if not p.hit and _flat_dist(n.global_position, p_pos) < pr + 0.75:
				p.hit = true
				_hit_player(22, n.global_position)
			if p.dist >= 18.0:
				n.queue_free()
				_proj.remove_at(i)
		elif kind == "plunger":
			var step := 15.0 * delta
			n.global_position += p.dir * step
			p.dist += step
			if not p.hit and _flat_dist(n.global_position, p_pos) < pr + 0.65:
				p.hit = true
				_hit_player(15, n.global_position)
				game.player.sting(1.6)
				Fx.spark(game.fx_root, n.global_position)
				n.queue_free()
				_proj.remove_at(i)
			elif p.dist >= 16.0:
				n.queue_free()
				_proj.remove_at(i)
		else:
			p.t += delta / 0.75
			var k := minf(p.t, 1.0)
			var pos: Vector3 = (p.from as Vector3).lerp(p.to, k)
			pos.y += 4.0 * 3.0 * k * (1.0 - k)
			n.global_position = pos
			if kind != "ink":
				n.rotate_object_local(Vector3.RIGHT, delta * 9.0)
			if k >= 1.0:
				_land_arc_projectile(kind, p.to, n)
				_proj.remove_at(i)


func _land_arc_projectile(kind: String, at: Vector3, n: Node3D) -> void:
	if kind == "soda_can":
		Fx.foam(game.fx_root, at + Vector3.UP * 0.4, 2.8)
		Audio.play_sfx("foam_pop", at)
		if _flat_dist(at, game.player_position()) <= 2.8 + game.player_radius():
			_hit_player(20, at)
		game.camera.shake(0.14)
		n.queue_free()
	elif kind == "rubber_duck":
		n.global_position = Vector3(at.x, 0.85, at.z)
		n.rotation = Vector3.ZERO
		_ducks.append({"node": n, "pos": at, "life": 1.6})
		Fx.squeak_pop(game.fx_root, at + Vector3.UP * 0.3, 1.2)
		Audio.play_sfx("duck_lure", at)
	elif kind == "ink":
		n.queue_free()
		_spawn_puddle(at)


func _spawn_puddle(at: Vector3) -> void:
	var root := Node3D.new()
	game.fx_root.add_child(root)
	root.global_position = Vector3(at.x, 0.08, at.z)
	root.rotation.y = randf() * TAU
	var m := MeshInstance3D.new()
	m.mesh = Fx.ink_splat_mesh(_puddles.size())
	m.material_override = _ink_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3(2.0, 1.0, 2.0)
	root.add_child(m)
	var hi := MeshInstance3D.new()
	hi.mesh = Fx.ink_splat_mesh(_puddles.size() + 1)
	hi.material_override = _ink_hi_mat
	hi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hi.position = Vector3(0.22, 0.02, -0.14)
	hi.scale = Vector3(0.88, 1.0, 0.88)
	root.add_child(hi)
	for k in 5:
		var ang := k * TAU / 5.0 + randf_range(-0.25, 0.25)
		var dist := randf_range(1.75, 2.25)
		var dm := MeshInstance3D.new()
		dm.mesh = _ink_drop_mesh
		dm.material_override = _ink_mat
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dm.position = Vector3(cos(ang) * dist, 0.02, sin(ang) * dist)
		dm.rotation.y = -ang + PI * 0.5
		root.add_child(dm)
	_puddles.append({"node": root, "pos": at, "radius": 2.0, "life": 5.0})


func _tick_puddles(delta: float) -> void:
	var p_pos: Vector3 = game.player_position()
	for i in range(_puddles.size() - 1, -1, -1):
		var d: Dictionary = _puddles[i]
		d.life -= delta
		if _flat_dist(d.pos, p_pos) <= d.radius + game.player_radius() * 0.5:
			game.player.sting(0.35)
		if d.life <= 0.0:
			if is_instance_valid(d.node):
				(d.node as Node3D).queue_free()
			_puddles.remove_at(i)


func _tick_ducks(delta: float) -> void:
	for i in range(_ducks.size() - 1, -1, -1):
		var d: Dictionary = _ducks[i]
		d.life -= delta
		var n: Node3D = d.node
		if is_instance_valid(n):
			var sq := 1.0 + 0.14 * sin(_t * 28.0)
			n.scale = Vector3(sq, 2.0 - sq, sq) * 0.85
		if d.life <= 0.0:
			Fx.squeak_pop(game.fx_root, d.pos + Vector3.UP * 0.4, 2.3)
			if _flat_dist(d.pos, game.player_position()) <= 2.3 + game.player_radius():
				_hit_player(12, d.pos)
			for e in game.enemies_in(d.pos, 2.3):
				if e != enemy:
					var away: Vector3 = e.global_position - d.pos
					away.y = 0.0
					e.take_damage(4.0, away.normalized(), 9.0)
			if is_instance_valid(n):
				n.queue_free()
			_ducks.remove_at(i)


func _animate_idle(delta: float) -> void:
	if _head:
		_head.position.y = sin(_t * 2.2) * 0.07
	for i in _tentacles.size():
		var lift := sin(_t * 3.0 + i * 0.9) * 0.14
		var sway := cos(_t * 2.1 + i * 1.1) * 0.08
		_tentacles[i].rotation.z = lerpf(_tentacles[i].rotation.z, _rest_rot[i].z + lift, 1.0 - exp(-8.0 * delta))
		_tentacles[i].rotation.y = lerpf(_tentacles[i].rotation.y, _rest_rot[i].y + sway, 1.0 - exp(-8.0 * delta))


func _animate_windup(delta: float) -> void:
	if _pattern == Pattern.INK and _head:
		_head.scale = _head.scale.lerp(Vector3(1.16, 1.18, 1.16), 1.0 - exp(-6.0 * delta))
	elif _pattern == Pattern.SLAM:
		for i in mini(3, _tentacles.size()):
			_tentacles[i].rotation.z = lerpf(_tentacles[i].rotation.z, _rest_rot[i].z + 0.72, 1.0 - exp(-8.0 * delta))
	elif _pattern == Pattern.THROW:
		for h in _held_props:
			var idx: int = h.arm
			if idx < _tentacles.size():
				_tentacles[idx].rotation.z = lerpf(_tentacles[idx].rotation.z, _rest_rot[idx].z + 0.62, 1.0 - exp(-8.0 * delta))


func _cleanup() -> void:
	for h in _held_props:
		if is_instance_valid(h.node):
			(h.node as Node3D).queue_free()
	_held_props.clear()
	for p in _proj:
		if is_instance_valid(p.node):
			(p.node as Node3D).queue_free()
	_proj.clear()
	for d in _puddles:
		if is_instance_valid(d.node):
			(d.node as Node3D).queue_free()
	_puddles.clear()
	for dk in _ducks:
		if is_instance_valid(dk.node):
			(dk.node as Node3D).queue_free()
	_ducks.clear()


func _hit_player(dmg: int, from: Vector3) -> void:
	super._hit_player(roundi(dmg * HIT_X), from)
