class_name GameCursor
extends RefCounted

const SIZES := [
	[0, "res://assets/ui/cursor/cursor_32.png"],
	[850, "res://assets/ui/cursor/cursor_36.png"],
	[1000, "res://assets/ui/cursor/cursor_40.png"],
	[1300, "res://assets/ui/cursor/cursor_48.png"],
]
const HOTSPOT := Vector2.ZERO

static var _shown := ""


static func pick(window_height: int) -> String:
	var path: String = SIZES[0][1]
	for row in SIZES:
		if window_height >= int(row[0]):
			path = row[1]
	return path


static func apply(window_height: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var path := pick(window_height)
	if path == _shown or not ResourceLoader.exists(path):
		return
	_shown = path
	var tex := load(path) as Texture2D
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, HOTSPOT)
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_POINTING_HAND, HOTSPOT)
