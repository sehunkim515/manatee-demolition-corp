class_name Hazard
extends Node3D

enum Phase { TELEGRAPH, STRIKE, DONE }

signal hit_player(damage: int)

@export var telegraph_time := 1.0
@export var damage := 10
@export var push := 0.0
@export var hits_enemies := false
@export var hit_once := true

const WARN_COLOR := Color(1.0, 0.25, 0.2, 0.45)
const FLOOR_Y := 0.06

var game: Node
var phase := Phase.TELEGRAPH
var _t := 0.0
var _hit_player := false
var _hit_enemies := {}
var sounds := {}


func _ready() -> void:
	_place()
	_telegraph()
	_sound("warn")
	Audio.play_sfx("hazard_warning", global_position)


func _sound(when: String) -> void:
	for id in sounds.get(when, []):
		Audio.play_sfx(id, global_position)


func _physics_process(delta: float) -> void:
	if game == null or game.over:
		queue_free()
		return
	match phase:
		Phase.TELEGRAPH:
			_t += delta
			_telegraph_tick(clampf(_t / maxf(telegraph_time, 0.001), 0.0, 1.0))
			if _t >= telegraph_time:
				phase = Phase.STRIKE
				_t = 0.0
				_strike()
				_sound("strike")
		Phase.STRIKE:
			_t += delta
			if not _strike_tick(delta):
				phase = Phase.DONE
				queue_free()
				return
			_check_hits()


func _check_hits() -> void:
	if not (hit_once and _hit_player):
		var p: Vector3 = game.player_position()
		if _hits(p, game.player_radius()):
			if hurt_player(damage, _push_dir(p)):
				_hit_player = true
	if hits_enemies:
		for e in game.enemies_in(global_position, _reach()):
			if not _hit_enemies.has(e) and _hits(e.global_position, e.type.radius):
				_hit_enemies[e] = true
				e.take_damage(float(damage), _push_dir(e.global_position), push)


func hurt_player(dmg: int, push_vec := Vector3.ZERO) -> bool:
	var pl: Node3D = game.player
	var from: Vector3 = pl.global_position - (push_vec.normalized() if push_vec.length_squared() > 0.0001 else Vector3.FORWARD)
	if not pl.take_hit(dmg, from):
		return false
	if push > 0.0 and push_vec.length_squared() > 0.0001:
		var d := push_vec
		d.y = 0.0
		pl._knock = d.normalized() * push
	game.camera.shake(0.2 + 0.01 * dmg)
	game.hitstop(0.05)
	game.hud.flash_damage()
	hit_player.emit(dmg)
	_sound("hit")
	return true


func _place() -> void:
	global_position = Vector3(game.player_position().x, 0.0, game.player_position().z)


func _telegraph() -> void:
	push_error("%s: Hazard._telegraph() must be implemented in the subclass" % get_script().resource_path)


func _telegraph_tick(_k: float) -> void:
	pass


func _strike() -> void:
	push_error("%s: Hazard._strike() must be implemented in the subclass" % get_script().resource_path)


func _strike_tick(_delta: float) -> bool:
	push_error("%s: Hazard._strike_tick() must be implemented in the subclass" % get_script().resource_path)
	return false


func _hits(_pos: Vector3, _r: float) -> bool:
	push_error("%s: Hazard._hits() must be implemented in the subclass" % get_script().resource_path)
	return false


func _push_dir(pos: Vector3) -> Vector3:
	return pos - global_position


func _reach() -> float:
	return 4.0


static func warn_material(c := WARN_COLOR) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = c
	return m


func floor_rect(size: Vector2, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = FLOOR_Y
	add_child(mi)
	return mi


func floor_disc(r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	cm.radial_segments = 32
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = FLOOR_Y
	add_child(mi)
	return mi


static func prop(path: String, vertex_colours := false) -> Node3D:
	var n := (load(path) as PackedScene).instantiate() as Node3D
	if vertex_colours:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.8
		var glow := StandardMaterial3D.new()
		glow.vertex_color_use_as_albedo = true
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var mesh_inst := mi as MeshInstance3D
			if mesh_inst.mesh:
				for i in mesh_inst.mesh.get_surface_count():
					var src: Material = mesh_inst.mesh.surface_get_material(i)
					var nm: String = src.resource_name if src else ""
					mesh_inst.set_surface_override_material(i, glow if nm.contains("Glow") else m)
	return n


static func flat_segment_distance(p: Vector3, a: Vector3, b: Vector3) -> float:
	var p2 := Vector2(p.x, p.z)
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	var ab := b2 - a2
	var k := clampf((p2 - a2).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p2.distance_to(a2 + ab * k)
