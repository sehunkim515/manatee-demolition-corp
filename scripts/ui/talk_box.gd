class_name TalkBox
extends CanvasLayer

signal line_started(index: int)
signal finished

const SCENE := "res://scenes/ui/talk_box.tscn"
const PORTRAIT := "res://assets/ui/portraits/%s_%s.png"
const FONT := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")
const PANEL_TEX := preload("res://assets/ui/textures/panel.png")
const PAPER := Color("f4e9cd")
const INK := Color("2b2118")
const BADGE_CARD := Color("fbf7ee")
const BADGE_BAND := Color("d9622b")
const CHARS_PER_S := 42.0
const MIN_LINE_TIME := 1.0
const MARGIN := 22.0
const PORTRAIT_SIZE := 330.0
const PORTRAIT_X := 0.0
const BOX_LEFT := 268.0
const BOX_W := 790.0
const BOX_H := 150.0
const FONT_SIZE := 26
const BADGE_AT := Vector2(146.0, 622.0)
const BADGE_TILT := -1.5

var pause_game := true
var _lines: Array = []
var _i := -1
var _t := 0.0
var _paused_by_me := false
var _root: Control
var _portrait: TextureRect
var _badge: NameBadge
var _text: Label
var _more: Label
var _guard: InputGuard


static func open(parent: Node) -> TalkBox:
	var box: TalkBox = (load(SCENE) as PackedScene).instantiate()
	parent.add_child(box)
	return box


func _ready() -> void:
	layer = 65
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false


func is_open() -> bool:
	return _i >= 0 and _i < _lines.size()


func say(lines: Array) -> void:
	_lines = lines.duplicate()
	if _lines.is_empty():
		finished.emit()
		return
	if pause_game and not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true
	_root.visible = true
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_guard = InputGuard.attach(self)
	InputGuard.fade_in([_root])
	_show(0)


func advance() -> void:
	if not is_open() or _t < MIN_LINE_TIME:
		return
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = 1.0
		return
	if _i + 1 < _lines.size():
		_show(_i + 1)
	else:
		close()


func close() -> void:
	if _i < 0:
		return
	_i = -1
	_lines = []
	_root.visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _paused_by_me:
		_paused_by_me = false
		var g := get_tree().current_scene
		var other_screen: bool = g != null and (g.get("craft_ui") != null or g.get("levelup_ui") != null)
		if not other_screen and not _pause_menu_open():
			get_tree().paused = false
	finished.emit()


func current_text() -> String:
	return _text.text if is_open() else ""


func speaker_name() -> String:
	return _badge.text() if is_open() and _badge.visible else ""


func _show(i: int) -> void:
	_i = i
	_t = 0.0
	var ln: Dictionary = _lines[i]
	var who := str(ln.get("speaker", ""))
	_badge.set_text(tr("TALK_" + who.to_upper()) if who != "" else "")
	_portrait.texture = _face(who, str(ln.get("face", "")))
	_badge.visible = who != "" and _portrait.texture != null
	_text.text = str(ln.get("text", ""))
	_text.visible_ratio = 0.0
	_more.visible = false
	line_started.emit(i)


static func _face(who: String, face: String) -> Texture2D:
	if who == "":
		return null
	for f in [face if face != "" else "default", "default"]:
		var p := PORTRAIT % [who, f]
		if ResourceLoader.exists(p):
			return load(p)
	return null


func _process(delta: float) -> void:
	if not is_open():
		return
	_t += delta
	if pause_game and _paused_by_me and not get_tree().paused and not _pause_menu_open():
		get_tree().paused = true
	var total := maxi(_text.get_total_character_count(), 1)
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = minf(_text.visible_ratio + delta * CHARS_PER_S / total, 1.0)
	_more.visible = _text.visible_ratio >= 1.0
	_more.position.y = _more.get_meta("y", _more.position.y) + absf(sin(_t * 5.0)) * -5.0


func _input(e: InputEvent) -> void:
	if not is_open() or _pause_menu_open():
		return
	if e is InputEventKey and e.is_echo():
		return
	if e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		var pm := get_node_or_null("/root/PauseMenu")
		if pm and pm.has_method("open"):
			pm.open()
		return
	var press := false
	if e is InputEventMouseButton:
		press = e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	elif e is InputEventKey and e.pressed:
		press = e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or e.is_action_pressed("ui_accept") \
			or e.is_action_pressed("smack")
	if press:
		get_viewport().set_input_as_handled()
		advance()
	elif e is InputEventMouseButton or (e is InputEventKey and not _is_move(e)):
		get_viewport().set_input_as_handled()


