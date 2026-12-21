class_name TitleSkin

const NAVY := Color(0.04, 0.13, 0.29)
const BOLD := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")


static func apply(t: Node) -> void:
	var root := t.get_node("UI/Root") as Control
	var left := root.get_node("Left") as Control
	var main: Array = [t.get_node("%ContinueButton"), t.get_node("%NewGameButton")]
	var small: Array = [t.get_node("%SettingsButton"), t.get_node("%QuitButton")]
	var credits := root.find_child("CreditsButton", true, false)
	if credits:
		small.append(credits)
	_layout_c(root, left, t)
	_btn_plate(main, small)
	_godot_logo(root)


static func _godot_logo(root: Control) -> void:
	var r := TextureRect.new()
	r.name = "GodotLogo"
	r.texture = load("res://assets/ui/logo/godot_logo.svg")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate = Color(1, 1, 1, 0.9)
	r.anchor_top = 1.0
	r.anchor_bottom = 1.0
	r.offset_left = 24
	r.offset_right = 24 + 150
	r.offset_top = -24 - 61
	r.offset_bottom = -24
	root.add_child(r)


static func _layout_c(root: Control, left: Control, t: Node) -> void:
	left.anchor_left = 0.5
	left.anchor_right = 0.5
	left.offset_left = -480
	left.offset_right = 480
	var logo := t.get_node("%TitleLogo") as Control
	logo.custom_minimum_size = Vector2(820, 236)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var buttons := t.get_node("UI/Root/Left/Buttons") as Control
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for row in buttons.get_children():
		(row as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	var top := left.get_node("TopSpacer") as Control
	top.size_flags_stretch_ratio = 0.25
	var gap := left.get_node("Spacer") as Control
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.size_flags_stretch_ratio = 1.6
	(left.get_node("Spacer2") as Control).size_flags_stretch_ratio = 0.25
	var fade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.01, 0.03, 0.08, 0.85))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	fade.texture = gt
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.anchor_top = 0.55
	fade.anchor_right = 1.0
	fade.anchor_bottom = 1.0
	root.add_child(fade)
	root.move_child(fade, 0)


static func _box(bg: Color, border: Color, bw: int, radius: int, pad: Vector2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	sb.anti_aliasing = true
	return sb


static func _states(b: Button, normal: StyleBox, hover: StyleBox, pressed: StyleBox, disabled: StyleBox) -> void:
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)


static func _font_colors(b: Button, fg: Color, hover: Color) -> void:
	b.add_theme_color_override("font_color", fg)
	for c in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, hover)
	b.add_theme_color_override("font_disabled_color", Color(0.88, 0.90, 0.93, 0.65))
	b.add_theme_font_override("font", BOLD)


static func _plate(c: Color) -> StyleBoxFlat:
	var sb := _box(c, Color(0.08, 0.09, 0.11), 3, 3, Vector2(26, 8))
	sb.border_width_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func _btn_plate(main: Array, small: Array) -> void:
	for b in main + small:
		var big: bool = main.has(b)
		var navy: bool = b == main[1]
		var bg := NAVY.lightened(0.1) if navy else Color(0.72, 0.74, 0.76)
		_states(b, _plate(bg), _plate(bg.lightened(0.1)), _plate(bg.darkened(0.12)), _plate(Color(bg, 0.55)))
		var fg := Color.WHITE if navy else Color(0.08, 0.12, 0.2)
		_font_colors(b, fg, fg)
		var bolts := Bolts.new()
		bolts.r = 4.0 if big else 3.0
		bolts.sheen = 0.08 if navy else 0.22
		bolts.set_anchors_preset(Control.PRESET_FULL_RECT)
		bolts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bolts)


class Bolts extends Control:
	var r := 4.0
	var sheen := 0.2

	func _draw() -> void:
		draw_rect(Rect2(3, 3, size.x - 6, size.y * 0.3), Color(1, 1, 1, sheen))
		var m := r + 7.0
		for p in [Vector2(m, m), Vector2(size.x - m, m), Vector2(m, size.y - m - 3), Vector2(size.x - m, size.y - m - 3)]:
			draw_circle(p, r + 1.2, Color(0.08, 0.09, 0.11))
			draw_circle(p, r, Color(0.66, 0.68, 0.7))
			draw_line(p - Vector2(r * 0.6, r * 0.2), p + Vector2(r * 0.6, -r * 0.2), Color(0.2, 0.2, 0.22), 1.5)
