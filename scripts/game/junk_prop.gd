extends Node3D

const SIZE := 0.95
const BIG_SIZE := 1.25
const RADIUS := 0.45
const LIFT := 0.12
const DROP := preload("res://scripts/game/material_drop.gd")

var game: Node
var kind := "bowling_ball"
var category := "heavy"
var big := false
var max_hp := 1.0
var hp := 1.0
var radius := RADIUS
var drops: Array = []
var sure_drop := false
var keep := false
var popped := false
var look: JunkLook
var _model: Node3D
var _t := 0.0
var _bob_phase := 0.0


func setup(g: Node, k: String) -> void:
	game = g
	kind = k
	category = JunkKinds.category(k)
	big = JunkKinds.big(k)
	max_hp = JunkKinds.hp(k)
	var tough = g.get("challenge_junk_hp") if g else null
	if tough != null:
		max_hp *= float(tough)
	hp = max_hp
	var size := BIG_SIZE if big else SIZE
	radius = RADIUS * size / SIZE
	_bob_phase = randf() * TAU
	_model = Node3D.new()
	_model.name = "Holder"
	add_child(_model)
	look = JunkLook.new()
	_model.add_child(look)
	look.setup(k, size)
	look.debris_parent = g.get("fx_root") if g != null else null
	_model.position.y = look.half_height() + LIFT
	look.position.y = 0.0
	_model.rotation.y = randf() * TAU


func hit(power: float, dir := Vector3.ZERO) -> bool:
	if popped or power <= 0.0:
		return false
	hp -= power
	if hp <= 0.0:
		_burst(dir)
		return true
	look.damaged(1.0 - hp / max_hp, dir, clampf(power, 0.5, 1.5))
	Audio.play_sfx(JunkKinds.hit_sfx(category), global_position)
	return false


func damage(amount: float, dir: Vector3, _strength := 1.0) -> bool:
	return hit(amount, dir)


func _burst(dir: Vector3) -> void:
	popped = true
	var b := JunkKinds.blast(kind)
	var r: float = float(b.r)
	var at := global_position
	at.y = 0.0
	if game != null and game.has_method("on_junk_broken"):
		game.on_junk_broken(kind, category)
	var fx_root: Node = game.get("fx_root") if game != null else null
	var parent: Node = fx_root if fx_root != null and is_instance_valid(fx_root) else get_parent()
	look.break_apart(parent, dir, r)
	Audio.play_sfx(JunkKinds.break_sfx(category), at)
	if game == null:
		queue_free()
		return
	if game.get("camera") != null:
		game.camera.shake(0.22 if category == "heavy" else (0.15 if big else 0.10))
	if game.has_method("hitstop"):
		game.hitstop(0.05)
	_blast_enemies(at, b)
	var melee: Node = game.get("melee")
	if melee != null:
		melee.stats.broken = int(melee.stats.get("broken", 0)) + 1
		melee.cascade = melee.cascade + 1 if melee.chaining else 1
		if "junk_chain_best" in game:
			game.junk_chain_best = maxi(int(game.junk_chain_best), int(melee.cascade))
		melee.chain(at, r, float(b.junk))
	_drop(at)
	queue_free()


func _blast_enemies(at: Vector3, b: Dictionary) -> void:
	var r: float = float(b.r)
	var src = game.get("dmg_src")
	if src != null:
		game.dmg_src = ""
	var hits := 0
	for e in game.enemies_in(at, r):
		if e.get("dead"):
			continue
		var away: Vector3 = e.global_position - at
		away.y = 0.0
		var dir := away.normalized() if away.length_squared() > 0.0001 else Vector3.FORWARD
		var dmg: float = float(b.dmg)
		var boss: bool = RunConfig.is_boss_kind(e.type)
		if boss:
			dmg = minf(dmg, JunkKinds.BOSS_CAP)
		e.take_damage(dmg, dir, 0.0 if boss else float(b.push))
		hits += 1
	if src != null:
		game.dmg_src = src
	var melee: Node = game.get("melee")
	if melee != null:
		melee.stats.blast_hits = int(melee.stats.get("blast_hits", 0)) + hits


func _drop(at: Vector3) -> void:
	var got: Array = drops
	if got.is_empty():
		if big or sure_drop or randf() < JunkKinds.SMALL_MATERIAL:
			got = [kind]
		elif randf() < JunkKinds.PEARL_CHANCE and game.has_method("_spawn_pearl") and not game.get("big_targets_on"):
			game._spawn_pearl(at + Vector3(0.0, 0.35, 0.0), 1)
	for i in got.size():
		var a := TAU * float(i) / float(got.size())
		var off := Vector3(cos(a), 0.0, sin(a)) * (0.0 if got.size() == 1 else 0.5)
		DROP.spawn(game, str(got[i]), at + Vector3(0.0, 0.4, 0.0) + off)
