class_name ChestDirector
extends Node

const EVERY := Vector2(60.0, 180.0)
const FIRST_STORY := Vector2(25.0, 40.0)
const FIRST_ENDLESS := Vector2(40.0, 60.0)
const EVERY_ENDLESS := Vector2(90.0, 180.0)
const MID_DIST := Vector2(22.0, 30.0)
const LONG_DIST := Vector2(30.0, 42.0)
const LONG_SHARE := 0.4
const MIN_TURN := 1.05
const MAX_WAITING := 2
const STORY_CAP := {"1": 2, "2": 3, "3": 3}
const DAILY_CAP := 3
const EARLY_UNTIL := 180.0
const MID_UNTIL := 360.0
const EARLY_N := 10
const MID_N := 8
const RING_N := 7
const RING_R := 2.6
const GROUP_R := 3.0

var game: Node
var cap := -1
var made := 0
var _next := 0.0
var _last_angle := INF
var _first := false


static func attach(g: Node) -> ChestDirector:
	var d := ChestDirector.new()
	d.name = "ChestDirector"
	d.game = g
	g.add_child(d)
	d._setup()
	return d


func _setup() -> void:
	var open_ended: bool = game.endless or game.custom or game.stage == null and game.daily_rules.is_empty()
	if game.stage != null:
		cap = int(STORY_CAP.get(str(game.stage.id).get_slice("-", 1), 3))
	elif not game.daily_rules.is_empty():
		cap = DAILY_CAP
	var first := FIRST_ENDLESS if open_ended else FIRST_STORY
	_next = game.time + randf_range(first.x, first.y)
	_first = not open_ended


func _physics_process(_delta: float) -> void:
	if game.over or not game.player.alive or game.tutorial != null:
		return
	if cap >= 0 and made >= cap:
		return
	if game.time < _next:
		return
	var every := EVERY_ENDLESS if cap < 0 else EVERY
	if waiting() >= MAX_WAITING:
		_next = game.time + 10.0
		return
	spawn()
	_next = game.time + randf_range(every.x, every.y) * game.challenge_chest_gap


func waiting() -> int:
	return get_tree().get_nodes_in_group(&"chests").filter(func(c): return not c.big).size()


func spawn(near := false) -> Node3D:
	var at := _spot(near)
	var c: Node3D = game.spawn_chest(at, false)
	made += 1
	if not near:
		_escort(at)
	game.chest_banner(tr("ANNOUNCE_SMALL_CHEST"), false)
	Audio.play_sfx("chest_appear")
	print("CHEST small #%d t=%.1f dist=%.1f" % [made, game.time, at.distance_to(game.player_position())])
	return c


func _spot(near: bool) -> Vector3:
	var pp: Vector3 = game.player_position()
	pp.y = 0.0
	for i in 48:
		var d: Vector2 = Vector2(13.0, 18.0) if near else (LONG_DIST if randf() < LONG_SHARE and not _first else MID_DIST)
		if i >= 32:
			d = Vector2(d.x * 0.8, d.y)
		var a := randf() * TAU
		if _last_angle != INF and absf(wrapf(a - _last_angle, -PI, PI)) < MIN_TURN and i < 40:
			continue
		var p := pp + Vector3(cos(a), 0, sin(a)) * randf_range(d.x, d.y)
		if game.arena.is_free(p, 1.6) and not game.seen(p):
			_last_angle = a
			_first = false
			return p
	return game.offscreen_point(1.6)


func _escort(at: Vector3) -> void:
	var t: EnemyType
	var n := EARLY_N
	var ring := false
	if not game._custom_pool.is_empty():
		t = game._pick_swarm()
		n = MID_N
	elif game.time < EARLY_UNTIL:
		t = game.clownfish
	elif game.time < MID_UNTIL:
		t = game._pick_swarm()
		n = MID_N
	else:
		t = game.pufferfish
		n = RING_N
		ring = true
	if t == null:
		return
	var a0 := randf() * TAU
	for i in n:
		if game._enemies.get_child_count() >= game.max_enemies:
			break
		var off: Vector3
		if ring:
			var a := a0 + TAU * i / n
			off = Vector3(cos(a), 0, sin(a)) * RING_R
		else:
			off = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(1.2, GROUP_R)
		var e: Node3D = game._spawn_enemy(t, game.arena.confine(at + off, 1.0))
		e.guard(at, off.length())
