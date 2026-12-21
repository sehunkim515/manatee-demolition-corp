class_name WorkshopStory
extends Node

const P := preload("res://scripts/ui/ui_palette.gd")
const LOCKED_ALPHA := 0.45

var ws: Workshop


static func attach(w: Workshop) -> WorkshopStory:
	var m := WorkshopStory.new()
	m.name = "Story"
	m.ws = w
	w.add_child(m)
	return m


func _show_regions() -> void:
	var hard_on := RunConfig.hard_mode_open()
	var hard := hard_on and RunConfig.hard_view
	var box := ws._screen("MODE_STORY", ws._show_modes, 660)
	var tray := PanelContainer.new()
	tray.theme_type_variation = &"WoodTray"
	box.add_child(tray)
	var pad := MarginContainer.new()
	var m_px := 8 if hard else 0
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(side, m_px)
	tray.add_child(pad)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", P.U * 2)
	pad.add_child(row)
	var cells := []
	for r in RunConfig.regions():
		if hard and r.hard == null:
			continue
		var open := RunConfig.is_hard_open(r) if hard else RunConfig.is_region_open(r)
		var b := ws._story_cell(192)
		b.custom_minimum_size.y = 232
		var v := ws._cell_box(b)
		var slot := ws._codex_ui._codex_slot(114, null)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(slot)
		if open:
			ws._region_thumb(slot, r)
		var title: String = r.hard.display_name if hard else r.display_name
		var title_lbl := ws._cell_label(v, title if open else "???", &"PanelLabel")
		var sub_row: Control
		if open:
			sub_row = ws._star_count_row(RunConfig.region_stars(r, hard), r.stages.size() * 3)
			v.add_child(sub_row)
		else:
			sub_row = ws._cell_label(v, "", &"SmallLabel")
		b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, v.get_combined_minimum_size().y + P.U * 2)
		if open:
			b.pressed.connect(_show_stages.bind(r, true) if hard else _enter_region.bind(r))
		else:
			b.disabled = true
			b.modulate.a = LOCKED_ALPHA
		if hard:
			_style_hard_card(b, open, [title_lbl, sub_row], [slot])
			if open:
				_neon(b)
		row.add_child(b)
		cells.append(b)
	Keys.choices(box.get_parent(), cells, ws._show_modes)
	ws._screen_close(box)
	if hard_on:
		var footer := box.get_child(box.get_child_count() - 1)
		var warn := _hard_toggle_button(hard)
		footer.add_child(warn)
		footer.move_child(warn, 0)
		ws._juice_buttons_in(warn)
		var rec := ws._records_node()
		if rec != null and not bool(rec.hard_banner_seen):
			rec.mark_hard_banner_seen()
			_banner("HARD_MODE_OPEN")
			Audio.play_sfx("hard_mode_open")


func _hard_toggle_button(hard: bool) -> Button:
	var b := Button.new()
	b.text = "⚠  " + tr("STORY_TO_NORMAL" if hard else "STORY_TO_HARD")
	b.custom_minimum_size = Vector2(170, 46)
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = P.RED_DARK if st == "pressed" else (P.RED.lightened(0.08) if st == "hover" else P.RED)
		sb.border_color = P.RED_DARK
		sb.set_border_width_all(P.BORDER)
		sb.set_corner_radius_all(P.RADIUS)
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, P.WHITE)
	b.pressed.connect(func() -> void:
		RunConfig.hard_view = not RunConfig.hard_view
		Audio.play_sfx("hard_toggle_on" if RunConfig.hard_view else "hard_toggle_off")
		Audio.play_sfx("ui_unlock" if RunConfig.hard_view else "ui_click")
		_show_regions())
	return b


