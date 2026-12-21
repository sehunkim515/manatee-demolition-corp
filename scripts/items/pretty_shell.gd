extends "res://scripts/items/float_item.gd"

var _last_hp := -1


func _on_level() -> void:
	if game and game.player:
		game.player.set_max_hp_bonus(int(s("hp")), false)
		game.player.bonus_invuln = s("invuln")
		_last_hp = game.player.hp


func _tick(_delta: float) -> void:
	if game == null or game.player == null:
		return
	var cur: int = game.player.hp
	if _last_hp >= 0 and cur < _last_hp:
		_pearl_wave()
	_last_hp = cur


func _pearl_wave() -> void:
	var p: Vector3 = game.player_position()
	var r := s("pulse")
	for e in game.enemies_in(p, r):
		var away: Vector3 = e.global_position - p
		away.y = 0.0
		var d := away.normalized() if away.length() > 0.01 else Vector3.RIGHT
		e.take_damage(2.0, d, 12.0)
	Fx.squeak_pop(game.fx_root, p + Vector3.UP * 0.3, r)
	sfx("shell_pulse", p)


func _retire() -> void:
	if game and game.player:
		game.player.set_max_hp_bonus(0)
		game.player.bonus_invuln = 0.0
