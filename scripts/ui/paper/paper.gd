class_name Paper

const PAPER := UiPalette.PAPER
const PAPER_DARK := UiPalette.PAPER_DARK
const INK := UiPalette.INK
const RED := UiPalette.SELECT
const GAIN := UiPalette.GAIN
const WHITE_PAPER := Color("fbf6ea")
const KRAFT := Color("d6b27a")
const KRAFT_DARK := Color("b58d55")
const CORK := Color("c4925a")
const PINK := Color("ffc9bd")
const MINT := Color("cfe8d2")
const SKY := Color("cfe0f0")
const LINE_BLUE := Color(0.42, 0.62, 0.78, 0.45)
const LINE_RED := Color(0.86, 0.36, 0.33, 0.55)
const PENCIL := Color(0.24, 0.22, 0.2, 0.55)
const STAMP_INK := Color("b8443a")
const BLUE_INK := Color("31508f")
const UNDER := Color("cdb88d")

const FONT_R := preload("res://assets/fonts/nowar_rounded_ui_400.ttf")
const FONT_B := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")


static func label(text: String, size: int, color: Color = INK, bold := false,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	if bold:
		l.add_theme_font_override("font", FONT_B)
	else:
		l.add_theme_font_override("font", FONT_R)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


const TOP := 1
const RIGHT := 2
const BOTTOM := 4
const LEFT := 8


static func outline(r: Rect2, seed_v: int, torn := 0, zig := 0, wobble := 1.1, tear := 6.0,
		step := 14.0) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var pts := PackedVector2Array()
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var inward := [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]
	var bits := [TOP, RIGHT, BOTTOM, LEFT]
	for e in 4:
		var a: Vector2 = corners[e]
		var b: Vector2 = corners[(e + 1) % 4]
		var n: Vector2 = inward[e]
		var length := a.distance_to(b)
		if zig & bits[e]:
			var zs := 9.0
			var count := maxi(2, int(length / zs))
			for i in count:
				var t := float(i) / count
				var p := a.lerp(b, t)
				pts.append(p + n * (0.0 if i % 2 == 0 else 7.0))
			continue
		var torn_e: bool = (torn & bits[e]) != 0
		var s := step * (0.55 if torn_e else 1.0)
		var count2 := maxi(2, int(length / s))
		for i in count2:
			var t := float(i) / count2
			var p := a.lerp(b, t)
			var off := 0.0
			if torn_e:
				off = rng.randf_range(0.0, tear) if i % 2 == 0 else rng.randf_range(0.0, tear * 0.45)
				if i == 0:
					off = 0.0
			else:
				off = rng.randf_range(-wobble, wobble)
			pts.append(p + n * off)
	return pts


static func closed(pts: PackedVector2Array) -> PackedVector2Array:
	var c := pts.duplicate()
	c.append(pts[0])
	return c


static func shifted(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + by)
	return out


static func pin(ci: CanvasItem, at: Vector2, color: Color, r := 9.0) -> void:
	ci.draw_circle(at + Vector2(3, 4), r, Color(0, 0, 0, 0.25))
	ci.draw_circle(at, r, color.darkened(0.35))
	ci.draw_circle(at - Vector2(1, 1), r - 2.0, color)
	ci.draw_circle(at - Vector2(3, 3), r * 0.3, Color(1, 1, 1, 0.7))


static func clip(ci: CanvasItem, at: Vector2, w := 120.0) -> void:
	var body := Rect2(at - Vector2(w * 0.5, 14), Vector2(w, 30))
	ci.draw_rect(Rect2(body.position + Vector2(3, 4), body.size), Color(0, 0, 0, 0.25))
	ci.draw_rect(body, Color("8d9399"))
	ci.draw_rect(Rect2(body.position, Vector2(w, 9)), Color("b9bec3"))
	ci.draw_rect(body, INK, false, 2.0)
	for sx in [-1.0, 1.0]:
		var x: float = at.x + sx * w * 0.28
		ci.draw_polyline(PackedVector2Array([Vector2(x - 10, body.position.y + 2),
			Vector2(x - 10, body.position.y - 22), Vector2(x + 10, body.position.y - 22),
			Vector2(x + 10, body.position.y + 2)]), INK, 3.0, true)


static func photo_corner(ci: CanvasItem, corner: Vector2, which: int, s := 22.0) -> void:
	var dx := s if which in [0, 3] else -s
	var dy := s if which in [0, 1] else -s
	var tri := PackedVector2Array([corner + Vector2(-dx * 0.18, -dy * 0.18), corner + Vector2(dx, -dy * 0.18),
		corner + Vector2(-dx * 0.18, dy)])
	ci.draw_colored_polygon(tri, Color("3a3029"))
	ci.draw_polyline(closed(tri), INK, 1.5, true)


static func string_line(ci: CanvasItem, a: Vector2, b: Vector2, sag := 10.0, color := Color("6b5a48"),
		width := 2.0) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		pts.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * sag))
	ci.draw_polyline(pts, color, width, true)


