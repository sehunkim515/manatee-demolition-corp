extends Node3D

const SHADER := preload("res://shaders/manatee.gdshader")
const WEED := preload("res://shaders/seaweed.gdshader")
const MODEL := preload("res://assets/models/player/manatee.glb")

@export var wave_period := 2.6
@export var wave_strength := 0.09
@export var bob_height := 0.08
@export var sway_deg := 8.0
@export var back_socket_pos := Vector3(0.0, 0.34, 0.1)
@export var weed_spots: Array[Vector3] = [Vector3(-2.3, 0, 1.6), Vector3(1.5, 0, 2.2), Vector3(-1.2, 0, 3.0)]
@export var weed_height := Vector2(0.55, 1.05)

var alive := true
var _t := 0.0
var _phase := 0.0
var _mat: ShaderMaterial
var _visual: Node3D
var _base_yaw := 0.0
var _hat: Node3D
var _knot: Node3D
var _knot_basis := Basis.IDENTITY
var _back: Node3D
var _back_socket: Node3D
var _back_sway: Node3D
var _back_sway_basis := Basis.IDENTITY
var _vc_mat: StandardMaterial3D
var _flippers: Array = []


func _ready() -> void:
	_base_yaw = rotation.y
	_visual = Node3D.new()
	add_child(_visual)
	_visual.add_child(MODEL.instantiate())
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	var body := _visual.find_child("Manatee", true, false) as MeshInstance3D
	if body:
		body.material_override = _mat
	var flip_mat := ShaderMaterial.new()
	flip_mat.shader = SHADER
	flip_mat.set_shader_parameter("wave_strength", 0.0)
	for n in [["FlipperL", 0.3], ["FlipperR", 0.3]]:
		var f := _visual.find_child(n[0], true, false) as Node3D
		if f:
			if f is GeometryInstance3D:
				(f as GeometryInstance3D).material_override = flip_mat
			_flippers.append([f, f.basis, n[1]])
	refresh_costumes()
	if not weed_spots.is_empty():
		_plant_weeds.call_deferred()


static func create_wardrobe_preview(holder: Control) -> Dictionary:
	var frame := Control.new()
	frame.clip_contents = true
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(frame)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.44, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.45, 0.73, 0.83),
		Color(0.68, 0.84, 0.84),
		Color(0.86, 0.79, 0.65),
		Color(0.79, 0.67, 0.49),
	])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	var bg := TextureRect.new()
	bg.texture = gtex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(bg)

	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(vpc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.92, 0.98)
	env.ambient_light_energy = 0.68
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 32, 0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.05
	vp.add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(22, -142, 0)
	rim.light_color = Color(1.0, 0.84, 0.56)
	rim.light_energy = 0.85
	vp.add_child(rim)

	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0.0, 1.75, 4.35)
	vp.add_child(cam)
	cam.look_at(Vector3(0.0, 0.05, 0.0))

	vp.add_child(_build_seabed_pad())

	var pivot := Node3D.new()
	pivot.rotation.y = deg_to_rad(25.0)
	vp.add_child(pivot)
	var script: Script = load("res://scripts/ui/showcase_manatee.gd")
	var mana: Node3D = script.new()
	var empty_spots: Array[Vector3] = []
	mana.set("weed_spots", empty_spots)
	mana.set("bob_height", 0.04)
	mana.set("sway_deg", 0.0)
	mana.rotation_degrees.y = 180.0
	pivot.add_child(mana)
	return {"pivot": pivot, "manatee": mana}


static func _build_seabed_pad() -> Node3D:
	var pad := Node3D.new()
	pad.position = Vector3(0.0, -0.58, 0.0)

	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color = Color(0.87, 0.76, 0.56)
	sand_mat.roughness = 0.95
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.71, 0.60, 0.43)
	rim_mat.roughness = 0.95

	var top_disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.18
	cm.bottom_radius = 1.40
	cm.height = 0.20
	cm.radial_segments = 28
	cm.material = sand_mat
	top_disc.mesh = cm
	pad.add_child(top_disc)

	var base_rim := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.38
	bm.bottom_radius = 1.48
	bm.height = 0.08
	bm.radial_segments = 28
	bm.material = rim_mat
	base_rim.mesh = bm
	base_rim.position.y = -0.10
	pad.add_child(base_rim)

	var pebble_mat := StandardMaterial3D.new()
	pebble_mat.albedo_color = Color(0.62, 0.64, 0.66)
	pebble_mat.roughness = 0.9
	for p in [
		[Vector3(-0.78, 0.11, 0.46), Vector3(0.16, 0.08, 0.13), 0.4],
		[Vector3(0.84, 0.11, -0.34), Vector3(0.13, 0.07, 0.11), -0.7],
		[Vector3(0.66, 0.11, 0.62), Vector3(0.10, 0.06, 0.09), 1.1],
	]:
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 10
		sm.rings = 5
		sm.material = pebble_mat
		var pm := MeshInstance3D.new()
		pm.mesh = sm
		pm.position = p[0]
		pm.scale = p[1]
		pm.rotation.y = p[2]
		pad.add_child(pm)

	var tuft_mat := ShaderMaterial.new()
	tuft_mat.shader = WEED
	for t in [
		[Vector3(-0.92, 0.10, -0.38), 0.34, 0.3],
		[Vector3(-0.84, 0.10, -0.48), 0.26, 1.4],
		[Vector3(0.90, 0.10, -0.42), 0.30, -0.8],
	]:
		var blade := BoxMesh.new()
		blade.size = Vector3(0.07, t[1], 0.03)
		blade.subdivide_height = 5
		var wm := MeshInstance3D.new()
		wm.mesh = blade
		wm.material_override = tuft_mat
		wm.set_instance_shader_parameter("height", t[1])
		wm.position = Vector3(t[0].x, t[0].y + t[1] * 0.5, t[0].z)
		wm.rotation.y = t[2]
		pad.add_child(wm)

	return pad


