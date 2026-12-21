extends "res://scripts/items/arch/arch_weapon.gd"

var _body: Node3D
var _drift := Vector3.ZERO
var _drift_t := 0.0


func _arch_ready() -> void:
	var style: String = p("style", "cone")
	if style != "cone":
		_body = own(prop(p("model", "self"), float(p("model_size", 0.6)))) as Node3D
		_body.global_position = me()


func _center() -> Vector3:
	return _body.global_position if _body and p("style", "cone") == "tornado" else me()


func _fire() -> bool:
	var style: String = p("style", "cone")
	var r := s("radius")
	var at := _center()
	var push := float(p("push", 0.0))
	var c := tint("#ffffff66")
	if style == "cone":
		var e := target(r + 0.5)
		if e == null:
			return false
		var d := dir_to(e)
		var half := float(p("angle", 45.0))
		fan_fx(at, d, r, half, c, 0.2)
		if p("fx", "") == "ember":
			for k in 3:
				element_sparks(at + d.rotated(Vector3.UP, randf_range(-0.4, 0.4)) * randf_range(1.0, r))
		for o in game.enemies_in(at, r):
			if in_fan(o, at, d, r, half):
				hit(o, s("damage"), flat_away(at, o), push)
		fire_sfx()
		return true
	var any := false
	for o in game.enemies_in(at, r):
		var toward: Vector3 = at - o.global_position
		toward.y = 0.0
		hit(o, s("damage"), toward.normalized() if toward.length() > 0.3 else Vector3.ZERO, -push if push < 0.0 else push)
		any = true
	if style == "vacuum":
		game.sweep_pearls(at, r * 1.6)
	ring_fx(at, r, c, 0.4)
	if any:
		fire_sfx(at)
	return true


func _arch_tick(delta: float) -> void:
	if _body == null:
		return
	_body.rotation.y += delta * (9.0 if p("style", "") == "tornado" else 3.0)
	if p("style", "") == "tornado":
		_drift_t -= delta
		var q := me()
		if _drift_t <= 0.0 or _body.global_position.distance_to(q) > 7.0:
			_drift_t = 1.6
			var want := q + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			var e: Node3D = game.nearest_enemy(q, 7.0)
			if e:
				want = e.global_position
			_drift = (want - _body.global_position)
			_drift.y = 0.0
			_drift = _drift.normalized() * 3.5
		var np := _body.global_position + _drift * delta
		if game.arena:
			np = game.arena.confine(np, 0.6)
		_body.global_position = Vector3(np.x, 0.2, np.z)
		for o in game.enemies_in(_body.global_position, s("radius")):
			var to: Vector3 = _body.global_position - o.global_position
			to.y = 0.0
			o.velocity += to.normalized() * 6.0 * delta
	else:
		_body.global_position = me() + Vector3.UP * 1.4


func _sounding() -> bool:
	return _t - _fired_t < 0.6 if p("style", "cone") == "cone" else true


func _loop_at() -> Node3D:
	return _body if _body else self