static func pencil_unknown(ci: CanvasItem, r: Rect2, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var c := r.get_center()
	var rx := r.size.x * 0.42
	var ry := r.size.y * 0.32
	for loop in 2:
		var pts := PackedVector2Array()
		var ph := rng.randf() * TAU
		for i in 33:
			var a := ph + TAU * i / 32.0
			pts.append(c + Vector2(cos(a) * (rx + rng.randf_range(-3, 3)), sin(a) * (ry + rng.randf_range(-3, 3))))
		ci.draw_polyline(pts, PENCIL, 1.6, true)
	for i in 6:
		var y := c.y + ry * 0.55 + i * 4.0
		ci.draw_line(Vector2(c.x - rx * 0.6 + i * 6, y), Vector2(c.x + rx * 0.2 + i * 6, y - 10), Color(PENCIL, 0.35), 1.2)
	var f := FONT_B
	var fs := int(minf(r.size.x, r.size.y) * 0.42)
	ci.draw_string(f, centred_baseline("?", fs, Rect2(c, Vector2.ZERO), f), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		PENCIL)


static func lock(ci: CanvasItem, at: Vector2, s := 22.0, color := INK) -> void:
	var body := Rect2(at - Vector2(s * 0.5, s * 0.1), Vector2(s, s * 0.75))
	ci.draw_arc(at + Vector2(0, -s * 0.1), s * 0.3, PI, TAU, 12, color, 3.0, true)
	ci.draw_rect(body, color)
	ci.draw_circle(body.get_center(), s * 0.09, PAPER)


static func ink_rect(text: String, px: int, font: Font = FONT_B, baseline := Vector2.ZERO) -> Rect2:
	var ts := TextServerManager.get_primary_interface()
	var shaped := ts.create_shaped_text()
	ts.shaped_text_add_string(shaped, text, font.get_rids(), px)
	var glyphs := ts.shaped_text_get_glyphs(shaped)
	var pen := 0.0
	var box := Rect2()
	var have := false
	for g in glyphs:
		var rid: RID = g.get("font_rid", RID())
		var idx: int = g.get("index", 0)
		if rid.is_valid():
			var sz := ts.font_get_glyph_size(rid, Vector2i(px, 0), idx)
			var off := ts.font_get_glyph_offset(rid, Vector2i(px, 0), idx)
			if sz.x > 0 and sz.y > 0:
				var r := Rect2(Vector2(pen, 0) + off + g.get("offset", Vector2.ZERO), sz)
				box = r if not have else box.merge(r)
				have = true
		pen += float(g.get("advance", 0.0)) * int(g.get("repeat", 1))
	ts.free_rid(shaped)
	if not have:
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		box = Rect2(0, -font.get_ascent(px), w, font.get_ascent(px) + font.get_descent(px))
	box.position += baseline
	return box


static func centred_baseline(text: String, px: int, area: Rect2, font: Font = FONT_B) -> Vector2:
	var ink := ink_rect(text, px, font)
	return area.get_center() - ink.get_center()
