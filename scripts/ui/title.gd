extends Node3D

const P := preload("res://scripts/ui/ui_palette.gd")
const R := preload("res://scripts/ui/records.gd")
const GAME_SCENE := "res://main.tscn"
const WORKSHOP_SCENE := "res://scenes/workshop/workshop_c.tscn"
const BOLD_FONT := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")
const NAME_SIZE := 30

@onready var _new: Button = %NewGameButton
@onready var _continue: Button = %ContinueButton
@onready var _quit: Button = %QuitButton
@onready var _settings: Button = %SettingsButton
@onready var _camera: Camera3D = $Camera
@onready var _title_box: Control = %Left
@onready var _badge: Control = %Badge

var _modal: Control = null
var _back: Callable = Callable()


func _ready() -> void:
	get_tree().paused = false
	Audio.play_music("title")
	RunConfig.clear()
	_camera.look_at(Vector3(1.45, 1.18, 0))
	var buttons := [_new, _continue, _settings, _quit]
	Keys.choices(%Left, buttons)
	_link_grid_focus()
	_style_tiers()
	UiUtil.juice_buttons(buttons, 1.03, 0.0)
	_new.pressed.connect(_on_new_game)
	_continue.pressed.connect(_open_save_list)
	_quit.pressed.connect(func(): get_tree().quit())
	_settings.pressed.connect(func() -> void:
		get_viewport().gui_release_focus()
		SettingsPanel.open($UI).closed.connect(_refocus_menu))
	_badge.visible = false
	_refresh_continue()
	_add_credits_button()
	TitleSite.new().setup(self)
	TitleSkin.apply(self)
	(_continue if not _continue.disabled else _new).grab_focus.call_deferred()
	_intro()


func _link_grid_focus() -> void:
	_continue.focus_neighbor_left = _continue.get_path_to(_new)
	_continue.focus_neighbor_right = _continue.get_path_to(_new)
	_continue.focus_neighbor_bottom = _continue.get_path_to(_settings)
	_continue.focus_neighbor_top = _continue.get_path_to(_settings)
	_new.focus_neighbor_left = _new.get_path_to(_continue)
	_new.focus_neighbor_right = _new.get_path_to(_continue)
	_new.focus_neighbor_bottom = _new.get_path_to(_quit)
	_new.focus_neighbor_top = _new.get_path_to(_quit)
	_settings.focus_neighbor_left = _settings.get_path_to(_quit)
	_settings.focus_neighbor_right = _settings.get_path_to(_quit)
	_settings.focus_neighbor_top = _settings.get_path_to(_continue)
	_settings.focus_neighbor_bottom = _settings.get_path_to(_continue)
	_quit.focus_neighbor_left = _quit.get_path_to(_settings)
	_quit.focus_neighbor_right = _quit.get_path_to(_settings)
	_quit.focus_neighbor_top = _quit.get_path_to(_new)
	_quit.focus_neighbor_bottom = _quit.get_path_to(_new)


func _style_tiers() -> void:
	_apply_paper_btn(_continue, Color(1.05, 0.94, 0.58), Vector4(22, 12, 22, 16))
	_apply_paper_btn(_new, Color(1.04, 1.00, 0.88), Vector4(22, 12, 22, 16))
	for b in [_settings, _quit]:
		_apply_paper_btn(b, Color(0.94, 0.90, 0.82, 0.96), Vector4(14, 8, 14, 11))


func _apply_paper_btn(b: Button, tint: Color, pad: Vector4) -> void:
	var p_pad := Vector4(pad.x, pad.y + 3, pad.z, maxf(pad.w - 3, 4.0))
	b.add_theme_stylebox_override("normal", _tex_btn("btn", pad, tint))
	b.add_theme_stylebox_override("hover", _tex_btn("btn_sel", pad, tint.lightened(0.06)))
	b.add_theme_stylebox_override("focus", _tex_btn("btn_sel", pad, tint.lightened(0.06)))
	b.add_theme_stylebox_override("pressed", _tex_btn("btn_pressed", p_pad, tint))
	b.add_theme_stylebox_override("hover_pressed", _tex_btn("btn_pressed", p_pad, tint))
	b.add_theme_stylebox_override("disabled", _tex_btn("btn_disabled", pad, Color.WHITE))


static func _tex_btn(tex_name: String, pad: Vector4, tint: Color) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/textures/%s.png" % tex_name)
	sb.set_texture_margin_all(20)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	sb.modulate_color = tint
	return sb


