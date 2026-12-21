extends "res://scripts/items/float_item.gd"

var _bubble: MeshInstance3D
var _regrow := 0.0


func _ready_item() -> void:
	if id == "buff_conch_horn" and game and game.player:
		game.player.dashed.connect(_on_dashed)


func _on_level() -> void:
	if game == null or game.player == null:
		return
	var p = game.player
	match id:
		"buff_fin_oil":
			p.buff_speed = s("speed")
		"buff_blubber":
			p.damage_taken = s("taken")
		"buff_rubber_gloves":
			p.dash_cut = s("dash_cut")
		"buff_hot_pepper":
			game.buff_damage = s("damage")
		"buff_lucky_coin":
			game.pearl_double = s("double")
		"buff_air_bubble":
			if _bubble == null:
				p.shield = true
				_show_bubble(true)


func _tick(delta: float) -> void:
	if id != "buff_air_bubble" or game == null or game.player == null:
		return
	var p = game.player
	if _bubble:
		_bubble.global_position = game.player_position()
		_bubble.visible = p.shield and p.alive
	if not p.shield:
		if _regrow <= 0.0:
			_regrow = s("every")
			Fx.squeak_pop(game.fx_root, game.player_position() + Vector3.UP * 0.3, 2.0)
			sfx("shell_pulse", game.player_position())
		_regrow -= delta
		if _regrow <= 0.0:
			p.shield = true
			_regrow = 0.0


func _on_dashed(from: Vector3, dir: Vector3) -> void:
	var r := s("radius")
	var at: Vector3 = from + dir * 1.5
	for e in game.enemies_in(at, r):
		var away: Vector3 = e.global_position - at
		away.y = 0.0
		var d := away.normalized() if away.length() > 0.01 else dir
		e.take_damage(s("damage"), d, 16.0)
	Fx.squeak_pop(game.fx_root, at + Vector3.UP * 0.3, r)
	sfx("shell_pulse", at)


func _show_bubble(on: bool) -> void:
	if not on:
		return
	_bubble = MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 1.25
	m.height = 2.1
	m.radial_segments = 16
	m.rings = 8
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.7, 0.92, 1.0, 0.22)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material = mat
	_bubble.mesh = m
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.fx_root.add_child(_bubble)


func _retire() -> void:
	if game == null or game.player == null:
		return
	var p = game.player
	match id:
		"buff_fin_oil":
			p.buff_speed = 0.0
		"buff_blubber":
			p.damage_taken = 1.0
		"buff_rubber_gloves":
			p.dash_cut = 0.0
		"buff_hot_pepper":
			game.buff_damage = 1.0
		"buff_lucky_coin":
			game.pearl_double = 0.0
		"buff_air_bubble":
			p.shield = false
			if _bubble:
				_bubble.queue_free()
				_bubble = null
