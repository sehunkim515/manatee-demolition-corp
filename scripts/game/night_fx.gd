class_name NightFx
extends Node

var game: Node
var every := 0.0
var _t := 0.0
var _env: Environment
var _sun: DirectionalLight3D
var _base_ambient := 0.0
var _base_sun := 0.0
var _tween: Tween


static func setup(g: Node, hard: HardMode) -> void:
	if not hard.player_light.is_empty() and g.player:
		var l := OmniLight3D.new()
		l.name = "NightLight"
		l.position = Vector3(0, 2.5, 0)
		l.shadow_enabled = false
		RunSetup.override(l, hard.player_light, "Hard player_light")
		g.player.add_child(l)
	if hard.lightning_every > 0.0:
		Audio.loop(g, "rain_loop", true)
		var fx := NightFx.new()
		fx.name = "NightFx"
		fx.game = g
		fx.every = hard.lightning_every
		g.add_child(fx)


func _ready() -> void:
	var we := game.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_env = we.environment if we else null
	_sun = game.get_node_or_null("Sun") as DirectionalLight3D
	if _env:
		_base_ambient = _env.ambient_light_energy
	if _sun:
		_base_sun = _sun.light_energy
	_t = every * randf_range(0.5, 1.0)


func _process(delta: float) -> void:
	if game.get_tree().paused:
		return
	_t -= delta
	if _t <= 0.0:
		_t = every * randf_range(0.67, 1.33)
		flash()


func flash() -> void:
	Audio.play_sfx("thunder")
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	if _env:
		_env.ambient_light_energy = _base_ambient + 1.2
		_tween.tween_property(_env, "ambient_light_energy", _base_ambient, 0.6).set_ease(Tween.EASE_OUT)
	if _sun:
		_sun.light_energy = _base_sun + 1.0
		_tween.tween_property(_sun, "light_energy", _base_sun, 0.6).set_ease(Tween.EASE_OUT)