func _style_hard_card(b: Button, open: bool, text_nodes: Array, inner_trays: Array) -> void:
	const CARD_R := 12
	var base_bg := Color(0.11, 0.15, 0.26, 1.0) if open else Color(0.09, 0.12, 0.20, 1.0)
	var hov_bg := Color(0.15, 0.20, 0.34, 1.0)
	var prs_bg := Color(0.08, 0.11, 0.20, 1.0)
	var rim := Color(0.98, 0.28, 0.34, 1.0) if open else Color(0.30, 0.36, 0.50, 1.0)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = hov_bg if st == "hover" else (prs_bg if st == "pressed" else base_bg)
		sb.border_color = Color(1.0, 0.48, 0.52, 1.0) if (open and st == "hover") else rim
		sb.set_border_width_all(3 if open else 2)
		sb.set_corner_radius_all(CARD_R)
		if open:
			sb.shadow_color = Color(1.0, 0.16, 0.24, 0.62 if st != "hover" else 0.78)
			sb.shadow_size = 9 if st != "hover" else 13
		b.add_theme_stylebox_override(st, sb)
	for root in text_nodes:
		if root == null:
			continue
		if root is Label:
			(root as Label).add_theme_color_override("font_color", Color.WHITE if open else Color(0.75, 0.80, 0.90))
		for lbl in (root as Node).find_children("*", "Label", true, false):
			(lbl as Label).add_theme_color_override("font_color", Color(0.95, 0.97, 1.0) if open else Color(0.75, 0.80, 0.90))
	for tr in inner_trays:
		var pc := tr as PanelContainer
		if pc == null:
			continue
		var isb := StyleBoxFlat.new()
		isb.bg_color = Color(0.075, 0.105, 0.19, 1.0)
		isb.border_color = Color(0.26, 0.34, 0.54, 1.0)
		isb.set_border_width_all(2)
		isb.set_corner_radius_all(10)
		isb.content_margin_left = 8
		isb.content_margin_right = 8
		isb.content_margin_top = 6
		isb.content_margin_bottom = 6
		pc.add_theme_stylebox_override("panel", isb)


func _neon(b: Control) -> void:
	var btn := b as Button
	if btn == null:
		return
	var sb := btn.get_theme_stylebox("normal") as StyleBoxFlat
	if sb == null:
		return
	var tw := btn.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tw.tween_property(sb, "shadow_size", 13, 0.75)
	tw.parallel().tween_property(sb, "border_color", Color(1.0, 0.50, 0.54, 1.0), 0.75)
	tw.tween_property(sb, "shadow_size", 7, 0.75)
	tw.parallel().tween_property(sb, "border_color", Color(0.96, 0.24, 0.30, 1.0), 0.75)


