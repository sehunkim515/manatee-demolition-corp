class_name StoryAlbum

const P := preload("res://scripts/ui/ui_palette.gd")
const BIG := Vector2(560, 315)
const THUMB := Vector2(160, 90)


static func is_open(rec: Node, n: int) -> bool:
	return rec != null and n >= 1 and n <= StoryCuts.COUNT and rec.comic_seen(StoryCuts.PAGES[n - 1])


static func open_list(rec: Node) -> Array[int]:
	var out: Array[int] = []
	for n in range(1, StoryCuts.COUNT + 1):
		if is_open(rec, n):
			out.append(n)
	return out


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))


static func _caption(n: int) -> String:
	return "%d. %s" % [n, _t("ALBUM_PAGE_" + StoryCuts.PAGES[n - 1].to_upper())]


static func _lock_text(n: int) -> String:
	var st := StoryCuts.unlock_stage(StoryCuts.PAGES[n - 1])
	return _t("ALBUM_LOCK_NEW_GAME") if st == "" else _t("ALBUM_LOCK_START") % st


static func _sb(bg: Color, border: Color, w := 0, radius := 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(radius)
	return sb


static func _label(text: String, size: int, color: Color = P.INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _texture(n: int, size: Vector2) -> Control:
	var box := Control.new()
	box.custom_minimum_size = size
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pg := ComicPage.build(StoryCuts.PAGES[n - 1], true)
	pg.scale = Vector2.ONE * minf(size.x / StoryCuts.PAGE_SIZE.x, size.y / StoryCuts.PAGE_SIZE.y)
	box.add_child(pg)
	return box


static func _clicked(e: InputEvent) -> bool:
	return e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT


static func build(box: VBoxContainer, rec: Node) -> void:
	var open := open_list(rec)
	var holder := Control.new()
	holder.custom_minimum_size = BIG + Vector2(60, 84)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(holder)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _sb(P.WHITE, P.INK, 3, 3))
	card.size = BIG + Vector2(28, 64)
	card.position = (holder.custom_minimum_size - card.size) * 0.5
	card.pivot_offset = card.size * 0.5
	holder.add_child(card)
	var m := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top"]:
		m.add_theme_constant_override(side, 12)
	m.add_theme_constant_override("margin_bottom", 6)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var face := PanelContainer.new()
	face.custom_minimum_size = BIG
	v.add_child(face)
	var cap := _label("", P.FONT_BODY)
	v.add_child(cap)
	var tapes := []
	for i in 2:
		var tape := ColorRect.new()
		tape.color = Color(P.YELLOW, 0.75)
		tape.size = Vector2(86, 22)
		tape.pivot_offset = tape.size * 0.5
		tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tape)
		tapes.append(tape)

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _sb(P.PAPER_DARK, P.INK, 3, 10))
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(bar)
	var bm := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		bm.add_theme_constant_override(side, P.U)
	bar.add_child(bm)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", P.U)
	bm.add_child(row)
	var count := _label(_t("ALBUM_COUNT") % [open.size(), StoryCuts.COUNT], P.FONT_MIN)
	box.add_child(count)

	var thumbs := []
	var shown := [0]
	var pick := func(n: int) -> void:
		var again: bool = shown[0] != 0 and shown[0] != n
		shown[0] = n
		for c in face.get_children():
			face.remove_child(c)
			c.queue_free()
		var tilt: float = [-2.0, 1.5, -1.2][n - 1]
		card.rotation_degrees = tilt
		for i in 2:
			var tape: ColorRect = tapes[i]
			tape.rotation_degrees = tilt + (-28.0 if i == 0 else 28.0)
			tape.position = card.position + Vector2(-18 if i == 0 else card.size.x - 68, -6)
		if is_open(rec, n):
			face.add_theme_stylebox_override("panel", _sb(P.INK, P.INK, 0, 0))
			face.add_child(_texture(n, BIG))
			cap.text = _caption(n)
		else:
			face.add_theme_stylebox_override("panel", _sb(P.PAPER_DARK, P.DISABLED, 3, 2))
			var lv := VBoxContainer.new()
			lv.alignment = BoxContainer.ALIGNMENT_CENTER
			lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lv.add_child(_label("?", 110, P.DISABLED))
			lv.add_child(_label(_lock_text(n), P.FONT_BODY))
			face.add_child(lv)
			cap.text = "%d. ???" % n
		for i in thumbs.size():
			var t: PanelContainer = thumbs[i]
			var on := i + 1 == n
			t.add_theme_stylebox_override("panel", _sb(P.WHITE if is_open(rec, i + 1) else P.PAPER, P.SELECT if on else P.INK, 4 if on else 2, 3))
		if again:
			StoryCuts.pop_in(holder, 1.03, 0.25)

	for n in range(1, StoryCuts.COUNT + 1):
		var t := PanelContainer.new()
		t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.add_child(t)
		thumbs.append(t)
		var tm := MarginContainer.new()
		for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
			tm.add_theme_constant_override(side, 4)
		tm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_child(tm)
		if is_open(rec, n):
			tm.add_child(_texture(n, THUMB))
		else:
			var q := _label("?", 26, P.DISABLED)
			q.custom_minimum_size = THUMB
			tm.add_child(q)
		t.gui_input.connect(func(e: InputEvent) -> void:
			if _clicked(e):
				pick.call(n))
	pick.call(open[open.size() - 1] if not open.is_empty() else 1)
