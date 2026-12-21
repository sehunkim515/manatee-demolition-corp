extends "res://scripts/items/arch/arch_weapon.gd"

const Pack := preload("res://scripts/items/arch/pack.gd")
var _pack: RefCounted
var _treasure_t := 0.0

var _trail: Array = []
const TRAIL_LIFE := 2.5
const TRAIL_R := 1.1


func _arch_ready() -> void:
	_pack = Pack.new(self)
	_treasure_t = s("treasure") if ItemCatalog.ITEMS[id].stats.has("treasure") else 0.0


func _fire() -> bool:
	var style: String = p("style", "boomerang")
	if style == "dice":
		return _throw_dice()
	if style == "angler":
		return _cast()
	var reach := s("range")
	var e := target(reach)
	if e == null:
		return false
	var d := dir_to(e)
	var m := prop(p("proj", "self"), float(p("proj_size", 0.5)))
	match style:
		"boomerang":
			shot(m, me() + d * 0.6, d * s("speed"), 0.6, {"life": 6.0, "pierce": 999, "spin": 14.0,
				"steer": _boomerang, "push": 5.0})
		"bounce":
			shot(m, me() + d * 0.6, d * s("speed"), 0.7, {"life": float(p("life", 5.0)), "pierce": 999,
				"bounce": true, "steer": _slide, "push": 7.0})
		_:
			shot(m, me() + d * 0.6, d * s("speed"), 0.55, {"life": reach / s("speed"), "pierce": 0,
				"on_hit": _grab if style == "grapple" else _fling})
			bar(me(), me() + d * 0.6, 0.06, Color(0.85, 0.7, 0.45, 0.9), 0.2)
	fire_sfx()
	return true


func _boomerang(d: Dictionary, delta: float) -> void:
	var q := me()
	var v: Vector3 = d.vel
	var back: bool = d.get("back", false)
	if not back and (d.pos.distance_to(q) > s("range") or d.t > 0.9):
		d.back = true
		d.hit = {}
	if d.get("back", false):
		var to: Vector3 = q - (d.pos as Vector3)
		to.y = 0.0
		v = v.lerp(to.normalized() * s("speed") * 1.2, minf(1.0, 6.0 * delta))
		if to.length() < 0.8:
			d.life = 0.0
	d.vel = v


func _slide(d: Dictionary, _delta: float) -> void:
	if d.t - float(d.get("dropped", -1.0)) >= 0.1:
		d.dropped = d.t
		_trail.append([Vector3(d.pos.x, 0.0, d.pos.z), TRAIL_LIFE])


func _grab(_d: Dictionary, e: Node3D) -> void:
	var q := me()
	var spot := e.global_position
	var grab_r := float(p("grab_r", 2.8))
	var pull_force := float(p("pull", 16.0))
	var dmg := s("damage")
	for o in game.enemies_in(spot, grab_r):
		var to: Vector3 = q - o.global_position
		to.y = 0.0
		var pull_dir := to.normalized() if to.length() > 0.05 else Vector3.ZERO
		hit(o, dmg, pull_dir, pull_force)
	if game.has_method("pull_pearls_in"):
		game.pull_pearls_in(spot, grab_r)
	bar(q, spot, 0.08, Color(0.92, 0.78, 0.45, 0.92), 0.35)
	ring_fx(spot, grab_r, Color(0.95, 0.84, 0.48, 0.72))
	Fx.spark(game.fx_root, spot)


func _fling(_d: Dictionary, e: Node3D) -> void:
	var q := me()
	var spot := e.global_position
	bar(q, spot, 0.08, Color(0.92, 0.78, 0.45, 0.92), 0.3)
	var aim := Pack.densest(game, spot, 8.0, 2.5, e)
	var way := flat_away(q, e)
	if aim and aim.global_position.distance_to(spot) > 0.3:
		way = -flat_away(aim.global_position, e)
	Fx.pop(game.fx_root, spot + Vector3.UP * 0.4, 0.45)
	if _pack.add(e, way, float(p("throw", 26.0)), s("damage") * float(p("crash", 0.8)), 0.5, s("damage")):
		hit(e, 0.01, way, 0.0)
		bar(spot, spot + way * 2.0, 0.12, Color(1.0, 0.95, 0.7, 0.7), 0.25)
	else:
		hit(e, s("damage") * float(p("big_hit", 1.0)), way, 0.0)
	game.camera.shake(0.08)


func _cast() -> bool:
	var reach := s("range")
	var q := me()
	var at: Variant = game.pearl_spot(q, reach, 3) if game.has_method("pearl_spot") else null
	if at == null:
		var e := target(reach)
		if e == null:
			return false
		at = e.global_position
	var to: Vector3 = (at as Vector3) - q
	to.y = 0.0
	var d := to.normalized() if to.length() > 0.05 else _face
	var m := prop(p("proj", "self"), float(p("proj_size", 0.5)))
	var dist := clampf(to.length(), 1.5, reach)
	shot(m, q + d * 0.6, d * s("speed"), 0.55, {"life": dist / s("speed"), "pierce": 0,
		"on_hit": func(sd: Dictionary, e: Node3D) -> void: _reel(sd, e.global_position),
		"on_end": func(sd: Dictionary) -> void: _reel(sd, sd.pos)})
	bar(q, q + d * 0.6, 0.06, Color(0.85, 0.7, 0.45, 0.9), 0.2)
	fire_sfx()
	return true


