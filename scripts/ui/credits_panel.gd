class_name CreditsPanel
extends RefCounted

const P := preload("res://scripts/ui/ui_palette.gd")
const BOLD_FONT := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")

const CREDITS := [
	["CREDITS_MODELS", [
		["Animated Fish Bundle", "Quaternius (CC0)"],
		["Low Poly Underwater Pack", "reodesuxz"],
		["Survival Kit · Pirate Kit · Space Kit", "Kenney (CC0)"],
		["Furniture Bits", "Kay Lousberg (CC0)"],
		["3D Interior Home Assets", "mabaci (CC0)"],
		["Low Poly Tools", "Squareish Design (CC0)"],
	]],
	["CREDITS_IN_HOUSE_ART", [
		["CREDITS_LOGO", "CREDITS_KOOKI"],
		["CREDITS_CURSOR", "CREDITS_KOOKI"],
		["CREDITS_STORY_ART", "CREDITS_KOOKI"],
		["CREDITS_PORTRAITS", "CREDITS_KOOKI"],
		["CREDITS_CLAM_MODEL", "CREDITS_KOOKI"],
	]],
	["CREDITS_FONT", [
		["Nowar Rounded", "Cyano Hao (SIL OFL 1.1)"],
	]],
	["CREDITS_ENGINE", [
		["Godot Engine", "Juan Linietsky, Ariel Manzur and contributors (MIT)"],
		["Godot logo", "Andrea Calabró (CC BY 4.0)"],
	]],
]


static func build(v: VBoxContainer, close: Callable) -> Button:
	var host := v.get_parent()
	if host is PanelContainer:
		var clean := _flat_box(P.PAPER, P.INK, 18, 4, Vector4(26, 20, 26, 20))
		(host as PanelContainer).add_theme_stylebox_override("panel", clean)

	var title := _label("CREDITS_TITLE", 30, P.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var hero := PanelContainer.new()
	hero.add_theme_stylebox_override("panel", _flat_box(Color(0.98, 0.94, 0.84), Color(P.INK, 0.75), 14, 2, Vector4(18, 12, 18, 12)))
	v.add_child(hero)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 20)
	hero.add_child(hero_row)

	var dev_box := VBoxContainer.new()
	dev_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dev_box.add_theme_constant_override("separation", 2)
	var dev_k := _label("CREDITS_MADE_BY", P.FONT_MIN, Color(P.INK, 0.65), true)
	dev_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dev_v := _label("CREDITS_MAKER", 22, P.INK, true)
	dev_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dev_box.add_child(dev_k)
	dev_box.add_child(dev_v)
	hero_row.add_child(dev_box)

	var sep := VSeparator.new()
	hero_row.add_child(sep)

	var thanks_box := VBoxContainer.new()
	thanks_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thanks_box.add_theme_constant_override("separation", 2)
	var th_k := _label("CREDITS_SPECIAL_THANKS", P.FONT_MIN, Color(0.18, 0.56, 0.54), true)
	th_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var th_v := _label("CREDITS_MANATEES", 22, P.INK, true)
	th_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thanks_box.add_child(th_k)
	thanks_box.add_child(th_v)
	hero_row.add_child(thanks_box)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(656, 330)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)

	for sec in CREDITS:
		var h := _label(sec[0], P.FONT_BODY + 2, P.INK, true)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(h)
		for row in sec[1]:
			var box := PanelContainer.new()
			box.add_theme_stylebox_override("panel", _flat_box(Color(0.95, 0.90, 0.78), Color(P.INK, 0.25), 8, 1, Vector4(12, 6, 12, 6)))
			list.add_child(box)
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 12)
			box.add_child(r)
			var a := _label(row[0], P.FONT_MIN + 1, Color(0.16, 0.48, 0.46), true)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var b := _label(row[1], P.FONT_MIN + 1, P.INK, false)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			r.add_child(a)
			r.add_child(b)
		list.add_child(_gap())

	var small := _label(Engine.get_license_text() + "\n" + _engine_parts(), P.FONT_MIN, Color(P.INK, 0.65), false)
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	small.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	small.custom_minimum_size.x = 620
	list.add_child(small)

	var ok := Button.new()
	ok.text = "CREDITS_CLOSE"
	ok.custom_minimum_size = Vector2(180, 48)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ok_sb := _flat_box(P.CREAM, P.INK, 12, 3, Vector4(18, 8, 18, 8))
	var ok_hov := _flat_box(P.YELLOW, P.INK, 12, 3, Vector4(18, 8, 18, 8))
	for st in ["normal", "focus", "disabled"]:
		ok.add_theme_stylebox_override(st, ok_sb)
	ok.add_theme_stylebox_override("hover", ok_hov)
	ok.add_theme_stylebox_override("pressed", ok_hov)
	ok.add_theme_font_override("font", BOLD_FONT)
	ok.add_theme_font_size_override("font_size", P.FONT_BODY)
	for ck in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		ok.add_theme_color_override(ck, P.INK)
	ok.pressed.connect(close)
	v.add_child(ok)
	return ok


static func _engine_parts() -> String:
	var names := []
	for part in Engine.get_copyright_info():
		names.append(str(part.get("name", "")))
	return "Godot third-party components: " + ", ".join(names)


static func _label(text: String, size: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	if bold:
		l.add_theme_font_override("font", BOLD_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	return l


static func _flat_box(fill: Color, border: Color, radius: int, bw: int, pad: Vector4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	return sb


static func _gap() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 6)
	return c
