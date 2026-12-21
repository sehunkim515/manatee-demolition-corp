extends Node

const PLANET := preload("res://scripts/game/planet.gd")
const WANT := 3
const JUNK_SHARE := 0.25
const RESPAWN := Vector2(40.0, 55.0)
const FAR := 40.0
const NEAR_DIST := Vector2(15.0, 26.0)
const GAP := 6.0
const EDGE_ROOM := 3.0
const TICK := 0.5
const BT_NEAR := Vector2(10.0, 14.0)
const BT_PUSH_MAX := 8.0
const BT_SPAWN_PAD := 1.0
const BT_RESPAWN := Vector2(3.0, 6.0)
const BT_FAR := 28.0
const BT_AHEAD_TRIES := 25

var game: Node
var planets: Array = []
var _due: Array = []
var _next := 0.0
static var test_off := false
static var test_compass := false
var compass: Control = null
var seen_time := 0.0
var empty_time := 0.0


static func wanted(g: Node) -> bool:
	if test_off:
		return false
	return g.get("tutorial") == null and g.get("region") != null and PLANET.SETS.has(str(g.region.get("big_target_set"))) \
		and g.get("melee") != null


static func attach(g: Node) -> Node:
	if not wanted(g):
		return null
	var d: Node = (load("res://scripts/game/planet_director.gd") as GDScript).new()
	d.name = "Planets"
	d.game = g
	g.add_child(d)
	d._setup()
	return d


func _setup() -> void:
	game.melee.junk_share = JUNK_SHARE
	var extra: int = game.melee.junk.size() - int(round(game.melee.junk.size() * JUNK_SHARE))
	for j in game.melee.junk.duplicate():
		if extra <= 0:
			break
		if is_instance_valid(j) and not j.keep:
			game.melee.junk.erase(j)
			j.queue_free()
			extra -= 1
	_spawn(true)
	if Shop.level("compass") > 0 or test_compass:
		compass = PlanetCompass.new()
		compass.name = "PlanetCompass"
		compass.game = game
		compass.director = self
		game.hud.add_child(compass)
		print("PLANET compass on")
	for i in WANT - 1:
		_spawn(false)


func _physics_process(_delta: float) -> void:
	if game.over:
		return
	planets = planets.filter(func(p): return is_instance_valid(p) and not p.popped)
	_solid()
	_count_seen(_delta)
	if game.time < _next:
		return
	_next = game.time + TICK
	if not wanted(game):
		return
	var c: Vector3 = game.player_position() * Vector3(1, 0, 1)
	for p in planets:
		if p.global_position.distance_to(c) > (BT_FAR if game.big_targets_on else FAR) and not game.seen(p.global_position):
			var q := _spot(p.radius, false, p)
			if q != Vector3.INF:
				p.global_position = q
	_due = _due.filter(func(t): return t > game.time)
	if planets.size() + _due.size() < WANT:
		_spawn(false)


func _in_view_bt(q: Vector3, r: float) -> bool:
	var cam: Camera3D = game.get("camera")
	if cam == null:
		return game.seen(q)
	var rect := game.get_viewport().get_visible_rect()
	var rr := r + BT_SPAWN_PAD
	for h in [0.5, r * 2.0]:
		for off in [Vector3.ZERO, Vector3(rr, 0, 0), Vector3(-rr, 0, 0), Vector3(0, 0, rr), Vector3(0, 0, -rr)]:
			var w: Vector3 = q + off + Vector3.UP * h
			if cam.is_position_in_frustum(w) and rect.has_point(cam.unproject_position(w)):
				return true
	return false


func _count_seen(delta: float) -> void:
	var cam: Camera3D = game.get("camera")
	if cam == null:
		return
	var rect := game.get_viewport().get_visible_rect()
	for p in planets:
		if PlanetCompass._on_screen(cam, rect, p.global_position, float(p.radius)):
			seen_time += delta
			return
	empty_time += delta


func on_broken(p: Node) -> void:
	planets.erase(p)
	var w: Vector2 = BT_RESPAWN if game.big_targets_on else RESPAWN
	_due.append(game.time + randf_range(w.x, w.y))


