extends Node

signal hit(move: StringName, at: Vector3, radius: float)

const HAMMERS := [
	{"model": "res://assets/models/items/hammers/hammer_t0.glb", "head_len": 0.62, "radius": 1.2, "power": 1.0},
	{"model": "res://assets/models/items/hammers/hammer_t1.glb", "head_len": 0.555, "radius": 1.5, "power": 1.2},
	{"model": "res://assets/models/items/hammers/hammer_t2.glb", "head_len": 0.493, "radius": 1.8, "power": 1.4},
	{"model": "res://assets/models/items/hammers/hammer_t3.glb", "head_len": 0.62, "radius": 2.1, "power": 1.6},
	{"model": "res://assets/models/items/hammers/hammer_t4.glb", "head_len": 0.62, "radius": 2.5, "power": 2.0},
	{"model": "res://assets/models/items/hammers/hammer_t5.glb", "head_len": 0.62, "radius": 3.0, "power": 2.5},
]
const HAMMER_SCALE := 1.2
const HAMMER_GRIP := Vector3(1.05, -0.33, -0.35)
const HAMMER_REACH := 1.0
const CARRY_PITCH := 80.0
const SLAMS := [&"slam1", &"slam2", &"slam3"]

const MOVES := {
	&"slam1": {
		"len": 0.55, "hit": 0.30, "hit_at": Vector3(0, 0, -1.3),
		"hp": [[0.0, CARRY_PITCH, "io"], [0.20, 140.0, "out"], [0.30, -50.0, "in"], [0.40, -50.0, "io"], [0.55, CARRY_PITCH, "io"]],
		"pitch": [[0.0, 0.0, "io"], [0.20, 14.0, "out"], [0.30, -14.0, "in"], [0.40, -10.0, "io"], [0.55, 0.0, "io"]],
		"sq": [[0.0, 0.0, "io"], [0.20, -0.06, "out"], [0.30, 0.0, "in"], [0.33, 0.14, "out"], [0.50, 0.0, "io"]],
		"flip_r_up": [[0.0, 0.0, "io"], [0.20, 75.0, "out"], [0.30, -10.0, "in"], [0.55, 0.0, "io"]],
		"flip_r_fwd": [[0.0, 0.0, "io"], [0.20, -60.0, "out"], [0.30, -40.0, "in"], [0.55, 0.0, "io"]],
	},
	&"slam2": {
		"len": 0.55, "hit": 0.30, "hit_at": Vector3(0, 0, -1.3),
		"hp": [[0.0, CARRY_PITCH, "io"], [0.20, 150.0, "out"], [0.30, -50.0, "in"], [0.40, -50.0, "io"], [0.55, CARRY_PITCH, "io"]],
		"hy": [[0.0, 0.0, "io"], [0.20, -55.0, "out"], [0.30, 0.0, "in"]],
		"hr": [[0.0, 0.0, "io"], [0.20, -35.0, "out"], [0.30, 0.0, "in"]],
		"pitch": [[0.0, 0.0, "io"], [0.20, 10.0, "out"], [0.30, -14.0, "in"], [0.40, -10.0, "io"], [0.55, 0.0, "io"]],
		"yaw": [[0.0, 0.0, "io"], [0.20, -24.0, "out"], [0.30, 12.0, "in"], [0.42, 6.0, "out"], [0.55, 0.0, "io"]],
		"roll": [[0.0, 0.0, "io"], [0.20, 16.0, "out"], [0.30, -12.0, "in"], [0.55, 0.0, "io"]],
		"sq": [[0.0, 0.0, "io"], [0.20, -0.06, "out"], [0.30, 0.0, "in"], [0.33, 0.14, "out"], [0.50, 0.0, "io"]],
		"flip_r_up": [[0.0, 0.0, "io"], [0.20, 70.0, "out"], [0.30, -10.0, "in"], [0.55, 0.0, "io"]],
		"flip_r_fwd": [[0.0, 0.0, "io"], [0.20, -70.0, "out"], [0.30, -40.0, "in"], [0.55, 0.0, "io"]],
	},
	&"slam3": {
		"len": 0.65, "hit": 0.34, "hit_at": Vector3(0, 0, -1.3),
		"hp": [[0.0, CARRY_PITCH, "io"], [0.12, 120.0, "out"], [0.34, -50.0, "in"], [0.44, -50.0, "io"], [0.65, CARRY_PITCH, "io"]],
		"pitch": [[0.0, 0.0, "io"], [0.12, 20.0, "out"], [0.34, -360.0, "in"], [0.65, -360.0, "io"]],
		"lift": [[0.0, 0.0, "io"], [0.12, -0.10, "out"], [0.23, 0.75, "out"], [0.33, 0.0, "in"], [0.65, 0.0, "io"]],
		"sq": [[0.0, 0.0, "io"], [0.12, 0.12, "out"], [0.23, -0.10, "out"], [0.35, 0.18, "out"], [0.55, 0.0, "io"]],
		"flip_r_up": [[0.0, 0.0, "io"], [0.12, 60.0, "out"], [0.34, -10.0, "in"], [0.65, 0.0, "io"]],
		"flip_r_fwd": [[0.0, 0.0, "io"], [0.12, -50.0, "out"], [0.34, -40.0, "in"], [0.65, 0.0, "io"]],
	},
	&"headbutt": {
		"len": 0.7, "hit": 0.30, "hit_at": Vector3(0, 0, -1.3), "radius": 1.4,
		"pitch": [[0.0, 0.0, "io"], [0.20, 16.0, "out"], [0.29, -12.0, "in"], [0.36, -4.0, "out"], [0.7, 0.0, "io"]],
		"back": [[0.0, 0.0, "io"], [0.20, 0.35, "out"], [0.29, 0.0, "in"]],
		"push": [[0.0, 0.0, "io"], [0.20, 0.0, "io"], [0.30, 1.5, "in"], [0.50, 1.15, "out"]],
		"len_sq": [[0.0, 0.0, "io"], [0.20, -0.16, "out"], [0.28, 0.24, "in"], [0.31, -0.24, "in"],
			[0.42, 0.08, "out"], [0.55, -0.03, "io"], [0.7, 0.0, "io"]],
		"flip_r_up": [[0.0, 0.0, "io"], [0.20, 20.0, "out"], [0.29, -10.0, "in"], [0.7, 0.0, "io"]],
		"flip_l_up": [[0.0, 0.0, "io"], [0.20, 20.0, "out"], [0.29, -10.0, "in"], [0.7, 0.0, "io"]],
		"flip_r_fwd": [[0.0, 0.0, "io"], [0.20, -20.0, "out"], [0.29, -45.0, "in"], [0.7, 0.0, "io"]],
		"flip_l_fwd": [[0.0, 0.0, "io"], [0.20, -20.0, "out"], [0.29, -45.0, "in"], [0.7, 0.0, "io"]],
	},
}

