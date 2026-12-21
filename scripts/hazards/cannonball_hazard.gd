class_name CannonballHazard
extends Hazard

@export var radius := 2.5
@export var count := 3
@export var scatter := Vector2(3.0, 6.5)
@export var arc_height := 7.0
@export var fly_from := 16.0
@export var burst_time := 0.12
@export var ball_model := "res://assets/models/hazards/cannonball.glb"
@export var ball_scale := 0.85

const BURST_COLOR := Color(1.0, 0.65, 0.2, 0.7)

var _spots: Array[Vector3] = []
var _rings: Array[MeshInstance3D] = []
var _outer_rings: Array[MeshInstance3D] = []
var _discs: Array[MeshInstance3D] = []
var _balls: Array[Node3D] = []
var _shadows: Array[MeshInstance3D] = []
var _starts: Array[Vector3] = []


func _init() -> void:
	telegraph_time = 1.2
	damage = 20
	sounds = {"warn": ["cannon_fire", "cannon_fall"], "strike": ["cannon_blast"]}


func _place() -> void:
	super._place()
	for i in count:
		var at := Vector3.ZERO
		if i > 0:
			var a := randf() * TAU
			at = Vector3(cos(a), 0.0, sin(a)) * randf_range(scatter.x, scatter.y)
		var w: Vector3 = game.arena.confine(global_position + at, radius * 0.5)
		_spots.append(Vector3(w.x - global_position.x, 0.0, w.z - global_position.z))


func _telegraph() -> void:
	var side := Vector3(-1.0 if randf() < 0.5 else 1.0, 0.0, -0.6).normalized()
	for s in _spots:
		var disc := floor_disc(radius, warn_material(Color(1.0, 0.2, 0.15, 0.18)))
		disc.position += s
		_discs.append(disc)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.92
		tm.outer_radius = 1.0
		tm.rings = 32
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = warn_material(Color(1.0, 0.15, 0.1, 0.85))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = s + Vector3(0.0, FLOOR_Y + 0.02, 0.0)
		ring.scale = Vector3(1.0, 0.05, 1.0) * radius * 2.0
		add_child(ring)
		_rings.append(ring)
		var rim := MeshInstance3D.new()
		rim.mesh = tm
		rim.material_override = warn_material(Color(1.0, 0.35, 0.25, 0.72))
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rim.position = s + Vector3(0.0, FLOOR_Y + 0.015, 0.0)
		rim.scale = Vector3(radius, 0.04 * radius, radius)
		add_child(rim)
		_outer_rings.append(rim)
		var shad := floor_disc(0.65, warn_material(Color(0.08, 0.04, 0.04, 0.35)))
		shad.position += s + Vector3(0.0, 0.01, 0.0)
		_shadows.append(shad)
		var ball := prop(ball_model, true)
		ball.scale = Vector3.ONE * ball_scale
		add_child(ball)
		_balls.append(ball)
		_starts.append(s + side * fly_from + Vector3(0.0, 2.0, 0.0))
	_telegraph_tick(0.0)


func _telegraph_tick(k: float) -> void:
	var sc := radius * lerpf(2.0, 1.0, k)
	for i in _spots.size():
		_rings[i].scale = Vector3(sc, 0.05 * radius, sc)
		(_discs[i].material_override as StandardMaterial3D).albedo_color.a = lerpf(0.14, 0.42, k * k)
		_shadows[i].scale = Vector3.ONE * lerpf(0.45, 1.4, k)
		var p := _starts[i].lerp(_spots[i] + Vector3(0.0, 0.5, 0.0), k)
		p.y += arc_height * 4.0 * k * (1.0 - k)
		_balls[i].position = p
		_balls[i].rotation.x = k * 9.0


func _strike() -> void:
	for b in _balls:
		b.queue_free()
	_balls.clear()
	for r in _rings:
		r.queue_free()
	_rings.clear()
	for r2 in _outer_rings:
		r2.queue_free()
	_outer_rings.clear()
	for sh in _shadows:
		sh.queue_free()
	_shadows.clear()
	for i in _spots.size():
		Fx.pop(game.fx_root, to_global(_spots[i]) + Vector3.UP * 0.4, radius * 0.65)
	for d in _discs:
		d.material_override = warn_material(BURST_COLOR)
	game.camera.shake(0.15)


func _strike_tick(_delta: float) -> bool:
	var k := _t / 0.35
	for d in _discs:
		(d.material_override as StandardMaterial3D).albedo_color.a = BURST_COLOR.a * (1.0 - k)
		d.scale = Vector3.ONE * (1.0 + 0.15 * k)
	return k < 1.0


func _hits(pos: Vector3, r: float) -> bool:
	if _t > burst_time:
		return false
	var l := to_local(Vector3(pos.x, 0.0, pos.z))
	for s in _spots:
		if Vector2(l.x - s.x, l.z - s.z).length() < radius + r * 0.5:
			return true
	return false


func _push_dir(pos: Vector3) -> Vector3:
	var l := to_local(Vector3(pos.x, 0.0, pos.z))
	var best := _spots[0]
	for s in _spots:
		if l.distance_squared_to(s) < l.distance_squared_to(best):
			best = s
	return l - best


func _reach() -> float:
	return scatter.y + radius
