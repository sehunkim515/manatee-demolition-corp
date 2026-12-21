class_name PearlRuler
extends Control

const W := 620.0
const H := 18.0
const FILM := Vector2(62, 32)
const FILM_GAP := 8.0

var bar: ProgressBar
var film: PaperLabel


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(W, H + 12)
	custom_minimum_size = size
	bar = ProgressBar.new()
	bar.visible = false
	bar.show_percentage = false
	bar.value_changed.connect(func(_v): queue_redraw())
	bar.changed.connect(queue_redraw)
	add_child(bar)
	film = PaperLabel.new("Lv 1", FILM, Color("bfe3c8"))
	film.font_px = 20
	add_child(film)
	film.position = Vector2(-FILM.x - FILM_GAP, (size.y - FILM.y) * 0.5)


func set_level(lv: int) -> void:
	var t := "Lv %d" % lv
	if film.text != t:
		film.text = t
		film.queue_redraw()


func _draw() -> void:
	var r := Rect2(0, (size.y - H) * 0.5, W, H)
	var fill := 0.0 if bar.max_value <= 0.0 else clampf(bar.value / bar.max_value, 0.0, 1.0)
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Paper.UNDER)
	draw_rect(r, Paper.WHITE_PAPER)
	draw_rect(Rect2(r.position, Vector2(r.size.x * fill, r.size.y)), UiPalette.XP)
	for t in 21:
		var x := r.position.x + r.size.x * t / 20.0
		var big := t % 5 == 0
		draw_line(Vector2(x, r.position.y), Vector2(x, r.position.y + (9.0 if big else 5.0)), Paper.INK,
			1.6 if big else 1.0)
	draw_rect(r, Paper.INK, false, 2.0)
	var nx := r.position.x + r.size.x * 0.8
	draw_line(Vector2(nx, r.position.y - 9), Vector2(nx, r.position.y - 2), Paper.INK, 2.2)
	draw_line(Vector2(nx, r.end.y + 2), Vector2(nx, r.end.y + 9), Paper.INK, 2.2)