func _add_credits_button() -> void:
	var b := Button.new()
	b.name = "CreditsButton"
	b.text = "CREDITS_TITLE"
	b.theme = preload("res://assets/ui/theme.tres")
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", 19)
	b.custom_minimum_size = Vector2(140, 46)
	_apply_paper_btn(b, Color(0.94, 0.90, 0.82, 0.96), Vector4(14, 8, 14, 11))
	b.pressed.connect(open_credits)
	var strip := _settings.get_parent()
	strip.add_child(b)
	strip.move_child(b, _settings.get_index() + 1)
	UiUtil.juice_buttons([b], 1.03, 0.0)


func open_credits() -> void:
	get_viewport().gui_release_focus()
	var v := _open_window(720)
	var ok := CreditsPanel.build(v, _close_modal)
	_finish_window(v, [ok], ok)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec()
	_badge.rotation = deg_to_rad(-4.5 + sin(t * 0.0025) * 1.5)
	_badge.scale = Vector2.ONE * (1.0 + sin(t * 0.003) * 0.02)


func _unhandled_input(event: InputEvent) -> void:
	if _modal and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		if _back.is_valid():
			_back.call()
		else:
			_close_modal()


func _intro() -> void:
	_title_box.modulate.a = 0.0
	_title_box.position.y -= 30
	var tw := create_tween().set_parallel()
	tw.tween_property(_title_box, "modulate:a", 1.0, 0.4)
	tw.tween_property(_title_box, "position:y", _title_box.position.y + 30, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _rec() -> Node:
	return get_node_or_null("/root/Records")


func _refresh_continue() -> void:
	var rec := _rec()
	_continue.disabled = rec == null or rec.save_count() == 0


func _on_new_game() -> void:
	var rec := _rec()
	if rec and rec.first_free_slot() < 0:
		_open_full_notice()
		return
	_play_opening()


func _play_opening() -> void:
	_close_modal()
	var layer := CanvasLayer.new()
	layer.name = "OpeningComic"
	layer.layer = 50
	add_child(layer)
	var c := ComicPage.new()
	c.page = StoryCuts.OPENING
	c.mark_seen = false
	c.finished.connect(func() -> void:
		layer.queue_free()
		_open_contract())
	layer.add_child(c)


func _open_contract() -> void:
	var rec := _rec()
	var v := _open_window(640)
	v.name = "Contract"
	_back = _close_modal
	v.add_child(_label("CONTRACT_TITLE", &"HeaderLabel"))
	var ribbon := PanelContainer.new()
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color("ffc83d")
	rsb.border_color = P.INK
	rsb.set_border_width_all(3)
	rsb.set_corner_radius_all(12)
	rsb.content_margin_left = 18
	rsb.content_margin_right = 18
	rsb.content_margin_top = 2
	rsb.content_margin_bottom = 4
	ribbon.add_theme_stylebox_override("panel", rsb)
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var company := _label("CONTRACT_COMPANY")
	company.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	company.add_theme_font_override("font", BOLD_FONT)
	ribbon.add_child(company)
	v.add_child(ribbon)
	var body := _label("CONTRACT_BODY", &"DimLabel")
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(560, 0)
	v.add_child(body)
	var line := HSeparator.new()
	v.add_child(line)
	var prompt := _label("CONTRACT_SIGN_PROMPT")
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(prompt)
	var edit := LineEdit.new()
	edit.name = "NameEdit"
	edit.max_length = R.NAME_MAX
	edit.placeholder_text = rec.default_name() if rec else ""
	edit.custom_minimum_size = Vector2(0, 64)
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.virtual_keyboard_enabled = true
	_style_line_edit(edit)
	v.add_child(edit)
	var sign_btn := _button("CONTRACT_SIGN", func(): _sign_contract(edit.text))
	sign_btn.name = "Sign"
	var cancel := _button("CANCEL", _close_modal)
	v.add_child(_row([sign_btn, cancel]))
	edit.text_changed.connect(func(t: String):
		var kept := _filter_name_chars(t)
		if kept != t:
			var caret := edit.caret_column - (t.length() - kept.length())
			edit.text = kept
			edit.caret_column = clampi(caret, 0, kept.length()))
	edit.text_submitted.connect(func(_t: String): _sign_contract(edit.text))
	_finish_window(v, [sign_btn, cancel], null)
	edit.grab_focus.call_deferred()


func _sign_contract(text: String) -> void:
	var rec := _rec()
	if rec:
		if rec.create_save() < 0:
			_open_full_notice()
			return
		rec.set_manatee_name(text)
		rec.mark_comic_seen(StoryCuts.OPENING)
	_close_modal()
	RunConfig.start_tutorial()
	_go(GAME_SCENE)


func _open_full_notice() -> void:
	var v := _open_window(560)
	_back = _close_modal
	v.add_child(_label("TITLE_SAVES_FULL", &"HeaderLabel"))
	var hint := _label("TITLE_SAVES_FULL_HINT")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	var to_list := _button("CONTINUE", _open_save_list)
	var close := _button("CLOSE", _close_modal)
	v.add_child(_row([to_list, close]))
	_finish_window(v, [to_list, close], to_list)


func _open_save_list() -> void:
	var rec := _rec()
	if rec == null or rec.save_count() == 0:
		_close_modal()
		_refresh_continue()
		_new.grab_focus.call_deferred()
		return
	var v := _open_window(780)
	_back = _close_modal
	v.add_child(_label("CONTINUE", &"HeaderLabel"))

	var btns: Array = []
	var first: Button = null
	for i in R.MAX_SLOTS:
		var info: Dictionary = rec.get_slot_info(i)
		if not info.exists:
			continue
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_style())
		v.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", P.U * 2)
		card.add_child(row)

		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 2)
		row.add_child(text)
		var name_l := _label(info.name)
		name_l.add_theme_font_size_override("font_size", NAME_SIZE)
		name_l.add_theme_font_override("font", BOLD_FONT)
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.clip_text = true
		if info.get("crown", false):
			var nrow := HBoxContainer.new()
			nrow.add_theme_constant_override("separation", 6)
			name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var crown := TextureRect.new()
			crown.texture = UiIcon.tex("flower_crown")
			crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			crown.custom_minimum_size = Vector2(28, 28)
			crown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			nrow.add_child(crown)
			nrow.add_child(name_l)
			text.add_child(nrow)
		else:
			text.add_child(name_l)
		var bt := int(info.best_time)
		var sub := _label(tr("TITLE_SLOT_INFO") % [
			info.runs, info.seaweed, bt / 60, bt % 60, _short_date(info.updated_at)], &"DimLabel")
		text.add_child(sub)

		var play := _button("CONTINUE", _continue_slot.bind(i), Vector2(132, 56))
		var rename := _button("RENAME", _open_rename.bind(i), Vector2(132, 56))
		var del := _button("DELETE", _open_delete.bind(i), Vector2(88, 56))
		for b in [play, rename, del]:
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(b)
		btns.append_array([play, rename, del])
		if first == null or i == rec.active_slot:
			first = play

	var close := _button("CLOSE", _close_modal)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(close)
	btns.append(close)
	_finish_window(v, btns, first)


