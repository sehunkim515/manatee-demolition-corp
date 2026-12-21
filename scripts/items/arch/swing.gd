extends "res://scripts/items/arch/arch_weapon.gd"

var _swinger: Node3D
var _sw_t := -1.0
var _sw_dir := Vector3.FORWARD


func _fire() -> bool:
	var reach := s("radius")
	var e := target(reach + 1.5)
	if e == null:
		return false
	_sw_dir = dir_to(e)
	var half := float(p("angle", 60.0))
	var at := me()
	var style: String = p("style", "swing")
	var c := tint("#ffffffaa")
	if style == "whip":
		var tip := at + _sw_dir * reach
		bar(at, tip, 0.35, c, 0.3)
		bar(at, tip, 0.12, Color(1, 1, 1, 0.9), 0.18)
		for o in along(at, tip, 0.6):
			hit(o, s("damage"), _sw_dir, float(p("push", 5.0)))
	else:
		fan_fx(at, _sw_dir, reach, half, c)
		for o in game.enemies_in(at, reach):
			if in_fan(o, at, _sw_dir, reach, half):
				hit(o, s("damage"), flat_away(at, o), float(p("push", 8.0)))
	if style == "slam":
		var spot := at + _sw_dir * reach * 0.6
		var r := float(p("shock_r", 3.0))
		ring_fx(spot, r, Color(1.0, 0.95, 0.7, 0.8))
		Fx.pop(game.fx_root, spot, 0.6)
		blast(spot, r, s("damage") * 0.6, 10.0)
		game.camera.shake(0.18)
		game.hitstop(0.03)
	elif style == "kick":
		var wave := Node3D.new()
		var wm := MeshInstance3D.new()
		wm.mesh = Fx.wave_crest_mesh(2.6, 0.95, 0.72)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(1.0, 0.98, 0.88, 0.90)
		wm.material_override = mat
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wave.add_child(wm)
		game.fx_root.add_child(wave)
		shot(wave, at + _sw_dir * 1.2, _sw_dir * 12.0, 1.3, {"life": float(p("wave_len", 7.0)) / 12.0,
			"pierce": 999, "push": 12.0, "dmg": s("damage") * 0.7})
	_show_swing()
	fire_sfx()
	return true


func _show_swing() -> void:
	if _swinger == null:
		_swinger = own(prop("self", float(p("model_size", 0.8)))) as Node3D
	_swinger.visible = true
	_sw_t = 0.0


func _arch_tick(delta: float) -> void:
	if _swinger == null or _sw_t < 0.0:
		return
	_sw_t += delta / 0.22
	var half := deg_to_rad(float(p("angle", 60.0)))
	var a := lerpf(-half, half, minf(_sw_t, 1.0))
	var d := _sw_dir.rotated(Vector3.UP, a)
	_swinger.global_position = me() + d * s("radius") * 0.55
	_swinger.rotation.y = atan2(-d.x, -d.z)
	if _sw_t >= 1.0:
		_swinger.visible = false
		_sw_t = -1.0
