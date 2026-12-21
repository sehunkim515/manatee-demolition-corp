class_name BossFight
extends Node

const FIELD_BOSS_R := 30.0
const FIELD_R := 10.0
const FIELD_NEAR := 6
const FIELD_GAP := 1.2
const FIELD_MAX := 8
const FIELD_MIN_D := 4.0
const FIELD_MAX_D := 9.0
const TOWARD_BOSS := 0.6
const CHECK := 0.5

var game: Node
var on := false
var stats := {"field": 0, "fight_s": 0.0}
var _next := 0.0
var _check_t := 0.0
var _boss: Node3D
var _field: Array = []


func _exit_tree() -> void:
	if float(stats.fight_s) > 0.0:
		print("BOSS_FIELD_SUM ", JSON.stringify(stats))


static func attach(g: Node) -> BossFight:
	var b := BossFight.new()
	b.name = "BossFight"
	b.game = g
	g.add_child(b)
	return b


func count(what: String, n: Variant = 1) -> void:
	stats[what] = stats.get(what, 0) + n


func _physics_process(delta: float) -> void:
	if game == null or game.over or game.get("melee") == null or game.get("tutorial") != null:
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = CHECK
		_boss = _find_boss()
		var was := on
		on = _boss != null
		if on != was:
			print("BOSS_FIGHT %s t=%.1f" % ["on" if on else "off", float(game.time)])
	if not on or not is_instance_valid(_boss) or _boss.dead:
		return
	stats.fight_s += delta
	_field = _field.filter(func(j): return is_instance_valid(j) and not j.popped)
	if game.time < _next or _field.size() >= FIELD_MAX:
		return
	var p: Vector3 = game.player_position()
	if game.melee.junk_in(p, FIELD_R).size() >= FIELD_NEAR:
		return
	_next = game.time + FIELD_GAP
	var to_boss: Vector3 = _boss.global_position - p
	to_boss.y = 0.0
	for i in 12:
		var a := randf() * TAU
		if randf() < TOWARD_BOSS and to_boss.length() > 0.5:
			a = atan2(to_boss.z, to_boss.x) + randf_range(-PI / 3.0, PI / 3.0)
		var q: Vector3 = p + Vector3(cos(a), 0.0, sin(a)) * randf_range(FIELD_MIN_D, FIELD_MAX_D)
		q = game.arena.confine(q, 1.0)
		if Vector2(q.x - p.x, q.z - p.z).length() < FIELD_MIN_D - 0.5 or not game.melee.junk_in(q, 1.2).is_empty():
			continue
		var j: Node3D = game.melee.place_junk(q)
		_field.append(j)
		count("field")
		return


func _find_boss() -> Node3D:
	var p: Vector3 = game.player_position()
	var best: Node3D = null
	var best_d := FIELD_BOSS_R
	for e in game.enemies_in(p, FIELD_BOSS_R):
		if e.dead or not RunConfig.is_boss_kind(e.type):
			continue
		var d: float = Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length()
		if d < best_d:
			best = e
			best_d = d
	return best
