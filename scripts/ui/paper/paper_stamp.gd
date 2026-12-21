class_name PaperStamp
extends Control

enum Shape { RECT, ROUND, BADGE }

var shape: Shape = Shape.RECT
var big := "APPROVED!"
var small := "MANATEE DEMOLITION CORP."
var ink: Color = Paper.STAMP_INK
var big_size := 40
var small_size := 14
var gaps := true
var paper_under: Color = Paper.PAPER
var seed_v := 5


func _init(p_big := "APPROVED!", p_small := "MANATEE DEMOLITION CORP.", p_size := Vector2(300, 110),
		deg := -8.0, p_shape: Shape = Shape.RECT) -> void:
	big = p_big
	small = p_small
	shape = p_shape
	size = p_size
	custom_minimum_size = p_size
	pivot_offset = p_size * 0.5
	rotation_degrees = deg
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	match shape:
		Shape.RECT:
			draw_rect(r.grow(-2), ink, false, 5.0)
			draw_rect(r.grow(-10), ink, false, 2.0)
		Shape.ROUND, Shape.BADGE:
			var c := size * 0.5
			var pts := PackedVector2Array()
			var pts2 := PackedVector2Array()
			for i in 49:
				var a := TAU * i / 48.0
				pts.append(c + Vector2(cos(a) * (c.x - 3), sin(a) * (c.y - 3)))
				pts2.append(c + Vector2(cos(a) * (c.x - 11), sin(a) * (c.y - 11)))
			draw_polyline(pts, ink, 5.0, true)
			draw_polyline(pts2, ink, 2.0, true)
	var f := Paper.FONT_B
	var lines := [[big, big_size]]
	if small != "":
		lines.append([small, small_size])
	var total := 0.0
	for l in lines:
		total += l[1] * 1.12
	var y := (size.y - total) * 0.5
	for l in lines:
		var s: int = l[1]
		var fit := s
		while fit > 8 and f.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > size.x - 30:
			fit -= 1
		var tw := f.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x
		draw_string(f, Vector2((size.x - tw) * 0.5, y + s * 0.92), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fit, ink)
		y += s * 1.12
	if gaps:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		for i in int(size.x * size.y / 500.0):
			draw_circle(Vector2(rng.randf_range(0, size.x), rng.randf_range(0, size.y)), rng.randf_range(0.6, 1.8),
				Color(paper_under, 0.55))