var _m: Node3D
var _move: StringName = &""
var _t := 0.0
var _hit_done := false
var _push_prev := 0.0
const COMBO_GAP := 0.6
const REST := 0.15
const DASH_WINDOW := 0.3

var hammer_tier := 0
var speed_mult := 1.0
var pick_side := Callable()
var _combo := 0
var _since_end := 99.0
var _rest := 0.0
var _queued := false
var _since_dash := 99.0
var _hands := {}
var _pivot: Node3D
var _grip_flip: Node3D
var _head: Node3D
var _head_half := 0.33
const HEAD_RADIUS := 0.13
const FLOOR_Y := 0.02
var _grip_local := Vector3.ZERO
var _hammer: Node3D


func _ready() -> void:
	_m = get_parent() as Node3D
	if _m.has_signal("dashed"):
		_m.dashed.connect(func(_f, _d) -> void: _since_dash = -_m.dash_time)
	set_hammer_tier(hammer_tier)


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action(&"smack") and event.is_action_pressed(&"smack") and not event.is_echo():
		press()


func set_hammer_tier(t: int) -> void:
	hammer_tier = clampi(t, 0, HAMMERS.size() - 1)
	if _m == null:
		return
	var vis := _m.get_node_or_null("Visual") as Node3D
	if vis == null:
		return
	if _pivot == null:
		_pivot = Node3D.new()
		_pivot.name = "HammerPivot"
		_pivot.position = HAMMER_GRIP
		vis.add_child(_pivot)
	if _hammer != null:
		_hammer.queue_free()
	var ps := load(HAMMERS[hammer_tier].model) as PackedScene
	_hammer = ps.instantiate() as Node3D if ps else Node3D.new()
	_hammer.name = "Hammer"
	_hammer.scale = Vector3.ONE * HAMMER_SCALE
	var vc := StandardMaterial3D.new()
	vc.vertex_color_use_as_albedo = true
	vc.roughness = 1.0
	vc.metallic_specular = 0.1
	for mi: MeshInstance3D in _hammer.find_children("*", "MeshInstance3D", true, false):
		if not _textured(mi):
			mi.material_override = vc
	_pivot.add_child(_hammer)
	_head = null
	for n in _hammer.find_children("Head*", "Node3D", true, false):
		_head = n
		break
	_head_half = 0.5 * float(HAMMERS[hammer_tier].head_len) * HAMMER_SCALE
	_pose_hammer({}, 0.0)