func refresh_costumes() -> void:
	Costumes.dress(self)


func wear(slot: int, costume: Resource) -> void:
	var node: Node3D = null
	var c := costume as Costume
	if c and c.model != "" and ResourceLoader.exists(c.model):
		node = (load(c.model) as PackedScene).instantiate() as Node3D
		node.position = c.offset
		node.rotation_degrees = c.rotation_deg
		node.scale = c.scale
		if c.vertex_colours:
			if _vc_mat == null:
				_vc_mat = StandardMaterial3D.new()
				_vc_mat.vertex_color_use_as_albedo = true
				_vc_mat.roughness = 0.8
			for mi in node.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = _vc_mat
	if slot == Costume.Slot.HEAD:
		if _hat:
			_hat.queue_free()
			_hat = null
		_knot = null
		var socket := _visual.find_child("HatSocket", true, false) as Node3D
		if node == null or socket == null:
			if node:
				node.queue_free()
			return
		_hat = node
		socket.add_child(_hat)
		_knot = _hat.find_child("HeadbandKnot", true, false) as Node3D
		if _knot:
			_knot_basis = _knot.basis
		return

	if _back:
		_back.queue_free()
	_back = null
	_back_sway = null
	if node == null:
		return
	_back = node
	_back_socket_node().add_child(_back)
	if c.sway:
		_back_sway = _back.find_child("Sway", true, false) as Node3D
		if _back_sway == null:
			_back_sway = _back
		_back_sway_basis = _back_sway.basis


func _back_socket_node() -> Node3D:
	if _back_socket == null:
		var model := _visual.get_node_or_null("Model") as Node3D
		_back_socket = Node3D.new()
		_back_socket.name = "BackSocket"
		_back_socket.position = back_socket_pos
		(model if model else _visual).add_child(_back_socket)
	return _back_socket


func _plant_weeds() -> void:
	var root := Node3D.new()
	root.name = "TitleWeeds"
	get_parent().add_child(root)
	var mat := ShaderMaterial.new()
	mat.shader = WEED
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for at in weed_spots:
		for j in rng.randi_range(3, 5):
			var h := rng.randf_range(weed_height.x, weed_height.y)
			var blade := BoxMesh.new()
			blade.size = Vector3(0.13, h, 0.05)
			blade.subdivide_height = 8
			var m := MeshInstance3D.new()
			m.mesh = blade
			m.material_override = mat
			m.set_instance_shader_parameter("height", h)
			m.position = Vector3(at.x + rng.randf_range(-0.3, 0.3), h * 0.5, at.z + rng.randf_range(-0.3, 0.3))
			m.rotation.y = rng.randf() * TAU
			root.add_child(m)


func _process(delta: float) -> void:
	_t += delta
	_phase = fmod(_phase + TAU / wave_period * delta, TAU * 1000.0)
	_mat.set_shader_parameter("wave_phase", _phase)
	_mat.set_shader_parameter("wave_strength", wave_strength)
	_visual.scale = Vector3.ONE
	_visual.rotation = Vector3.ZERO
	_visual.position.z = 0.0
	_visual.position.y = sin(_phase + 0.8) * bob_height
	_visual.rotation.x = deg_to_rad(cos(_phase + 0.8) * 2.5)
	rotation.y = _base_yaw + deg_to_rad(sin(_t * 0.45) * sway_deg)
	for f in _flippers:
		var a: float = sin(_phase + 1.2) * deg_to_rad(10.0) * f[2]
		(f[0] as Node3D).basis = (f[1] as Basis) * Basis(Vector3.UP, a)
	if _back_sway:
		var sw := sin(_phase - 0.6) * deg_to_rad(8.0) * 0.5
		_back_sway.basis = _back_sway_basis * Basis(Vector3.RIGHT, sw)
	if _knot:
		var kt := _t * 3.2
		var amp := deg_to_rad(6.0)
		var yaw := sin(kt) * amp
		var lift := (0.5 + 0.5 * sin(kt * 1.7 + 1.0)) * amp * 0.6
		_knot.basis = _knot_basis * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -lift)
