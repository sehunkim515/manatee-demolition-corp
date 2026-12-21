class_name WorkshopCodex
extends Node

const P := preload("res://scripts/ui/ui_palette.gd")

const FILMS := [Color("bcd8ef"), Color("bfe3c8"), Color("f3c9b0"), Color("d8c9ec")]
const COVER := Color("6b4a33")
const PAGE := Color("e8d3a8")
const SCROLL_SIZE := Vector2(860, 420)
const PAGE_X := 12.0
const PAGE_W := 390.0
const SPINE_GAP := 56.0
const CARD := Vector2(122, 186)
const TILTS := [-1.5, 1.0, -0.6, 1.4, -1.2, 0.5]

var ws: Workshop
var _tab_btns: Array[Button] = []
var _tape: PaperTape = null


static func attach(w: Workshop) -> WorkshopCodex:
	var m := WorkshopCodex.new()
	m.name = "Codex"
	m.ws = w
	w.add_child(m)
	return m


func _build_codex(box: VBoxContainer, tab: int = 0) -> void:
	box.add_theme_constant_override("separation", 14)
	var head := box.get_child(0) as HBoxContainer
	for c in head.get_children():
		c.visible = false
	if box.get_child_count() > 1 and box.get_child(1) is HSeparator:
		box.get_child(1).visible = false
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tabs)
	head.move_child(tabs, 0)
	var tape_box := Control.new()
	tape_box.custom_minimum_size = Vector2(230, 56)
	tape_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(tape_box)
	head.move_child(tape_box, 1)
	_tape = PaperTape.new(PaperTape.Kind.MASKING, Vector2(220, 40), -2.0, "")
	_tape.text_size = 20
	_tape.position = Vector2(0, 12)
	tape_box.add_child(_tape)
	var scroll := ws._framed_scroll_container(box, SCROLL_SIZE)
	(scroll.get_parent() as Control).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_tab_btns.clear()
	for i in ws.CODEX_TABS.size():
		var b := Button.new()
		b.text = tr(ws.CODEX_TABS[i])
		b.custom_minimum_size = Vector2(132, 56)
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
				"font_hover_pressed_color"]:
			b.add_theme_color_override(c, Color(0, 0, 0, 0))
		var film := PaperLabel.new(tr(ws.CODEX_TABS[i]), Vector2(112, 40), FILMS[i % FILMS.size()])
		film.name = "Film"
		film.rotation_degrees = [-1.0, 0.6, -0.4, 1.0][i % 4]
		b.add_child(film)
		b.pressed.connect(func() -> void:
			_pick_tab(i)
			_fill_codex(scroll, i))
		tabs.add_child(b)
		_tab_btns.append(b)
	_pick_tab(tab)
	_fill_codex(scroll, tab)
	_paper_frame.call_deferred(box, scroll)


