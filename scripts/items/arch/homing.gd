extends "res://scripts/items/arch/arch_weapon.gd"


func _fire() -> bool:
	if target(float(p("range", 14.0))) == null:
		return false
	var n := int(s("count"))
	for k in n:
		var side := 1.0 if k % 2 == 0 else -1.0
		var d := _face.rotated(Vector3.UP, side * (0.6 + 0.3 * (k / 2)))
		var m := prop(p("proj", "box:#d9a55b"), float(p("proj_size", 0.4)))
		shot(m, me() + d * 0.6, d * s("speed") * 0.6, 0.45, {"life": float(p("life", 3.0)), "pierce": 0,
			"steer": _steer, "on_hit": _burst_on, "on_end": _burst_end})
	fire_sfx()
	return true


func _steer(d: Dictionary, delta: float) -> void:
	var e: Node3D = game.nearest_enemy(d.pos, 16.0)
	var v: Vector3 = d.vel
	var speed := minf(v.length() + 14.0 * delta, s("speed"))
	if e:
		var want: Vector3 = e.global_position - (d.pos as Vector3)
		want.y = 0.0
		var ang := v.signed_angle_to(want, Vector3.UP)
		v = v.rotated(Vector3.UP, clampf(ang, -1.0, 1.0) * float(p("turn", 4.0)) * delta)
	d.vel = v.normalized() * speed
	if p("trail", false) and int(d.t * 20.0) % 3 == 0:
		Fx.smoke(game.fx_root, d.pos)


func _burst_on(d: Dictionary, _e: Node3D) -> void:
	d.life = 0.0


func _burst_end(d: Dictionary) -> void:
	var at: Vector3 = d.pos
	Fx.pop(game.fx_root, at, s("radius") * 0.45)
	ring_fx(at, s("radius"), Color(1.0, 0.8, 0.4, 0.6))
	blast(at, s("radius"), s("damage"), 7.0)
	game.camera.shake(0.08)
