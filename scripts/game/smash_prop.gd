extends Node3D

const MODELS := {
	"sea": [
		"res://assets/models/misc/seafloor/amphora.glb",
		"res://assets/models/misc/seafloor/barrel.glb",
	],
	"pirate": [
		"res://assets/models/misc/workshop/pirate/barrel.glb",
		"res://assets/models/misc/workshop/pirate/crate.glb",
		"res://assets/models/misc/workshop/pirate/crate_bottles.glb",
	],
	"space": [
		"res://assets/models/misc/workshop/space/barrel.glb",
		"res://assets/models/misc/workshop/space/machine_barrel.glb",
	],
}
const SIZE := 1.05
const RADIUS := 0.55

signal smashed

var game: Node
var broken := false
var pearl_drop := -1
var _model: Node3D
var _holder: Node3D
var _halo: MeshInstance3D
var _halo_mat: StandardMaterial3D
var _t := 0.0
var _phase := 0.0
var _wobble := 0.0


func setup(g: Node, theme := "sea", path := "") -> void:
	game = g
	_phase = randf() * TAU
	var chosen := path
	if chosen == "":
		var pool: Array = MODELS.get(theme, MODELS["sea"])
		chosen = str(pool[randi() % pool.size()])
	_holder = Node3D.new()
	add_child(_holder)
	var scene := load(chosen) as PackedScene
	_model = scene.instantiate() as Node3D if scene else Node3D.new()
	_holder.add_child(_model)
	var box := _aabb(_model)
	var max_dim := maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 0.01))
	var s := SIZE / max_dim
	_model.scale = Vector3.ONE * s
	var c := box.get_center()
	_model.position = Vector3(-c.x * s, -box.position.y * s, -c.z * s)
	_holder.rotation.y = randf() * TAU
	_make_halo()


func _make_halo() -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.52
	tm.outer_radius = 0.60
	tm.rings = 24
	tm.ring_segments = 4
	_halo = MeshInstance3D.new()
	_halo.mesh = tm
	_halo_mat = StandardMaterial3D.new()
	_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_mat.albedo_color = Color(0.68, 0.96, 1.0, 0.30)
	_halo.material_override = _halo_mat
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position.y = 0.06
	_halo.scale = Vector3(1.0, 0.12, 1.0)
	add_child(_halo)


func nudge_wobble(strength := 0.18) -> void:
	if not broken:
		_wobble = maxf(_wobble, strength)


func _physics_process(delta: float) -> void:
	if broken or game == null or game.over:
		return
	_t += delta
	_wobble = lerpf(_wobble, 0.0, 1.0 - exp(-10.0 * delta))
	if _holder != null:
		_holder.rotation.z = sin(_t * 22.0) * _wobble
		_holder.rotation.x = cos(_t * 19.0) * _wobble * 0.6
		_holder.position.y = maxf(0.0, sin(_t * 1.9 + _phase) * 0.025)
	if _halo != null:
		var pulse := 1.0 + sin(_t * 2.4 + _phase) * 0.06
		_halo.scale = Vector3(pulse, 0.12, pulse)


func smash(_dir := Vector3.FORWARD) -> void:
	if broken:
		return
	broken = true
	if game != null:
		var fx_root: Node = game.get("fx_root")
		if fx_root != null and is_instance_valid(fx_root):
			Fx.wave_crown_fx(fx_root, global_position, 1.35, Color(1.0, 0.94, 0.68, 0.90), Color(0.72, 0.96, 1.0, 0.78))
			Fx.pop(fx_root, global_position + Vector3.UP * 0.45, 1.15)
			Fx.spark(fx_root, global_position + Vector3.UP * 0.45)
		if game.get("camera") != null:
			game.camera.shake(0.08)
		var count: int = pearl_drop if pearl_drop >= 0 else (1 if randf() < 0.55 else 2)
		for i in count:
			if game.has_method("_spawn_pearl"):
				game._spawn_pearl(global_position + Vector3(0.0, 0.35, 0.0), 1)
	Audio.play_sfx("thud", global_position)
	Audio.play_sfx("enemy_pop", global_position)
	smashed.emit()
	queue_free()


static func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var t := _rel(n, m)
		var a: AABB = t * m.get_aabb()
		out = a if first else out.merge(a)
		first = false
	if first:
		return AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 0.6, 0.6))
	return out


static func _rel(root: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != root and cur is Node3D:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t