func _reel(d: Dictionary, spot: Vector3) -> void:
	if d.get("reeled", false):
		return
	d.reeled = true
	var q := me()
	var grab_r := float(p("grab_r", 3.0))
	for o in game.enemies_in(spot, grab_r):
		var to: Vector3 = q - o.global_position
		to.y = 0.0
		hit(o, s("damage"), to.normalized() if to.length() > 0.05 else Vector3.ZERO, float(p("pull", 7.0)))
	game.pull_pearls_in(spot, grab_r)
	bar(q, spot, 0.07, Color(0.92, 0.78, 0.45, 0.92), 0.35)
	ring_fx(spot, grab_r, Color(0.95, 0.84, 0.48, 0.72))
	Fx.foam(game.fx_root, spot, 0.8)
	if _treasure_t <= 0.0 and game.get("crafting") != null and not RunConfig.is_tutorial():
		_treasure_t = s("treasure")
		var mat := Recipes.random_material(game.crafting.bag, game.crafting.open_recipes)
		if mat != "":
			_catch(mat, spot)


func _catch(mat: String, spot: Vector3) -> void:
	var n := Sprite3D.new()
	n.texture = UiIcon.tex(Recipes.MATERIALS[mat].icon)
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.no_depth_test = true
	n.pixel_size = 0.012
	game.fx_root.add_child(n)
	var from := Vector3(spot.x, 0.8, spot.z)
	n.global_position = from
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(game) and game.player:
			n.global_position = arc(from, game.player.global_position, k, 2.0), 0.0, 1.0, 0.55)
	tw.tween_callback(func() -> void:
		if is_instance_valid(game) and game.get("crafting") != null:
			game.crafting.add(mat)
			if game.hud:
				game.hud.toast("+ " + tr(Recipes.MATERIALS[mat].name), Recipes.MATERIALS[mat].icon)
			Fx.twinkle(game.fx_root, game.player.global_position + Vector3.UP * 0.5)
		n.queue_free())
	Fx.twinkle(game.fx_root, from)


func _throw_dice() -> bool:
	var reach := float(p("range", 9.0))
	var e := target(reach)
	if e == null:
		return false
	var base := dir_to(e)
	var dist := clampf(e.global_position.distance_to(me()), 2.5, reach)
	var t := float(p("roll_time", 0.6))
	for k in int(s("count")):
		var d := base.rotated(Vector3.UP, 0.0 if k == 0 else randf_range(-0.5, 0.5))
		var m := prop(p("proj", "self"), float(p("proj_size", 0.4)))
		var v0 := 2.0 * dist * randf_range(0.85, 1.1) / t
		shot(m, me() + d * 0.5, d * v0, 0.5, {"life": t, "pierce": 999, "push": 3.0,
			"dmg": s("damage"), "steer": _tumble, "on_end": _dice_stop})
	fire_sfx()
	return true


func _tumble(d: Dictionary, delta: float) -> void:
	var t := float(p("roll_time", 0.6))
	var v: Vector3 = d.vel
	var left := maxf(t - float(d.t), 0.05)
	if v.length() > 0.01:
		d.vel = v.normalized() * maxf(0.0, v.length() - v.length() / (left + delta) * delta)
	var n: Node3D = d.n
	d.pos.y = SHOT_Y * 0.6 + absf(sin(float(d.t) * 18.0)) * 0.35
	n.rotate_object_local(Vector3(1, 0, 0.6).normalized(), (d.vel as Vector3).length() * delta * 2.2)


func _dice_stop(d: Dictionary) -> void:
	var at := Vector3(d.pos.x, SHOT_Y, d.pos.z)
	var face := randi_range(1, 6)
	var r := s("radius") * (0.55 + 0.075 * face)
	var dmg := s("damage") * face
	_face_label(at, face)
	if face == 1:
		Fx.smoke(game.fx_root, at)
		blast(at, r, dmg, 2.0)
	else:
		Fx.pop(game.fx_root, at, r * 0.45)
		ring_fx(at, r, Color(1.0, 0.95, 0.55, 0.7) if face == 6 else Color(1, 1, 1, 0.55))
		blast(at, r, dmg, 4.0 + face * 1.5)
		game.camera.shake(0.04 + 0.03 * face)
	if face == 6:
		Fx.twinkle(game.fx_root, at + Vector3.UP * 0.6)
		Fx.squeak_pop(game.fx_root, at, r)
		game.hitstop(0.05)
		sfx("weapon_%s_kill" % id, at)


func _face_label(at: Vector3, face: int) -> void:
	var l := Label3D.new()
	l.text = str(face)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.012
	l.font_size = 96
	l.outline_size = 24
	l.modulate = Color(1.0, 0.82, 0.2) if face == 6 else (Color(0.7, 0.72, 0.75) if face == 1 else Color.WHITE)
	l.outline_modulate = Color(0.15, 0.1, 0.25)
	game.fx_root.add_child(l)
	l.global_position = at + Vector3.UP * 1.4
	l.scale = Vector3.ONE * 0.4
	var big := 1.0 + face * 0.12
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * big, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


func _arch_tick(delta: float) -> void:
	_treasure_t -= delta
	_pack.tick(delta)
	if _trail.is_empty():
		return
	for i in range(_trail.size() - 1, -1, -1):
		_trail[i][1] -= delta
		if _trail[i][1] <= 0.0:
			_trail.remove_at(i)
			continue
		for e in game.enemies_in(_trail[i][0], TRAIL_R):
			e.slow(0.4)
	if int(_t * 6.0) % 2 == 0 and not _trail.is_empty():
		Fx.twinkle(game.fx_root, (_trail.pick_random()[0] as Vector3) + Vector3.UP * 0.2)


func _arch_retire() -> void:
	_trail.clear()
	if _pack:
		_pack.clear()


func _sounding() -> bool:
	return not _shots.is_empty()


func _loop_at() -> Node3D:
	return _shots[0].n if not _shots.is_empty() and is_instance_valid(_shots[0].n) else self