static func _is_move(e: InputEvent) -> bool:
	for a in InputGuard.MOVE:
		if InputMap.has_action(a) and e.is_action(a):
			return true
	return false


func _pause_menu_open() -> bool:
	var pm := get_node_or_null("/root/PauseMenu")
	return pm != null and pm.has_method("is_open") and pm.is_open()


func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var box := PanelContainer.new()
	box.name = "Dialogue"
	_bottom_left(box, BOX_LEFT, BOX_W, BOX_H, MARGIN)
	box.add_theme_stylebox_override("panel", _tex(PANEL_TEX, 20, 26))
	_root.add_child(box)
	_text = Label.new()
	_text.name = "Text"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.add_theme_font_override("font", FONT)
	_text.add_theme_font_size_override("font_size", FONT_SIZE)
	_text.add_theme_color_override("font_color", INK)
	_text.add_theme_constant_override("line_spacing", 6)
	box.add_child(_text)

	_more = Label.new()
	_more.name = "More"
	_more.text = "▼"
	_more.add_theme_font_override("font", FONT)
	_more.add_theme_font_size_override("font_size", 22)
	_more.add_theme_color_override("font_color", Color(INK, 0.75))
	_bottom_left(_more, BOX_LEFT + BOX_W - 46.0, 26.0, 32.0, MARGIN + 12.0)
	_root.add_child(_more)
	_more.set_meta("y", _more.position.y)
	_more.resized.connect(func(): _more.set_meta("y", _more.position.y))

	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_left(_portrait, PORTRAIT_X, PORTRAIT_SIZE, PORTRAIT_SIZE, 0.0)
	_root.add_child(_portrait)

	_badge = NameBadge.new()
	_badge.name = "NameBadge"
	_badge.centre = BADGE_AT
	_badge.rotation_degrees = BADGE_TILT
	_root.add_child(_badge)

	_root.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton:
			_root.accept_event())


static func _bottom_left(c: Control, x: float, w: float, h: float, bottom: float) -> void:
	c.anchor_left = 0.0
	c.anchor_right = 0.0
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = x
	c.offset_right = x + w
	c.offset_bottom = -bottom
	c.offset_top = -bottom - h


static func _tex(t: Texture2D, margin: int, pad: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.set_texture_margin_all(margin)
	sb.set_content_margin_all(pad)
	return sb


class NameBadge extends Control:
	const FONT_SIZE := 22
	const PAD := Vector2(18.0, 5.0)
	const BAND_H := 9.0
	const SHADOW := Vector2(4.0, 4.0)
	const CLIP := Vector2(26.0, 14.0)
	const MIN_W := 96.0
	var centre := Vector2.ZERO
	var _text := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func text() -> String:
		return _text

	func set_text(t: String) -> void:
		_text = t
		var f: Font = TalkBox.FONT
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		var h := f.get_ascent(FONT_SIZE) + f.get_descent(FONT_SIZE)
		size = Vector2(maxf(w + PAD.x * 2.0, MIN_W), BAND_H + h + PAD.y * 2.0)
		pivot_offset = size * 0.5
		position = centre - size * 0.5
		queue_redraw()

	func _draw() -> void:
		var card := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(card.position + SHADOW, card.size), Color(TalkBox.INK, 0.85))
		draw_rect(card, TalkBox.BADGE_CARD)
		draw_rect(Rect2(0.0, 0.0, size.x, BAND_H), TalkBox.BADGE_BAND)
		draw_line(Vector2(0.0, BAND_H), Vector2(size.x, BAND_H), TalkBox.INK, 1.5)
		draw_rect(card, TalkBox.INK, false, 2.0)
		var cx := size.x * 0.5
		var clip := Rect2(cx - CLIP.x * 0.5, -CLIP.y + 4.0, CLIP.x, CLIP.y)
		draw_rect(clip, Color("b9bec4"))
		draw_rect(Rect2(clip.position.x, clip.position.y, clip.size.x, 3.0), Color("e6e9ec"))
		draw_rect(clip, TalkBox.INK, false, 2.0)
		draw_circle(Vector2(cx, BAND_H * 0.5 + 1.0), 2.5, TalkBox.INK)
		var f: Font = TalkBox.FONT
		var w := f.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		var base := BAND_H + PAD.y + f.get_ascent(FONT_SIZE)
		draw_string(f, Vector2((size.x - w) * 0.5, base), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TalkBox.INK)
