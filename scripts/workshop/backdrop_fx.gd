class_name BackdropFx
extends Node3D

const GLOW := preload("res://shaders/backdrop_glow.gdshader")
const SURFACE := preload("res://shaders/backdrop_surface.gdshader")

var env: Environment
var sun: DirectionalLight3D
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _rays: Array[Node3D] = []
var _mist: Array = []
var _sway: Array = []
var _fish: Array = []
var _fish_center := Vector3.ZERO
var _flash_next := -1.0
var _flash_range := Vector2(8, 15)
var _flash_t := -10.0
var _base := {}


func setup(fx: Dictionary) -> void:
	_rng.seed = 11
	if fx.has("rays"):
		_make_rays(fx.rays)
	if fx.has("surface"):
		_make_surface(fx.surface)
	if fx.has("mist"):
		_make_mist(fx.mist)
	if fx.has("fish"):
		_make_fish(fx.fish)
	if fx.has("lightning"):
		_flash_range = Vector2(fx.lightning.get("min", 8.0), fx.lightning.get("max", 15.0))
		_flash_next = 2.5
		if env:
			_base = {"bg": env.background_color, "fog": env.fog_light_color, "amb": env.ambient_light_energy}
		if sun:
			_base["sun"] = sun.light_energy


func add_prop(n: Node3D, e: Dictionary) -> void:
	if e.has("sway"):
		_sway.append([n, n.basis, float(e.sway), _rng.randf() * TAU, _rng.randf_range(0.5, 0.8)])


func _glow_mat(c: Color, shape: int, phase: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("shape", shape)
	m.set_shader_parameter("phase", phase)
	return m


func _make_rays(d: Dictionary) -> void:
	var n: int = d.get("count", 4)
	var xs: Vector2 = d.get("x", Vector2(-18, 18))
	var zs: Vector2 = d.get("z", Vector2(-30, -14))
	var length: float = d.get("length", 18.0)
	for i in n:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(_rng.randf_range(1.6, 3.2), length)
		q.mesh = qm
		q.material_override = _glow_mat(d.get("color", Color(1, 0.97, 0.85, 0.3)), 0, i * 1.7)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var holder := Node3D.new()
		holder.position = Vector3(lerpf(xs.x, xs.y, (i + _rng.randf_range(0.2, 0.8)) / n),
			float(d.get("top", 14.0)), _rng.randf_range(zs.x, zs.y))
		holder.rotation.z = deg_to_rad(float(d.get("tilt", -18.0)))
		holder.set_meta("phase", _rng.randf() * TAU)
		q.position.y = -length * 0.5
		holder.add_child(q)
		add_child(holder)
		_rays.append(holder)


func _make_surface(d: Dictionary) -> void:
	var p := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(130, 70)
	pm.subdivide_width = 26
	pm.subdivide_depth = 14
	p.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = SURFACE
	m.set_shader_parameter("tint", d.get("color", Color(0.75, 0.92, 1.0, 0.5)))
	m.set_shader_parameter("swell", float(d.get("swell", 0.6)))
	m.set_shader_parameter("speed", float(d.get("speed", 0.5)))
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0, float(d.get("y", 12.0)), -38)
	add_child(p)


func _make_mist(d: Dictionary) -> void:
	var ys: Vector2 = d.get("y", Vector2(4, 14))
	var zs: Vector2 = d.get("z", Vector2(-34, -16))
	for i in int(d.get("count", 5)):
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(float(d.get("width", 26.0)) * _rng.randf_range(0.7, 1.2), _rng.randf_range(2.5, 4.5))
		q.mesh = qm
		q.material_override = _glow_mat(d.get("color", Color(1, 1, 1, 0.25)), 1, i * 2.3)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = Vector3(_rng.randf_range(-30, 30), lerpf(ys.x, ys.y, (i + 0.5) / float(d.get("count", 5))),
			_rng.randf_range(zs.x, zs.y))
		add_child(q)
		_mist.append([q, _rng.randf_range(0.4, 0.9) * (1 if i % 2 else -1), 34.0])


func _make_fish(d: Dictionary) -> void:
	_fish_center = d.get("center", Vector3(0, 6, -24))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = d.get("color", Color(0.3, 0.2, 0.25))
	for i in int(d.get("count", 9)):
		var f := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.28, 0.6, 0.12)
		f.mesh = pm
		f.material_override = mat
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		_fish.append([f, i * 0.45 + _rng.randf() * 0.2, 0.32, float(d.get("radius", 7.0)) + _rng.randf_range(-1.2, 1.2),
			_rng.randf_range(-1.0, 1.0)])


func _process(delta: float) -> void:
	_t += delta
	for r in _rays:
		r.rotation.z = deg_to_rad(-18.0) + sin(_t * 0.25 + float(r.get_meta("phase"))) * 0.06
	for m in _mist:
		var q: Node3D = m[0]
		q.position.x += float(m[1]) * delta
		if absf(q.position.x) > float(m[2]):
			q.position.x = -signf(q.position.x) * float(m[2])
	for s in _sway:
		var n: Node3D = s[0]
		if is_instance_valid(n):
			var a := deg_to_rad(float(s[2])) * sin(_t * float(s[4]) + float(s[3]))
			n.basis = Basis(Vector3(0, 0, 1), a) * s[1]
	for f in _fish:
		f[1] = float(f[1]) + float(f[2]) * delta
		var a: float = f[1]
		var r: float = f[3]
		var node: Node3D = f[0]
		node.position = _fish_center + Vector3(cos(a) * r, float(f[4]) + sin(a * 2.0) * 0.4, sin(a) * r * 0.5)
		node.rotation = Vector3(0, -a, PI / 2)
	if _flash_next >= 0.0:
		_lightning(delta)


func _lightning(_delta: float) -> void:
	if _t >= _flash_next:
		_flash_t = _t
		_flash_next = _t + _rng.randf_range(_flash_range.x, _flash_range.y)
		if has_node("/root/Audio"):
			get_node("/root/Audio").play_sfx("thunder")
	var dt := _t - _flash_t
	var k := 0.0
	if dt < 0.12:
		k = 1.0 - dt / 0.12
	elif dt > 0.22 and dt < 0.4:
		k = 0.7 * (1.0 - (dt - 0.22) / 0.18)
	if env and _base.has("bg"):
		var white := Color(0.75, 0.85, 1.0)
		env.background_color = (_base.bg as Color).lerp(white, k * 0.55)
		env.fog_light_color = (_base.fog as Color).lerp(white, k * 0.55)
		env.ambient_light_energy = float(_base.amb) + k * 1.4
	if sun and _base.has("sun"):
		sun.light_energy = float(_base.sun) + k * 1.6
