class_name HintLayer
extends CanvasLayer

const ARROW := preload("res://assets/ui/textures/arrow.png")
const FONT := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")
const PAPER := Color("f4e9cd")
const PAPER_DARK := Color("d6c092")
const INK := Color("2b2118")
const GOLD := Color(1.0, 0.86, 0.36)
const CORAL := Color("f2615c")
const AQUA := Color(0.45, 0.94, 1.0)
const IDLE_GROW := 10.0
const MOVE := [&"move_up", &"move_left", &"move_down", &"move_right"]

var _hints: Array = []
var _canvas: Control
var _banner_holder: CenterContainer
var _banner: PanelContainer
var _idle := 0.0
var _t := 0.0


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)


func _input(e: InputEvent) -> void:
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed():
		_idle = 0.0


func clear() -> void:
	for h in _hints:
		if h.get("node") and is_instance_valid(h.node):
			h.node.queue_free()
	_hints.clear()
	if _banner_holder != null and is_instance_valid(_banner_holder):
		_banner_holder.queue_free()
	_banner_holder = null
	_banner = null
	_canvas.queue_redraw()


func prompt(text: String, items: Array = []) -> void:
	if _banner_holder != null and is_instance_valid(_banner_holder):
		_banner_holder.queue_free()
	_banner_holder = CenterContainer.new()
	_banner_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_holder.anchor_left = 0.0
	_banner_holder.anchor_right = 1.0
	_banner_holder.anchor_top = 0.0
	_banner_holder.anchor_bottom = 0.0
	_banner_holder.offset_top = 14
	_banner_holder.offset_bottom = 74
	_canvas.add_child(_banner_holder)

	_banner = PanelContainer.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER, 0.96)
	sb.border_color = INK
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(INK, 0.25)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 16
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	_banner.add_theme_stylebox_override("panel", sb)
	_banner_holder.add_child(_banner)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(row)

	for it in items:
		var is_mouse := bool(it.get("mouse", false))
		var act: StringName = it.get("action", &"smack")
		var c := _cap(act, is_mouse)
		var sc := 0.72 if is_mouse else 0.78
		var wrap := Control.new()
		wrap.custom_minimum_size = c.size * sc
		wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.pivot_offset = Vector2.ZERO
		c.scale = Vector2.ONE * sc
		wrap.add_child(c)
		row.add_child(wrap)

	var lbl := Label.new()
	lbl.text = text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONT)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", INK)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)


func set_prompt_visible(v: bool) -> void:
	if _banner_holder != null and is_instance_valid(_banner_holder):
		_banner_holder.visible = v


func move_keys(target: Variant) -> void:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(box)
	var caps := {}
	for a in MOVE:
		var c := _cap(a)
		box.add_child(c)
		caps[a] = c
	_hints.append({"kind": "move", "target": target, "node": box, "caps": caps, "until": INF})


func keycap(action: StringName, target: Variant, side := "up", seconds := INF, mouse := false) -> void:
	var c := _cap(action, mouse)
	_canvas.add_child(c)
	_hints.append({"kind": "key", "target": target, "node": c, "action": action, "side": side,
		"mouse": mouse, "until": _t + seconds})


func finger(target: Variant) -> void:
	var f := TextureRect.new()
	f.texture = ARROW
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.size = Vector2(72, 54)
	f.pivot_offset = f.size * 0.5
	f.rotation = PI * 0.5
	f.modulate = Color(1, 1, 1, 0.96)
	_canvas.add_child(f)
	_hints.append({"kind": "finger", "target": target, "node": f, "until": INF})


func sparkle(target: Variant, seconds := INF) -> void:
	_hints.append({"kind": "sparkle", "target": target, "node": null, "until": _t + seconds})


func arcs(target: Variant, seconds := 3.0) -> void:
	_hints.append({"kind": "arcs", "target": target, "node": null, "until": _t + seconds})


func drag_drop(from_target: Variant, to_target: Variant, icon_tex: Texture2D = null) -> void:
	_hints.append({"kind": "drag", "from": from_target, "to": to_target, "tex": icon_tex,
		"node": null, "until": INF})


func count(kind := "") -> int:
	return _hints.filter(func(h): return kind == "" or h.kind == kind).size()