func _continue_slot(idx: int) -> void:
	var rec := _rec()
	if rec:
		rec.select_slot(idx)
	_close_modal()
	_go(WORKSHOP_SCENE if ResourceLoader.exists(WORKSHOP_SCENE) else GAME_SCENE)


func _open_rename(idx: int) -> void:
	var rec := _rec()
	if rec == null:
		return
	var v := _open_window(560)
	_back = _open_save_list
	v.add_child(_label("RENAME", &"HeaderLabel"))

	var edit := LineEdit.new()
	edit.text = rec.get_slot_info(idx).name
	edit.max_length = R.NAME_MAX
	edit.custom_minimum_size = Vector2(0, 64)
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.select_all_on_focus = true
	edit.virtual_keyboard_enabled = true
	_style_line_edit(edit)
	v.add_child(edit)

	var count := _label("", &"DimLabel")
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(count)

	var save := _button("SAVE", func(): _apply_rename(idx, edit.text))
	var cancel := _button("CANCEL", _open_save_list)
	v.add_child(_row([save, cancel]))

	var update := func():
		count.text = "%d / %d" % [edit.text.length(), R.NAME_MAX]
		save.disabled = rec.sanitize_name(edit.text).is_empty()
	edit.text_changed.connect(func(t: String):
		var kept := _filter_name_chars(t)
		if kept != t:
			var caret := edit.caret_column - (t.length() - kept.length())
			edit.text = kept
			edit.caret_column = clampi(caret, 0, kept.length())
		update.call())
	edit.text_submitted.connect(func(_t: String):
		if not save.disabled:
			_apply_rename(idx, edit.text))
	update.call()
	_finish_window(v, [save, cancel], null)
	edit.grab_focus.call_deferred()


func _filter_name_chars(t: String) -> String:
	var rec := _rec()
	var out := ""
	for i in t.length():
		var code := t.unicode_at(i)
		if code == 32 or (code > 32 and not (code >= 0x7F and code <= 0x9F) and rec.is_name_char_supported(code)):
			out += String.chr(code)
	return out


