class_name KeyPanel
extends PanelContainer

const THEME := preload("res://assets/ui/theme.tres")

var _listen: Button = null
var _listen_at := {}
var _rows := {}


static func open(parent: Node) -> KeyPanel:
	var p := KeyPanel.new()
	parent.add_child(p)
	return p


func _ready() -> void:
	theme = THEME
	theme_type_variation = &"DimOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UiPalette.U * 2)
	panel.add_child(box)
	var head := Label.new()
	head.text = "KEY_SETTINGS"
	head.theme_type_variation = &"HeaderLabel"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiUtil.title_rule(head)
	box.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 1 + Keys.SLOTS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiPalette.U * 2)
	grid.add_theme_constant_override("v_separation", UiPalette.U)
	scroll.add_child(grid)
	var buttons: Array = []
	for row in Keys.LIST:
		var l := Label.new()
		l.text = row[1]
		l.theme_type_variation = &"PanelLabel"
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(l)
		var pair := []
		for slot in Keys.SLOTS:
			var b := _button("", 170)
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.pressed.connect(_start_listen.bind(b, row[0], slot))
			b.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
					Keys.bind(row[0], slot, 0)
					_refresh())
			b.focus_entered.connect(func() -> void: scroll.ensure_control_visible(b))
			grid.add_child(b)
			pair.append(b)
			buttons.append(b)
		_rows[row[0]] = pair
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UiPalette.U * 2)
	box.add_child(foot)
	var reset := _button("KEY_DEFAULTS", 0)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.pressed.connect(func() -> void:
		_stop_listen()
		Keys.reset_all()
		_refresh())
	foot.add_child(reset)
	var close := _button("CLOSE", 0)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(close_panel)
	foot.add_child(close)
	buttons.append_array([reset, close])
	Keys.choices(self, buttons)
	_refresh()
	UiUtil.pop_open(panel)


func _input(event: InputEvent) -> void:
	if _listen == null:
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	get_viewport().set_input_as_handled()
	if k.physical_keycode == KEY_ESCAPE and _listen_at.action != &"pause":
		_stop_listen()
		return
	Keys.bind(_listen_at.action, _listen_at.slot, int(k.physical_keycode))
	UiUtil.play("select", self)
	_stop_listen()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close_panel()


func close_panel() -> void:
	UiUtil.play("close", self)
	queue_free()


func _start_listen(b: Button, action: StringName, slot: int) -> void:
	_stop_listen()
	_listen = b
	_listen_at = {"action": action, "slot": slot}
	b.text = "KEY_PRESS"
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS


func _stop_listen() -> void:
	_listen = null
	_refresh()


func _refresh() -> void:
	for action in _rows:
		var ks := Keys.keys_of(action)
		for slot in Keys.SLOTS:
			var b: Button = _rows[action][slot]
			if b == _listen:
				continue
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.text = Keys.key_name(ks[slot]) if slot < ks.size() else "—"


func _button(text: String, w: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 44)
	b.focus_mode = Control.FOCUS_NONE
	return b