func _process(delta: float) -> void:
	_t += delta
	_idle += delta
	if _idle > IDLE_GROW and _idle - delta <= IDLE_GROW and not _hints.is_empty():
		Audio.play_sfx("tutorial_hint")
	var grow := 1.0
	if _idle > IDLE_GROW:
		grow = 1.38 + 0.10 * sin(_t * 6.0)
	for h in _hints.duplicate():
		if _t > h.until:
			if h.get("node") and is_instance_valid(h.node):
				h.node.queue_free()
			_hints.erase(h)
			continue
		if h.kind == "drag":
			continue
		var r = _rect(h.target)
		if h.get("node"):
			h.node.visible = r != null
		if r == null:
			continue
		var rect: Rect2 = r
		match h.kind:
			"move":
				_place_move(h, rect.get_center(), grow)
			"key":
				_press_look(h.node, h.action, bool(h.get("mouse", false)))
				h.node.scale = Vector2.ONE * grow
				h.node.position = _beside(rect, h.node.size * grow, h.side)
			"finger":
				var bob := absf(sin(_t * 4.0)) * 11.0
				var s: Vector2 = h.node.size
				h.node.scale = Vector2.ONE * grow * 1.05
				h.node.position = Vector2(rect.get_center().x - s.x * 0.5, rect.position.y - s.y * grow - 14.0 - bob)
	_canvas.queue_redraw()


func _draw_canvas() -> void:
	for h in _hints:
		if h.kind == "drag":
			_draw_drag_drop(h)
			continue
		if h.kind != "sparkle" and h.kind != "arcs":
			continue
		var r = _rect(h.target)
		if r == null:
			continue
		var rect: Rect2 = r
		if h.kind == "sparkle":
			var pad := 6.0 + 3.5 * sin(_t * 5.0)
			var big := rect.grow(pad + (6.0 if _idle > IDLE_GROW else 0.0))
			if big.size.x < 28.0:
				big = Rect2(rect.get_center() - Vector2(22, 22), Vector2(44, 44)).grow(pad)
			var a := 0.78 + 0.22 * sin(_t * 5.5)
			var arm := clampf(minf(big.size.x, big.size.y) * 0.28, 10.0, 20.0)
			for corner in [
				[big.position, Vector2(1, 0), Vector2(0, 1)],
				[Vector2(big.end.x, big.position.y), Vector2(-1, 0), Vector2(0, 1)],
				[Vector2(big.position.x, big.end.y), Vector2(1, 0), Vector2(0, -1)],
				[big.end, Vector2(-1, 0), Vector2(0, -1)],
			]:
				var c: Vector2 = corner[0]
				var dx: Vector2 = corner[1] * arm
				var dy: Vector2 = corner[2] * arm
				for w_col in [[5.5, Color(INK, 0.72 * a)], [3.0, Color(GOLD, a)]]:
					_canvas.draw_line(c + dx, c, w_col[1], w_col[0], true)
					_canvas.draw_line(c, c + dy, w_col[1], w_col[0], true)
			for i in 4:
				var u := fposmod(_t * 0.35 + i * 0.25, 1.0)
				var p := _on_rect(big, u)
				_draw_diamond_star(p, 7.0 + 3.0 * sin(_t * 9.0 + i * 1.3), a)
		else:
			var c := rect.get_center()
			var rad := 152.0
			var segs := 18
			var fade := clampf((h.until - _t) / 0.45, 0.0, 1.0)
			for side in [-1.0, 1.0]:
				for i in segs:
					if i % 2 == 1:
						continue
					var a0 := -PI * 0.5 + PI * float(i) / segs
					var a1 := -PI * 0.5 + PI * float(i + 1) / segs
					var sa0 := a0 if side > 0 else PI - a0
					var sa1 := a1 if side > 0 else PI - a1
					_canvas.draw_arc(c, rad, sa0, sa1, 5, Color(INK, 0.55 * fade), 6.5, true)
					_canvas.draw_arc(c, rad, sa0, sa1, 5, Color(AQUA, 0.85 * fade), 3.2, true)
				var dir_vec := Vector2(side, 0.0)
				var tip := c + dir_vec * (rad + 14.0)
				_draw_mini_chevron(tip, dir_vec, 10.0, Color(GOLD, 0.92 * fade))


