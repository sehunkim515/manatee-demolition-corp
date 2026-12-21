extends Node3D

const MODEL_BIG := preload("res://assets/models/items/chest_big.glb")
const MODEL_SMALL := preload("res://assets/models/items/chest_small.glb")
const PICK_RADIUS := 1.3
const RING_EVERY := 1.1
const RING_LIFE := 2.0
const RING_MAX := 2.8

var game: Node
var big := false
var _model: Node3D
var _t := 0.0
var _ring_t := 0.0
var _taken := false
static var _ring_mesh: Mesh


func _ready() -> void:
	add_to_group(&"chests")
	_model = (MODEL_BIG if big else MODEL_SMALL).instantiate() as Node3D
	_model.scale = Vector3.ONE * (1.05 if big else 1.0)
	add_child(_model)
	if _ring_mesh == null:
		var t := TorusMesh.new()
		t.inner_radius = 0.9
		t.outer_radius = 1.0
		t.rings = 32
		t.ring_segments = 4
		_ring_mesh = t
	_model.position.y = 1.2
	var tw := create_tween()
	tw.tween_property(_model, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	if _taken:
		return
	_t += delta
	_model.rotation.y = sin(_t * 0.8) * 0.25
	_ring_t -= delta
	if _ring_t <= 0.0:
		_ring_t = RING_EVERY
		_spawn_ring()
	var d: Vector3 = game.player_position() - global_position
	d.y = 0.0
	if game.player.alive and d.length() < PICK_RADIUS + game.player_radius():
		_open()


func _spawn_ring() -> void:
	var m := MeshInstance3D.new()
	m.mesh = _ring_mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.86, 0.45, 0.55)
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.material_override = mat
	add_child(m)
	m.position.y = 0.08
	m.scale = Vector3(0.5, 0.05, 0.5)
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(RING_MAX, 0.05, RING_MAX), RING_LIFE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mat, "albedo_color:a", 0.0, RING_LIFE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


func _open() -> void:
	_taken = true
	Audio.play_sfx("chest", global_position)
	Fx.pop(game.fx_root, global_position + Vector3.UP * 0.6, 1.2)
	remove_from_group(&"chests")
	game.chest_opened(big)
	queue_free()