static func _textured(mi: MeshInstance3D) -> bool:
	if mi.mesh == null:
		return false
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i) as BaseMaterial3D
		if m and m.albedo_texture:
			return true
	return false


func hold_glb(path: String) -> void:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("hammer GLB missing: " + path)
		return
	for c in _hammer.get_children():
		_hammer.remove_child(c)
		c.queue_free()
	var n := doc.generate_scene(st) as Node3D
	_hammer.add_child(n)
	_head = null
	for h in n.find_children("Head*", "Node3D", true, false):
		_head = h
		break
	_pose_hammer({}, 0.0)


func hammer_radius() -> float:
	return float(HAMMERS[hammer_tier].radius)


func hammer_power() -> float:
	return float(HAMMERS[hammer_tier].power)


func press() -> void:
	if not _m.alive:
		return
	if busy():
		_queued = true
		return
	if _since_dash <= DASH_WINDOW:
		_combo = 0
		play(&"headbutt")
		return
	if _rest > 0.0:
		return
	if _since_end > COMBO_GAP:
		_combo = 0
	play(SLAMS[_combo])
	_combo += 1
	if _combo >= SLAMS.size():
		_combo = 0
		_rest = REST + MOVES[&"slam3"].len


func play(move: StringName) -> bool:
	if not MOVES.has(move) or busy():
		return false
	_move = move
	_t = 0.0
	_hit_done = false
	_push_prev = 0.0
	_hands.clear()
	var model := _m.get_node_or_null("Visual/Model")
	for side in ["r", "l"]:
		var h := model.get_node_or_null("HandR" if side == "r" else "HandL") as Node3D if model else null
		if h:
			_hands[side] = [h, h.transform]
	return true


func busy() -> bool:
	return _move != &""


func active_move() -> StringName:
	return _move


func is_slam(move: StringName) -> bool:
	return SLAMS.has(move)


func combo_progress() -> int:
	return 0


func combo_step() -> int:
	return _combo if _since_end <= COMBO_GAP or busy() else 0


func is_resting() -> bool:
	return _move == &"" and _rest > 0.0


func rest_ratio() -> float:
	return clampf(_rest / REST, 0.0, 1.0)


func headbutt_ready() -> bool:
	return _move == &"headbutt" or (_since_dash >= 0.0 and _since_dash <= DASH_WINDOW) or _since_dash < 0.0


func _physics_process(delta: float) -> void:
	_since_dash += delta
	_rest = maxf(_rest - delta, 0.0)
	if _move == &"":
		_since_end += delta
		_pose_hammer({}, 0.0)
		return
	if not _m.alive:
		_move = &""
		_queued = false
		_m._visual.rotation.y = 0.0
		_m._visual.position.z = 0.0
		for side in _hands:
			(_hands[side][0] as Node3D).transform = _hands[side][1]
		_pose_hammer({}, 0.0)
		return
	var d: Dictionary = MOVES[_move]
	_t += delta * speed_mult
	var t := minf(_t, d.len)
	var vis: Node3D = _m._visual
	vis.rotation.y = deg_to_rad(_ch(d, "yaw", t))
	vis.rotation.z = deg_to_rad(_ch(d, "roll", t))
	vis.rotation.x += deg_to_rad(_ch(d, "pitch", t))
	vis.position.z = _ch(d, "back", t)
	vis.position.y += _ch(d, "lift", t)
	var sq := _ch(d, "sq", t)
	var ln := _ch(d, "len_sq", t)
	vis.scale *= Vector3(1.0 + sq - ln * 0.4, 1.0 - sq * 0.7 - ln * 0.3, 1.0 + ln)
	for i in _m._flippers.size():
		var f: Node3D = _m._flippers[i][0]
		var side := "r" if f.name == "FlipperR" else "l"
		var up := deg_to_rad(_ch(d, "flip_%s_up" % side, t))
		var fwd := deg_to_rad(_ch(d, "flip_%s_fwd" % side, t)) * (1.0 if side == "r" else -1.0)
		var b0 := f.basis
		f.basis = b0 * Basis(Vector3.UP, fwd) * Basis(Vector3.BACK, up)
		if _hands.has(side):
			var h: Node3D = _hands[side][0]
			var rest: Transform3D = _hands[side][1]
			var r := (b0 * Basis(Vector3.UP, fwd) * Basis(Vector3.BACK, up)) * b0.inverse()
			h.transform = Transform3D(r * rest.basis, f.position + r * (rest.origin - f.position))
	_pose_hammer(d, t)
	var push := _ch(d, "push", t)
	if push != _push_prev:
		var fwd3 := -_m.global_transform.basis.z
		fwd3.y = 0.0
		_m.position += fwd3.normalized() * (push - _push_prev)
		if _m.get("arena"):
			_m.position = _m.arena.confine(_m.position, _m.hit_radius)
		_push_prev = push
	if not _hit_done and _t >= d.hit:
		_hit_done = true
		if is_slam(_move):
			hit.emit(_move, _head_ground(), hammer_radius())
		else:
			hit.emit(_move, _m.global_transform * (d.hit_at as Vector3), float(d.radius))
	if _t >= d.len:
		vis.rotation.y = 0.0
		vis.rotation.z = 0.0
		vis.position.z = 0.0
		for side in _hands:
			(_hands[side][0] as Node3D).transform = _hands[side][1]
		_move = &""
		_since_end = 0.0
		_pose_hammer({}, 0.0)
		if _queued:
			_queued = false
			press()


