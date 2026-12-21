extends CanvasLayer

@export var game_scenes: PackedStringArray = ["res://main.tscn"]
@export var title_scene := "res://scenes/ui/title.tscn"
@export var workshop_scene := "res://scenes/workshop/workshop_c.tscn"

@onready var _root: Control = $Root
@onready var _resume: Button = %ResumeButton
@onready var _restart: Button = %RestartButton
@onready var _workshop: Button = %WorkshopButton
@onready var _title: Button = %TitleButton
@onready var _settings: Button = %SettingsButton
@onready var _pause_btn: Button = $PauseButton

var _open := false
var _skip: Button
var _confirm: Control


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_pause_action()
	_root.visible = false
	var buttons := [_resume, _restart, _workshop, _title, _settings]
	_skip = _resume.duplicate(0) as Button
	_skip.name = "SkipTutorialButton"
	_skip.unique_name_in_owner = false
	_skip.text = "PAUSE_SKIP_TUTORIAL"
	_skip.visible = false
	_resume.get_parent().add_child(_skip)
	_skip.pressed.connect(_skip_tutorial)
	_link(buttons)
	UiUtil.juice_buttons(buttons + [_skip])
	_resume.pressed.connect(close)
	_restart.pressed.connect(func(): _ask_leave(get_tree().current_scene.scene_file_path))
	_workshop.pressed.connect(func(): _ask_leave(workshop_scene, true))
	_title.pressed.connect(func(): _ask_leave(title_scene, true))
	_settings.pressed.connect(func(): SettingsPanel.open(_root, false))
	UiUtil.juice_buttons([_pause_btn])
	_pause_btn.pressed.connect(open)
	_pause_btn.visible = false


func _process(_delta: float) -> void:
	_pause_btn.visible = not _open and _in_game() and not get_tree().paused and not _player_down()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause") or event.is_echo():
		return
	if _open and _confirm:
		_close_confirm()
		get_viewport().set_input_as_handled()
	elif _open:
		close()
		get_viewport().set_input_as_handled()
	elif _in_game() and not get_tree().paused and not _player_down():
		open()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _open


func open() -> void:
	if _open or _player_down():
		return
	_open = true
	_skip.visible = _tutorial() != null
	_link([_resume, _restart, _workshop, _title, _settings] + ([_skip] if _skip.visible else []))
	get_tree().paused = true
	_root.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.1)
	UiUtil.pop_open($Root/Center/Panel)
	UiUtil.play("open", self)


func close() -> void:
	if not _open:
		return
	for c in _root.get_children():
		if c is SettingsPanel:
			c.queue_free()
	_close_confirm(false)
	_open = false
	UiUtil.play("close", self)
	_root.visible = false
	get_tree().paused = false


func _link(buttons: Array) -> void:
	UiUtil.link_vertical(buttons)
	Keys.choices(_root, buttons)


func _tutorial() -> Node:
	var s := get_tree().current_scene
	if s == null or not _in_game():
		return null
	return s.get("tutorial") if "tutorial" in s else null


func _skip_tutorial() -> void:
	var t := _tutorial()
	_open = false
	_root.visible = false
	get_tree().paused = false
	if t:
		t.skip()


