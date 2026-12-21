extends RefCounted
class_name ArtLook

static var enabled := true

const ROUGHNESS := 1.0
const SPECULAR := 0.1
const SAT_MAX := 0.82
const VAL_MIN := 0.16
const VAL_MAX := 0.94
const PULL := 0.12
const PALETTE := [
	Color("c8642a"), Color("8a5a32"), Color("9aa0a8"), Color("ffd23f"), Color("e8403c"), Color("2f6fd6"),
	Color("3aa6a0"), Color("7a5bc4"), Color("b5553f"), Color("b59ad8"), Color("8a8f45"), Color("8e959c"),
	Color("f2e6cf"), Color("2b2118"), Color("5fbf6a"), Color("ff8a2a"), Color("e86aa6"), Color("4a4f57"),
]

const KEY_COLOR := Color(1.0, 0.95, 0.86)
const KEY_ENERGY := 1.2
const RIGS := {
	1: {"rim": Color(0.55, 0.9, 1.0), "ambient": Color(0.62, 0.78, 0.80)},
	2: {"rim": Color(0.6, 0.95, 0.82), "ambient": Color(0.6, 0.78, 0.74)},
	3: {"rim": Color(0.72, 0.7, 1.0), "ambient": Color(0.62, 0.66, 0.86)},
}
const RIM_ENERGY := 0.45
const AMBIENT_ENERGY := 0.55
const BRIGHTNESS := 1.03
const CONTRAST := 1.04
const SATURATION := 1.04
const LUT_SIZE := 17
const SHADOW_INK := Color(0.10, 0.12, 0.24)
const HIGHLIGHT_CREAM := Color(1.0, 0.95, 0.85)

static var _lut: ImageTexture3D


static func apply_rig(g: Node, region_id: int) -> void:
	if not enabled:
		return
	var rig: Dictionary = RIGS.get(region_id, RIGS[1])
	var sun := g.get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.light_color = KEY_COLOR
		sun.light_energy = KEY_ENERGY
	var rim := g.get_node_or_null("RimLight") as DirectionalLight3D
	if rim:
		rim.light_color = rig["rim"]
		rim.light_energy = RIM_ENERGY
	var we := g.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		we.environment = we.environment.duplicate()
		we.environment.ambient_light_color = rig["ambient"]
		we.environment.ambient_light_energy = AMBIENT_ENERGY


static func apply_grade(g: Node) -> void:
	if not enabled:
		return
	var we := g.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we == null or we.environment == null:
		return
	grade(we.environment)


static func grade(env: Environment) -> void:
	env.adjustment_enabled = true
	env.adjustment_brightness = BRIGHTNESS
	env.adjustment_contrast = CONTRAST
	env.adjustment_saturation = SATURATION
	env.adjustment_color_correction = lut()


static func watch(root: Node) -> void:
	if not enabled:
		return
	apply_tree(root)
	var tree := root.get_tree()
	var cb := func(n: Node) -> void:
		if n is MeshInstance3D:
			_apply_later.call_deferred(n.get_instance_id())
	tree.node_added.connect(cb)
	root.tree_exiting.connect(func() -> void:
		if tree.node_added.is_connected(cb):
			tree.node_added.disconnect(cb), CONNECT_ONE_SHOT)


static func apply_tree(root: Node) -> void:
	if root is MeshInstance3D:
		_apply_mesh(root)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		_apply_mesh(n)


static func _apply_later(id: int) -> void:
	var n := instance_from_id(id) as MeshInstance3D
	if n:
		_apply_mesh(n)


static func _apply_mesh(mi: MeshInstance3D) -> void:
	if not is_instance_valid(mi):
		return
	if mi.material_override:
		material(mi.material_override)
	if mi.mesh:
		for i in mi.mesh.get_surface_count():
			material(mi.get_surface_override_material(i))
			material(mi.mesh.surface_get_material(i))


static func material(m: Material) -> void:
	var b := m as BaseMaterial3D
	if b == null or b.has_meta("art_look"):
		return
	b.set_meta("art_look", true)
	if b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	b.metallic = 0.0
	b.metallic_specular = SPECULAR
	b.roughness = maxf(b.roughness, ROUGHNESS)
	b.roughness_texture = null
	b.metallic_texture = null
	b.clearcoat_enabled = false
	b.rim_enabled = false
	b.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	b.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if b.emission_enabled or b.albedo_texture != null or b.vertex_color_use_as_albedo:
		return
	b.albedo_color = pull(b.albedo_color)


static func pull(c: Color) -> Color:
	var o := Color.from_hsv(c.h, minf(c.s, SAT_MAX), clampf(c.v, VAL_MIN, VAL_MAX), c.a)
	var best: Color = PALETTE[0]
	var best_d := INF
	for p: Color in PALETTE:
		var d := Vector3(o.r - p.r, o.g - p.g, o.b - p.b).length_squared()
		if d < best_d:
			best_d = d
			best = p
	var out := o.lerp(best, PULL)
	out.a = c.a
	return out


static func lut() -> ImageTexture3D:
	if _lut:
		return _lut
	var slices: Array[Image] = []
	var n := LUT_SIZE
	for bz in n:
		var img := Image.create(n, n, false, Image.FORMAT_RGB8)
		for gy in n:
			for rx in n:
				img.set_pixel(rx, gy, grade_color(Color(rx / float(n - 1), gy / float(n - 1), bz / float(n - 1))))
		slices.append(img)
	_lut = ImageTexture3D.new()
	_lut.create(Image.FORMAT_RGB8, n, n, n, false, slices)
	return _lut


static func grade_color(c: Color) -> Color:
	var s := Color(_s_curve(c.r), _s_curve(c.g), _s_curve(c.b))
	var o := c.lerp(s, 0.3)
	var sat := o.s
	if sat > 0.6:
		o = Color.from_hsv(o.h, 0.6 + (sat - 0.6) * 0.6, o.v)
	var l := o.get_luminance()
	var sh := (1.0 - l) * (1.0 - l) * 0.12
	var hi := l * l * 0.08
	o = Color(o.r + (SHADOW_INK.r - o.r) * sh, o.g + (SHADOW_INK.g - o.g) * sh, o.b + (SHADOW_INK.b - o.b) * sh)
	o = Color(o.r * lerpf(1.0, HIGHLIGHT_CREAM.r, hi * 4.0), o.g * lerpf(1.0, HIGHLIGHT_CREAM.g, hi * 4.0),
		o.b * lerpf(1.0, HIGHLIGHT_CREAM.b, hi * 4.0))
	return Color(clampf(o.r, 0.0, 1.0), clampf(o.g, 0.0, 1.0), clampf(o.b, 0.0, 1.0))


static func _s_curve(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)
