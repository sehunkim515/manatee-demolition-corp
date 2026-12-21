class_name PaperButton
extends Button

var primary := false
var quiet := false
var fill: Color = Paper.PAPER
var torn := Paper.LEFT | Paper.RIGHT
var seed_v := 11
var icon_tex: Texture2D = null
var icon_px := 32
var font_px := 22
var drawn_ink := Rect2()
var drawn_col := Color.BLACK
var underline_y := -1.0


func _init(p_text := "", p_primary := false, p_size := Vector2(180, 56), p_seed := 11) -> void:
	text = p_text
	primary = p_primary
	seed_v = p_seed
	custom_minimum_size = p_size
	focus_mode = Control.FOCUS_NONE
	flat = false
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())


func _ready() -> void:
	add_theme_font_override("font", Paper.FONT_B)
	add_theme_font_size_override("font_size", font_px)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color",
			"font_disabled_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	add_theme_constant_override("outline_size", 0)


func plate_points() -> PackedVector2Array:
	return Paper.outline(Rect2(Vector2.ZERO, size), seed_v, torn, 0, 1.0, 5.0, 12.0)


func plate_rect() -> Rect2:
	if quiet:
		return Rect2(Vector2.ZERO, size)
	var pts := plate_points()
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


func text_rect() -> Rect2:
	var area := plate_rect()
	var iw := float(icon_px + 10) if icon_tex else 0.0
	var ink := Paper.ink_rect(text, font_px)
	var block := Rect2(0, 0, ink.size.x + iw, maxf(ink.size.y, icon_px if icon_tex else 0.0))
	block.position = area.get_center() - block.size * 0.5
	return block


func _draw() -> void:
	if quiet:
		_text(Paper.INK)
		var tr_ := text_rect()
		var y := tr_.end.y + 4.0
		underline_y = y - 1.0
		draw_line(Vector2(tr_.position.x, y), Vector2(tr_.end.x, y), Color(Paper.INK, 0.7), 2.0)
		return
	var pts := plate_points()
	draw_colored_polygon(Paper.shifted(pts, Vector2(4, 5)), Paper.INK if primary else Paper.UNDER)
	var c := Paper.RED if primary else fill
	if is_hovered() and not disabled:
		c = c.lightened(0.08)
	draw_colored_polygon(pts, c)
	draw_polyline(Paper.closed(pts), Color(1, 1, 1, 0.45), 3.0, true)
	draw_polyline(Paper.closed(pts), Paper.INK, 2.4, true)
	_text(Color.WHITE if primary else Paper.INK)


func _text(col: Color) -> void:
	drawn_col = col
	var block := text_rect()
	var x := block.position.x
	if icon_tex:
		draw_texture_rect(icon_tex, Rect2(x, block.get_center().y - icon_px * 0.5, icon_px, icon_px), false)
		x += icon_px + 10
	var ink := Paper.ink_rect(text, font_px)
	var base := Vector2(x - ink.position.x, block.get_center().y - ink.get_center().y)
	draw_string(Paper.FONT_B, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, col)
	drawn_ink = Paper.ink_rect(text, font_px, Paper.FONT_B, base)
	if icon_tex:
		drawn_ink = drawn_ink.merge(Rect2(block.position.x, block.get_center().y - icon_px * 0.5, icon_px, icon_px))
