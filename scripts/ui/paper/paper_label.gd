class_name PaperLabel
extends Control

var text := ""
var film: Color = Color("bfe3c8")
var ink: Color = Paper.INK
var inverted := false
var lifted := false
var font_px := 22


func _init(p_text := "", p_size := Vector2(140, 42), p_film := Color("bfe3c8")) -> void:
	text = p_text
	size = p_size
	custom_minimum_size = p_size
	pivot_offset = p_size * 0.5
	film = p_film
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(r.position + (Vector2(4, 6) if lifted else Vector2(2, 3)), r.size), Paper.UNDER)
	draw_rect(r, Color("1b1816") if inverted else film)
	draw_rect(Rect2(3, 2, size.x - 6, size.y * 0.22), Color(1, 1, 1, 0.1 if inverted else 0.35))
	draw_line(Vector2(3, size.y - 2), Vector2(size.x - 3, size.y - 2), Color(0, 0, 0, 0.12), 1.5)
	var col := Color("e0392b") if inverted else ink
	draw_string(Paper.FONT_B, Paper.centred_baseline(text, font_px, r, Paper.FONT_B), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, col)