func _draw_drag_drop(h: Dictionary) -> void:
	var rf = _rect(h.from)
	var rt = _rect(h.to)
	if rf == null or rt == null:
		return
	var r_from: Rect2 = rf
	var r_to: Rect2 = rt
	var p0 := r_from.get_center()
	var p1 := r_to.get_center()
	var dist := p0.distance_to(p1)
	if dist < 8.0:
		return
	var mid := (p0 + p1) * 0.5
	var arch_h := clampf(dist * 0.28, 32.0, 96.0)
	var ctrl := mid + Vector2(0.0, -arch_h)

	var pulse := 0.62 + 0.38 * sin(_t * 6.0)
	_canvas.draw_rect(r_from.grow(3.0), Color(GOLD, 0.72 * pulse), false, 3.0)
	var cell_box := r_to.grow(4.0 + 3.0 * sin(_t * 6.0))
	_canvas.draw_rect(cell_box.grow(2.0), Color(INK, 0.65), false, 5.5)
	_canvas.draw_rect(cell_box, Color(GOLD, 0.95), false, 3.0)

	var steps := maxi(14, int(dist / 18.0))
	for i in steps:
		var u := fposmod(float(i) / float(steps) + _t * 0.65, 1.0)
		var pt := _quad_bezier(p0, ctrl, p1, u)
		var dot_r := 5.0 + (1.5 if u > 0.82 else 0.0)
		var alpha := clampf(u * 2.5, 0.35, 1.0) * clampf((1.0 - u) * 5.0 + 0.3, 0.0, 1.0)
		_canvas.draw_circle(pt, dot_r + 2.0, Color(INK, 0.78 * alpha))
		_canvas.draw_circle(pt, dot_r, Color(GOLD if i % 2 == 0 else PAPER, 0.96 * alpha))

	var tangent := (p1 - _quad_bezier(p0, ctrl, p1, 0.88)).normalized()
	_draw_mini_chevron(p1 - tangent * (r_to.size.x * 0.52 + 6.0), tangent, 12.0, GOLD)

	var cycle := fposmod(_t / 1.55, 1.0)
	var puck_pos: Vector2
	var puck_scale := 1.0
	var puck_alpha := 0.94
	if cycle < 0.16:
		puck_pos = p0
		puck_scale = lerpf(1.12, 0.92, cycle / 0.16)
	elif cycle < 0.76:
		var g := (cycle - 0.16) / 0.60
		var smooth_g := g * g * (3.0 - 2.0 * g)
		puck_pos = _quad_bezier(p0, ctrl, p1, smooth_g)
		puck_scale = 1.06
	else:
		var drop := (cycle - 0.76) / 0.24
		puck_pos = p1
		puck_scale = lerpf(1.06, 0.85, drop)
		puck_alpha = lerpf(0.94, 0.0, drop)
		_canvas.draw_arc(p1, 14.0 + drop * 26.0, 0.0, TAU, 24, Color(GOLD, (1.0 - drop) * 0.9), 3.5, true)

	if puck_alpha > 0.04:
		var sz := Vector2(44.0, 44.0) * puck_scale
		var box_r := Rect2(puck_pos - sz * 0.5, sz)
		_canvas.draw_rect(box_r.grow(3.0), Color(INK, 0.85 * puck_alpha), true)
		_canvas.draw_rect(box_r, Color(PAPER, puck_alpha), true)
		var tex: Texture2D = h.get("tex")
		if tex:
			_canvas.draw_texture_rect(tex, box_r.grow(-4.0), false, Color(1, 1, 1, puck_alpha))
		var cur := puck_pos + Vector2(sz.x * 0.36, sz.y * 0.36)
		_canvas.draw_circle(cur, 7.5, Color(INK, puck_alpha))
		_canvas.draw_circle(cur, 5.0, Color(GOLD if cycle >= 0.16 else CORAL, puck_alpha))


static func _quad_bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return a * (u * u) + b * (2.0 * u * t) + c * (t * t)


func _draw_diamond_star(p: Vector2, r_out: float, a: float) -> void:
	var r_in := r_out * 0.32
	var star := PackedVector2Array([
		p + Vector2(0, -r_out), p + Vector2(r_in, -r_in),
		p + Vector2(r_out, 0), p + Vector2(r_in, r_in),
		p + Vector2(0, r_out), p + Vector2(-r_in, r_in),
		p + Vector2(-r_out, 0), p + Vector2(-r_in, -r_in),
	])
	_canvas.draw_colored_polygon(star, Color(1.0, 0.96, 0.72, a))
	_canvas.draw_circle(p, r_in * 0.9, Color(1.0, 1.0, 0.96, a))


