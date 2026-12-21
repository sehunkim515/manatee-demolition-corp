class_name WorkshopModes
extends Node

const P := preload("res://scripts/ui/ui_palette.gd")

var ws: Workshop


static func attach(w: Workshop) -> WorkshopModes:
	var m := WorkshopModes.new()
	m.name = "Modes"
	m.ws = w
	w.add_child(m)
	return m


func _paper_screen(cancel: Callable) -> Control:
	ws._open = true
	var layer: Control = ws._panel_layer
	for c in layer.get_children():
		layer.remove_child(c)
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(P.INK, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: ws._close_panel())
	layer.add_child(dim)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	layer.visible = true
	Keys.choices(root, [], cancel)
	return root


func _group(parent: Control, pos: Vector2, sz: Vector2, tilt := 0.0) -> Control:
	var g := Control.new()
	g.position = pos
	g.size = sz
	g.pivot_offset = sz * 0.5
	g.rotation_degrees = tilt
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g)
	return g


func _sheet(parent: Control, look: PaperSheet.Look, pos: Vector2, sz: Vector2, color: Color = Paper.PAPER,
		seed_v := 1, tilt := 0.0) -> PaperSheet:
	var s := PaperSheet.new(look, color, seed_v)
	s.position = pos
	s.size = sz
	s.custom_minimum_size = sz
	s.tilt = tilt
	parent.add_child(s)
	return s


