class_name LevelPips
extends HBoxContainer

var _cells: Array[Panel] = []
var _filled: StyleBoxFlat
var _empty: StyleBoxFlat


const EMPTY_FILL := Color(0.18, 0.14, 0.10, 0.35)


static func make(level: int, max_level: int, px := 16) -> LevelPips:
	var p := LevelPips.new()
	p.add_theme_constant_override("separation", 1 if px <= 10 else maxi(px / 4, 2))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p._filled = _box(UiPalette.GAIN, px)
	p._empty = _box(EMPTY_FILL, px)
	var h := maxi(roundi(px * 0.9), 7)
	for i in maxi(max_level, 0):
		var c := Panel.new()
		c.custom_minimum_size = Vector2(px, h)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(c)
		p._cells.append(c)
	p.set_level(level)
	return p


func set_level(level: int) -> void:
	for i in _cells.size():
		_cells[i].add_theme_stylebox_override("panel", _filled if i < level else _empty)


static func _box(fill: Color, px: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = UiPalette.INK
	sb.set_border_width_all(clampi(px / 5, 2, 3))
	sb.set_corner_radius_all(clampi(px / 3, 2, 4))
	return sb