func _solid() -> void:
	var pl: Node3D = game.player
	for p in planets:
		var c: Vector3 = p.global_position
		var d: Vector3 = pl.global_position - c
		d.y = 0.0
		var r: float = p.radius + 1.32
		if d.length() < r:
			var nrm := d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD
			pl.global_position += nrm * (r - d.length())
			if game.get("arena") != null:
				pl.global_position = game.arena.confine(pl.global_position, float(pl.get("hit_radius") if pl.get("hit_radius") != null else 0.8))
			var v: Vector3 = pl.velocity
			pl.velocity = v - nrm * minf(v.dot(nrm), 0.0)
		for e in game.enemies_in(c, p.radius + 1.5):
			if e.get("dead"):
				continue
			var de: Vector3 = e.global_position - c
			de.y = 0.0
			var re: float = p.radius + float(e.type.radius) * 0.7
			if de.length() < re:
				var n2 := de.normalized() if de.length_squared() > 0.0001 else Vector3.RIGHT
				e.global_position += n2 * (re - de.length())


func _spawn(in_view: bool) -> void:
	var set_id := str(game.region.big_target_set)
	var all: Dictionary = PLANET.set_kinds(set_id)
	var kinds: Array = all.keys().filter(func(k): return PLANET.has_pool(k, all))
	if kinds.is_empty():
		kinds = all.keys()
	var have: Array = planets.map(func(p): return p.pkind)
	var fresh: Array = kinds.filter(func(k): return not have.has(k))
	var k: String = str((fresh if not fresh.is_empty() else kinds).pick_random())
	var r := randf_range(PLANET.R_MIN, PLANET.R_MAX)
	var q := _spot(r, in_view)
	if q == Vector3.INF:
		return
	var p: Node3D = PLANET.new()
	p.name = "Planet"
	p.setup(game, k, r, set_id)
	game.add_child(p)
	p.global_position = q
	planets.append(p)
	game.melee.junk.append(p)
	for j in game.melee.junk_in(q, r + 0.4):
		if j != p and not j.keep and not j.get("is_planet"):
			game.melee.junk.erase(j)
			j.queue_free()


func _heading() -> float:
	var v: Vector3 = game.player.get("velocity") if game.player.get("velocity") != null else Vector3.ZERO
	if Vector2(v.x, v.z).length() < 0.5:
		var f: Vector3 = -game.player.global_transform.basis.z
		return atan2(f.z, f.x)
	return atan2(v.z, v.x)


func _spot(r: float, in_view: bool, skip: Node = null) -> Vector3:
	var c: Vector3 = game.player_position() * Vector3(1, 0, 1)
	var bt: bool = game.big_targets_on
	var near: Vector2 = BT_NEAR if bt else NEAR_DIST
	var head := _heading()
	for i in 40:
		var a := randf() * TAU
		if bt and i < BT_AHEAD_TRIES:
			a = head + randf_range(-PI * 0.5, PI * 0.5)
		var dist := randf_range(7.5, 9.5) if in_view else randf_range(near.x, near.y)
		var q: Vector3 = c + Vector3(cos(a) * dist, 0.0, sin(a) * dist * (0.75 if in_view else 1.0))
		q.y = 0.0
		if bt and not in_view:
			while _in_view_bt(q, r) and dist < near.y + BT_PUSH_MAX:
				dist += 0.5
				q = c + Vector3(cos(a) * dist, 0.0, sin(a) * dist)
		if not game.arena.is_free(q, r + 1.2):
			continue
		if game.arena.confine(q, r + EDGE_ROOM).distance_to(q) > 0.05:
			continue
		if not in_view and (_in_view_bt(q, r) if bt else game.seen(q + (c - q).normalized() * r)):
			continue
		var ok := true
		for p in planets:
			if p != skip and is_instance_valid(p) and p.global_position.distance_to(q) < p.radius + r + GAP:
				ok = false
				break
		if ok:
			return q
	return Vector3.INF