func _vbox(parent: Control, sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(v)
	return v


func _hbox(parent: Control, sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	return h


func _icon(icon: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = ws._icon_tex(icon)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _spacer(parent: Control, h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)


func _draw_on(parent: Control, fn: Callable, rect: Rect2) -> PaperDraw:
	var d := PaperDraw.new(fn, rect)
	parent.add_child(d)
	return d


func _paper_button(parent: Control, text: String, primary: bool, pos: Vector2, sz: Vector2, seed_v: int,
		font_px: int) -> PaperButton:
	var b := PaperButton.new(text, primary, sz, seed_v)
	b.font_px = font_px
	parent.add_child(b)
	b.position = pos
	b.size = sz
	UiUtil.juice_buttons([b])
	return b


func _trf(key: String, args: Array) -> String:
	var t := tr(key)
	return t % args if t.contains("%") else t


func _ignore_mouse(root: Node) -> void:
	for c in root.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE


const MODE_CHALLENGE := RunConfig.Mode.CHALLENGE
const MODES := [[RunConfig.Mode.STORY, "MODE_STORY", true], [RunConfig.Mode.ENDLESS, "MODE_ENDLESS", true],
	[MODE_CHALLENGE, "MODE_CHALLENGE", true],
	[RunConfig.Mode.DAILY, "MODE_DAILY", false], [RunConfig.Mode.CUSTOM, "MODE_CUSTOM", false]]
const MODE_ICONS := {
	RunConfig.Mode.STORY: "mode_story",
	RunConfig.Mode.ENDLESS: "mode_endless",
	RunConfig.Mode.DAILY: "mode_daily",
	RunConfig.Mode.CUSTOM: "mode_custom",
	MODE_CHALLENGE: "mission_fast_boss",
}
const BOARD_POS := Vector2(130, 44)
const BOARD_SIZE := Vector2(1020, 630)
const BIG_SIZE := Vector2(260, 290)
const BIG_X := [70.0, 380.0, 690.0]
const BIG_Y := 84.0
const BIG_TILT := [-1.5, 0.0, 1.2]
const BIG_LOOKS := [PaperSheet.Look.LINED, PaperSheet.Look.GRID, PaperSheet.Look.PLAIN]
const BIG_PINS := [Color("5b7da6"), Color("6aa84f"), Color("8a8f96")]
const SMALL_SIZE := Vector2(400, 96)
const SMALL_X := [90.0, 530.0]
const SMALL_Y := 420.0
const SMALL_TILT := [0.8, -1.0]
const LIFT := 14.0
const LOCKED_GREY := Color("d9cfbb")
const LOCKED_ALPHA := 0.55
const CHALLENGE_UNLOCK := Challenge.UNLOCK

var _mode_i := 1
var _mode_cards: Array = []
var _mode_go_btn: Button


func _show_modes() -> void:
	var root := _paper_screen(ws._close_panel)
	var g := _group(root, BOARD_POS, BOARD_SIZE)
	var cork := _sheet(g, PaperSheet.Look.CORK, Vector2.ZERO, BOARD_SIZE, Paper.CORK, 3)
	cork.mouse_filter = Control.MOUSE_FILTER_STOP
	var title := PaperTape.new(PaperTape.Kind.DUCT, Vector2(240, 50), -3, tr("MODES_BOARD"))
	title.text_size = 26
	g.add_child(title)
	title.position = Vector2(36, -10)
	var close := _paper_button(g, tr("CLOSE") + " ✕", false, Vector2(870, 6), Vector2(120, 46), 51, 18)
	close.pressed.connect(ws._close_panel)
	_mode_cards.clear()
	for i in MODES.size():
		var card := _mode_card(g, i)
		(card.get_meta("sheet") as Control).gui_input.connect(_mode_card_input.bind(i))
		_mode_cards.append(card)
	if not RunConfig.is_mode_open(RunConfig.Mode.ENDLESS):
		_mode_i = 0
	_mode_go_btn = _paper_button(g, tr("NAV_DOOR_BIG"), true, Vector2(400, 540), Vector2(220, 66), 52, 28)
	_mode_go_btn.pressed.connect(func() -> void:
		if _mode_i >= 0 and _mode_i < _mode_cards.size():
			_enter_mode(_mode_cards[_mode_i]))
	var picks := []
	for i in _mode_cards.size():
		picks.append(func() -> void:
			_mode_i = i
			_place_modes(true)
			_enter_mode(_mode_cards[i]))
	Keys.choices(root, picks, ws._close_panel, {"left": _slide_modes.bind(-1),
			"right": _slide_modes.bind(1), "accept": func() -> void: _mode_go_btn.pressed.emit()})
	UiUtil.pop_open(g)
	_place_modes(false)


func _card_open(mode: int) -> bool:
	return RunConfig.is_mode_open(mode)


func _mode_card(g: Control, i: int) -> Control:
	var mode: int = MODES[i][0]
	var big: bool = MODES[i][2]
	var open := _card_open(mode)
	var j := i if big else i - 3
	var sz: Vector2 = BIG_SIZE if big else SMALL_SIZE
	var pos := Vector2(BIG_X[j], BIG_Y) if big else Vector2(SMALL_X[j], SMALL_Y)
	var tilt: float = BIG_TILT[j] if big else SMALL_TILT[j]
	var holder := _group(g, pos, sz)
	holder.set_meta("open", open)
	holder.set_meta("mode", mode)
	holder.set_meta("base_y", pos.y)
	var s: PaperSheet
	if not open:
		s = _locked_sheet(holder, sz, 60 + i, _locked_note(mode), tilt)
	elif big:
		s = _sheet(holder, BIG_LOOKS[j], Vector2.ZERO, sz, Paper.PAPER, 60 + i, tilt)
		s.set_pad(24, 22, 20, 14)
		var v := _vbox(s, 4)
		v.add_child(Paper.label(_trf("MODES_JOB_NO", [i + 1]), 14, Color(Paper.INK, 0.55), true))
		var ph := PaperSheet.new(PaperSheet.Look.PLAIN, Paper.WHITE_PAPER, 70 + i)
		ph.custom_minimum_size = Vector2(130, 120)
		ph.tilt = [2.0, -2.0, 1.5][j]
		ph.set_pad(10, 10, 10, 10)
		var pc := CenterContainer.new()
		v.add_child(pc)
		pc.add_child(ph)
		ph.add_child(_icon(MODE_ICONS.get(mode, ""), 96))
		_spacer(v, 22)
		v.add_child(Paper.label(tr(MODES[i][1]), 40, Paper.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(Paper.label(_mode_record(mode), 20, Paper.INK, false, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		s = _sheet(holder, PaperSheet.Look.LINED, Vector2.ZERO, sz, Paper.PAPER, 60 + i, tilt)
		s.line_gap = 30
		var daily := mode == RunConfig.Mode.DAILY
		s.set_pad(50, 22 if not daily else 12, 16, 6)
		var h := _hbox(s, 14)
		h.add_child(_icon(MODE_ICONS.get(mode, ""), 66))
		var v := _vbox(h, 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(Paper.label(tr(MODES[i][1]), 28 if not daily else 24, Paper.INK, true))
		if daily:
			_daily_rules_row(v, Daily.rules(Daily.today()))
		var note := _mode_record(mode) if mode != RunConfig.Mode.CUSTOM else tr("MODE_CUSTOM_NOTE")
		v.add_child(Paper.label(note, 16 if not daily else 14, Color(Paper.INK, 0.7)))
	var pin_at := Vector2(sz.x * 0.5, 12) if big else Vector2(16, 14)
	var pin_col: Color = BIG_PINS[j] if big else Color("8a8f96")
	var pr := Rect2(-20, -20, sz.x + 40, sz.y + 40)
	_draw_on(holder, func(ci): Paper.pin(ci, pin_at + Vector2(20, 20), pin_col, 9.0 if big else 7.0), pr)
	_ignore_mouse(s)
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	holder.set_meta("sheet", s)
	return holder


func _locked_note(mode: int) -> String:
	if mode == MODE_CHALLENGE:
		return tr("MODE_CHALLENGE_JOB")
	return _trf("MODE_JOB_AT", [RunConfig.unlock_stage(mode)])


func _locked_sheet(parent: Control, sz: Vector2, seed_v: int, note: String, tilt: float) -> PaperSheet:
	var s := _sheet(parent, PaperSheet.Look.PLAIN, Vector2.ZERO, sz, LOCKED_GREY, seed_v, tilt)
	s.set_pad(16, 12, 16, 12)
	var big := sz.y > 150
	var c := CenterContainer.new()
	s.add_child(c)
	var box: BoxContainer = _vbox(c, 2) if big else _hbox(c, 16)
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(110, 96) if big else Vector2(70, 60)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(mark)
	var ms := mark.custom_minimum_size
	mark.add_child(PaperDraw.new(func(ci): Paper.pencil_unknown(ci, Rect2(Vector2.ZERO, ms), seed_v),
		Rect2(Vector2.ZERO, ms)))
	var words := _vbox(box, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var al := HORIZONTAL_ALIGNMENT_CENTER if big else HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(Paper.label("???", 40 if big else 28, Color(Paper.INK, 0.7), true, al))
	var l := Paper.label(note, 17, Color(Paper.INK, 0.75), true, al)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(minf(sz.x - 40, 220) if big else sz.x - 140, 0)
	words.add_child(l)
	_draw_on(parent, func(ci):
		ci.draw_rect(Rect2(Vector2(sz.x * 0.5 - 40, 4), Vector2(80, 16)), Color(1, 1, 1, 0.25)),
		Rect2(Vector2.ZERO, sz))
	return s


func _daily_rules_row(v: VBoxContainer, r: Dictionary) -> void:
	var row := _hbox(v, 5)
	var w: Dictionary = r.get("weapon", {})
	var recipe := Recipes.get_recipe(str(w.get("recipe", "")))
	if not recipe.is_empty():
		row.add_child(_icon(recipe.icon, 24))
		row.add_child(Paper.label("Lv%d" % int(w.get("level", 1)), 14, Paper.INK, true))
	var vi := Daily.variant_icon(r)
	if vi != "":
		row.add_child(_icon(vi, 24))
		if Daily.variant_number(r) != "":
			row.add_child(Paper.label(Daily.variant_number(r), 14, Paper.INK, true))
	var reg := RunConfig.load_region(int(r.get("region", 1)))
	if reg:
		row.add_child(Paper.label(tr(reg.display_name), 14, Color(Paper.INK, 0.8), true))


func _mode_record(mode: int) -> String:
	var rec := ws._records_node()
	match mode:
		RunConfig.Mode.STORY:
			return "★ %d / %d" % [RunConfig.total_stars(), RunConfig.max_stars()]
		RunConfig.Mode.ENDLESS:
			if rec == null or rec.endless_best.is_empty():
				return "-"
			var t := int(rec.endless_best.get("time", 0.0))
			return tr("RESULT_ENDLESS_BEST") % [t / 60, t % 60]
		RunConfig.Mode.CHALLENGE:
			return "★ %d / %d" % [Challenge.top_cleared(), Challenge.LEVELS]
		RunConfig.Mode.DAILY:
			var today := Daily.today()
			var best: int = rec.daily_best(today) if rec else -1
			return tr("DAILY_NOTE_S") % [Daily.short_date(today), "%d" % best if best >= 0 else "-",
				rec.daily_streak(today) if rec else 0]
	return ""


func _slide_modes(step: int) -> void:
	_mode_i = clampi(_mode_i + step, 0, MODES.size() - 1)
	_place_modes(true)


func _place_modes(animate: bool) -> void:
	for i in _mode_cards.size():
		var card: Control = _mode_cards[i]
		if not is_instance_valid(card):
			continue
		var picked := i == _mode_i
		var s: PaperSheet = card.get_meta("sheet")
		s.under_offset = Vector2(12, 14) if picked else Vector2(6, 7)
		s.under_color = Color(0.1, 0.07, 0.04, 0.45) if picked else Paper.UNDER
		s.queue_redraw()
		var y: float = float(card.get_meta("base_y")) - (LIFT if picked else 0.0)
		if animate:
			card.create_tween().tween_property(card, "position:y", y, 0.18).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
		else:
			card.position.y = y
	if _mode_go_btn and _mode_i >= 0 and _mode_i < _mode_cards.size():
		var ok := bool(_mode_cards[_mode_i].get_meta("open"))
		_mode_go_btn.disabled = not ok
		_mode_go_btn.modulate.a = 1.0 if ok else 0.5


func _mode_card_input(e: InputEvent, i: int) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		if i != _mode_i:
			_mode_i = i
			_place_modes(true)
		else:
			_enter_mode(_mode_cards[i])


func _enter_mode(card: Control) -> void:
	if not card.get_meta("open"):
		ws._shake(card)
		return
	match int(card.get_meta("mode")):
		RunConfig.Mode.STORY:
			ws._show_regions()
		RunConfig.Mode.ENDLESS:
			_show_endless()
		RunConfig.Mode.DAILY:
			RunConfig.start_daily(Daily.rules(Daily.today()))
			ws._go(ws.GAME_SCENE)
		RunConfig.Mode.CUSTOM:
			_show_custom()
		RunConfig.Mode.CHALLENGE:
			_show_challenge()


static var challenge_pick := 1

const LV_FILMS := [Color("bfe3c8"), Color("bcd8ef"), Color("f3c9b0"), Color("d8c9ec"), Color("1b1816")]
const LV_BAND_5 := Color("e8cfc9")

var _ch_root: Control
var _ch_book: Control


func _show_challenge() -> void:
	if not Challenge.is_open(challenge_pick):
		challenge_pick = Challenge.top_open()
	_ch_root = _paper_screen(_show_modes)
	_build_challenge()
	UiUtil.pop_open(_ch_book)
	var picks := []
	for lv in range(1, Challenge.LEVELS + 1):
		picks.append(_pick_level.bind(lv))
	Keys.choices(_ch_root, picks, _show_modes, {"left": func() -> void: _pick_level(challenge_pick - 1),
		"right": func() -> void: _pick_level(challenge_pick + 1), "accept": _start_challenge})


func _pick_level(lv: int) -> void:
	if lv == challenge_pick or not Challenge.is_open(lv):
		return
	challenge_pick = lv
	_build_challenge()


func _start_challenge() -> void:
	if Challenge.is_open(challenge_pick):
		RunConfig.start_challenge(challenge_pick)
		ws._go(ws.GAME_SCENE)


func _tab_levels() -> int:
	var n := 1
	for lv in range(1, Challenge.LEVELS + 1):
		if Challenge.is_open(lv):
			n = lv
	return n


func _build_challenge() -> void:
	if _ch_book and is_instance_valid(_ch_book):
		_ch_root.remove_child(_ch_book)
		_ch_book.queue_free()
	var lv := challenge_pick
	var tall := lv >= 4
	var g := _group(_ch_root, Vector2(170, 4 if tall else 64), Vector2(940, 720 if tall else 600), 0.8)
	_ch_book = g
	var page := _sheet(g, PaperSheet.Look.GRID, Vector2(0, 70), Vector2(940, 636 if tall else 450), Paper.PAPER, 33)
	page.set_pad(70, 30, 40, 24)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	for i in _tab_levels():
		if i != lv - 1:
			_level_tab(g, i, false)
	_level_tab(g, lv - 1, true)
	var rings := 14 if tall else 10
	_draw_on(g, func(ci):
		for k in rings:
			var y := 100.0 + k * 40.0
			ci.draw_circle(Vector2(26, y), 6.0, Color(0.15, 0.2, 0.25, 0.85))
			ci.draw_arc(Vector2(20, y - 2), 13.0, PI * 0.6, PI * 1.6, 10, Color("8d9399"), 4.0, true)
			ci.draw_arc(Vector2(20, y - 2), 13.0, PI * 0.6, PI * 1.6, 10, Paper.INK, 1.0, true),
		Rect2(0, 0, 940, 720))
	var cols := _hbox(page, 30)
	var left := _vbox(cols, 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := _hbox(left, 12)
	head.add_child(Paper.label(tr("CHALLENGE_LEVEL") % lv, 44, Paper.INK, true))
	var region := tr("CHALLENGE_REGION_ROTATE")
	if not Challenge.has(lv, "rotation"):
		var r := RunConfig.load_region(Challenge.region_at(lv, 0.0))
		if r:
			region = tr(r.hard.display_name if r.hard else r.display_name)
	head.add_child(Paper.label(region, 20, Color(Paper.INK, 0.7), true))
	_spacer(left, 4)
	for band_lv in range(1, lv + 1):
		var fc: Color = LV_FILMS[band_lv - 1] if band_lv < 5 else LV_BAND_5
		var strip := PaperSheet.new(PaperSheet.Look.PLAIN, fc.lerp(Paper.PAPER, 0.35), 100 + band_lv)
		strip.under = false
		strip.ink_edge = false
		strip.set_pad(12, 6, 12, 6)
		left.add_child(strip)
		var sv := _vbox(strip, 2)
		sv.add_child(Paper.label(tr("CHALLENGE_BASE") if band_lv == 1 else _trf("CHALLENGE_FROM", [band_lv]), 14,
			Color(Paper.INK, 0.6), true))
		var rows := []
		if band_lv == 1:
			rows.append("CHALLENGE_LENGTH")
			if not Challenge.has(lv, "boss_hp"):
				rows.append("CHALLENGE_BOSS_HP_BASE")
		for id in Challenge.new_rules(band_lv):
			rows.append("CHALLENGE_RULE_" + str(id).to_upper())
		for k in rows:
			var fresh: bool = lv > 1 and band_lv == lv and str(k).begins_with("CHALLENGE_RULE_")
			_check_row(sv, tr(k), fresh)
	var right := _vbox(cols, 10)
	right.custom_minimum_size = Vector2(250, 0)
	var note := PaperSheet.new(PaperSheet.Look.POSTIT, Paper.WHITE_PAPER, 34)
	note.tilt = 2.0
	note.custom_minimum_size = Vector2(230, 170)
	note.set_pad(20, 30, 20, 14)
	right.add_child(note)
	var bv := _vbox(note, 0)
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	var open := Challenge.is_open(lv)
	if not open:
		var why := Paper.label(tr("MODE_CHALLENGE_JOB"), 18, Color(Paper.INK, 0.75), true,
			HORIZONTAL_ALIGNMENT_CENTER)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size.x = 190
		bv.add_child(why)
	else:
		var bt := int(Challenge.best_time(lv))
		bv.add_child(Paper.label(tr("CHALLENGE_BEST"), 18, Color(Paper.INK, 0.6), true, HORIZONTAL_ALIGNMENT_CENTER))
		bv.add_child(Paper.label("%d:%02d" % [bt / 60, bt % 60] if bt > 0 else "--:--", 52, Paper.BLUE_INK, true,
			HORIZONTAL_ALIGNMENT_CENTER))
		var length := int(Challenge.LENGTH)
		bv.add_child(Paper.label("/ %d:%02d" % [length / 60, length % 60], 16, Color(Paper.INK, 0.6), false,
			HORIZONTAL_ALIGNMENT_CENTER))
		if Challenge.cleared(lv):
			bv.add_child(Paper.label("★ " + tr("CHALLENGE_CLEARED"), 18, Paper.BLUE_INK, true,
				HORIZONTAL_ALIGNMENT_CENTER))
	_spacer(right, 30)
	var go := PaperButton.new(tr("NAV_DOOR_BIG"), true, Vector2(230, 70), 64)
	go.font_px = 28
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.disabled = not open
	go.modulate.a = 1.0 if open else 0.5
	go.pressed.connect(_start_challenge)
	right.add_child(go)
	UiUtil.juice_buttons([go])
	_spacer(right, 6)
	var shop := Paper.label(tr("CHALLENGE_SHOP_ON"), 15, Color(Paper.INK, 0.65), false, HORIZONTAL_ALIGNMENT_CENTER)
	shop.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop.custom_minimum_size.x = 240
	right.add_child(shop)
	var close := _paper_button(g, tr("CLOSE") + " ✕", false, Vector2(830, 30), Vector2(100, 36), 65, 16)
	close.quiet = true
	close.pressed.connect(_show_modes)


func _check_row(v: VBoxContainer, text: String, is_new: bool) -> void:
	var h := _hbox(v, 10)
	var box := Control.new()
	box.custom_minimum_size = Vector2(22, 26)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(PaperDraw.new(func(ci):
		ci.draw_rect(Rect2(1, 4, 18, 18), Paper.INK, false, 2.0)
		ci.draw_polyline(PackedVector2Array([Vector2(4, 12), Vector2(9, 19), Vector2(20, 1)]), Paper.BLUE_INK, 3.0,
			true), Rect2(0, 0, 22, 26)))
	h.add_child(box)
	h.add_child(Paper.label(text, 19, Paper.INK, is_new))
	if is_new:
		var s := PaperSheet.new(PaperSheet.Look.PLAIN, Paper.GAIN, 7)
		s.under = false
		s.set_pad(8, 0, 8, 0)
		s.add_child(Paper.label(tr("CHALLENGE_NEW_BADGE"), 14, Paper.INK, true))
		h.add_child(s)


func _level_tab(g: Control, i: int, picked: bool) -> void:
	var sz := Vector2(144, 50) if picked else Vector2(128, 44)
	var lb := PaperLabel.new(tr("CHALLENGE_LEVEL") % (i + 1), sz, LV_FILMS[i])
	lb.inverted = i == 4
	lb.lifted = picked
	lb.font_px = 26 if picked else 22
	lb.rotation_degrees = [-1.2, 0.8, -0.6, 1.0, 0.4][i]
	lb.mouse_filter = Control.MOUSE_FILTER_STOP
	lb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var lv := i + 1
	lb.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			_pick_level(lv))
	g.add_child(lb)
	lb.position = Vector2(84 + i * 142 - (8 if picked else 0), 44 if picked else 48)


static var endless_pick := [1, false]


func _show_endless() -> void:
	var box := ws._screen("MODE_ENDLESS", _show_modes, 680)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", P.U * 2)
	grid.add_theme_constant_override("v_separation", P.U * 2)
	box.add_child(grid)
	var regs := RunConfig.regions()
	var cells: Array = []
	var is_open := func(r: Region, hard: bool) -> bool:
		return RunConfig.is_hard_open(r) if hard else RunConfig.is_region_open(r)
	var pick_ok := false
	for r in regs:
		if r.id == int(endless_pick[0]) and is_open.call(r, bool(endless_pick[1])):
			pick_ok = true
	if not pick_ok:
		endless_pick = [1, false]
	var refresh := func() -> void:
		for cell in cells:
			var on: bool = cell[1] == int(endless_pick[0]) and cell[2] == bool(endless_pick[1])
			(cell[0] as Button).theme_type_variation = &"TabActiveButton" if on else &"Button"
	for hard in [false, true]:
		for r: Region in regs:
			var ok: bool = is_open.call(r, hard)
			var b: Button = ws._story_cell(180)
			b.custom_minimum_size.y = 164
			var c: VBoxContainer = ws._cell_box(b)
			var slot: Control = ws._codex_slot(84, null)
			slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(slot)
			if ok:
				ws._region_thumb(slot, r)
				if hard:
					slot.modulate = Color(1.0, 0.62, 0.58)
			var title: String = (r.hard.display_name if r.hard else "") if hard else r.display_name
			var lbl: Label = ws._cell_label(c, title if ok else "???", &"PanelLabel")
			if ok and hard:
				lbl.add_theme_color_override("font_color", P.RED)
			cells.append([b, r.id, hard])
			if ok:
				var rid := r.id
				b.pressed.connect(func() -> void:
					endless_pick = [rid, hard]
					refresh.call())
			else:
				b.disabled = true
				b.modulate.a = LOCKED_ALPHA
			grid.add_child(b)
	refresh.call()
	var go := Button.new()
	go.text = "NAV_DOOR"
	go.theme_type_variation = &"GoButton"
	go.icon = ws._icon_tex("pipe_pistol")
	go.expand_icon = false
	go.add_theme_constant_override("icon_max_width", 32)
	go.custom_minimum_size = Vector2(200, 48)
	go.focus_mode = Control.FOCUS_NONE
	go.pressed.connect(func() -> void:
		RunConfig.start_endless(RunConfig.load_region(int(endless_pick[0])), bool(endless_pick[1]))
		ws._go(ws.GAME_SCENE))
	Keys.choices(box.get_parent(), [], _show_modes, {"accept": func() -> void: go.pressed.emit()})
	ws._screen_close(box, go)


const CUSTOM_TABS := ["CUSTOM_WEAPONS", "CUSTOM_MATERIALS", "CODEX_ENEMIES", "CUSTOM_REGIONS"]

var _cs := {}
var _custom_go: Button
var _custom_warn: Label


func _show_custom(tab: int = 0) -> void:
	_cs = Sandbox.settings()
	var box := ws._screen("MODE_CUSTOM", _show_modes, 920)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", P.U)
	box.add_child(tabs)
	var scroll := ws._framed_scroll_container(box, Vector2(880, 336))
	var tab_btns: Array[Button] = []
	for i in CUSTOM_TABS.size():
		var b := Button.new()
		b.text = CUSTOM_TABS[i]
		b.custom_minimum_size = Vector2(140, 46)
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = &"TabActiveButton" if i == tab else &"Button"
		b.pressed.connect(func() -> void:
			for ti in tab_btns.size():
				tab_btns[ti].theme_type_variation = &"TabActiveButton" if ti == i else &"Button"
			_fill_custom(scroll, i))
		tabs.add_child(b)
		tab_btns.append(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", P.U + 4)
	row.add_child(_cycle_button(Sandbox.START_TIMES, "start",
		func(t): return "%d:%02d" % [int(t) / 60, int(t) % 60]))
	var god := Button.new()
	god.text = "CUSTOM_GOD"
	god.toggle_mode = true
	god.button_pressed = bool(_cs.get("god", false))
	god.theme_type_variation = &"TabActiveButton" if god.button_pressed else &"Button"
	god.custom_minimum_size = Vector2(130, 48)
	god.focus_mode = Control.FOCUS_NONE
	god.toggled.connect(func(on: bool) -> void:
		_cs.god = on
		god.theme_type_variation = &"TabActiveButton" if on else &"Button")
	row.add_child(god)
	row.add_child(_cycle_button(Sandbox.SPEEDS, "speed", func(v): return "×%s" % str(v)))
	var pad := Control.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pad)
	_custom_warn = Label.new()
	_custom_warn.text = "CUSTOM_NEED_ENEMY"
	_custom_warn.theme_type_variation = &"SmallLabel"
	_custom_warn.add_theme_color_override("font_color", P.RED)
	_custom_warn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_custom_warn.visible = false
	row.add_child(_custom_warn)
	_custom_go = Button.new()
	_custom_go.text = "NAV_DOOR"
	_custom_go.theme_type_variation = &"GoButton"
	_custom_go.icon = ws._icon_tex("pipe_pistol")
	_custom_go.expand_icon = false
	_custom_go.add_theme_constant_override("icon_max_width", 32)
	_custom_go.custom_minimum_size = Vector2(170, 48)
	_custom_go.focus_mode = Control.FOCUS_NONE
	_custom_go.pressed.connect(func() -> void:
		RunConfig.start_custom(_cs)
		ws._go(ws.GAME_SCENE))
	row.add_child(_custom_go)
	box.add_child(row)
	_fill_custom(scroll, tab)
	_sync_custom_go()
	ws._screen_close(box)


func _sync_custom_go() -> void:
	var no_enemy := (_cs.get("enemies", []) as Array).is_empty()
	if _custom_go and is_instance_valid(_custom_go):
		_custom_go.disabled = no_enemy
	if _custom_warn and is_instance_valid(_custom_warn):
		_custom_warn.visible = no_enemy


func _cycle_button(values: Array, key: String, fmt: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(110, 48)
	b.focus_mode = Control.FOCUS_NONE
	var i := maxi(values.find(_cs.get(key, values[0])), 0)
	b.text = fmt.call(values[i])
	b.pressed.connect(func() -> void:
		var j := (maxi(values.find(_cs.get(key, values[0])), 0) + 1) % values.size()
		_cs[key] = values[j]
		b.text = fmt.call(values[j]))
	return b


func _fill_custom(scroll: ScrollContainer, tab: int) -> void:
	for c in scroll.get_children():
		scroll.remove_child(c)
		c.queue_free()
	scroll.scroll_vertical = 0
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(side, 10)
	scroll.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", P.U)
	pad.add_child(v)
	match tab:
		0: _custom_weapons(v, scroll)
		1: _custom_materials(v)
		2: _custom_enemies(v)
		_: _custom_regions(v)
	ws._juice_buttons_in(v)
	_sync_custom_go()


func _custom_weapon(id: String) -> Dictionary:
	for w in _cs.weapons:
		if w.recipe == id:
			return w
	return {}


func _custom_weapons(v: VBoxContainer, scroll: ScrollContainer) -> void:
	var count := ws._codex_count_label(v)
	count.text = "%d / %d" % [_cs.weapons.size(), Sandbox.max_weapons()]
	for r in Recipes.RECIPES:
		var found := Sandbox.recipe_found(r.id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", P.U * 2)
		v.add_child(row)
		row.add_child(ws._codex_slot(48, ws._icon_tex(r.icon) if found else null))
		var name_lbl := Label.new()
		name_lbl.text = r.name if found else "???"
		name_lbl.theme_type_variation = &"PanelLabel"
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_lbl)
		if not found:
			continue
		var ctrl := HBoxContainer.new()
		ctrl.add_theme_constant_override("separation", P.U)
		ctrl.custom_minimum_size.x = 310
		row.add_child(ctrl)
		var w := _custom_weapon(r.id)
		var on := ws._small_button("✓", 64)
		on.toggle_mode = true
		on.button_pressed = not w.is_empty()
		on.pressed.connect(func() -> void:
			if _custom_weapon(r.id).is_empty():
				if _cs.weapons.size() >= Sandbox.max_weapons():
					on.set_pressed_no_signal(false)
					ws._shake(on)
					return
				_cs.weapons.append({"recipe": r.id, "level": 1})
			else:
				_cs.weapons.erase(_custom_weapon(r.id))
			_fill_custom(scroll, 0))
		ctrl.add_child(on)
		if w.is_empty():
			continue
		var lv := ws._small_button("Lv%d" % int(w.level), 80)
		lv.pressed.connect(func() -> void:
			w.level = int(w.level) % ItemCatalog.MAX_LEVEL + 1
			lv.text = "Lv%d" % int(w.level))
		ctrl.add_child(lv)


func _custom_materials(v: VBoxContainer) -> void:
	for id in Crafting.bag_ids():
		var found: bool = Sandbox.material_found(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", P.U * 2)
		v.add_child(row)
		row.add_child(ws._codex_slot(48, ws._icon_tex(Crafting.icon_of(id)) if found else null))
		var name_lbl := Label.new()
		name_lbl.text = Crafting.display_name(id) if found else "???"
		name_lbl.theme_type_variation = &"PanelLabel"
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_lbl)
		if not found:
			continue
		var minus := ws._small_button("−")
		var n := Label.new()
		n.text = "%d" % int(_cs.materials.get(id, 0))
		n.theme_type_variation = &"HeaderLabel"
		n.custom_minimum_size = Vector2(48, 0)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var plus := ws._small_button("+")
		var step := func(d: int) -> void:
			_cs.materials[id] = clampi(int(_cs.materials.get(id, 0)) + d, 0, Sandbox.MAX_MATERIAL)
			n.text = "%d" % int(_cs.materials[id])
		minus.pressed.connect(step.bind(-1))
		plus.pressed.connect(step.bind(1))
		row.add_child(minus)
		row.add_child(n)
		row.add_child(plus)


func _style_custom_toggle(b: Button, included: bool, unlocked: bool) -> void:
	if not unlocked:
		b.modulate = Color(1.0, 1.0, 1.0, 0.35)
		return
	b.modulate = Color.WHITE if included else Color(0.86, 0.84, 0.80, 0.45)
	if included:
		b.remove_theme_stylebox_override("normal")
		b.remove_theme_stylebox_override("hover")
		b.remove_theme_color_override("font_color")
		b.remove_theme_color_override("font_hover_color")
	else:
		var dim_sb := StyleBoxFlat.new()
		dim_sb.bg_color = Color(0.76, 0.72, 0.64, 0.65)
		dim_sb.border_color = Color(0.45, 0.40, 0.34, 0.55)
		dim_sb.set_border_width_all(2)
		dim_sb.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", dim_sb)
		b.add_theme_stylebox_override("hover", dim_sb)
		b.add_theme_color_override("font_color", Color(0.35, 0.31, 0.27, 0.85))
		b.add_theme_color_override("font_hover_color", Color(0.35, 0.31, 0.27, 0.95))


func _custom_enemies(v: VBoxContainer) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", P.U)
	v.add_child(bar)
	var count := Label.new()
	count.theme_type_variation = &"DimLabel"
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(count)
	var add_all := ws._small_button("CUSTOM_ADD_ALL", 116)
	var clr_all := ws._small_button("CUSTOM_CLEAR_ALL", 116)
	bar.add_child(add_all)
	bar.add_child(clr_all)

	var elite_list := Elite.entries()
	var types := RunConfig.enemy_types() + elite_list
	var normal_list := types.filter(func(e): return not RunConfig.is_boss_kind(e[1]) and not Elite.is_id(e[0]))
	var boss_list := types.filter(func(e): return RunConfig.is_boss_kind(e[1]))
	var btns := []
	var update_count := func() -> void:
		count.text = "%d / %d" % [_cs.enemies.size(), types.size()]
		_sync_custom_go()

	for group in [["CUSTOM_CAT_NORMAL", normal_list], ["CUSTOM_CAT_ELITE", elite_list], ["CUSTOM_CAT_BOSS", boss_list]]:
		var list: Array = group[1]
		if list.is_empty():
			continue
		var hdr := Label.new()
		hdr.text = group[0]
		hdr.theme_type_variation = &"PanelLabel"
		v.add_child(hdr)
		var grid := ws._codex_grid(v, 4)
		for e in list:
			var id: String = e[0]
			var ok := Sandbox.enemy_found(id)
			var b := Button.new()
			b.custom_minimum_size = Vector2(194, 52)
			b.focus_mode = Control.FOCUS_NONE
			b.text = (Elite.display_name(e[1]) if Elite.is_id(id) else tr(e[1].display_name)) if ok else "???"
			b.disabled = not ok
			_style_custom_toggle(b, ok and _cs.enemies.has(id), ok)
			if ok:
				btns.append([id, b])
				b.pressed.connect(func() -> void:
					if _cs.enemies.has(id):
						_cs.enemies.erase(id)
					else:
						_cs.enemies.append(id)
					_style_custom_toggle(b, _cs.enemies.has(id), true)
					update_count.call())
			grid.add_child(b)

	add_all.pressed.connect(func() -> void:
		for pair in btns:
			var eid: String = pair[0]
			if not _cs.enemies.has(eid):
				_cs.enemies.append(eid)
			_style_custom_toggle(pair[1], true, true)
		update_count.call())
	clr_all.pressed.connect(func() -> void:
		_cs.enemies.clear()
		for pair in btns:
			_style_custom_toggle(pair[1], false, true)
		update_count.call())
	update_count.call()


func _custom_regions(v: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", P.U * 2)
	v.add_child(row)
	var btns: Array[Button] = []
	var regs := RunConfig.regions()
	for i in regs.size():
		var r: Region = regs[i]
		var ok := Sandbox.region_found(r)
		var b := ws._story_cell(150)
		b.custom_minimum_size.y = 160
		b.theme_type_variation = &"TabActiveButton" if (ok and int(_cs.region) == r.id) else &"Button"
		var c := ws._cell_box(b)
		var slot := ws._codex_slot(84, null)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(slot)
		if ok:
			ws._region_thumb(slot, r)
		ws._cell_label(c, r.display_name if ok else "???", &"PanelLabel")
		btns.append(b)
		if ok:
			var reg_id := r.id
			b.pressed.connect(func() -> void:
				_cs.region = reg_id
				for bi in btns.size():
					btns[bi].theme_type_variation = &"TabActiveButton" if regs[bi].id == reg_id else &"Button")
		else:
			b.disabled = true
			b.modulate.a = LOCKED_ALPHA
		row.add_child(b)
