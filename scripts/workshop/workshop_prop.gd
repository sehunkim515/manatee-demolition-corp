class_name WorkshopProp
extends Area3D

signal activated(action: StringName)
signal hovered(prop: WorkshopProp, on: bool)

const OUTLINE_MASK := preload("res://shaders/prop_outline_mask.gdshader")
const OUTLINE := preload("res://shaders/prop_outline.gdshader")

@export var action: StringName = &"blueprint"
@export var label := "NAV_BLUEPRINT_TITLE"
@export var target: Node3D
@export var glow_color := Color(0.55, 0.92, 1.0)
@export var outline_width := 0.08
@export var always_lit := false

var _meshes: Array[MeshInstance3D] = []
var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _lit := false
var _hover := false


func _ready() -> void:
	if target == null:
		target = get_parent() as Node3D
	input_ray_pickable = true
	_collect(target)
	_glow = ShaderMaterial.new()
	_glow.shader = OUTLINE
	_glow.render_priority = 1
	_glow.set_shader_parameter("glow_color", glow_color)
	_glow.set_shader_parameter("width", outline_width)
	_mat = ShaderMaterial.new()
	_mat.shader = OUTLINE_MASK
	_mat.render_priority = 0
	_mat.next_pass = _glow
	if not _has_shape():
		_make_box()
	mouse_entered.connect(set_hover.bind(true))
	mouse_exited.connect(set_hover.bind(false))
	if always_lit:
		_refresh()


func _collect(n: Node) -> void:
	if n is MeshInstance3D:
		_meshes.append(n)
	for c in n.get_children():
		if c != self:
			_collect(c)


func _has_shape() -> bool:
	for c in get_children():
		if c is CollisionShape3D:
			return true
	return false


func world_bounds() -> AABB:
	var box := AABB()
	var first := true
	for m in _meshes:
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _make_box() -> void:
	var b := world_bounds()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var inv := global_transform.affine_inverse()
	var local_center := inv * b.get_center()
	shape.size = (global_transform.basis.inverse() * b.size).abs() * 1.04
	cs.shape = shape
	cs.position = local_center
	add_child(cs)


func set_lit(on: bool) -> void:
	_lit = on
	_refresh()


func _refresh() -> void:
	var on := _lit or _hover or always_lit
	var faint := always_lit and not (_lit or _hover)
	_glow.set_shader_parameter("strength_min", 0.25 if faint else 0.6)
	_glow.set_shader_parameter("strength_max", 0.45 if faint else 0.95)
	var c := world_bounds().get_center()
	for m in _meshes:
		m.material_overlay = _mat if on else null
		if on:
			m.set_instance_shader_parameter("center_world", c)


func set_hover(on: bool) -> void:
	if on == _hover:
		return
	_hover = on
	hovered.emit(self, on)
	_refresh()
	if on:
		Audio.play_sfx("ui_hover")


func click() -> void:
	Audio.play_sfx("ui_click")
	activated.emit(action)


static var _tris := {}

func ray_distance(from: Vector3, dir: Vector3) -> float:
	var best := INF
	for m in _meshes:
		if is_instance_valid(m):
			best = minf(best, mesh_hit(m, from, dir))
	return best


static func ray_distance_under(n: Node, from: Vector3, dir: Vector3) -> float:
	var best := INF
	for m in n.find_children("*", "MeshInstance3D", true, false):
		best = minf(best, mesh_hit(m, from, dir))
	return best


static func mesh_hit(m: MeshInstance3D, from: Vector3, dir: Vector3) -> float:
	if m.mesh == null or not m.is_visible_in_tree():
		return INF
	var tm: TriangleMesh = _tris.get(m.mesh)
	if tm == null:
		tm = m.mesh.generate_triangle_mesh()
		if tm == null:
			return INF
		_tris[m.mesh] = tm
	var to := m.global_transform
	var inv := to.affine_inverse()
	var hit: Dictionary = tm.intersect_ray(inv * from, (inv.basis * dir).normalized())
	return INF if hit.is_empty() else from.distance_to(to * (hit.position as Vector3))


func _input_event(_camera: Camera3D, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click()
		get_viewport().set_input_as_handled()
