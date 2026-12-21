class_name BossWarning
extends Control

const TIME := 2.4
const FADE := 0.35
const SHAKE_TIME := 1.1
const BAND_H := 112.0
const STRIPE_H := 16.0
const SPEED := 280.0
const RED := Color(0.92, 0.14, 0.16, 0.98)
const AMBER := Color(1.00, 0.76, 0.22, 0.98)
const DARK := Color(0.08, 0.02, 0.05, 0.90)
const TEXT_COLOR := Color(1.0, 0.96, 0.86)

var game: Node
var big := false
var subtitle := ""
var _t := 0.0
var _rows: Array[HBoxContainer] = []
var _row_w := 0.0
var _mid: Control
var _vig: ColorRect
var _stripes: Array[Control] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_vig = ColorRect.new()
	_vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vig.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_vig.color = Color(0.88, 0.08, 0.10, 0.0)
	add_child(_vig)

	_mid = Control.new()
	_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mid.clip_contents = true
	_mid.set_anchors_and_offsets_preset(PRESET_HCENTER_WIDE)
	_mid.offset_top = -BAND_H * 0.5 - STRIPE_H
	_mid.offset_bottom = BAND_H * 0.5 + STRIPE_H
	_mid.pivot_offset = Vector2(640.0, (BAND_H + STRIPE_H * 2.0) * 0.5)
	_mid.scale = Vector2(1.0, 0.05)
	add_child(_mid)

	var band := ColorRect.new()
	band.color = DARK
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.set_anchors_preset(PRESET_FULL_RECT)
	_mid.add_child(band)

	for top in [true, false]:
		var stripe := Control.new()
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stripe.set_anchors_preset(PRESET_TOP_WIDE if top else PRESET_BOTTOM_WIDE)
		if top:
			stripe.offset_bottom = STRIPE_H
		else:
			stripe.offset_top = -STRIPE_H
		stripe.set_meta("dir", -1.0 if top else 1.0)
		stripe.draw.connect(_draw_hazard_stripe.bind(stripe))
		_mid.add_child(stripe)
		_stripes.append(stripe)

		var line := ColorRect.new()
		line.color = AMBER if big else RED
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.set_anchors_preset(PRESET_TOP_WIDE if top else PRESET_BOTTOM_WIDE)
		if top:
			line.offset_top = STRIPE_H
			line.offset_bottom = STRIPE_H + 4.0
		else:
			line.offset_top = -STRIPE_H - 4.0
			line.offset_bottom = -STRIPE_H
		_mid.add_child(line)

	for i in 2:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 52)
		for k in 6:
			var l := Label.new()
			l.text = "DANGER!" if big else "WARNING!"
			l.add_theme_font_size_override("font_size", 60 if big else 56)
			l.add_theme_color_override("font_color", TEXT_COLOR)
			l.add_theme_color_override("font_outline_color", RED if not big else Color(0.95, 0.25, 0.08))
			l.add_theme_constant_override("outline_size", 11)
			row.add_child(l)
		_mid.add_child(row)
		_rows.append(row)

	modulate.a = 0.0
	if subtitle != "":
		var sub := Label.new()
		sub.text = "⚠  %s  ⚠" % subtitle
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub.set_anchors_preset(PRESET_BOTTOM_WIDE)
		sub.offset_top = -STRIPE_H - 36.0
		sub.offset_bottom = -STRIPE_H - 4.0
		sub.add_theme_font_size_override("font_size", 25)
		sub.add_theme_color_override("font_color", Color("fff6dc") if not big else Color("ffd45a"))
		sub.add_theme_color_override("font_outline_color", Color("2b2118"))
		sub.add_theme_constant_override("outline_size", 8)
		sub.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		sub.add_theme_constant_override("shadow_offset_y", 2)
		_mid.add_child(sub)
	await get_tree().process_frame
	if not is_instance_valid(self) or _rows.is_empty():
		return
	_row_w = _rows[0].size.x + 52.0
	var top_y := 16.0 if subtitle != "" else ((_mid.size.y - _rows[0].size.y) * 0.5)
	for i in _rows.size():
		_rows[i].position = Vector2(i * _row_w, top_y)


func _draw_hazard_stripe(c: Control) -> void:
	var w: float = c.size.x
	var h: float = c.size.y
	if w <= 0.0 or h <= 0.0:
		return
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.12, 0.04, 0.05, 0.96))
	var step := 36.0
	var slant := 14.0
	var dir: float = float(c.get_meta("dir", 1.0))
	var shift := fposmod(_t * 140.0 * dir, step)
	var col := AMBER if big else RED
	var x := -step + shift
	while x < w + step:
		var pts := PackedVector2Array([
			Vector2(x, 0.0),
			Vector2(x + step * 0.52, 0.0),
			Vector2(x + step * 0.52 + slant * dir, h),
			Vector2(x + slant * dir, h),
		])
		c.draw_colored_polygon(pts, col)
		x += step


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	_t += real
	var pop_k := clampf(_t / 0.14, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - pop_k, 3.0)
	_mid.scale.y = lerpf(0.05, 1.0, ease_out)
	modulate.a = clampf(_t / 0.10, 0.0, 1.0) * clampf((TIME - _t) / FADE, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_t * (14.0 if big else 10.0))
	_vig.color.a = (0.16 if big else 0.10) * (0.45 + 0.55 * pulse) * modulate.a
	for s in _stripes:
		s.queue_redraw()
	if _row_w > 0.0:
		for r in _rows:
			r.position.x -= SPEED * (1.2 if big else 1.0) * real
			if r.position.x <= -_row_w:
				r.position.x += _row_w * _rows.size()
	if game and _t < SHAKE_TIME and game.get("camera"):
		game.camera.shake((0.45 if big else 0.28) * (1.0 - _t / SHAKE_TIME))
	if _t >= TIME:
		queue_free()
