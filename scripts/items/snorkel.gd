extends "res://scripts/items/float_item.gd"

var _added := 0.0


func _on_level() -> void:
	if game == null:
		return
	game.magnet_radius += s("pull") - _added
	_added = s("pull")


func _retire() -> void:
	if game:
		game.magnet_radius -= _added
	_added = 0.0
