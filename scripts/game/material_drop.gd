extends Node3D

const FLOAT := 0.45
const ICON_PX := 0.006

var game: Node
var material := ""
var _vel := Vector3.ZERO
var _age := 0.0
var _pull := false
var _pull_t := 0.0
var _icon: Sprite3D
var _base_y := 1.1
var pull_any := false


static func spawn(g: Node, m: String, at: Vector3) -> Node3D:
	var d := (load("res://scripts/game/material_drop.gd") as GDScript).new() as Node3D
	d.game = g
	d.material = m
	var root: Node = g.get("fx_root") if g.get("fx_root") != null else g
	root.add_child(d)
	d.global_position = at
	d._setup()
	return d


func _setup() -> void:
	_icon = Sprite3D.new()
	_icon.texture = UiIcon.tex(str(Recipes.MATERIALS.get(material, {}).get("icon", material)))
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.pixel_size = ICON_PX * (128.0 / maxf(_icon.texture.get_width(), 1.0)) if _icon.texture else ICON_PX
	_icon.shaded = false
	_icon.no_depth_test = false
	_icon.render_priority = 2
	_icon.scale = Vector3.ONE * 0.2
	add_child(_icon)
	if game.has_method("is_first_find") and game.is_first_find(material):
		var badge := Sprite3D.new()
		badge.texture = UiIcon.tex("badge_first_find")
		badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.pixel_size = 0.0028 * (128.0 / maxf(badge.texture.get_width(), 1.0)) if badge.texture else 0.003
		badge.shaded = false
		badge.render_priority = 3
		badge.position = Vector3(-0.28, 0.3, 0.0)
		_icon.add_child(badge)
	_vel = Vector3(randf_range(-0.8, 0.8), 5.5, randf_range(-0.8, 0.8))
	var tw := _icon.create_tween()
	tw.tween_property(_icon, "scale", Vector3.ONE * 1.15, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_icon, "scale", Vector3.ONE, 0.12)
	Audio.play_sfx("junk_material_pop", global_position)


func _reach() -> float:
	var melee: Node = game.get("melee")
	if melee == null:
		return 4.5
	return float(melee.ABSORB_REACH) * float(melee.absorb_reach_mult)


func _process(delta: float) -> void:
	if game == null or not is_instance_valid(game.player):
		return
	_age += delta
	var pp: Vector3 = game.player.global_position
	var to := pp - global_position
	to.y = 0.0
	var dist := to.length()
	if not _pull:
		if _age < 0.5:
			_vel.y -= 22.0 * delta
			global_position += _vel * delta
			if global_position.y < _base_y and _vel.y < 0.0:
				global_position.y = _base_y
				_vel = Vector3.ZERO
		else:
			global_position.y = lerpf(global_position.y, _base_y + sin(_age * 3.0) * 0.08, 1.0 - exp(-6.0 * delta))
		if _age >= FLOAT and game.player.alive and (pull_any or dist < _reach()):
			_pull = true
		return
	_pull_t += delta
	var spd := minf(24.0, 6.0 + _pull_t * 40.0)
	var step := to.normalized() * spd * delta
	global_position += step
	global_position.y = lerpf(global_position.y, pp.y, 1.0 - exp(-8.0 * delta))
	_icon.scale = Vector3.ONE * clampf(0.4 + dist / 3.0, 0.4, 1.0)
	if dist < 0.6 or step.length() >= dist:
		if game.has_method("collect_material"):
			game.collect_material(material)
		queue_free()
