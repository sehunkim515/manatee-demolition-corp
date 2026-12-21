extends "res://scripts/items/arch/arch_weapon.gd"

const Pack := preload("res://scripts/items/arch/pack.gd")
var _pack: RefCounted

var _traps: Array = []


func _arch_ready() -> void:
	_pack = Pack.new(self)


func _fire() -> bool:
	var q := me()
	if game.nearest_enemy(q, 14.0) == null:
		return false
	var max_traps := int(p("max_traps", 6))
	for k in int(s("count")):
		if _traps.size() >= max_traps:
			if p("trigger", "") == "bumper":
				free_owned(_traps.pop_front().n)
			else:
				_go(_traps.pop_front())
		var scatter := float(p("scatter", 1.2))
		var at := q + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(0.6, scatter)
		if game.arena:
			at = game.arena.confine(at, 0.4)
		var n := own(prop(p("model", "self"), float(p("model_size", 0.5)))) as Node3D
		n.global_position = Vector3(at.x, 0.05, at.z)
		n.rotation.y = randf() * TAU
		_traps.append({"n": n, "t": float(p("life", p("fuse", 99.0)))})
	fire_sfx()
	return true


func _arch_tick(delta: float) -> void:
	if p("trigger", "") == "bumper":
		_bumpers(delta)
		return
	var touch: bool = p("trigger", "touch") == "touch"
	for i in range(_traps.size() - 1, -1, -1):
		var tp: Dictionary = _traps[i]
		var n: Node3D = tp.n
		tp.t -= delta
		if not touch and tp.t < 1.0:
			n.visible = int(tp.t * 12.0) % 2 == 0
		var fire_now: bool = tp.t <= 0.0
		if touch and not fire_now:
			fire_now = not game.enemies_in(n.global_position, float(p("trigger_r", 0.9))).is_empty()
		if fire_now:
			_traps.remove_at(i)
			_go(tp)


func _go(tp: Dictionary) -> void:
	var n: Node3D = tp.n
	if not is_instance_valid(n):
		return
	var at := Vector3(n.global_position.x, SHOT_Y, n.global_position.z)
	free_owned(n)
	if p("effect", "burst") == "spikes":
		var reach := s("radius")
		for k in 8:
			var d := Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0))
			var m := prop(p("proj", "pencil"), float(p("proj_size", 0.35)))
			shot(m, at + d * 0.3, d * 14.0, 0.35, {"life": reach / 14.0, "pierce": 1, "push": 3.0})
		Fx.pop(game.fx_root, at, 0.4)
	else:
		var r := s("radius")
		if p("burst", "") == "squeak":
			Fx.squeak_pop(game.fx_root, at, r)
		else:
			Fx.pop(game.fx_root, at, r * 0.5)
		Fx.smoke(game.fx_root, at)
		ring_fx(at, r, Color(1.0, 0.85, 0.5, 0.7))
		blast(at, r, s("damage"), 10.0)
		game.camera.shake(0.1 + 0.03 * r)
	sfx("weapon_%s_fire" % id, at)


func _bumpers(delta: float) -> void:
	_pack.tick(delta)
	for i in range(_traps.size() - 1, -1, -1):
		var tp: Dictionary = _traps[i]
		var n: Node3D = tp.n
		tp.t -= delta
		if tp.t <= 0.0 or not is_instance_valid(n):
			_traps.remove_at(i)
			if is_instance_valid(n):
				Fx.smoke(game.fx_root, n.global_position)
				free_owned(n)
			continue
		if tp.t < 1.0:
			n.visible = int(tp.t * 12.0) % 2 == 0
		var at := Vector3(n.global_position.x, SHOT_Y, n.global_position.z)
		var r := s("radius")
		var hit_any := false
		for e in game.enemies_in(at, r):
			if touched_lately(e, float(p("rehit", 0.5))):
				continue
			var way := flat_away(at, e)
			hit(e, s("damage"), way, float(p("push", 22.0)))
			_pack.add(e, way, float(p("throw", 24.0)), s("damage") * float(p("crash", 0.7)), 0.4)
			hit_any = true
		if hit_any:
			Fx.squeak_pop(game.fx_root, at, r)
			sfx("weapon_%s_fire" % id, at)
			var base := Vector3.ONE * float(p("model_size", 0.5)) * PROP_SCALE
			var tw := n.create_tween()
			tw.tween_property(n, "scale", base * Vector3(1.35, 0.6, 1.35), 0.06)
			tw.tween_property(n, "scale", base, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _arch_retire() -> void:
	_traps.clear()
	if _pack:
		_pack.clear()
