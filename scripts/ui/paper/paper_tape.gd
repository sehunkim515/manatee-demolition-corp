class_name PaperTape
extends Control

enum Kind { MASKING, DUCT }

var kind: Kind = Kind.MASKING
var text := ""
var text_size := 22
var seed_v := 3


func _init(p_kind: Kind = Kind.MASKING, p_size := Vector2(96, 28), deg := 0.0, p_text := "") -> void:
	kind = p_kind
	size = p_size
	custom_minimum_size = p_size
	rotation_degrees = deg
	pivot_offset = p_size * 0.5
	text = p_text
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var w := size.x
	var h := size.y
	var pts := PackedVector2Array()
	pts.append(Vector2(0, 0))
	pts.append(Vector2(w, 0))
	var steps := maxi(3, int(h / 5.0))
	for i in range(1, steps):
		pts.append(Vector2(w - (4.0 if i % 2 else 0.0) - rng.randf() * 2.0, h * i / steps))
	pts.append(Vector2(w, h))
	pts.append(Vector2(0, h))
	for i in range(steps - 1, 0, -1):
		pts.append(Vector2((4.0 if i % 2 else 0.0) + rng.randf() * 2.0, h * i / steps))
	if kind == Kind.MASKING:
		draw_colored_polygon(Paper.shifted(pts, Vector2(2, 2)), Color(0, 0, 0, 0.12))
		draw_colored_polygon(pts, Color(0.92, 0.87, 0.72, 0.82))
		draw_line(Vector2(3, 2), Vector2(w - 3, 2), Color(1, 1, 1, 0.35), 1.5)
	else:
		draw_colored_polygon(Paper.shifted(pts, Vector2(3, 3)), Color(0, 0, 0, 0.25))
		draw_colored_polygon(pts, Color("9da3a8"))
		for i in 6:
			var y := h * (i + 0.5) / 6.0
			draw_line(Vector2(5, y), Vector2(w - 5, y + rng.randf_range(-1, 1)), Color(1, 1, 1, 0.12), 1.0)
		draw_polyline(Paper.closed(pts), Color(Paper.INK, 0.6), 1.5, true)
	if text != "":
		var f := Paper.FONT_B
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
		var col := Paper.INK if kind == Kind.MASKING else Color("1d1a17")
		draw_string(f, Vector2((w - tw) * 0.5, h * 0.5 + text_size * 0.36), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, col)
