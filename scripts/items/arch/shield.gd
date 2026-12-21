extends "res://scripts/items/arch/arch_weapon.gd"

var _shield: Node3D
var _dir := Vector3.FORWARD


func _arch_ready() -> void:
	_shield = own(prop("self", float(p("model_size", 0.9)))) as Node3D


func _fire() -> bool:
	return true


func _arch_tick(delta: float) -> void:
	var q := me()
	var e: Node3D = game.nearest_enemy(q, 6.0)
	var want := dir_to(e) if e else _face
	_dir = _dir.slerp(want, minf(1.0, 8.0 * delta)).normalized()
	var r := s("radius")
	_shield.global_position = q + _dir * r
	_shield.rotation.y = atan2(-_dir.x, -_dir.z)
	var half := float(p("arc", 55.0))
	for o in game.enemies_in(q, r + float(p("width", 0.8))):
		if not in_fan(o, q, _dir, r + 1.0, half):
			continue
		if touched_lately(o, s("cooldown")):
			continue
		hit(o, s("damage"), flat_away(q, o), float(p("push", 16.0)))
		Fx.spark(game.fx_root, o.global_position)
		fire_sfx(o.global_position)
