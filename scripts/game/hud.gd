extends CanvasLayer

const TITLE_SCENE := "res://scenes/ui/title.tscn"
const WORKSHOP_SCENE := "res://scenes/workshop/workshop_c.tscn"
const HP_W := 104.0
const HP_H := 18.0
const ResultSheet := preload("res://scripts/ui/result_sheet.gd")

var game: Node
var _hp_bar: ProgressBar
var _hp_text: Label
var _time: Label
var _time_note: Label
var _best: Label
var result_details := false
var _last_result := []
var _sheet: Control = null
var _kills_n := 0
var _level := 1
var _pearl_bar: ProgressBar
var _ruler: PearlRuler
var _pearl_label: Label
var _announce: Label
var _damage: ColorRect
var _result: Control
var _result_panel: PanelContainer
var _again: Button
var _to_shop: Button
var _stars_row: HBoxContainer
var _stars := 0
var result_note := ""
var _arrows: Control
var _toasts: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_damage = ColorRect.new()
	_damage.color = Color(UiPalette.HP, 0.0)
	_damage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_damage)

	_hp_bar = ProgressBar.new()
	_hp_bar.theme_type_variation = &"HpBar"
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bar.size = Vector2(HP_W, HP_H)
	add_child(_hp_bar)
	_hp_text = _label(&"HudLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_hp_text.add_theme_font_size_override("font_size", UiPalette.FONT_SMALL - 4)
	_hp_text.add_theme_constant_override("outline_size", 5)
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_bar.add_child(_hp_text)

	_time = _label(&"HudBigLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_time.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_time.position = Vector2(-100, UiPalette.U)
	_time.size = Vector2(200, 56)
	add_child(_time)
	_time_note = _label(&"HudLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_time_note.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_time_note.position = Vector2(-100, UiPalette.U + 54)
	_time_note.size = Vector2(200, 28)
	_time_note.add_theme_font_size_override("font_size", UiPalette.FONT_BODY)
	_time_note.add_theme_color_override("font_color", UiPalette.GAIN)
	_time_note.visible = false
	_best = _label(&"HudLabel", HORIZONTAL_ALIGNMENT_LEFT)
	_best.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_best.position = Vector2(96, UiPalette.U + 16)
	_best.size = Vector2(160, 28)
	_best.add_theme_font_size_override("font_size", UiPalette.FONT_BODY)
	_best.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	_best.visible = false
	add_child(_time_note)
	add_child(_best)

	_ruler = PearlRuler.new()
	_ruler.anchor_left = 0.5
	_ruler.anchor_right = 0.5
	_ruler.anchor_top = 1.0
	_ruler.anchor_bottom = 1.0
	_ruler.offset_left = -PearlRuler.W * 0.5
	_ruler.offset_right = PearlRuler.W * 0.5
	_ruler.offset_top = -45
	_ruler.offset_bottom = -15
	add_child(_ruler)
	_pearl_bar = _ruler.bar
	_pearl_label = _label(&"HudLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	_pearl_label.visible = false
	_pearl_label.add_theme_font_size_override("font_size", UiPalette.FONT_SMALL)
	_pearl_label.position = Vector2(PearlRuler.W - 200, -26)
	_pearl_label.size = Vector2(200, 22)
	_ruler.add_child(_pearl_label)
	_update_xp_label()

	_arrows = ChestArrows.new()
	_arrows.game = game
	add_child(_arrows)

	_toasts = VBoxContainer.new()
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.anchor_left = 1.0
	_toasts.anchor_right = 1.0
	_toasts.anchor_top = 1.0
	_toasts.anchor_bottom = 1.0
	_toasts.offset_left = -300 - UiPalette.U * 3
	_toasts.offset_right = -UiPalette.U * 3
	_toasts.offset_top = -380
	_toasts.offset_bottom = -92
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)

	_announce = _label(&"HudBigLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_announce.set_anchors_preset(Control.PRESET_CENTER)
	_announce.position = Vector2(-400, -160)
	_announce.size = Vector2(800, 60)
	_announce.modulate.a = 0.0
	add_child(_announce)

	var slots := SlotBar.new()
	slots.game = game
	add_child(slots)

	_build_result()


func _process(_delta: float) -> void:
	if _result.visible and Input.is_action_just_pressed("restart"):
		game.restart()
	_hp_bar.position = _under_player() - Vector2(HP_W / 2.0, 0.0)


func _under_player() -> Vector2:
	var p: Vector3 = game.player.global_position + Vector3(0.0, -0.4, 1.0)
	return game.camera.unproject_position(p)


func set_hp(hp: int, max_hp: int) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_text.text = str(hp)


func set_time(left: float) -> void:
	var s := int(ceil(left))
	_time.text = "%d:%02d" % [s / 60, s % 60]


func set_endless_best(seconds: float) -> void:
	var t := int(seconds)
	_best.text = "★ %d:%02d" % [t / 60, t % 60]
	_best.visible = t > 0


func flash_best() -> void:
	_best.visible = false
	_time.pivot_offset = _time.size * 0.5
	var tw := create_tween()
	tw.tween_property(_time, "modulate", Color(1.6, 1.25, 0.35), 0.08)
	tw.parallel().tween_property(_time, "scale", Vector2(1.45, 1.45), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_time, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_time, "modulate", Color(1.0, 0.86, 0.42), 0.6)
	var ring := BestRing.new()
	add_child(ring)
	ring.global_position = _time.global_position + _time.size * 0.5


class BestRing:
	extends Control
	var t := 0.0
	const LIFE := 0.55

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		if t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := t / LIFE
		var col := Color(1.0, 0.82, 0.3, 1.0 - k)
		draw_arc(Vector2.ZERO, 30.0 + 90.0 * k, 0.0, TAU, 48, col, 6.0 * (1.0 - k) + 1.0, true)
		for i in 10:
			var a := TAU * i / 10.0 + 0.3
			var r := 40.0 + 120.0 * k
			draw_circle(Vector2(cos(a), sin(a) * 0.7) * r, 5.0 * (1.0 - k) + 1.0, col)


func set_time_note(text: String) -> void:
	if _time_note.text != text:
		_time_note.text = text
	_time_note.visible = text != ""


func set_kills(n: int) -> void:
	_kills_n = n
	_update_xp_label()


func set_pearls(n: int, goal: int, level := 1) -> void:
	_pearl_bar.max_value = goal
	_pearl_bar.value = mini(n, goal)
	_level = level
	_update_xp_label()


func _update_xp_label() -> void:
	if _ruler:
		_ruler.set_level(_level)
	if _pearl_label:
		_pearl_label.text = tr("HUD_KILLS") % _kills_n


func announce(text: String) -> void:
	_announce.text = text
	var tw := create_tween()
	tw.tween_property(_announce, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.8)
	tw.tween_property(_announce, "modulate:a", 0.0, 0.5)


func toast(text: String, icon_name: String) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(&"HudLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	l.text = text
	l.add_theme_font_size_override("font_size", UiPalette.FONT_SMALL)
	row.add_child(l)
	var ic := TextureRect.new()
	ic.texture = UiIcon.tex(icon_name)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(44, 44)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	_toasts.add_child(row)
	row.modulate.a = 0.0
	var tw := row.create_tween()
	tw.tween_property(row, "modulate:a", 1.0, 0.15)
	tw.tween_interval(2.2)
	tw.tween_property(row, "modulate:a", 0.0, 0.5)
	tw.tween_callback(row.queue_free)


func flash_damage() -> void:
	_damage.color.a = 0.16
	var tw := create_tween()
	tw.tween_property(_damage, "color:a", 0.0, 0.35)


func show_result(survived: bool, seconds: float, kills: int, pearls: int, rank := -1, score := {}, total_seaweed := 0) -> void:
	var kind := ""
	if game and game.get("stage") != null:
		kind = "region" if game.region_boss_killed else "stage"
	elif game and game.get("challenge") != null and int(game.challenge) > 0 and game.region_boss_killed:
		kind = "region"
	Audio.play_result(survived, kind)
	_last_result = [survived, seconds, kills, pearls, rank, score, total_seaweed]
	var s := int(seconds)
	var d := {"has": not score.is_empty(), "total": int(score.get("total", 0)), "rows": [], "conv": "",
		"seaweed": int(score.get("seaweed", 0)), "owned": total_seaweed,
		"title": tr("RESULT_INVOICE_DONE") if survived else tr("RESULT_INVOICE_STOP"),
		"header": _result_header(survived)}
	if d.has:
		d.rows = [["daily_pearls2", tr("RESULT_TILE_PEARLS"), _thousands(pearls), int(score.pearl_pts)],
			["alarm_clock", tr("RESULT_TILE_TIME"), "%d:%02d" % [s / 60, s % 60], int(score.time_pts)]]
		if int(score.boss_kills) > 0:
			d.rows.append(["", tr("RESULT_ROW_BOSS"), str(int(score.boss_kills)), int(score.boss_pts)])
		d.rows.append(["mat_scrap", tr("RESULT_TILE_LEFTOVER"), str(int(score.get("leftover_materials", 0))),
			int(score.mat_pts)])
		if int(score.clear_pts) > 0:
			d.rows.append(["", tr("RESULT_ROW_CLEAR"), "", int(score.clear_pts)])
		for r in d.rows:
			r[3] = "+" + _thousands(int(r[3]))
		if int(score.get("first_clear", 0)) > 0:
			d.conv = tr("RESULT_CONV_FIRST") % int(score.first_clear)
		elif float(score.get("seconds", 0)) < RunScore.MIN_SECONDS:
			d.conv = tr("RESULT_TOO_SHORT") % int(RunScore.MIN_SECONDS)
		else:
			d.conv = tr("RESULT_CONV") % [_thousands(d.total), RunScore.PTS_PER_SEAWEED,
				String.num(float(score.get("mult", 1.0)), 2), int(score.seaweed)]
			if int(score.get("cap", -1)) >= 0:
				d.conv += "  " + tr("RESULT_CONV_CAP") % int(score.cap)
	d.first = int(score.get("first_clear", 0)) > 0
	d.extra = result_note
	_result_b(d)
	_result.visible = true
	_result.modulate.a = 0.0
	create_tween().tween_property(_result, "modulate:a", 1.0, 0.12)
	InputGuard.attach(_result_panel)
	if _to_shop and is_instance_valid(_to_shop):
		_to_shop.grab_focus()
	else:
		_again.grab_focus()
	if _stars_row.visible:
		_light_stars()


func _result_header(survived: bool) -> String:
	var parts := []
	if game and game.get("stage") != null:
		parts.append(tr("RESULT_JOB_NO") % RunConfig.current_key())
	else:
		var mode_key: String = {RunConfig.Mode.ENDLESS: "MODE_ENDLESS", RunConfig.Mode.DAILY: "MODE_DAILY",
			RunConfig.Mode.CUSTOM: "MODE_CUSTOM", RunConfig.Mode.CHALLENGE: "MODE_CHALLENGE"}.get(RunConfig.mode, "")
		if mode_key != "":
			parts.append(tr(mode_key))
	if game and game.get("hard") != null:
		parts.append(tr(game.hard.display_name))
	elif game and game.get("region") != null:
		parts.append(tr(game.region.display_name))
	parts.append(tr("RESULT_SURVIVED") if survived else tr("RESULT_GAME_OVER"))
	return " · ".join(parts)


func _result_b(d: Dictionary) -> void:
	if _stars_row.get_parent():
		_stars_row.get_parent().remove_child(_stars_row)
	if _sheet and is_instance_valid(_sheet):
		_result.remove_child(_sheet)
		_sheet.queue_free()
	var sheet := ResultSheet.new()
	_sheet = sheet
	_result.add_child(sheet)
	sheet.build(d, _weapon_rows(), _stars_row if _stars_row.visible else null,
		ResourceLoader.exists(WORKSHOP_SCENE), ResourceLoader.exists(TITLE_SCENE))
	if not _stars_row.get_parent():
		_result.add_child(_stars_row)
	_result_panel = sheet.invoice
	_again = sheet.again
	_again.pressed.connect(func() -> void: game.restart())
	_to_shop = sheet.to_shop
	if _to_shop:
		_to_shop.pressed.connect(func() -> void: game.go_to(WORKSHOP_SCENE))
	var btns: Array = [_again]
	if _to_shop:
		btns.append(_to_shop)
	if sheet.to_title:
		sheet.to_title.pressed.connect(func() -> void: game.go_to(TITLE_SCENE))
		btns.append(sheet.to_title)
	UiUtil.juice_buttons(btns)
	Keys.choices(_result, btns)


func _weapon_rows() -> Array:
	var dmg: Dictionary = game.get("weapon_damage") if game and game.get("weapon_damage") != null else {}
	var ids := ["pistols"]
	var w = game.get("weapons") if game else null
	if w and w.get("floats") != null:
		for f in w.floats:
			if f != null and is_instance_valid(f) and not ids.has(f.id):
				ids.append(f.id)
	for k in dmg:
		if not ids.has(k) and ItemCatalog.ITEMS.has(k):
			ids.append(k)
	var rows := []
	for id in ids:
		var icon := "pipe_pistol"
		var nm := tr("ITEM_PISTOLS")
		if id != "pistols":
			icon = str(ItemCatalog.ITEMS[id].icon)
			nm = tr(str(ItemCatalog.ITEMS[id].name))
		rows.append([icon, nm, int(roundf(float(dmg.get(id, 0.0))))])
	rows.sort_custom(func(a, b): return a[2] > b[2])
	return rows


func reshow() -> void:
	if not _last_result.is_empty():
		callv("show_result", _last_result)


static func _thousands(n: int) -> String:
	var t := str(n)
	var out := ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return t + out


func set_stars(n: int, stage: Stage = null) -> void:
	_stars = n
	_stars_row.visible = true
	var ic := _stars_row.get_node("Mission") as TextureRect
	var icon := stage.mission_icon() if stage else ""
	ic.visible = icon != ""
	if icon != "":
		ic.texture = UiIcon.tex(icon)
		ic.modulate = Color.WHITE if n >= 3 else Color(1, 1, 1, 0.35)


func _light_stars() -> void:
	for i in 3:
		var l := _stars_row.get_child(i) as Label
		l.text = "☆"
		l.modulate = Color(1, 1, 1, 0.45)
		l.pivot_offset = l.size * 0.5
	if _stars <= 0:
		return
	var tw := create_tween()
	for i in _stars:
		var l := _stars_row.get_child(i) as Label
		tw.tween_interval(0.25)
		var k := i
		tw.tween_callback(func() -> void:
			l.text = "★"
			l.modulate = Color.WHITE
			l.scale = Vector2.ONE * 1.5
			Audio.play_sfx("ui_star", null, k))
		tw.tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)


func _build_result() -> void:
	_result = PanelContainer.new()
	_result.theme_type_variation = &"DimOverlay"
	_result.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result.visible = false
	add_child(_result)
	_stars_row = HBoxContainer.new()
	_stars_row.add_theme_constant_override("separation", UiPalette.U)
	_stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stars_row.visible = false
	for i in 3:
		var st := Paper.label("☆", 40, UiPalette.GAIN, true)
		st.add_theme_constant_override("outline_size", 8)
		st.add_theme_color_override("font_outline_color", UiPalette.INK)
		_stars_row.add_child(st)
	var mission := TextureRect.new()
	mission.name = "Mission"
	mission.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mission.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mission.custom_minimum_size = Vector2(44, 44)
	mission.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stars_row.add_child(mission)
	_result.add_child(_stars_row)


func _label(variation: StringName, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
