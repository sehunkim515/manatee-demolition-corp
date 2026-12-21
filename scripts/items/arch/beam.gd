extends "res://scripts/items/arch/arch_weapon.gd"

var _turret: Node3D
var _turret_t := 0.0
var _spin := 0.0
var _tick_t := 0.0
var _sat: Node3D
var _orbit := 0.0


func _arch_ready() -> void:
	if p("orbit", false):
		_sat = own(prop(p("model", "self"), float(p("model_size", 0.45)))) as Node3D


func _color() -> Color:
	return tint("#fff2a0")


func _fire() -> bool:
	var reach := s("range")
	if p("turret", false):
		if target(reach) == null:
			return false
		if _turret:
			free_owned(_turret)
		_turret = own(prop(p("model", "mini_lighthouse"), float(p("model_size", 0.9)))) as Node3D
		var at := me()
		_turret.global_position = Vector3(at.x, 0.0, at.z)
		_turret_t = s("duration")
		Fx.pop(game.fx_root, _turret.global_position, 0.6)
		fire_sfx()
		return true
	var from := _sat.global_position if _sat else me()
	var e: Node3D = game.nearest_enemy(from, reach)
	if e == null:
		return false
	_ray(from, flat_away(from, e), reach, s("damage"))
	fire_sfx(from)
	return true


func _ray(from: Vector3, d: Vector3, reach: float, dmg: float) -> void:
	var to := from + d * reach
	if game.arena:
		var h: Dictionary = game.arena.segment_hit(from, to, 0.05)
		if not h.is_empty():
			to = h.pos
	var w := float(p("width", 0.5))
	bar(from, to, w, _color())
	bar(from, to, w * 0.35, Color(1, 1, 1, 0.9), 0.12)
	for e in along(from, to, w * 0.5):
		hit(e, dmg, d, 3.0)


func _arch_tick(delta: float) -> void:
	if _sat:
		_orbit += delta * 1.6
		var q := me()
		_sat.global_position = q + Vector3(cos(_orbit) * 2.4, 0.9 + sin(_t * 2.0) * 0.1, sin(_orbit) * 2.4)
		_sat.rotation.y = -_orbit
	if _turret:
		_turret_t -= delta
		_spin += delta * 1.8
		_tick_t -= delta
		if _tick_t <= 0.0:
			_tick_t = 0.25
			var base := _turret.global_position + Vector3.UP * SHOT_Y
			for k in 2:
				var d := Vector3(cos(_spin + k * PI), 0.0, sin(_spin + k * PI))
				_ray(base, d, s("range"), s("damage"))
		if _turret_t <= 0.0:
			Fx.smoke(game.fx_root, _turret.global_position)
			free_owned(_turret)
			_turret = null


func _sounding() -> bool:
	return _turret != null if p("turret", false) else super()


func _loop_at() -> Node3D:
	return _turret if _turret else self