func _draw_mini_chevron(tip: Vector2, dir: Vector2, sz: float, col: Color) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([
		tip,
		tip - dir * sz + perp * (sz * 0.65),
		tip - dir * (sz * 0.65),
		tip - dir * sz - perp * (sz * 0.65),
	])
	_canvas.draw_colored_polygon(pts, col)
	_canvas.draw_polyline(pts + PackedVector2Array([tip]), Color(INK, col.a * 0.85), 2.0, true)


func _cap(action: StringName, mouse := false) -> Control:
	if mouse:
		return _make_mouse_cap(action)
	var keys: Array = Keys.keys_of(action)
	var cap_text := "?"
	if not keys.is_empty():
		if DisplayServer.get_name() == "headless":
			cap_text = OS.get_keycode_string(keys[0] as Key)
		else:
			cap_text = Keys.key_name(keys[0])
	return _make_key_cap(cap_text, action)


func _make_key_cap(cap_text: String, action: StringName) -> Control:
	var wide := cap_text.length() >= 3
	var w := maxi(44, 24 + cap_text.length() * 11) if wide else 44
	var h := 46
	var root := Control.new()
	root.custom_minimum_size = Vector2(w, h)
	root.size = Vector2(w, h)
	root.pivot_offset = root.size * 0.5
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_meta("action", action)
	root.set_meta("pressed", false)
	root.draw.connect(_draw_key_cap.bind(root))

	var l := Label.new()
	l.name = "Lbl"
	l.text = cap_text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(5, 3)
	l.size = Vector2(w - 10, h - 14)
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 14 if wide else 18)
	l.add_theme_color_override("font_color", INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return root


func _draw_key_cap(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var down := bool(c.get_meta("pressed", false))
	var outer := StyleBoxFlat.new()
	outer.bg_color = Color("9c8460")
	outer.border_color = INK
	outer.set_border_width_all(3)
	outer.set_corner_radius_all(8)
	c.draw_style_box(outer, Rect2(0, 0, w, h))

	var dy := 4.0 if down else 0.0
	var top_r := Rect2(5.0, 3.0 + dy, w - 10.0, h - 13.0)
	var top := StyleBoxFlat.new()
	top.bg_color = Color(1.0, 0.90, 0.45) if down else Color("fbf4e1")
	top.border_color = INK
	top.set_border_width_all(2)
	top.set_corner_radius_all(5)
	c.draw_style_box(top, top_r)
	c.draw_line(Vector2(3, h - 4), Vector2(top_r.position.x + 1, top_r.end.y - 1), Color(INK, 0.45), 1.8)
	c.draw_line(Vector2(w - 3, h - 4), Vector2(top_r.end.x - 1, top_r.end.y - 1), Color(INK, 0.45), 1.8)


func _make_mouse_cap(action: StringName) -> Control:
	var m := Control.new()
	m.custom_minimum_size = Vector2(46, 58)
	m.size = Vector2(46, 58)
	m.pivot_offset = m.size * 0.5
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.set_meta("action", action)
	m.set_meta("is_rmb", Keys.MOUSE.get(action, 0) == MOUSE_BUTTON_RIGHT)
	m.draw.connect(_draw_mouse_graphic.bind(m))
	return m


func _draw_mouse_graphic(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var r_rmb := bool(c.get_meta("is_rmb", true))
	var press_pulse := 0.5 + 0.5 * sin(_t * 6.5)
	var held := Input.is_action_pressed(c.get_meta("action"))
	var skirt := Rect2(4, 9, w - 8, h - 12)
	var sst := StyleBoxFlat.new()
	sst.bg_color = Color("9c8460")
	sst.border_color = INK
	sst.set_border_width_all(3)
	sst.set_corner_radius_all(18)
	c.draw_style_box(sst, skirt)

	var body := Rect2(4, 4, w - 8, h - 13)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("fbf4e1")
	st.border_color = INK
	st.set_border_width_all(3)
	st.set_corner_radius_all(18)
	c.draw_style_box(st, body)
	var btn_col := Color(GOLD if held else CORAL, 0.76 + 0.24 * press_pulse)
	var bx := w * 0.5 + 1.0 if r_rmb else 7.0
	var bw := w * 0.5 - 8.0
	var btn_r := Rect2(bx, 7.0 + (2.0 if held or press_pulse > 0.65 else 0.0), bw, 17.0)
	var bst := StyleBoxFlat.new()
	bst.bg_color = btn_col
	bst.corner_radius_top_right = 13 if r_rmb else 2
	bst.corner_radius_top_left = 2 if r_rmb else 13
	c.draw_style_box(bst, btn_r)
	c.draw_line(Vector2(6, 25), Vector2(w - 6, 25), INK, 2.5)
	c.draw_line(Vector2(w * 0.5, 6), Vector2(w * 0.5, 25), INK, 2.5)
	c.draw_rect(Rect2(w * 0.5 - 2.5, 11, 5, 10), INK, true)
	var spark_x := w - 2.0 if r_rmb else 2.0
	var sx := 1.0 if r_rmb else -1.0
	for k in [-1, 0, 1]:
		var p_a := Vector2(spark_x, 11.0 + k * 5.0)
		c.draw_line(p_a, p_a + Vector2(sx * (4.0 + 3.0 * press_pulse), k * 2.5), Color(GOLD, 0.9), 2.2)


func _press_look(c: Control, action: StringName, mouse := false) -> void:
	if mouse:
		c.queue_redraw()
		return
	var down := Input.is_action_pressed(action)
	if bool(c.get_meta("pressed", false)) != down:
		c.set_meta("pressed", down)
		c.queue_redraw()
	var lbl := c.get_node_or_null("Lbl") as Control
	if lbl:
		lbl.position.y = 7.0 if down else 3.0


func _place_move(h: Dictionary, at: Vector2, grow: float) -> void:
	var caps: Dictionary = h.caps
	var w := 44.0 * grow
	var gap := 5.0 * grow
	var top := at + Vector2(0, -146)
	var spots := {
		&"move_up": top + Vector2(-w * 0.5, -w - gap),
		&"move_left": top + Vector2(-w * 1.5 - gap, 0),
		&"move_down": top + Vector2(-w * 0.5, 0),
		&"move_right": top + Vector2(w * 0.5 + gap, 0),
	}
	for a in MOVE:
		var c: Control = caps[a]
		_press_look(c, a)
		c.scale = Vector2.ONE * grow
		c.position = spots[a]


func _beside(rect: Rect2, s: Vector2, side: String) -> Vector2:
	match side:
		"down":
			return Vector2(rect.get_center().x - s.x * 0.5, rect.end.y + 14.0)
		"left":
			return Vector2(rect.position.x - s.x - 14.0, rect.get_center().y - s.y * 0.5)
		"right":
			return Vector2(rect.end.x + 14.0, rect.get_center().y - s.y * 0.5)
		"top_left":
			return rect.position - s * 0.5
		_:
			return Vector2(rect.get_center().x - s.x * 0.5, rect.position.y - s.y - 16.0)


static func _on_rect(r: Rect2, u: float) -> Vector2:
	var per := 2.0 * (r.size.x + r.size.y)
	var d := u * per
	if d < r.size.x:
		return r.position + Vector2(d, 0)
	d -= r.size.x
	if d < r.size.y:
		return r.position + Vector2(r.size.x, d)
	d -= r.size.y
	if d < r.size.x:
		return r.end - Vector2(d, 0)
	d -= r.size.x
	return r.position + Vector2(0, r.size.y - d)


func _rect(target: Variant) -> Variant:
	var t: Variant = target
	if t is Callable:
		t = (t as Callable).call() if (t as Callable).is_valid() else null
	if t is Rect2:
		return t
	if t == null or not is_instance_valid(t):
		return null
	if t is Control:
		var c := t as Control
		if not c.is_visible_in_tree():
			return null
		return c.get_global_rect()
	if t is Node3D:
		var n := t as Node3D
		if not n.is_inside_tree():
			return null
		var cam := get_viewport().get_camera_3d()
		if cam == null or cam.is_position_behind(n.global_position):
			return null
		var p := cam.unproject_position(n.global_position)
		return Rect2(p - Vector2(20, 20), Vector2(40, 40))
	return null
