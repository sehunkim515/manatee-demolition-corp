class_name StageCard
extends Control

const P = preload("res://scripts/ui/paper/paper.gd")
const CARD := Vector2(680, 460)
const MEMO := Vector2(680, 330)
const BODY_W := 400.0
const BODY_LINES := 3

var stage: Stage
var on_close: Callable
var _card: Control
var _closing := false


static func open(parent: Node, st: Stage, done: Callable) -> StageCard:
	var c := StageCard.new()
	c.stage = st
	c.on_close = done
	parent.add_child(c)
	InputGuard.attach(c)
	return c


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(UiPalette.INK, 0.55)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.set_anchors_preset(PRESET_CENTER)
	_card.offset_left = -CARD.x * 0.5
	_card.offset_top = -CARD.y * 0.5 - 10
	_card.offset_right = CARD.x * 0.5
	_card.offset_bottom = CARD.y * 0.5 - 10
	_card.pivot_offset = CARD * 0.5
	_card.rotation_degrees = 1.2
	add_child(_card)

	var memo := PaperSheet.new(PaperSheet.Look.MEMO, P.PAPER, 9)
	memo.size = MEMO
	memo.custom_minimum_size = MEMO
	memo.set_pad(36, 44, 36, 20)
	_card.add_child(memo)
	_tape(Vector2(230, -22), Vector2(220, 46), -2, PaperTape.Kind.DUCT, tr("STAGE_CARD_HEAD"), 24)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	memo.add_child(row)
	row.add_child(_polaroid())

	var tx := VBoxContainer.new()
	tx.add_theme_constant_override("separation", 6)
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tx)
	tx.add_child(P.label(tr("STAGE_CARD_SITE") % stage.id, 46, P.INK, true))
	var text := tr(stage.intro_card)
	var body := P.label(text, _body_px(text), P.BLUE_INK, true)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(BODY_W - 20, 0)
	tx.add_child(body)
	var secs := int(round(stage.length))
	tx.add_child(P.label(tr("STAGE_CARD_DUE") % [secs / 60, secs % 60], 16, Color(P.INK, 0.6)))

	var stp := PaperStamp.new(tr("STAGE_CARD_STAMP"), tr("STAGE_CARD_STAMP_CORP"), Vector2(196, 70), -9)
	stp.big_size = 28
	stp.small_size = 9
	_card.add_child(stp)
	stp.position = Vector2(446, 222)

	var perf := PaperDraw.new(func(ci: CanvasItem) -> void:
		var x := 210.0
		while x < 470.0:
			ci.draw_circle(Vector2(x, 336), 2.4, Color(1, 1, 1, 0.8))
			x += 12.0, Rect2(Vector2.ZERO, CARD))
	_card.add_child(perf)

	var go := PaperButton.new(tr("STAGE_CARD_START"), true, Vector2(240, 64), 31)
	go.font_px = 26
	_card.add_child(go)
	go.position = Vector2(220, 384)
	go.size = Vector2(240, 64)
	go.pressed.connect(close)
	UiUtil.juice_buttons([go])
	_tape(Vector2(-26, 290), Vector2(90, 26), 38)
	Keys.choices(self, [go], close)
	go.grab_focus.call_deferred()

	_card.scale = Vector2(0.6, 0.6)
	_card.modulate.a = 0.0
	_pop_in.call_deferred()
	Audio.play_sfx("card_pick")


func _polaroid() -> Control:
	var pol := PaperSheet.new(PaperSheet.Look.PLAIN, P.WHITE_PAPER, 21)
	pol.custom_minimum_size = Vector2(170, 196)
	pol.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pol.tilt = -3.0
	pol.set_pad(14, 14, 14, 10)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pol.add_child(pv)
	var ph := ColorRect.new()
	ph.color = Color("cfe0e6")
	ph.custom_minimum_size = Vector2(142, 130)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(ph)
	if stage.intro_icon != "" and ResourceLoader.exists("res://assets/ui/icons/%s.png" % stage.intro_icon):
		var ic := TextureRect.new()
		ic.texture = UiIcon.tex(stage.intro_icon)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.position = Vector2(16, 10)
		ic.size = Vector2(110, 110)
		ph.add_child(ic)
	var lb := P.label(tr(_region_name()), 16, P.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	lb.clip_text = true
	pv.add_child(lb)
	return pol


func _region_name() -> String:
	var s := get_tree().current_scene if is_inside_tree() else null
	var r = s.get("region") if s else null
	if not (r is Region):
		var path := "res://data/story/region_%s.tres" % stage.id.get_slice("-", 0)
		r = load(path) if ResourceLoader.exists(path) else null
	return (r as Region).display_name if r is Region else "REGION_SEA"


func _body_px(text: String) -> int:
	for px in [30, 28, 26, 24, 22, 20]:
		var h := P.FONT_B.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, BODY_W - 20, px).y
		if roundi(h / P.FONT_B.get_height(px)) <= BODY_LINES:
			return px
	return 18


func _tape(pos: Vector2, sz: Vector2, deg: float, kind := PaperTape.Kind.MASKING, text := "",
		text_px := 22) -> void:
	var t := PaperTape.new(kind, sz, deg, text)
	t.text_size = text_px
	_card.add_child(t)
	t.position = pos


func _pop_in() -> void:
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_card, "modulate:a", 1.0, 0.15)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		close()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	print("STAGE_CARD closed")
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_card, "scale", Vector2(0.85, 0.85), 0.12)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(func() -> void:
		queue_free()
		if on_close.is_valid():
			on_close.call())
