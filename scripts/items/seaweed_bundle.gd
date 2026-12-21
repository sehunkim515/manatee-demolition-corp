extends "res://scripts/items/float_item.gd"

var _heal_t := 4.0


func _on_level() -> void:
	if game and game.player:
		game.player.bonus_speed = s("speed")


func _tick(delta: float) -> void:
	_heal_t -= delta
	if _heal_t <= 0.0:
		_heal_t = s("every")
		if game and game.player and game.player.hp < game.player.max_hp:
			game.player.heal(int(s("heal")))
			sfx("heal", game.player_position())
			Fx.twinkle(game.fx_root, game.player_position() + Vector3(0, 0.6, 0))


func _retire() -> void:
	if game and game.player:
		game.player.bonus_speed = 0.0
