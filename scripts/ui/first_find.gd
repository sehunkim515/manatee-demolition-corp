class_name FirstFind
extends RefCounted

const COLOR := Color(1.0, 0.82, 0.2)
const INK := Color(0.16, 0.11, 0.07)


static func make(offset := Vector2(-10, -12)) -> Node2D:
	var n := Node2D.new()
	n.name = "FirstFind"
	n.position = offset
	n.z_index = 5
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = COLOR
	st.border_color = INK
	st.set_border_width_all(2)
	st.set_corner_radius_all(4)
	st.content_margin_left = 6
	st.content_margin_right = 8
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	box.add_theme_stylebox_override("panel", st)
	box.rotation_degrees = -6.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := TextureRect.new()
	ic.texture = UiIcon.tex("badge_first_find")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(22, 22)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	var l := Label.new()
	l.text = "FIRST_FIND"
	l.add_theme_color_override("font_color", INK)
	l.add_theme_font_size_override("font_size", 15)
	row.add_child(l)
	box.add_child(row)
	n.add_child(box)
	return n