func _banner(key: String) -> void:
	var pc := PanelContainer.new()
	pc.theme_type_variation = &"WoodTray"
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.position.y += P.U * 3
	var l := Label.new()
	l.text = key
	l.theme_type_variation = &"TitleLabel"
	l.add_theme_font_size_override("font_size", P.FONT_HEADER)
	l.add_theme_color_override("font_color", P.RED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(l)
	ws._panel_layer.add_child(pc)
	Audio.play_sfx("ui_unlock")
	pc.modulate.a = 0.0
	var tw := pc.create_tween()
	tw.tween_property(pc, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.0)
	tw.tween_property(pc, "modulate:a", 0.0, 0.6)
	tw.tween_callback(pc.queue_free)


func _enter_region(r: Region) -> void:
	var rec := ws._records_node()
	if rec != null and not rec.region_seen(r.id):
		rec.mark_region_seen(r.id)
	_show_stages(r)


func _stage_mission_text(st: Stage) -> String:
	match st.mission:
		Stage.Mission.KEEP_HP:
			return tr("STAGE_MISSION_HP") % int(st.mission_value)
		Stage.Mission.FAST_MID_BOSS:
			return tr("STAGE_MISSION_FAST") % int(st.mission_value)
		Stage.Mission.HIGH_SCORE:
			return tr("STAGE_MISSION_SCORE") % st.score_b
		Stage.Mission.CRAFTS:
			return tr("STAGE_MISSION_CRAFTS") % int(st.mission_value)
		Stage.Mission.NO_CRAFT:
			return tr("STAGE_MISSION_NO_CRAFT")
		Stage.Mission.BREAK_JUNK:
			return tr("STAGE_MISSION_JUNK") % int(st.mission_value)
		Stage.Mission.FIND_RECIPES:
			return tr("STAGE_MISSION_FIND") % int(st.mission_value)
		Stage.Mission.BOSS_NO_RESCUE:
			return tr("STAGE_MISSION_NO_RESCUE")
		Stage.Mission.BREAK_DROPPED:
			return tr("STAGE_MISSION_DROPPED")
		Stage.Mission.MULTI_KILL:
			return tr("STAGE_MISSION_MULTI") % int(st.mission_value)
		Stage.Mission.WEAPON_LEVEL:
			return tr("STAGE_MISSION_LEVEL") % int(st.mission_value)
		Stage.Mission.BREAK_METAL:
			return tr("STAGE_MISSION_METAL") % int(st.mission_value)
		Stage.Mission.HOLD_HP:
			return tr("STAGE_MISSION_HOLD") % int(st.mission_value / 60.0)
		Stage.Mission.UNLOCK_HARD:
			return tr("STAGE_MISSION_HARD")
	if st.boss_stage:
		return tr("STAGE_MISSION_BOSS")
	return ""


func _show_stages(r: Region, hard := false) -> void:
	var box := ws._screen(r.hard.display_name if hard else r.display_name, _show_regions, 680)
	var tray := PanelContainer.new()
	tray.theme_type_variation = &"WoodTray"
	box.add_child(tray)
	var pad := MarginContainer.new()
	var m_px := 8 if hard else 0
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(side, m_px)
	tray.add_child(pad)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", P.U * 2)
	pad.add_child(row)
	for i in r.stages.size():
		var st: Stage = r.stages[i]
		var open := RunConfig.is_stage_open(r, i, hard)
		var n := RunConfig.stars(RunConfig.stage_key(st, hard))
		var b := ws._story_cell(196)
		b.custom_minimum_size.y = 192
		var v := ws._cell_box(b)
		var id_lbl := ws._cell_label(v, st.id, &"TitleLabel")
		var badge: PanelContainer = null
		var num_lbl: Label = null
		var lock_lbl: Label = null
		if open:
			v.add_child(ws._stars_icons(n))
			var m_wrap := CenterContainer.new()
			m_wrap.custom_minimum_size.y = 44
			m_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(m_wrap)
			var m_text := _stage_mission_text(st)
			if st.mission_icon() != "" or m_text != "":
				badge = PanelContainer.new()
				badge.theme_type_variation = &"WoodTray"
				badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				m_wrap.add_child(badge)
				var m := HBoxContainer.new()
				m.alignment = BoxContainer.ALIGNMENT_CENTER
				m.add_theme_constant_override("separation", 6)
				m.mouse_filter = Control.MOUSE_FILTER_IGNORE
				badge.add_child(m)
				if st.mission_icon() != "":
					var ic := ws._icon_row([st.mission_icon()])
					ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
					for c in ic.get_children():
						c.mouse_filter = Control.MOUSE_FILTER_IGNORE
					m.add_child(ic)
				if m_text != "":
					num_lbl = Label.new()
					num_lbl.text = m_text
					num_lbl.theme_type_variation = &"SmallLabel"
					num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
					m.add_child(num_lbl)
			b.pressed.connect(_start_stage.bind(r, i, hard))
		else:
			var lock_ic := TextureRect.new()
			lock_ic.texture = UiIcon.tex("icon_lock")
			lock_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lock_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lock_ic.custom_minimum_size = Vector2(44, 44)
			lock_ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			lock_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(lock_ic)
			lock_lbl = ws._cell_label(v, tr("STAGE_LOCK_PREV"), &"SmallLabel")
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_lbl.custom_minimum_size.x = 160
			b.disabled = true
			b.modulate.a = 0.68
		b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, v.get_combined_minimum_size().y + P.U * 2)
		if hard:
			_style_hard_card(b, open, [id_lbl, num_lbl, lock_lbl], [badge])
			if open:
				_neon(b)
		row.add_child(b)
	Keys.choices(box.get_parent(), row.get_children(), _show_regions)
	ws._screen_close(box)


func _start_stage(r: Region, i: int, hard := false) -> void:
	var go := func() -> void:
		RunConfig.start_story(r, i, hard)
		ws._go(ws.GAME_SCENE)
	var st: Stage = r.stages[i] if i < r.stages.size() else null
	var page := StoryCuts.before_start(ws._records_node(), st.id if st else "", hard)
	if page == "":
		go.call()
		return
	_play_comic(page, go)


func _play_comic(page: String, done: Callable = Callable()) -> ComicPage:
	var s := ComicPage.new()
	s.page = page
	if done.is_valid():
		s.finished.connect(done)
	ws._panel_layer.get_parent().add_child(s)
	return s


func _open_story() -> void:
	var box := ws._screen(tr("ALBUM_TITLE"), func() -> void:
		ws._open = false
		ws._activate(&"codex"), 0)
	var rec := ws._records_node()
	StoryAlbum.build(box, rec)
	ws._screen_close(box)