func _pose_hammer(d: Dictionary, t: float) -> void:
	if _pivot == null:
		return
	_follow_grip()
	var hp := _ch(d, "hp", t) if d.has("hp") else CARRY_PITCH
	var hy := deg_to_rad(_ch(d, "hy", t))
	var hr := deg_to_rad(_ch(d, "hr", t))
	_pivot.basis = Basis(Vector3.UP, hy) * Basis(Vector3.RIGHT, deg_to_rad(hp)) * Basis(Vector3.FORWARD, hr)
	var head := _head
	if head == null:
		return
	for k in 12:
		var hb := head.global_transform.basis
		var ay := absf(hb.y.normalized().y)
		var low := head.global_position.y - _head_half * ay - HEAD_RADIUS * sqrt(maxf(1.0 - ay * ay, 0.0))
		if low >= FLOOR_Y:
			break
		hp += 4.0
		_pivot.basis = Basis(Vector3.UP, hy) * Basis(Vector3.RIGHT, deg_to_rad(hp)) * Basis(Vector3.FORWARD, hr)


func _follow_grip() -> void:
	if _grip_flip == null:
		for entry in _m.get("_flippers") if _m.get("_flippers") != null else []:
			if (entry[0] as Node3D).name == "FlipperR":
				_grip_flip = entry[0]
				var model := _m.get_node_or_null("Visual/Model") as Node3D
				var par := _grip_flip.get_parent() as Node3D
				var g := HAMMER_GRIP
				if model != null and par != null:
					g = par.global_transform.affine_inverse() * (model.global_transform * HAMMER_GRIP)
				_grip_local = Transform3D(entry[1], _grip_flip.position).affine_inverse() * g
		if _grip_flip == null:
			return
	var parent := _grip_flip.get_parent() as Node3D
	_pivot.global_position = parent.global_transform * (_grip_flip.transform * _grip_local)


func _head_ground() -> Vector3:
	var head := _head
	var p: Vector3
	if head != null:
		p = head.global_position
	elif _pivot != null:
		p = _pivot.global_transform * Vector3(0, 0, -HAMMER_REACH * HAMMER_SCALE)
	else:
		p = _m.global_transform * Vector3(0, 0, -1.3)
	return Vector3(p.x, 0.0, p.z)


static func _ch(d: Dictionary, ch: String, t: float) -> float:
	if not d.has(ch):
		return 0.0
	var keys: Array = d[ch]
	if t <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		var k: Array = keys[i]
		if t <= k[0]:
			var p: Array = keys[i - 1]
			var u: float = (float(t) - float(p[0])) / maxf(float(k[0]) - float(p[0]), 0.0001)
			return lerpf(p[1], k[1], _ease(u, k[2]))
	return keys[-1][1]


static func _ease(u: float, kind: String) -> float:
	match kind:
		"in":
			return u * u * u
		"out":
			return 1.0 - pow(1.0 - u, 3.0)
		"back":
			var c := 1.7
			return 1.0 + (c + 1.0) * pow(u - 1.0, 3.0) + c * pow(u - 1.0, 2.0)
	return u * u * (3.0 - 2.0 * u)