func _apply_rename(idx: int, text: String) -> void:
	var rec := _rec()
	if rec:
		rec.rename_slot(idx, text)
	_open_save_list()


func _open_delete(idx: int) -> void:
	var rec := _rec()
	if rec == null:
		return
	var v := _open_window(560)
	_back = _open_save_list
	v.add_child(_label("TITLE_DELETE_SAVE", &"HeaderLabel"))
	var name_l := _label("‘%s’" % rec.get_slot_info(idx).name)
	name_l.add_theme_font_size_override("font_size", NAME_SIZE)
	name_l.add_theme_font_override("font", BOLD_FONT)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_l)
	var ask := _label("TITLE_DELETE_ASK")
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ask)
	var yes := _button("DELETE", func(): _apply_delete(idx))
	yes.add_theme_color_override("font_color", P.SELECT)
	yes.add_theme_color_override("font_focus_color", P.SELECT)
	yes.add_theme_color_override("font_hover_color", P.SELECT)
	var no := _button("CANCEL", _open_save_list)
	v.add_child(_row([yes, no]))
	_finish_window(v, [yes, no], no)


func _apply_delete(idx: int) -> void:
	var rec := _rec()
	if rec:
		rec.delete_slot(idx)
	var m := get_node_or_null("Manatee")
	if m and m.has_method("refresh_costumes"):
		m.refresh_costumes()
	_refresh_continue()
	_open_save_list()


func _open_window(width: int) -> VBoxContainer:
	_close_modal()
	var ui := $UI/Root as Control
	var overlay := PanelContainer.new()
	overlay.theme_type_variation = &"DimPanel"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(overlay)
	_modal = overlay
	var center := CenterContainer.new()
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", P.U * 2)
	panel.add_child(v)
	return v


func _finish_window(v: VBoxContainer, btns: Array, focus: Button) -> void:
	UiUtil.juice_buttons(btns, 1.03, 0.25)
	UiUtil.pop_open(v.get_parent() as Control)
	if focus:
		focus.grab_focus.call_deferred()


func _label(text: String, variation: StringName = &"") -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if variation == &"HeaderLabel" else HORIZONTAL_ALIGNMENT_LEFT
	if variation == &"HeaderLabel":
		l.theme_type_variation = variation
	else:
		l.theme_type_variation = &"PanelLabel"
		if variation == &"DimLabel":
			l.add_theme_font_size_override("font_size", 22)
			l.add_theme_color_override("font_color", Color(P.INK, 0.65))
	return l


func _card_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.55)
	sb.border_color = Color(P.INK, 0.25)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 22
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


func _button(text: String, cb: Callable, min_size := Vector2(160, 56)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(cb)
	return b


func _row(btns: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", P.U * 2)
	for b in btns:
		row.add_child(b)
	return row


func _style_line_edit(edit: LineEdit) -> void:
	var th := ($UI/Root as Control).theme
	if th and th.has_stylebox("disabled", "Button"):
		var sb := th.get_stylebox("disabled", "Button")
		for s in ["normal", "read_only"]:
			edit.add_theme_stylebox_override(s, sb)
		var focus_sb := th.get_stylebox("normal", "Button") if th.has_stylebox("normal", "Button") else sb
		edit.add_theme_stylebox_override("focus", focus_sb)
	edit.add_theme_font_size_override("font_size", NAME_SIZE)
	edit.add_theme_color_override("font_color", P.INK)
	edit.add_theme_color_override("font_uneditable_color", P.DISABLED)
	edit.add_theme_color_override("caret_color", P.INK)
	edit.add_theme_color_override("selection_color", Color(P.GAIN, 0.6))
	edit.add_theme_color_override("font_selected_color", P.INK)
	edit.add_theme_color_override("font_placeholder_color", P.DISABLED)


func _short_date(s: String) -> String:
	if s.length() < 16:
		return s
	return "%s.%s %s" % [s.substr(5, 2), s.substr(8, 2), s.substr(11, 5)]


func _close_modal() -> void:
	if _modal and is_instance_valid(_modal):
		_modal.queue_free()
	_modal = null
	_back = Callable()
	_refocus_menu.call_deferred()


func _refocus_menu() -> void:
	if _modal != null or not is_inside_tree():
		return
	(_continue if not _continue.disabled else _new).grab_focus()


func _go(path: String) -> void:
	if has_node("/root/SceneFader"):
		get_node("/root/SceneFader").change_scene(path)
	else:
		get_tree().change_scene_to_file(path)