func _pick_tab(tab: int) -> void:
	for i in _tab_btns.size():
		var film := _tab_btns[i].get_node("Film") as PaperLabel
		var picked := i == tab
		film.lifted = picked
		film.font_px = 22 if picked else 18
		var tw := Paper.FONT_B.get_string_size(film.text, HORIZONTAL_ALIGNMENT_LEFT, -1, film.font_px).x + 28
		film.size = Vector2(maxf(128.0 if picked else 114.0, tw), 50.0 if picked else 42.0)
		_tab_btns[i].custom_minimum_size.x = maxf(132.0, Paper.FONT_B.get_string_size(film.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 34)
		film.custom_minimum_size = film.size
		film.pivot_offset = film.size * 0.5
		film.position = Vector2(2, 0) if picked else Vector2(9, 9)
		film.z_index = 1 if picked else 0
		film.queue_redraw()


func _paper_frame(box: VBoxContainer, scroll: ScrollContainer) -> void:
	if not is_instance_valid(box) or box.is_queued_for_deletion() or not is_instance_valid(scroll):
		return
	var panel := box.get_parent() as PanelContainer
	if panel == null:
		return
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var book := Control.new()
	book.name = "Book"
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(book)
	panel.move_child(book, 0)
	var cover := PaperSheet.new(PaperSheet.Look.PLAIN, COVER, 210)
	var left := PaperSheet.new(PaperSheet.Look.KRAFT, PAGE, 211)
	var right := PaperSheet.new(PaperSheet.Look.KRAFT, PAGE, 212)
	left.under = false
	right.under = false
	for s in [cover, left, right]:
		book.add_child(s)
	var spine := PaperDraw.new(Callable(), Rect2())
	spine.fn = func(ci: CanvasItem) -> void:
		var h: float = (ci as Control).size.y
		ci.draw_rect(Rect2(2, 0, 28, h), Color(0, 0, 0, 0.12))
		ci.draw_line(Vector2(16, 0), Vector2(16, h), Color(Paper.INK, 0.6), 2.0)
	book.add_child(spine)
	var head := box.get_child(0) as Control
	var tray := scroll.get_parent() as Control
	var lay := func() -> void:
		if not is_instance_valid(tray) or not is_instance_valid(head):
			return
		var pages := Rect2(tray.position, tray.size).grow_individual(10, 10, 10, 8)
		var top := head.position.y + head.size.y * 0.55
		var foot := box.get_child(box.get_child_count() - 1) as Control
		var bottom := maxf(pages.end.y + 14, foot.position.y + foot.size.y + 12)
		var c := Rect2(pages.position.x - 14, top, pages.size.x + 28, bottom - top)
		var half := pages.size.x * 0.5
		var rects := [c, Rect2(pages.position, Vector2(half - 1, pages.size.y)),
			Rect2(pages.position + Vector2(half + 1, 0), Vector2(half - 1, pages.size.y))]
		var sheets := [cover, left, right]
		for k in 3:
			(sheets[k] as Control).position = rects[k].position
			(sheets[k] as Control).size = rects[k].size
		var mid := tray.position.x + PAGE_X + PAGE_W + SPINE_GAP * 0.5
		spine.position = Vector2(mid - 16, pages.position.y)
		spine.size = Vector2(32, pages.size.y)
		spine.queue_redraw()
	box.sort_children.connect(lay)
	lay.call()
	var footer := box.get_child(box.get_child_count() - 1)
	var scraps: Array = []
	var seed_v := 230
	for b in footer.find_children("*", "Button", true, false):
		var real := b as Button
		if real is PaperButton:
			continue
		var is_close := real.text == "CLOSE"
		var words := tr(real.text) + (" ✕" if is_close else "")
		var w := Paper.FONT_B.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 56
		var pb := PaperButton.new(words, false, Vector2(maxf(w, 140.0), 48), seed_v)
		seed_v += 1
		pb.font_px = 18
		pb.pressed.connect(real.pressed.emit)
		var parent := real.get_parent()
		parent.add_child(pb)
		parent.move_child(pb, real.get_index())
		real.visible = false
		scraps.append(pb)
	UiUtil.juice_buttons(scraps)


func _fill_codex(scroll: ScrollContainer, tab: int) -> void:
	for c in scroll.get_children():
		scroll.remove_child(c)
		c.queue_free()
	scroll.scroll_vertical = 0
	_set_count("")
	match tab:
		0: scroll.add_child(_codex_enemies())
		1: scroll.add_child(_codex_recipes())
		2: scroll.add_child(_codex_records())
		_: scroll.add_child(_codex_achievements())
	ws._juice_buttons_in(scroll)


func _count_text(key: String, n: int, of: int) -> String:
	var fmt := tr(key)
	if fmt.count("%d") != 2:
		fmt = "%d / %d"
	return fmt % [n, of]


func _set_count(text: String) -> void:
	if is_instance_valid(_tape):
		_tape.text = text
		_tape.visible = text != ""
		_tape.queue_redraw()


func _spread(items: Array, per_page: int, sep := 12, row_sep := 22) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", row_sep)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 8)
	v.add_child(pad)
	var i := 0
	while i < items.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		v.add_child(row)
		var lead := Control.new()
		lead.custom_minimum_size = Vector2(PAGE_X, 0)
		row.add_child(lead)
		for side in 2:
			var page := HBoxContainer.new()
			page.custom_minimum_size = Vector2(PAGE_W, 0)
			page.add_theme_constant_override("separation", sep)
			row.add_child(page)
			for k in per_page:
				if i < items.size():
					var it: Control = items[i]
					if per_page == 1:
						it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					page.add_child(it)
					i += 1
			if side == 0:
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(SPINE_GAP, 0)
				row.add_child(gap)
	return v


func _card_sheet(seed_v: int, faded := false) -> PaperSheet:
	var s := PaperSheet.new(PaperSheet.Look.PLAIN, Paper.WHITE_PAPER, seed_v)
	s.under_offset = Vector2(3, 4)
	s.edge_width = 1.8
	s.set_pad(10, 8, 10, 8)
	if faded:
		s.modulate = Color(1, 1, 1, 0.62)
	return s


static func codex_enemy_types() -> Array:
	return RunConfig.enemy_types() + Elite.entries()


func _codex_kills(id: String) -> int:
	return get_node("/root/Records").kills_of(id) if has_node("/root/Records") else 0


func _codex_count_label(v: VBoxContainer) -> Label:
	var count := Label.new()
	count.theme_type_variation = &"PanelLabel"
	v.add_child(count)
	return count


func _codex_grid(v: VBoxContainer, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", P.U)
	grid.add_theme_constant_override("v_separation", P.U)
	v.add_child(grid)
	return grid


func _codex_enemies() -> Control:
	var types := codex_enemy_types()
	var cards: Array = []
	var seen := 0
	for i in types.size():
		var e: Array = types[i]
		var id: String = e[0]
		var n := _codex_kills(id)
		if n <= 0:
			cards.append(_unknown_card(i))
			continue
		seen += 1
		var elite := Elite.is_id(id)
		var title: String = Elite.display_name(e[1]) if elite else tr(e[1].display_name)
		var card := _polaroid(i, title, "×%d" % n)
		var slot: Control = card.get_meta(&"photo")
		if not elite and ResourceLoader.exists(ws.CODEX_ART % id):
			_put_art(slot, load(ws.CODEX_ART % id))
		elif e[1].model:
			_codex_enemy_thumb(card, slot, id, e[1])
		cards.append(card)
	_set_count(_count_text("CODEX_FOUND", seen, types.size()))
	return _spread(cards, 3)


func _polaroid(i: int, title: String, sub: String) -> Control:
	var card := Control.new()
	card.custom_minimum_size = CARD
	card.pivot_offset = CARD * 0.5
	card.rotation_degrees = TILTS[i % TILTS.size()]
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pol := PaperSheet.new(PaperSheet.Look.PLAIN, Paper.WHITE_PAPER, 220 + i)
	pol.under_offset = Vector2(4, 5)
	pol.edge_width = 1.8
	pol.set_pad(8, 8, 8, 4)
	pol.position = Vector2(0, 4)
	pol.size = CARD - Vector2(0, 8)
	card.add_child(pol)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pol.add_child(v)
	var photo := Control.new()
	photo.custom_minimum_size = Vector2(CARD.x - 16, 106)
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.clip_contents = true
	var bg := ColorRect.new()
	bg.color = Color("cfe0e6")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.add_child(bg)
	v.add_child(photo)
	var nm := Paper.label(title, 16, Paper.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.custom_minimum_size = Vector2(CARD.x - 16, 30)
	v.add_child(nm)
	v.add_child(Paper.label(sub, 15, Paper.BLUE_INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	for t in [[Vector2(-14, -4), -38.0], [Vector2(CARD.x - 38, -4), 38.0]]:
		var tape := PaperTape.new(PaperTape.Kind.MASKING, Vector2(52, 18), t[1])
		tape.position = t[0]
		card.add_child(tape)
	card.set_meta(&"photo", photo)
	return card


func _unknown_card(i: int) -> Control:
	var card := Control.new()
	card.custom_minimum_size = CARD
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := PaperDraw.new(func(ci: CanvasItem) -> void:
		Paper.pencil_unknown(ci, Rect2(4, 14, CARD.x - 8, 112), 300 + i)
		var f := Paper.FONT_B
		var tw := f.get_string_size("???", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		ci.draw_string(f, Vector2(CARD.x * 0.5 - tw * 0.5, 160), "???", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Paper.PENCIL),
		Rect2(Vector2.ZERO, CARD))
	card.add_child(d)
	return card


const CODEX_ENEMY_VIEW := Vector3(0.7, 0.75, -1.0)


func _codex_enemy_thumb(cell: Control, slot: Control, id: String, t: EnemyType) -> void:
	ws._thumb_ui._thumb_into(slot, "enemy:" + id, t.model, ws._thumb_ui._enemy_thumb_mat(t), CODEX_ENEMY_VIEW, t.model_yaw)
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	for c in cell.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.mouse_entered.connect(_codex_live.bind(slot, t, Elite.is_id(id)))
	cell.mouse_exited.connect(_codex_still.bind(slot))


func _codex_live(slot: Control, t: EnemyType, elite := false) -> void:
	if not is_instance_valid(slot) or slot.has_node("Live") or t.model == null:
		return
	var box := SubViewportContainer.new()
	box.name = "Live"
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	var vp := SubViewport.new()
	vp.size = Vector2i(ws._thumb_ui.THUMB_PX, ws._thumb_ui.THUMB_PX)
	vp.transparent_bg = true
	box.add_child(vp)
	slot.add_child(box)
	var model := ws._thumb_ui._thumb_stage(vp, t.model, ws._thumb_ui._enemy_thumb_mat(t), CODEX_ENEMY_VIEW, t.model_yaw, elite)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for c in slot.get_children():
		if c is TextureRect:
			c.visible = false
	var anim := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation("Swim"):
		anim.get_animation("Swim").loop_mode = Animation.LOOP_LINEAR
		anim.play("Swim")
		anim.speed_scale = t.anim_speed
	else:
		var yaw := model.rotation.y
		var y0 := model.position.y
		var tw := model.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(model, "rotation:y", yaw + 0.18, 0.9)
		tw.parallel().tween_property(model, "position:y", y0 + 0.04 * model.scale.y, 0.9)
		tw.tween_property(model, "rotation:y", yaw - 0.18, 0.9)
		tw.parallel().tween_property(model, "position:y", y0, 0.9)


func _codex_still(slot: Control) -> void:
	if not is_instance_valid(slot):
		return
	var live := slot.get_node_or_null("Live")
	if live:
		slot.remove_child(live)
		live.queue_free()
	for c in slot.get_children():
		if c is TextureRect:
			c.visible = true


func _codex_slot(px: int, art: Texture2D) -> Control:
	var slot := PanelContainer.new()
	slot.theme_type_variation = &"WoodTray"
	slot.custom_minimum_size = Vector2(px, px)
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiIcon.fit_slot(slot)
	if art:
		_put_art(slot, art)
	return slot


func _paper_slot(px: int, art: Texture2D) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(px, px)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if art:
		_put_art(slot, art)
	return slot


func _put_art(slot: Control, art: Texture2D) -> void:
	if not is_instance_valid(slot) or art == null:
		return
	var pic := TextureRect.new()
	pic.texture = art
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(pic)


func _codex_recipes() -> Control:
	var cards: Array = []
	var open := 0
	for ri in Recipes.RECIPES.size():
		var r: Dictionary = Recipes.RECIPES[ri]
		var is_open := Shop.is_recipe_open(r.id)
		var cell := _card_sheet(400 + ri, not is_open)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(row)
		if is_open:
			row.add_child(_paper_slot(54, UiIcon.tex(r.icon)))
		else:
			var q := Control.new()
			q.custom_minimum_size = Vector2(54, 54)
			q.mouse_filter = Control.MOUSE_FILTER_IGNORE
			q.add_child(PaperDraw.new(func(ci: CanvasItem) -> void:
				Paper.pencil_unknown(ci, Rect2(0, 2, 54, 50), 500 + ri), Rect2(0, 0, 54, 54)))
			row.add_child(q)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(col)
		var name_lbl := Paper.label(tr(r.name) if is_open else "???", 18, Paper.INK if is_open else Paper.PENCIL, true)
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(name_lbl)
		cards.append(cell)
		if not is_open:
			continue
		open += 1
		var mats := []
		var cost := Recipes.cost(r)
		for m in cost:
			for i in int(cost[m]):
				mats.append(Recipes.MATERIALS[m].icon)
		var icons := ws._icon_row(mats)
		for t in icons.get_children():
			(t as Control).custom_minimum_size = Vector2(28, 28)
		col.add_child(icons)
	_set_count(_count_text("CODEX_FOUND", open, Recipes.RECIPES.size()))
	return _spread(cards, 1, 12, 14)


func _codex_records() -> Control:
	var top: Array = get_node("/root/Records").get_top(10) if has_node("/root/Records") else []
	var rows: Array = []
	for i in top.size():
		var r: Dictionary = top[i]
		var t := int(r.get("time", 0.0))
		rows.append(["%d" % (i + 1), "%d:%02d" % [t / 60, t % 60], "%d" % int(r.get("kills", 0)),
			"%d" % int(r.get("score", 0))])
	if top.is_empty():
		rows.append(["-", "-", "-", "-"])
	var sheets: Array = []
	for page in 2:
		var part := rows.slice(page * 5, page * 5 + 5)
		if part.is_empty() and page == 1:
			break
		var s := PaperSheet.new(PaperSheet.Look.LINED, Paper.WHITE_PAPER, 600 + page)
		s.under_offset = Vector2(4, 5)
		s.line_gap = 34.0
		s.set_pad(52, 14, 16, 18)
		s.custom_minimum_size = Vector2(PAGE_W, 300)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 8)
		grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(grid)
		for k in 4:
			var key: String = ["#", "REC_TIME", "REC_KILLS", "REC_SCORE"][k]
			var h := Paper.label(tr(key), 17, Paper.BLUE_INK, true, HORIZONTAL_ALIGNMENT_LEFT if k == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
			h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(h)
		for row in part:
			for k in 4:
				var l := Paper.label(row[k], 19, Paper.INK, k == 0, HORIZONTAL_ALIGNMENT_LEFT if k == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(l)
		sheets.append(s)
	return _spread(sheets, 1)


func _codex_achievements(cat := 0) -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cat_btns: Array[PaperButton] = []
	for i in Achievements.CATEGORIES.size():
		var words := tr(Achievements.CATEGORY_NAMES[Achievements.CATEGORIES[i]])
		var w := Paper.FONT_B.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 44
		var b := PaperButton.new(words, false, Vector2(clampf(w, 120.0, 188.0), 42), 700 + i)
		b.font_px = 17
		b.pressed.connect(func() -> void:
			_pick_cat(cat_btns, i)
			_fill_achievements(body, i))
		cat_btns.append(b)
	v.add_child(_spread(cat_btns, 2, 10, 0))
	v.add_child(body)
	_pick_cat(cat_btns, cat)
	_fill_achievements(body, cat)
	return v


func _pick_cat(btns: Array[PaperButton], cat: int) -> void:
	for i in btns.size():
		btns[i].fill = FILMS[3] if i == cat else Paper.PAPER
		btns[i].queue_redraw()


func _fill_achievements(v: VBoxContainer, cat: int) -> void:
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	var list := Achievements.of_category(Achievements.CATEGORIES[cat])
	var cards: Array = []
	var done := 0
	for ai in list.size():
		var a: Dictionary = list[ai]
		var is_done := Achievements.is_done(a.id)
		if is_done:
			done += 1
		var cell := _card_sheet(800 + ai)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(row)
		cards.append(cell)
		var art: Texture2D = null
		if ResourceLoader.exists("res://assets/ui/icons/%s.png" % a.icon):
			art = UiIcon.tex(a.icon)
		var slot := _paper_slot(46, art)
		if not is_done:
			slot.modulate = Color(1, 1, 1, 0.5)
		row.add_child(slot)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(col)
		var name_lbl := Paper.label(tr(a.name), 17, Paper.INK, true)
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(name_lbl)
		var goal := Achievements.goal(a)
		var cur_val := Achievements.value(a.stat)
		var frac := 1.0 if is_done else clampf(float(mini(cur_val, goal)) / maxf(goal, 1), 0.0, 1.0)
		col.add_child(_paper_bar(frac, is_done))
		var prog_text := ""
		if is_done:
			prog_text = "✓"
		elif str(a.stat).ends_with("_time"):
			var cur := mini(cur_val, goal)
			prog_text = "%d:%02d / %d:%02d" % [cur / 60, cur % 60, goal / 60, goal % 60]
		else:
			prog_text = "%d / %d" % [mini(cur_val, goal), goal]
		col.add_child(Paper.label(prog_text, 14, Paper.BLUE_INK if is_done else Color(Paper.INK, 0.75), is_done))
		var reward_costume := Costumes.get_costume(str(a.get("costume", "")))
		var reward: HBoxContainer
		if reward_costume and reward_costume.icon == "":
			reward = HBoxContainer.new()
			var rslot := _paper_slot(32, null)
			reward.add_child(rslot)
			ws._thumb_ui._costume_thumb(rslot, reward_costume)
		else:
			reward = ws._icon_row([Achievements.reward_icon(a)])
			for t in reward.get_children():
				(t as Control).custom_minimum_size = Vector2(30, 30)
		reward.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if int(a.get("seaweed", 0)) > 0:
			reward.add_child(Paper.label("%d" % int(a.seaweed), 15, Paper.INK, true))
		row.add_child(reward)
	_set_count(_count_text("CODEX_DONE", done, list.size()))
	v.add_child(_spread(cards, 1, 12, 12))


func _paper_bar(frac: float, done: bool) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(150, 12)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(PaperDraw.new(func(ci: CanvasItem) -> void:
		var w: float = (ci.get_parent() as Control).size.x
		ci.draw_rect(Rect2(0, 0, w, 12), Paper.PAPER)
		if frac > 0.0:
			ci.draw_rect(Rect2(1, 1, (w - 2) * frac, 10), Color("6fb35f"))
		ci.draw_rect(Rect2(0, 0, w, 12), Paper.BLUE_INK if done else Paper.INK, false, 1.6),
		Rect2(0, 0, 400, 12)))
	return bar
