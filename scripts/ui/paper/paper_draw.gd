class_name PaperDraw
extends Control

var fn: Callable


func _init(p_fn: Callable = Callable(), p_rect := Rect2(0, 0, 1280, 720)) -> void:
	fn = p_fn
	position = p_rect.position
	size = p_rect.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if fn.is_valid():
		fn.call(self)
