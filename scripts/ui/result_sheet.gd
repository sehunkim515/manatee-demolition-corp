extends Control

const LEFT_W := 400.0
const CHEQUE_W := 260.0
const CARD_W := 300.0
const GAP := 30.0

var again: PaperButton
var to_shop: PaperButton = null
var to_title: PaperButton = null
var invoice: PaperSheet
var card: PaperSheet
var _inv_g: Control
var _card_g: Control
var _head: Label
var _cheque: PaperSheet = null
var _cheque_tape: PaperTape = null
var _placed := false


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func build(d: Dictionary, weapons: Array, stars: Control, workshop: bool, title: bool) -> void:
	_inv_g = _group(-0.6)
	invoice = PaperSheet.new(PaperSheet.Look.GRID, Paper.PAPER, 16)
	invoice.set_pad(36, 64, 36, 24)
	invoice.custom_minimum_size = Vector2(780, 0)
	_inv_g.add_child(invoice)
	var v := _vbox(invoice, 18)
	var cols := _hbox(v, 24)
	var left := _vbox(cols, 0)
	left.custom_minimum_size = Vector2(LEFT_W, 0)
	if d.has:
		_ledger_row(left, [tr("RESULT_COL_ITEM"), tr("RESULT_COL_QTY"), tr("RESULT_COL_SCORE")], "", 15,
			Color(Paper.INK, 0.55), true, 1)
		for r in d.rows:
			_ledger_row(left, [r[1], r[2], r[3]], r[0], 20, Paper.INK, false, 1)
		_spacer(left, 6)
		var tot := _ledger_row(left, [tr("RESULT_ROW_TOTAL"), "", ""], "", 24, Paper.INK, true, 2)
		_count_up(tot, int(d.total), "RESULT_SCORE")
		if str(d.conv) != "":
			var cv := Paper.label(d.conv, 14, Color(Paper.INK, 0.7))
			cv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.custom_minimum_size = Vector2(LEFT_W, 0)
			left.add_child(cv)
		_cheque_box(cols, d)
	elif str(d.extra) != "":
		var ex := Paper.label(d.extra, 18, Paper.INK, true)
		ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ex.custom_minimum_size = Vector2(LEFT_W, 0)
		left.add_child(ex)
	if stars:
		if stars.get_parent():
			stars.get_parent().remove_child(stars)
		_spacer(left, 8)
		left.add_child(stars)
	var foot := _hbox(v, 30)
	if title:
		to_title = _button(foot, tr("PAUSE_TITLE_SCREEN"), false, Vector2(110, 48), 45, 18)
		to_title.quiet = true
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = MOUSE_FILTER_IGNORE
	foot.add_child(fill)
	again = _button(foot, tr("RESULT_AGAIN"), not workshop, Vector2(170, 56), 44, 20)
	if workshop:
		to_shop = _button(foot, tr("RESULT_WORKSHOP"), true, Vector2(230, 70), 43, 28)
	_spacer(foot, 0)
	var ttl := str(d.title)
	var tw := Paper.FONT_B.get_string_size(ttl, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var tape := PaperTape.new(PaperTape.Kind.DUCT, Vector2(maxf(300.0, tw + 90.0), 50), -2, ttl)
	tape.text_size = 26
	tape.position = Vector2(30, -18)
	_inv_g.add_child(tape)
	_head = Paper.label(d.header, 16, Color(Paper.INK, 0.7), true, HORIZONTAL_ALIGNMENT_RIGHT)
	_head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_head.clip_text = true
	_inv_g.add_child(_head)
	if _cheque:
		_cheque_tape = PaperTape.new(PaperTape.Kind.MASKING, Vector2(110, 30), -3)
		_inv_g.add_child(_cheque_tape)
	_weapon_card(weapons)
	invoice.resized.connect(_queue_place)
	card.resized.connect(_queue_place)
	_queue_place()


func _cheque_box(cols: HBoxContainer, d: Dictionary) -> void:
	_cheque = PaperSheet.new(PaperSheet.Look.PLAIN, Paper.GAIN, 17)
	_cheque.custom_minimum_size = Vector2(CHEQUE_W, 210)
	_cheque.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_cheque.tilt = 1.5
	_cheque.set_pad(18, 30, 18, 18)
	cols.add_child(_cheque)
	var inner := CHEQUE_W - 36.0
	var cv := _vbox(_cheque, 2)
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_child(Paper.label(tr("RESULT_GOT"), 22, Paper.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	var ih := _hbox(cv, 4)
	ih.alignment = BoxContainer.ALIGNMENT_CENTER
	ih.add_child(_icon("seaweed", 80))
	var final_t := tr("RESULT_PLUS") % thousands(int(d.seaweed))
	var px := 60
	while px > 30 and Paper.FONT_B.get_string_size(final_t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > inner - 86.0:
		px -= 2
	var got := Paper.label("", px, Paper.INK, true)
	ih.add_child(got)
	_count_up(got, int(d.seaweed), "RESULT_PLUS")
	if d.first:
		cv.add_child(Paper.label(tr("RESULT_FIRST_BONUS"), 18, Paper.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	_dashes(cv, inner)
	if str(d.extra) != "":
		var ex := Paper.label(d.extra, 16, Paper.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
		ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ex.custom_minimum_size = Vector2(inner, 0)
		cv.add_child(ex)
	cv.add_child(Paper.label(tr("RESULT_SEAWEED_HAVE") % thousands(int(d.owned)), 16, Color(Paper.INK, 0.7),
		false, HORIZONTAL_ALIGNMENT_CENTER))


func _weapon_card(weapons: Array) -> void:
	_card_g = _group(1.5)
	card = PaperSheet.new(PaperSheet.Look.LINED, Paper.PAPER, 18)
	card.custom_minimum_size = Vector2(CARD_W, 240)
	card.line_gap = 52
	card.margin_line = false
	card.set_pad(22, 26, 22, 16)
	_card_g.add_child(card)
	var wv := _vbox(card, 14)
	wv.add_child(Paper.label(tr("RESULT_WEAPONS"), 24, Paper.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	var first := true
	for r in weapons:
		var h := _hbox(wv, 8)
		h.add_child(_icon(r[0], 44 if first else 34))
		var n := Paper.label(r[1], 18)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		h.add_child(n)
		h.add_child(Paper.label(thousands(int(r[2])), 26 if first else 20, Paper.INK, true))
		if first:
			h.add_child(Paper.label("★", 22, Paper.STAMP_INK, true))
		first = false
	var pin := PaperDraw.new(func(ci: CanvasItem): Paper.pin(ci, Vector2(card.size.x * 0.5, 8), Color("5b7da6")),
		Rect2(0, 0, CARD_W, 40))
	_card_g.add_child(pin)


func _queue_place() -> void:
	_place.call_deferred()


func _place() -> void:
	if not is_inside_tree() or invoice == null:
		return
	var vs := size if size.x > 0.0 else get_viewport_rect().size
	var iw := invoice.size
	var cw := card.size
	_inv_g.size = iw
	_inv_g.pivot_offset = iw * 0.5
	_card_g.size = cw
	_card_g.pivot_offset = cw * 0.5
	var x0 := roundf((vs.x - (iw.x + GAP + cw.x)) * 0.5)
	var iy := roundf(maxf(24.0, (vs.y - iw.y) * 0.5 + 6.0))
	_inv_g.position = Vector2(x0, iy)
	_card_g.position = Vector2(x0 + iw.x + GAP, clampf(iy + 30.0, 12.0, maxf(12.0, vs.y - cw.y - 12.0)))
	_head.position = Vector2(LEFT_W + 20.0, 18)
	_head.size = Vector2(iw.x - 30.0 - _head.position.x, 24)
	if _cheque and _cheque_tape:
		var xf := _inv_g.get_global_transform().affine_inverse() * _cheque.get_global_transform()
		_cheque_tape.position = xf * Vector2(80, -14)
	if not _placed:
		_placed = true
		UiUtil.pop_open(_inv_g)
		UiUtil.pop_open(_card_g)


func _ledger_row(parent: Control, cols: Array, icon: String, px: int, col: Color, bold: bool, rules: int) -> Label:
	var row := MarginContainer.new()
	row.add_theme_constant_override("margin_bottom", 12 if rules == 2 else 4)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var h := _hbox(row, 10)
	var nm := _hbox(h, 6)
	nm.custom_minimum_size = Vector2(200, 0)
	if icon != "":
		nm.add_child(_icon(icon, 32))
	var name_l := Paper.label(cols[0], px, col, bold or rules == 2)
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.add_child(name_l)
	var q := Paper.label(cols[1], 24 if px > 16 and rules == 1 else px, col, true)
	q.custom_minimum_size = Vector2(70, 0)
	h.add_child(q)
	var sc := Paper.label(cols[2], 36 if rules == 2 else px, col, rules == 2 or bold, HORIZONTAL_ALIGNMENT_RIGHT)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sc)
	for c in [nm, q, sc]:
		c.size_flags_vertical = Control.SIZE_SHRINK_END
	var line := PaperDraw.new(func(ci: CanvasItem):
		var y: float = ci.size.y + (10.0 if rules == 2 else 3.0)
		if rules == 2:
			ci.draw_line(Vector2(0, y - 4), Vector2(ci.size.x, y - 4), Paper.INK, 2.0)
			ci.draw_line(Vector2(0, y), Vector2(ci.size.x, y), Paper.INK, 2.0)
		else:
			ci.draw_line(Vector2(0, y), Vector2(ci.size.x, y), Color(Paper.INK, 0.35), 1.2))
	row.add_child(line)
	return sc


func _group(tilt: float) -> Control:
	var g := Control.new()
	g.rotation_degrees = tilt
	g.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(g)
	return g


func _vbox(parent: Control, sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(v)
	return v


func _hbox(parent: Control, sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(h)
	return h


func _icon(icon: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiIcon.tex(icon)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = MOUSE_FILTER_IGNORE
	return t


func _button(parent: Control, text: String, primary: bool, sz: Vector2, seed_v: int, font_px: int) -> PaperButton:
	var b := PaperButton.new(text, primary, sz, seed_v)
	b.font_px = font_px
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(b)
	return b


func _spacer(parent: Control, h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(c)


func _dashes(parent: Control, w: float, color := Color(0.17, 0.13, 0.09, 0.45)) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 10)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(c)
	c.add_child(PaperDraw.new(func(ci: CanvasItem):
		var x := 0.0
		while x < w:
			ci.draw_line(Vector2(x, 5), Vector2(minf(x + 8, w), 5), color, 1.6)
			x += 14.0, Rect2(0, 0, w, 10)))


func _count_up(l: Label, n: int, key: String) -> void:
	var tw := create_tween()
	tw.tween_method(func(f: float) -> void:
		l.text = tr(key) % thousands(int(f)), 0.0, float(n), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


static func thousands(n: int) -> String:
	var t := str(absi(n))
	var out := ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return ("-" if n < 0 else "") + t + out
