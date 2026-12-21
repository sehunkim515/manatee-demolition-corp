extends "res://scripts/items/float_item.gd"

const BALL_R := 0.65
const ROLL_SCALE := 0.75
const RANGE := 16.0
const FOAM_EVERY := 2.4
const FLAIL_R := 3.4
const FLAIL_SPEED := 3.2
const FLAIL_HIT_EVERY := 0.5

var _cool := 1.2
var _balls: Array = []
var _pins: Array = []
var _flail: Node3D
var _flail_ball: Node3D
var _rope: Node3D
var _flail_a := 0.0
var _flail_y := 0.25
var _last_hit := {}


func _ready_item() -> void:
	if id == "flail_ball":
		_flail = ItemCatalog.model(id)
		_flail.scale = Vector3.ONE * ROLL_SCALE
		game.fx_root.add_child(_flail)
		_flail_ball = _flail.find_child("BowlingBall", true, false) as Node3D
		_rope = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.042
		cm.bottom_radius = 0.042
		cm.height = 1.0
		cm.radial_segments = 8
		var m := StandardMaterial3D.new()
		m.albedo_color = ItemCatalog.ROPE_COLOR
		cm.material = m
		_rope.mesh = cm
		_rope.rotation.x = PI * 0.5
		var rope_wrap := Node3D.new()
		rope_wrap.add_child(_rope)
		game.fx_root.add_child(rope_wrap)
		_rope = rope_wrap
		holder.visible = false
		loop_sfx("flail_swing_loop", true, _flail)


func _tick(delta: float) -> void:
	if id == "flail_ball":
		_tick_flail(delta)
		return
	loop_sfx("whirl_spin_loop" if id == "whirl_ball" else "ball_roll_loop", not _balls.is_empty())
	_cool -= delta
	if _cool <= 0.0:
		var e: Node3D = game.nearest_enemy(game.player_position(), 12.0)
		if e:
			for i in int(s("count")):
				var d: Vector3 = e.global_position - game.player_position()
				d.y = 0.0
				_roll(d.normalized().rotated(Vector3.UP, (i - (s("count") - 1) * 0.5) * 0.35))
			_cool = s("cooldown")
		else:
			_cool = 0.3
	var speed := s("speed")
	var r := BALL_R * ROLL_SCALE * model_scale()
	var hit_r := r * 1.65 if id == "whirl_ball" else r + 0.1
	var now := _t
	for i in range(_balls.size() - 1, -1, -1):
		var b: Dictionary = _balls[i]
		var n: Node3D = b.node
		var step: float = speed * delta
		if id == "whirl_ball":
			n.global_position += b.dir * step
			var lift: float = game.arena.obstacle_height_at(n.global_position, r) if game.arena else 0.0
			n.global_position.y = lerpf(n.global_position.y, lift, 1.0 - exp(-14.0 * delta))
		else:
			var to: Vector3 = n.global_position + b.dir * step
			var wall: Dictionary = game.arena.segment_hit(n.global_position, to, r) if game.arena else {}
			if wall.is_empty():
				n.global_position = to
			else:
				b.dir = (b.dir as Vector3).bounce(wall.normal).normalized()
				n.global_position = wall.pos + (wall.normal as Vector3) * 0.02
				n.look_at(n.global_position + b.dir, Vector3.UP)
				Fx.spark(game.fx_root, n.global_position + Vector3.UP * r)
		b.dist += step
		if id == "whirl_ball":
			n.rotation.y += delta * 14.0
		elif b.ball:
			(b.ball as Node3D).rotation.x -= step / r
		for e in game.enemies_in(n.global_position, hit_r):
			var key: int = e.get_instance_id()
			if id == "whirl_ball":
				if now - float(b.hit.get(key, -10.0)) < 0.35:
					continue
				b.hit[key] = now
			else:
				if b.hit.has(key):
					continue
				b.hit[key] = true
			var side: Vector3 = (e.global_position - n.global_position)
			side.y = 0.0
			side = (side - b.dir * side.dot(b.dir)).normalized() if side.length() > 0.01 else b.dir.cross(Vector3.UP)
			strike(e, s("damage"), (side + b.dir * 0.5).normalized(), 11.0)
			Fx.spark(game.fx_root, e.global_position + Vector3.UP * 0.3)
			game.camera.kick(b.dir, 0.04)
		if id == "strike_pins":
			for j in range(_pins.size() - 1, -1, -1):
				var pin: Dictionary = _pins[j]
				if (pin.pos as Vector3).distance_to(n.global_position) <= r + 0.85:
					_foam(pin.pos + Vector3.UP * 0.5)
					sfx("strike_pins", pin.pos)
					game.camera.shake(0.12)
					(pin.node as Node3D).queue_free()
					_pins.remove_at(j)
		if id == "foam_ball" and b.dist >= b.foam:
			b.foam += FOAM_EVERY
			_foam(n.global_position + Vector3.UP * 0.6, b)
		if b.dist >= RANGE:
			_fade(n)
			_balls.remove_at(i)


