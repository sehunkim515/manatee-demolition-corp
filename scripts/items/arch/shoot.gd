extends "res://scripts/items/arch/arch_weapon.gd"


func _fire() -> bool:
	var reach := float(p("range", 12.0))
	var n := int(s("count"))
	var dirs := []
	if p("sides", false):
		var side := _face.cross(Vector3.UP).normalized()
		for k in n:
			var off := _face * ((k - (n - 1) * 0.5) * 1.1)
			dirs.append([side, off])
			dirs.append([-side, off])
	else:
		var e := target(reach)
		if e == null:
			return false
		var d := dir_to(e)
		var spread := float(p("spread", 0.1))
		for k in n:
			dirs.append([d.rotated(Vector3.UP, (k - (n - 1) * 0.5) * spread + randf_range(-0.03, 0.03)), Vector3.ZERO])
	var speed := s("speed")
	for pair in dirs:
		var d: Vector3 = pair[0]
		var from: Vector3 = me() + d * 0.8 + (pair[1] as Vector3)
		var m := prop(p("proj", "pencil"), float(p("proj_size", 0.4)))
		shot(m, from, d * speed, float(p("hit_r", 0.35)), {"life": reach / speed, "pierce": int(p("pierce", 0)),
			"push": float(p("push", 3.0))})
		Fx.muzzle_flash(game.fx_root, from)
	fire_sfx()
	if float(p("shake", 0.0)) > 0.0:
		game.camera.shake(float(p("shake", 0.0)))
	return true
