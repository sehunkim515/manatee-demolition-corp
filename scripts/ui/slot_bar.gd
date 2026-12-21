class_name SlotBar
extends Control

const SLOT := 54.0
const ICON := 40.0
const PIP := 8
const PSLOT := 42.0
const PICON := 32.0
const GAP := 8
const SLOT_TEX := preload("res://assets/ui/textures/slot.png")

var game: Node
var _row: HBoxContainer
var _grid: GridContainer
var _sig := ""
var _ids: Array = []
var _was_full := false
var _flash: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = UiPalette.U * 3
	offset_right = UiPalette.U * 3 + 520
	offset_bottom = -UiPalette.U * 3
	offset_top = -UiPalette.U * 3 - 200
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", GAP + 2)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_grid)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", GAP)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_row)


func _process(_delta: float) -> void:
	var w: Node = game.weapons if game else null
	if w == null or get_tree().paused:
		return
	var sig := _signature(w)
	if sig != _sig:
		_sig = sig
		_rebuild(w)


func _signature(w: Node) -> String:
	var parts := ["p%d" % int(w.levels.get("pistols", 1)), str(w.floats.size()), str(w.charm_slot_count)]
	for f in w.floats:
		parts.append("-" if f == null or not is_instance_valid(f) else "%s/%d" % [f.id, f.level])
	parts.append("|")
	for c in w.charms:
		if is_instance_valid(c):
			parts.append("%s/%d" % [c.id, c.level])
	return ",".join(parts)


func _rebuild(w: Node) -> void:
	for box in [_row, _grid]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_row.add_child(_cell(SLOT, ICON, PIP, "pipe_pistol", int(w.levels.get("pistols", 1))))
	var ids := []
	var popped := []
	for i in w.floats.size():
		var f: Node = w.floats[i]
		var have: bool = f != null and is_instance_valid(f)
		var id: String = f.id if have else ""
		ids.append(id)
		var cell: Control
		if have:
			cell = _cell(SLOT, ICON, PIP, str(ItemCatalog.ITEMS[id].icon), f.level)
			if i < _ids.size() and _ids[i] != id:
				popped.append(cell)
		else:
			cell = _empty(SLOT, PIP)
		_row.add_child(cell)
	var first := _ids.is_empty()
	_ids = ids
	for c in popped:
		_pop(c)
	var full: bool = not ids.is_empty() and not ids.has("")
	if full and not _was_full and not first:
		_flash_row()
	_was_full = full
	var cap: int = maxi(w.charm_slot_count, w.charms.size())
	_grid.columns = maxi(1, cap)
	for i in cap:
		var c: Node = w.charms[i] if i < w.charms.size() else null
		if c and is_instance_valid(c):
			_grid.add_child(_passive(str(ItemCatalog.ITEMS[c.id].icon), c.level))
		else:
			_grid.add_child(_empty(PSLOT, 0))


func _cell(px: float, icon_px: float, pip: int, icon: String, level: int) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := Panel.new()
	box.custom_minimum_size = Vector2(px, px)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", _box_style(SLOT_TEX))
	v.add_child(box)
	box.add_child(_icon(px, icon_px, icon))
	var pips := LevelPips.make(level, ItemCatalog.MAX_LEVEL, pip)
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(pips)
	return v


func _passive(icon: String, level: int) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(PSLOT, PSLOT + 4.0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = Vector2(PSLOT, PSLOT)
	frame.add_theme_stylebox_override("panel", _box_style(SLOT_TEX))
	box.add_child(frame)
	var t := _icon(PSLOT, PICON, icon)
	t.position.y -= 3.0
	box.add_child(t)
	var top: bool = level >= ItemCatalog.MAX_LEVEL
	var pill := Label.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.text = "MAX" if top else "Lv%d" % level
	pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_theme_font_size_override("font_size", 11)
	pill.add_theme_constant_override("outline_size", 0)
	pill.add_theme_color_override("font_color", UiPalette.INK if top else UiPalette.PAPER)
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiPalette.GAIN if top else Color(UiPalette.INK, 0.92)
	sb.border_color = UiPalette.INK if top else UiPalette.PAPER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	pill.add_theme_stylebox_override("normal", sb)
	pill.position = Vector2(4, PSLOT - 10.0)
	pill.size = Vector2(PSLOT - 8.0, 14)
	box.add_child(pill)
	return box


func _icon(px: float, icon_px: float, icon: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiIcon.tex(icon) if UiIcon.exists(icon) else UiIcon.tex("pipe_pistol")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size = Vector2(icon_px, icon_px)
	t.position = Vector2((px - icon_px) / 2.0, (px - icon_px) / 2.0)
	t.pivot_offset = t.size / 2.0
	t.name = "Icon"
	return t


func _empty(px: float, pip: int) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := _Dashed.new()
	d.soft = px < 48.0
	d.custom_minimum_size = Vector2(px, px)
	d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if d.soft:
		d.modulate.a = 0.72
	v.add_child(d)
	var room := Control.new()
	room.custom_minimum_size = Vector2(px, maxi(roundi(pip * 0.9), 7) if pip > 0 else 4)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(room)
	return v


func _box_style(tex: Texture2D) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.set_texture_margin_all(12)
	return sb


func _pop(cell: Control) -> void:
	var icon := cell.find_child("Icon", true, false) as Control
	if icon == null:
		return
	icon.scale = Vector2.ONE * 0.2
	var tw := icon.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(icon, "scale", Vector2.ONE * 1.25, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.12)


func _flash_row() -> void:
	if _flash:
		_flash.kill()
	_row.modulate = Color(1.6, 1.45, 0.8)
	_flash = _row.create_tween()
	_flash.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_flash.tween_property(_row, "modulate", Color.WHITE, 0.5).set_delay(0.12)


class _Dashed extends Control:
	var soft := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var c := Color(UiPalette.PAPER, 0.28 if soft else 0.45)
		var dash := 4.0 if soft else 6.0
		var gap := 4.0 if soft else 5.0
		var width := 1.5 if soft else 2.0
		var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
		draw_rect(r, Color(UiPalette.PAPER, 0.08 if soft else 0.16))
		for i in 4:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg := a.distance_to(b)
			var dir := (b - a) / seg
			var t := 0.0
			while t < seg:
				draw_line(a + dir * t, a + dir * minf(t + dash, seg), c, width)
				t += dash + gap
