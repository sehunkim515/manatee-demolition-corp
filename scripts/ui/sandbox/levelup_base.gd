extends Control

signal chosen(index: int)
signal reroll_requested

const PAPER := Color("f4e9cd")
const PAPER_DARK := Color("e0cfa6")
const INK := Color("2b2118")
const SELECT := Color("f2615c")
const GAIN := Color("ffc83d")
const SUB := Color("2fa7a0")
const DISABLED := Color("a89f8d")

const F_BIG := 38
const F_TITLE := 24
const F_BODY := 16
const F_MIN := 14

const FONT := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")

const TEXT := {
	"title": "LVUP_TITLE",
	"pick": "LVUP_PICK",
	"confirm": "LVUP_CONFIRM",
	"new": "NEW",
	"lv": "Lv %d",
}

var options := [
	{"icon": "rubber_duck", "name": "고무오리", "new": true, "level": 1,
		"desc": "던지면 적이 오리만 쫓아간다",
		"stats": [["체력", "", "30"], ["쿨타임", "", "6초"]]},
	{"icon": "soda_can", "name": "음료캔", "new": false, "level": 2,
		"desc": "떨어지면 거품 폭발",
		"stats": [["피해", "10", "14"], ["범위", "2.0", "2.4"]]},
	{"icon": "pipe_pistol", "name": "쌍권총", "new": false, "level": 3,
		"desc": "좌우 번갈아 탕·탕",
		"stats": [["연사", "2.0", "2.4"], ["불발", "3%", "2%"]]},
]

var selected := 0
var _items: Array[Control] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(INK, 0.55)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	_build()
	for i in _items.size():
		var it := _items[i]
		_pass_mouse(it)
		it.mouse_entered.connect(func(): select(i))
		it.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed: _press(i)
				else: confirm())
		it.resized.connect(func(): it.pivot_offset = it.size * 0.5)
	_open_anim()
	InputGuard.attach(self)
	InputGuard.fade_in(_items)
	select.call_deferred(0)


static func _pass_mouse(n: Node) -> void:
	for c in n.get_children():
		if c is Control and not c is BaseButton:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pass_mouse(c)


func _build() -> void:
	pass


func _show_selected(_old: int, _new: int) -> void:
	pass


func select(i: int) -> void:
	var old := selected
	selected = clampi(i, 0, _items.size() - 1)
	_show_selected(old, selected)


func confirm() -> void:
	_bounce(_items[selected])
	chosen.emit(selected)


const MOUSE_QUIET := 0.4
var _mouse_moved_at := -1000.0


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse_moved_at = Time.get_ticks_msec() / 1000.0


func _unhandled_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	if e.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D] 			and Time.get_ticks_msec() / 1000.0 - _mouse_moved_at < MOUSE_QUIET:
		return
	for n in _items.size():
		if e.is_action_pressed(StringName("pick_%d" % (n + 1))):
			select(n)
			confirm()
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed(&"reroll"):
		reroll_requested.emit()
		get_viewport().set_input_as_handled()
		return
	match e.physical_keycode:
		KEY_LEFT, KEY_A, KEY_UP, KEY_W:
			select(wrapi(selected - 1, 0, _items.size()))
		KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
			select(wrapi(selected + 1, 0, _items.size()))
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			confirm()
		_:
			return
	get_viewport().set_input_as_handled()


func _press(i: int) -> void:
	select(i)
	var tw := _items[i].create_tween()
	tw.tween_property(_items[i], "scale", Vector2.ONE * 0.95, 0.05)


func _bounce(c: Control) -> void:
	var tw := c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE * 0.95, 0.04)
	tw.tween_property(c, "scale", Vector2.ONE * 1.05, 0.08)


func _hover_scale(c: Control, on: bool) -> void:
	var tw := c.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE * (1.05 if on else 1.0), 0.08)


func _open_anim() -> void:
	for c in get_children():
		if c is ColorRect:
			continue
		var ctl := c as Control
		ctl.pivot_offset = get_viewport_rect().size * 0.5
		ctl.scale = Vector2.ONE * 0.85
		ctl.modulate.a = 0.0
		var tw := ctl.create_tween().set_parallel()
		tw.tween_property(ctl, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(ctl, "modulate:a", 1.0, 0.1)


static func tex_box(name: String, margin: int, pad := Vector4(16, 16, 16, 16)) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui/textures/%s.png" % name)
	s.set_texture_margin_all(margin)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	return s


static func panel(style: StyleBox) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	return p


static func label(text: String, size: int, color := INK, outline := 0, outline_color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_color)
	return l


static func icon(name: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiIcon.tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func key_cap(text: String) -> Control:
	var wide := text.length() >= 3
	var w := maxi(32, 18 + text.length() * 9) if wide else 32
	var h := 34
	var root := Control.new()
	root.custom_minimum_size = Vector2(w, h)
	root.size = Vector2(w, h)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var base := PanelContainer.new()
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color("9c8460")
	bs.border_color = INK
	bs.set_border_width_all(2)
	bs.set_corner_radius_all(6)
	base.add_theme_stylebox_override("panel", bs)
	root.add_child(base)
	var top := PanelContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.position = Vector2(3, 2)
	top.size = Vector2(w - 6, h - 9)
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color("fbf4e1")
	ts.border_color = INK
	ts.set_border_width_all(2)
	ts.set_corner_radius_all(4)
	ts.content_margin_left = 4
	ts.content_margin_right = 4
	top.add_theme_stylebox_override("panel", ts)
	var l := label(text, F_MIN)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(l)
	root.add_child(top)
	return root


func key_hints() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for part in [["←", "→"], TEXT.pick, ["1", "2", "3"], ["Enter"], TEXT.confirm]:
		if part is Array:
			for k in part:
				h.add_child(key_cap(k))
		else:
			var l := label(part, F_BODY, PAPER, 6)
			h.add_child(l)
			var gap := Control.new()
			gap.custom_minimum_size.x = 16
			h.add_child(gap)
	return h


static func stat_row(s: Array, size: int, show_name := true) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	if show_name:
		var n := label(s[0], size)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
	if s[1] != "":
		h.add_child(label(s[1], size, Color(INK, 0.6)))
		h.add_child(label(">", size, Color(INK, 0.6)))
	var nx := panel(_flat_hl())
	nx.add_child(label(s[2], size))
	h.add_child(nx)
	return h


static func _flat_hl() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = GAIN
	s.content_margin_left = 5
	s.content_margin_right = 5
	s.skew = Vector2(-0.12, 0)
	return s