func _roll(dir: Vector3) -> void:
	var n := ItemCatalog.model(id)
	n.scale = Vector3.ONE * ROLL_SCALE * model_scale()
	game.fx_root.add_child(n)
	var p: Vector3 = game.player_position()
	n.global_position = Vector3(p.x, 0.0, p.z) + dir * 0.8
	n.look_at(n.global_position + dir, Vector3.UP)
	_balls.append({"node": n, "ball": n.find_child("BowlingBall", true, false), "dir": dir, "dist": 0.0,
		"hit": {}, "foam": 1.0, "foamed": {}})
	if id == "strike_pins":
		_spawn_pins(Vector3(p.x, 0.0, p.z), dir)
	Fx.smoke(game.fx_root, n.global_position + Vector3.UP * 0.2)


func _spawn_pins(origin: Vector3, dir: Vector3) -> void:
	var right := dir.cross(Vector3.UP).normalized()
	for offset in [dir * 5.2, dir * 6.8 + right * 0.9, dir * 6.8 - right * 0.9]:
		var pos: Vector3 = game.arena.confine(origin + offset, 0.4)
		pos.y = 0.0
		var pin := ItemCatalog.model("soda_can")
		pin.scale = Vector3.ONE * 0.9
		game.fx_root.add_child(pin)
		pin.global_position = pos
		_pins.append({"node": pin, "pos": pos})


func _fade(n: Node3D) -> void:
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(n.queue_free)


func _foam(at: Vector3, ball: Dictionary = {}) -> void:
	var lc := part_level("soda_can")
	var r := ItemCatalog.stat("soda_can", "radius", lc)
	var dmg := ItemCatalog.stat("soda_can", "damage", lc) * 1.5
	for e in game.enemies_in(at, r):
		if ball.has("foamed") and RunConfig.is_boss_kind(e.type):
			if ball.foamed.has(e.get_instance_id()):
				continue
			ball.foamed[e.get_instance_id()] = true
		var away: Vector3 = e.global_position - at
		away.y = 0.0
		strike(e, dmg, away.normalized(), 5.0)
	Fx.foam(game.fx_root, at, r)
	sfx("foam_pop", at)


func _tick_flail(delta: float) -> void:
	_flail_a += delta * FLAIL_SPEED
	var p: Vector3 = game.player_position()
	var r := FLAIL_R * mult("reach")
	var at := Vector3(p.x + cos(_flail_a) * r, 0.25, p.z + sin(_flail_a) * r)
	var lift: float = game.arena.obstacle_height_at(at, BALL_R * ROLL_SCALE) + 0.1 if game.arena else 0.0
	_flail_y = lerpf(_flail_y, maxf(0.25, lift), 1.0 - exp(-14.0 * delta))
	at.y = _flail_y
	_flail.global_position = at
	var tangent := Vector3(-sin(_flail_a), 0, cos(_flail_a))
	_flail.look_at(at + tangent, Vector3.UP)
	if _flail_ball:
		_flail_ball.rotation.x -= delta * FLAIL_SPEED * r / (BALL_R * ROLL_SCALE)
	var ball_c := at + Vector3.UP * BALL_R * ROLL_SCALE
	var mid := (p + ball_c) * 0.5
	_rope.global_position = mid
	_rope.look_at(ball_c, Vector3.UP)
	_rope.scale = Vector3(1, 1, p.distance_to(ball_c))
	var now := _t
	for e in game.enemies_in(ball_c, BALL_R * ROLL_SCALE + 0.2):
		var key: int = e.get_instance_id()
		if now - float(_last_hit.get(key, -10.0)) < FLAIL_HIT_EVERY:
			continue
		_last_hit[key] = now
		var away: Vector3 = e.global_position - p
		away.y = 0.0
		strike(e, s("damage"), (away.normalized() + tangent).normalized(), 12.0)
		Fx.spark(game.fx_root, ball_c)
		game.camera.kick(tangent, 0.04)
	if _last_hit.size() > 200:
		_last_hit.clear()


func go_off() -> void:
	_cool = 0.0


func _retire() -> void:
	for b in _balls:
		(b.node as Node3D).queue_free()
	_balls.clear()
	for pin in _pins:
		(pin.node as Node3D).queue_free()
	_pins.clear()
	if _flail:
		_flail.queue_free()
		_rope.queue_free()
