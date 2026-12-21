class_name SettingsPanel
extends PanelContainer

signal closed

const THEME := preload("res://assets/ui/theme.tres")


var allow_language := true


static func open(parent: Node, language := true) -> SettingsPanel:
	var p := SettingsPanel.new()
	p.allow_language = language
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
	head.text = "SETTINGS"
	head.theme_type_variation = &"HeaderLabel"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiUtil.title_rule(head)
	box.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiPalette.U * 3)
	grid.add_theme_constant_override("v_separation", UiPalette.U * 2)
	box.add_child(grid)

	grid.add_child(_label("LANGUAGE"))
	var langs := HBoxContainer.new()
	langs.add_theme_constant_override("separation", UiPalette.U)
	var lg := ButtonGroup.new()
	for l in Settings.LOCALES:
		var b := _button(Settings.LOCALE_NAMES[l], 150)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.toggle_mode = true
		b.button_group = lg
		b.button_pressed = Settings.locale == l
		if allow_language:
			b.pressed.connect(Settings.set_locale.bind(l))
		else:
			b.disabled = Settings.locale != l
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		langs.add_child(b)
	if not allow_language:
		var col := VBoxContainer.new()
		col.add_child(langs)
		var note := _label("SETTINGS_LANG_TITLE_ONLY")
		note.add_theme_font_size_override("font_size", 14)
		note.modulate.a = 0.75
		col.add_child(note)
		grid.add_child(col)
	else:
		grid.add_child(langs)

	grid.add_child(_label("MUSIC"))
	grid.add_child(_slider(Settings.MUSIC, Settings.music))
	grid.add_child(_label("SFX"))
	grid.add_child(_slider(Settings.SFX, Settings.sfx))

	grid.add_child(_label("QUALITY"))
	var qual := HBoxContainer.new()
	qual.add_theme_constant_override("separation", UiPalette.U)
	var qg := ButtonGroup.new()
	for i in Quality.NAMES.size():
		var b := _button("QUALITY_" + Quality.NAMES[i].to_upper(), 130)
		b.toggle_mode = true
		b.button_group = qg
		b.button_pressed = Quality.tier() == i
		b.pressed.connect(Settings.set_quality.bind(i))
		qual.add_child(b)
	grid.add_child(qual)

	if Settings.can_resize():
		grid.add_child(_label("WINDOW"))
		var sizes := HBoxContainer.new()
		sizes.add_theme_constant_override("separation", UiPalette.U)
		var wg := ButtonGroup.new()
		var full := _button("FULLSCREEN", 150)
		for i in Settings.WINDOW_SIZES.size():
			var sz: Vector2i = Settings.WINDOW_SIZES[i]
			var b := _button("%d×%d" % [sz.x, sz.y], 130)
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.toggle_mode = true
			b.button_group = wg
			b.button_pressed = Settings.window == i and not Settings.fullscreen
			b.pressed.connect(func() -> void:
				Settings.set_window(i)
				full.set_pressed_no_signal(false))
			sizes.add_child(b)
		grid.add_child(sizes)
		grid.add_child(Control.new())
		full.toggle_mode = true
		full.button_pressed = Settings.fullscreen
		full.toggled.connect(Settings.set_fullscreen)
		full.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		grid.add_child(full)

	var keys := _button("KEY_SETTINGS", 0)
	keys.pressed.connect(func() -> void: KeyPanel.open(self))
	box.add_child(keys)
	var close := _button("CLOSE", 0)
	close.pressed.connect(close_panel)
	box.add_child(close)
	var buttons: Array = []
	for b in find_children("*", "Button", true, false):
		buttons.append(b)
	Keys.choices(self, buttons)
	UiUtil.pop_open(panel)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close_panel()


func close_panel() -> void:
	UiUtil.play("close", self)
	closed.emit()
	queue_free()


func _label(key: String) -> Label:
	var l := Label.new()
	l.text = key
	l.theme_type_variation = &"PanelLabel"
	return l


func _button(text: String, w: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 48)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _slider(bus: StringName, v: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UiPalette.U * 2)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.value = roundf(v * 100.0)
	s.custom_minimum_size = Vector2(300, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	h.add_child(s)
	var n := Label.new()
	n.text = "%d" % int(s.value)
	n.theme_type_variation = &"PanelLabel"
	n.custom_minimum_size = Vector2(56, 0)
	h.add_child(n)
	s.value_changed.connect(func(x: float) -> void:
		n.text = "%d" % int(x)
		Settings.set_volume(bus, x / 100.0))
	return h