func _ask_leave(path: String, pay_tutorial := false) -> void:
	if not _leave_costs_seaweed():
		_leave(path, pay_tutorial)
		return
	_close_confirm(false)
	_confirm = Control.new()
	_confirm.name = "LeaveConfirm"
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(UiPalette.INK, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm.add_child(dim)
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.set_anchors_preset(Control.PRESET_CENTER)
	stage.offset_left = -640
	stage.offset_top = -360
	stage.offset_right = 640
	stage.offset_bottom = 360
	_confirm.add_child(stage)
	var note := PaperSheet.new(PaperSheet.Look.LINED, Paper.PAPER, 70)
	note.position = Vector2(380, 150)
	note.size = Vector2(520, 420)
	note.custom_minimum_size = note.size
	note.tilt = -1.0
	note.modulate = Color(1, 1, 1, 0.9)
	stage.add_child(note)
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.position = Vector2(420, 190)
	g.size = Vector2(440, 300)
	g.pivot_offset = g.size * 0.5
	g.rotation_degrees = 1.5
	stage.add_child(g)
	var pi := PaperSheet.new(PaperSheet.Look.POSTIT, Paper.PINK, 71)
	pi.size = Vector2(440, 300)
	pi.custom_minimum_size = pi.size
	pi.set_pad(34, 48, 34, 16)
	g.add_child(pi)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pi.add_child(box)
	var msg := Paper.label(_two_lines(tr("PAUSE_LEAVE_CONFIRM")), 28, Paper.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size = Vector2(372, 0)
	box.add_child(msg)
	var back := PaperButton.new(tr("PAUSE_LEAVE_NO"), true, Vector2(260, 78), 72)
	back.name = "BackButton"
	back.font_px = 32
	var c1 := CenterContainer.new()
	c1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c1.add_child(back)
	box.add_child(c1)
	var go := PaperButton.new(tr("PAUSE_LEAVE_YES"), false, Vector2(120, 34), 73)
	go.name = "LeaveButton"
	go.quiet = true
	go.font_px = 18
	var c2 := CenterContainer.new()
	c2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c2.add_child(go)
	box.add_child(c2)
	var tape := PaperTape.new(PaperTape.Kind.MASKING, Vector2(110, 30), 2)
	g.add_child(tape)
	tape.position = Vector2(170, -14)
	var warn_text := tr("PAUSE_LEAVE_WARN")
	var warn_w := maxf(210.0, Paper.FONT_B.get_string_size(warn_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 44)
	var warn := PaperLabel.new(warn_text, Vector2(warn_w, 46), Paper.WHITE_PAPER)
	warn.ink = Paper.STAMP_INK
	warn.font_px = 22
	warn.rotation_degrees = -5.0
	g.add_child(warn)
	warn.position = Vector2(-60, -30)
	go.pressed.connect(func(): _leave(path, pay_tutorial))
	back.pressed.connect(_close_confirm)
	_root.add_child(_confirm)
	$Root/Center.visible = false
	UiUtil.juice_buttons([back, go])
	Keys.choices(_confirm, [back, go], _close_confirm)
	back.grab_focus()
	UiUtil.pop_open(g)
	UiUtil.play("open", self)


func _two_lines(t: String) -> String:
	var mid := t.length() / 2
	var best := -1
	for i in t.length():
		if t[i] == " " and (best < 0 or absi(i - mid) < absi(best - mid)):
			best = i
	return t if best < 0 else t.substr(0, best) + char(10) + t.substr(best + 1)


func _close_confirm(sound := true) -> void:
	if _confirm == null:
		return
	_confirm.queue_free()
	_confirm = null
	$Root/Center.visible = true
	if sound:
		UiUtil.play("close", self)
	if _open:
		_link([_resume, _restart, _workshop, _title, _settings] + ([_skip] if _skip.visible else []))
		_resume.grab_focus()


func _leave_costs_seaweed() -> bool:
	var s := get_tree().current_scene
	if s == null or not _in_game() or _tutorial() != null:
		return false
	if s.get("no_rewards") == true or s.get("over") == true:
		return false
	return true


func _leave(path: String, pay_tutorial := false) -> void:
	_close_confirm(false)
	_open = false
	var t := _tutorial()
	if pay_tutorial and t and t.has_method("pay"):
		t.pay()
	if has_node("/root/SceneFader"):
		await get_node("/root/SceneFader").change_scene(path)
	else:
		get_tree().paused = false
		get_tree().change_scene_to_file(path)
	_root.visible = false


func _player_down() -> bool:
	var s := get_tree().current_scene
	if s == null or not _in_game():
		return false
	if s.get("over") == true:
		return true
	var p = s.get("player")
	return p != null and is_instance_valid(p) and "alive" in p and not p.alive


func _in_game() -> bool:
	var s := get_tree().current_scene
	return s != null and s.scene_file_path in game_scenes


func _ensure_pause_action() -> void:
	if InputMap.has_action("pause"):
		return
	InputMap.add_action("pause")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("pause", k)
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_START
	InputMap.action_add_event("pause", j)
