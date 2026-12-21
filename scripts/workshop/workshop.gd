class_name Workshop
extends Node3D

const P := preload("res://scripts/ui/ui_palette.gd")
const THEME := preload("res://assets/ui/workshop_theme.tres")
const ShowcaseManatee := preload("res://scripts/ui/showcase_manatee.gd")
const GAME_SCENE := "res://main.tscn"
const TITLE_SCENE := "res://scenes/ui/title.tscn"
const MANATEE_MODEL := "res://assets/models/player/manatee.glb"
const ENEMY_DIR := "res://data/enemies/"
const CODEX_ART := "res://assets/ui/codex/%s.png"
const CODEX_TABS := ["CODEX_ENEMIES", "CODEX_RECIPES", "RECORDS", "CODEX_ACHIEVEMENTS"]
const WARDROBE_SLOTS := ["SLOT_HEAD", "SLOT_BACK"]

const NAV := [
	[&"blueprint", "NAV_BLUEPRINT", "NAV_BLUEPRINT_TITLE", ["NAV_BP_LINE1", "NAV_BP_LINE2"], "duct_tape"],
	[&"toolbox", "NAV_TOOLBOX", "NAV_TOOLBOX", ["NAV_TB_LINE1", "NAV_TB_LINE2"], "shop_chest_mat"],
	[&"wardrobe", "NAV_WARDROBE", "NAV_WARDROBE", [], "rubber_duck"],
	[&"codex", "NAV_CODEX", "NAV_CODEX", ["NAV_CX_LINE1", "NAV_CX_LINE2", "NAV_CX_LINE3", "NAV_CX_LINE4"], "pretty_shell"],
	[&"door", "NAV_DOOR", "", [], "pipe_pistol"],
]

@export var camera_nudge := 0.12
@export var seaweed := 0

@onready var _camera: Camera3D = $Camera

const PET_POKE_LINES := ["PET_POKE_1", "PET_POKE_2", "PET_POKE_3", "PET_POKE_4", "PET_POKE_5"]
const PET_DIZZY_LINES := ["PET_DIZZY_1", "PET_DIZZY_2", "PET_DIZZY_3"]

var _props := {}
var _buttons := {}
var _cam_home: Transform3D
var _tip: Label
var _ui_root: Control
var _money_row: Control
var _money_lbl: Label
var _panel_layer: Control
var _menu_hide: Array[Control] = []
var _open := false
var _panel_spends := false
var _wardrobe_pivot: Node3D
var _wardrobe_manatee: Node3D

var _pet_pivot: Node3D
var _pet_body: Node3D
var _pet_home_basis: Basis = Basis.IDENTITY
var _pet_home_pos := Vector3.ZERO
var _pet_angle := 0.0
var _pet_vel := 0.0
var _pet_turn := 0.0
var _pet_hop := 0.0
var _pet_dizzy_t := 0.0
var _pet_clicks := 0
var _pet_lift := 0.0


func _ready() -> void:
	get_tree().paused = false
	Audio.play_music("workshop")
	get_viewport().physics_object_picking = false
	if has_node("/root/Records"):
		seaweed = get_node("/root/Records").get_seaweed()
	for n in find_children("*", "Node3D", true, false):
		if n.has_meta("vertex_colour"):
			_vertex_colour(n)
	_cam_home = _camera.global_transform
	_modes = WorkshopModes.attach(self)
	_codex_ui = WorkshopCodex.attach(self)
	_thumb_ui = WorkshopThumbs.attach(self)
	_story_ui = WorkshopStory.attach(self)
	_expand()
	_pet_pivot = get_node_or_null("SleepyManatee") as Node3D
	if _pet_pivot:
		_pet_home_pos = _pet_pivot.position
		_pet_body = _pet_pivot.get_node_or_null("Body") as Node3D
		if _pet_body == null:
			_pet_body = _pet_pivot
		_pet_home_basis = _pet_body.basis
	for p in find_children("*", "WorkshopProp", true, false):
		if p.has_meta("ws_extra"):
			continue
		_props[p.action] = p
		p.activated.connect(_activate)
		p.hovered.connect(func(prop, on): _show_tip(prop.label if on else ""))
	_build_ui()
	WorkshopGuide.attach(self)


func _process(delta: float) -> void:
	if _wardrobe_pivot and is_instance_valid(_wardrobe_pivot):
		_wardrobe_pivot.rotation.y += delta * 0.65
	if _pet_pivot:
		var t := Time.get_ticks_msec() * 0.001
		var breath := 1.0 + sin(t * 1.6) * 0.015
		_pet_pivot.scale = Vector3.ONE * breath
		_pet_hop = maxf(_pet_hop - delta * 4.5, 0.0)
		var spinning := absf(_pet_vel) > 0.001 or _pet_dizzy_t > 0.0 or _pet_off_level()
		var lift_to := WorkshopLayout.SPIN_LIFT if spinning else 0.0
		_pet_lift = move_toward(_pet_lift, lift_to, delta * (1.6 if spinning else 0.7))
		var down := 0.0
		if WorkshopLayout.SPIN_LIFT > 0.0:
			var k := clampf(_pet_lift / WorkshopLayout.SPIN_LIFT, 0.0, 1.0)
			down = k * k * (3.0 - 2.0 * k) * WorkshopLayout.SPIN_LIFT
		_pet_pivot.position = _pet_home_pos + Vector3(0.0, sin(_pet_hop * PI) * 0.06 + down, 0.0)
	if _pet_body:
		if _pet_dizzy_t > 0.0:
			_pet_dizzy_t = maxf(_pet_dizzy_t - delta, 0.0)
			_pet_vel = move_toward(_pet_vel, 0.0, 12.0 * delta)
		if absf(_pet_vel) > 0.001:
			var clear := clampf(_pet_lift / WorkshopLayout.SPIN_LIFT, 0.0, 1.0) if WorkshopLayout.SPIN_LIFT > 0.0 else 1.0
			var step := _pet_vel * delta * clear * clear
			_pet_angle += step
			_pet_turn += step
			_pet_vel = move_toward(_pet_vel, 0.0, 5.2 * delta)
			if _pet_turn >= TAU:
				_pet_turn -= TAU
				_on_pet_full_spin()
		elif _pet_dizzy_t <= 0.0 and _pet_off_level():
			var diff := roundf(_pet_angle / TAU) * TAU - _pet_angle
			var pull := signf(diff) * minf(absf(diff), maxf(absf(diff) * 4.0, 0.6) * delta)
			_pet_angle += pull
		if absf(_pet_vel) <= 0.001 and _pet_dizzy_t <= 0.0 and not _pet_off_level():
			_pet_angle = 0.0
			_pet_turn = 0.0
		_pet_body.basis = _pet_home_basis * Basis(Vector3.BACK, _pet_angle)


const PICK_RING := 7.0
var _hover_prop: WorkshopProp
var _covered := false


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_set_hover_prop(_pick_prop(e.position))
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var p := _pick_prop(e.position)
		_set_hover_prop(p)
		if p:
			p.click()
			get_viewport().set_input_as_handled()


func _set_hover_prop(p: WorkshopProp) -> void:
	if p == _hover_prop:
		return
	if _hover_prop and is_instance_valid(_hover_prop):
		_hover_prop.set_hover(false)
	_hover_prop = p
	if p:
		p.set_hover(true)


func _pick_prop(at: Vector2) -> WorkshopProp:
	if _camera == null or not _camera.is_inside_tree():
		return null
	var props: Array[WorkshopProp] = []
	for p in find_children("*", "WorkshopProp", true, false):
		var wp := p as WorkshopProp
		if wp.input_ray_pickable and wp.is_visible_in_tree() and not wp.is_queued_for_deletion():
			props.append(wp)
	var hit := _pick_ray(at, props)
	if hit or _covered:
		return hit
	var best: WorkshopProp = null
	var best_d := INF
	for k in 8:
		var off := Vector2.from_angle(k * TAU / 8.0) * PICK_RING
		var d := INF
		var p := _pick_ray(at + off, props)
		if p:
			d = p.ray_distance(_camera.project_ray_origin(at + off), _camera.project_ray_normal(at + off))
		if d < best_d:
			best_d = d
			best = p
	return best


func _pick_ray(at: Vector2, props: Array[WorkshopProp]) -> WorkshopProp:
	var from := _camera.project_ray_origin(at)
	var dir := _camera.project_ray_normal(at)
	_covered = false
	var best: WorkshopProp = null
	var best_d := INF
	for p in props:
		var d := p.ray_distance(from, dir)
		if d < best_d:
			best_d = d
			best = p
	var cover := get_node_or_null("Hammock")
	if cover and WorkshopProp.ray_distance_under(cover, from, dir) < best_d:
		_covered = true
		return null
	return best


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	_ui_root = root
	root.theme = THEME
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_build_menu(root)

	_tip = Label.new()
	_tip.theme_type_variation = &"HeaderLabel"
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 130)
	_tip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_tip)

	_panel_layer = Control.new()
	_panel_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_layer.visible = false
	root.add_child(_panel_layer)
	_panel_layer.visibility_changed.connect(func():
		for n in _menu_hide:
			if is_instance_valid(n):
				n.visible = not _panel_layer.visible
		if _money_row:
			_money_row.visible = not _panel_layer.visible or _panel_spends)


const SHELF_RAIL := Rect2(140, 614, 1000, 66)
const SHELF_X0 := 160.0
const SHELF_GAP := 16.0
const LABEL_SIZE := Vector2(178, 84)
const GO_SIZE := Vector2(212, 92)
const LABEL_TILT := [-1.0, 0.8, -0.5, 1.2, -1.0]
const STICKER_C := Vector2(1150, 90)
const STICKER_R := 78.0


func _build_menu(root: Control) -> void:
	var x := 26.0
	for j in 2:
		var b := _paper_plain_button(root)
		var sheet := PaperSheet.new(PaperSheet.Look.PLAIN, Paper.WHITE_PAPER, 620 + j)
		sheet.tilt = [-1.5, 1.0][j]
		sheet.set_pad(14, 4, 12, 4)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.add_child(h)
		var w := 26.0
		if j == 1:
			h.add_child(_paper_icon("seaweed_bundle", 28))
			w += 34.0
		var text := tr(["WS_EXIT", "WS_BG"][j])
		h.add_child(Paper.label(text, 20, Paper.INK, true))
		w += Paper.FONT_B.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var sz := Vector2(maxf(136.0, ceilf(w)), 50)
		b.position = Vector2(x, 22)
		b.size = sz
		b.custom_minimum_size = sz
		b.add_child(sheet)
		sheet.size = sz
		var tape := PaperTape.new(PaperTape.Kind.MASKING, Vector2(56, 20), [-6.0, 5.0][j])
		tape.position = Vector2(sz.x * 0.5 - 28.0, -10)
		b.add_child(tape)
		if j == 0:
			b.pressed.connect(_go.bind(TITLE_SCENE))
		else:
			b.pressed.connect(_activate.bind(&"decor_bg"))
		UiUtil.juice_buttons([b], 1.04, 0.45)
		_menu_hide.append(b)
		x += sz.x + 14.0

	var sticker := Control.new()
	sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sticker.position = STICKER_C - Vector2(STICKER_R, STICKER_R)
	sticker.size = Vector2(STICKER_R, STICKER_R) * 2.0
	sticker.pivot_offset = sticker.size * 0.5
	root.add_child(sticker)
	_money_row = sticker
	var r := STICKER_R
	sticker.add_child(PaperDraw.new(func(ci):
		var c := Vector2(r, r)
		ci.draw_circle(c + Vector2(5, 6), r, Color(0, 0, 0, 0.25))
		ci.draw_circle(c, r, Paper.WHITE_PAPER)
		ci.draw_arc(c, r, 0, TAU, 48, Paper.INK, 3.0, true)
		ci.draw_arc(c, r - 10.0, 0, TAU, 48, Color(Paper.INK, 0.5), 1.5, true), Rect2(Vector2.ZERO, sticker.size)))
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", -4)
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.position = Vector2(r - 70.0, r - 60.0)
	sv.size = Vector2(140, 120)
	sticker.add_child(sv)
	var ic := CenterContainer.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(_paper_icon("seaweed", 46))
	sv.add_child(ic)
	_money_lbl = Paper.label("", 38, Paper.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	sv.add_child(_money_lbl)
	sv.add_child(Paper.label(tr("WS_SEAWEED_UNIT"), 15, Color(Paper.INK, 0.6), true, HORIZONTAL_ALIGNMENT_CENTER))
	_set_money(seaweed)

	var shelf := Control.new()
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shelf)
	_menu_hide.append(shelf)
	shelf.add_child(PaperDraw.new(func(ci):
		ci.draw_rect(Rect2(SHELF_RAIL.position + Vector2(10, 10), SHELF_RAIL.size - Vector2(20, -4)), Color(0, 0, 0, 0.25))
		ci.draw_rect(SHELF_RAIL, Color("7a5232"))
		ci.draw_rect(Rect2(SHELF_RAIL.position, Vector2(SHELF_RAIL.size.x, 10)), Color("9b6e45"))
		ci.draw_rect(SHELF_RAIL, Paper.INK, false, 2.5)))
	x = SHELF_X0
	for i in NAV.size():
		var entry: Array = NAV[i]
		var go: bool = entry[0] == &"door"
		var sz := GO_SIZE if go else LABEL_SIZE
		var b := _paper_plain_button(shelf)
		b.position = Vector2(x, 596 if go else 602)
		b.size = sz
		b.custom_minimum_size = sz
		var s := PaperSheet.new(PaperSheet.Look.PLAIN, Paper.RED if go else Paper.WHITE_PAPER, 600 + i)
		s.tilt = LABEL_TILT[i % LABEL_TILT.size()]
		s.set_pad(14, 6, 12, 18)
		b.add_child(s)
		s.size = sz
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(h)
		var icon_px := 52 if go else 46
		h.add_child(_paper_icon(entry[4], icon_px))
		var text := tr("NAV_DOOR_BIG" if go else entry[1])
		var px := 26 if go else 22
		var room := sz.x - 14.0 - 12.0 - icon_px - 10.0
		while px > 14 and Paper.FONT_B.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
		h.add_child(Paper.label(text, px, Color.WHITE if go else Paper.INK, true))
		var seed_i := 900 + i
		var bars := PaperDraw.new(func(ci):
			var bx := sz.x - 62.0
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_i
			while bx < sz.x - 14.0:
				var bw := float(rng.randi_range(1, 2))
				ci.draw_rect(Rect2(bx, sz.y - 16.0, bw, 10.0), Color.WHITE if go else Color(Paper.INK, 0.7))
				bx += bw + 2.0, Rect2(Vector2.ZERO, sz))
		bars.pivot_offset = sz * 0.5
		bars.rotation_degrees = s.tilt
		b.add_child(bars)
		b.pressed.connect(_activate.bind(entry[0]))
		b.mouse_entered.connect(_light.bind(entry[0], true))
		b.mouse_exited.connect(_light.bind(entry[0], false))
		_buttons[entry[0]] = b
		x += sz.x + SHELF_GAP
	var nav_buttons: Array = []
	for entry in NAV:
		nav_buttons.append(_buttons[entry[0]])
	Keys.choices(shelf, nav_buttons)
	UiUtil.juice_buttons(nav_buttons, 1.04, 0.4)


func _paper_plain_button(parent: Control) -> Button:
	var b := Button.new()
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	return b


func _paper_icon(icon_name: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiIcon.tex(icon_name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _set_money(n: int) -> void:
	if _money_lbl == null:
		return
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	var text := ("-" if n < 0 else "") + s + out
	var px := 38
	while px > 18 and Paper.FONT_B.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 136.0:
		px -= 1
	_money_lbl.add_theme_font_size_override("font_size", px)
	_money_lbl.text = text


func _show_tip(text: String) -> void:
	if _tip:
		_tip.text = text
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if text != "" else Input.CURSOR_ARROW)


func _light(action: StringName, on: bool) -> void:
	var p: WorkshopProp = _props.get(action)
	if p:
		p.set_lit(on)
		_show_tip(p.label if on else "")


func _activate(action: StringName) -> void:
	if _open:
		return
	var p: WorkshopProp = _props.get(action)
	if p:
		p.set_lit(false)
	_show_tip("")
	if action == &"door":
		_nudge(p)
		_pop_prop(p)
		_show_modes()
		return
	if action == &"pet":
		_poke_pet()
		return
	if String(action).begins_with("decor_"):
		_nudge(p)
		_pop_prop(p)
		var lbl := p.label if p else ("DECOR_SPOT_" + String(action).trim_prefix("decor_").to_upper())
		_show_panel(action, lbl, [])
		return
	_open_lid(p, true)
	_pop_prop(p)
	_nudge(p)
	if action == &"aquarium":
		action = &"codex"
	if action == &"toolbox":
		_show_toolbox()
		return
	for entry in NAV:
		if entry[0] == action:
			_show_panel(action, entry[2], entry[3])


func _pet_off_level() -> bool:
	return absf(wrapf(_pet_angle, -PI, PI)) > 0.0005


func _poke_pet() -> void:
	_pet_clicks += 1
	_pet_hop = 1.0
	_pet_vel = minf(_pet_vel + 4.8, 16.0)
	if _pet_dizzy_t <= 0.0:
		_spawn_pet_bubble(PET_POKE_LINES[(_pet_clicks - 1) % PET_POKE_LINES.size()], P.PAPER)


func _on_pet_full_spin() -> void:
	_pet_dizzy_t = 1.8
	Audio.play_sfx("pet_spin")
	var gain := 0
	if has_node("/root/Records"):
		var rec := get_node("/root/Records")
		gain = rec.claim_pet_seaweed(1, 4)
		rec.add_stat("pet_spins")
		AchievementToast.show_all(Achievements.check())
		seaweed = rec.get_seaweed()
	if gain > 0:
		if _money_lbl:
			_set_money(seaweed)
		if _money_row:
			_money_row.pivot_offset = _money_row.size * 0.5
			var pop := create_tween()
			pop.tween_property(_money_row, "scale", Vector2(1.24, 1.24), 0.10)
			pop.tween_property(_money_row, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
		var ticks := create_tween()
		for i in gain:
			ticks.tween_callback(Audio.play_sfx.bind("seaweed_gain"))
			ticks.tween_interval(0.09)
		_spawn_pet_bubble(tr("PET_DIZZY_GIFT") % gain, P.GAIN)
	else:
		_spawn_pet_bubble(PET_DIZZY_LINES[_pet_clicks % PET_DIZZY_LINES.size()], P.CREAM)


var _active_bubble: Control = null


func _spawn_pet_bubble(text: String, bg_color: Color) -> void:
	if _ui_root == null or _pet_pivot == null or _camera == null:
		return
	if is_instance_valid(_active_bubble):
		_active_bubble.queue_free()
	var screen_pt := _camera.unproject_position(_pet_pivot.global_position + Vector3(0.0, 0.85, 0.0))
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = P.INK
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = text
	lbl.theme_type_variation = &"PanelLabel"
	lbl.add_theme_color_override("font_color", P.INK)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(lbl)
	_ui_root.add_child(panel)
	_active_bubble = panel
	panel.reset_size()
	var start_pos := screen_pt - Vector2(panel.size.x * 0.5, panel.size.y + 8.0)
	panel.position = start_pos
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "position:y", start_pos.y - 30.0, 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(panel, "modulate:a", 0.0, 0.45).set_delay(1.15)
	tw.chain().tween_callback(panel.queue_free)


func _nudge(p: WorkshopProp) -> void:
	if p == null:
		return
	var target := p.world_bounds().get_center()
	var to := _cam_home
	to.origin = _cam_home.origin.lerp(target, camera_nudge)
	create_tween().tween_property(_camera, "global_transform", to, 0.3).set_trans(Tween.TRANS_SINE)


func _open_lid(p: WorkshopProp, open: bool) -> void:
	if p == null:
		return
	var lid := p.target.find_child("Lid", true, false) as Node3D
	if lid:
		create_tween().tween_property(lid, "rotation:x", -0.9 if open else 0.0, 0.25).set_trans(Tween.TRANS_BACK)


func _pop_prop(p: WorkshopProp) -> void:
	if p == null or p.target == null:
		return
	var t := p.target
	if not t.has_meta(&"_rest_scale"):
		t.set_meta(&"_rest_scale", t.scale)
	var rest: Vector3 = t.get_meta(&"_rest_scale")
	t.scale = Vector3(rest.x * 1.12, rest.y * 0.88, rest.z * 1.12)
	create_tween().tween_property(t, "scale", rest, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _juice_buttons_in(root: Node, focus_scale := 1.035, tilt_deg := 0.4) -> void:
	if root == null or not ResourceLoader.exists("res://scripts/ui/ui_util.gd"):
		return
	var btns := root.find_children("*", "Button", true, false)
	if not btns.is_empty():
		UiUtil.juice_buttons(btns, focus_scale, tilt_deg)


func _show_panel(action: StringName, title: String, lines: Array) -> void:
	_open = true
	_panel_spends = action == &"wardrobe" or String(action).begins_with("decor")
	if _money_row and _panel_layer.visible:
		_money_row.visible = _panel_spends
	_wardrobe_pivot = null
	_wardrobe_manatee = null
	UiUtil.play("open", self)
	for c in _panel_layer.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = P.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _close_panel())
	_panel_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var wide := action in [&"blueprint", &"toolbox", &"codex", &"wardrobe"]
	var is_decor := String(action).begins_with("decor_")
	panel.custom_minimum_size = Vector2(920 if wide else (740 if is_decor else 620), 0)
	_panel_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", P.U + 4)
	panel.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", P.U * 2)
	box.add_child(head)
	var h := Label.new()
	h.text = title
	h.theme_type_variation = &"TitleLabel"
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h)
	var x_btn := Button.new()
	x_btn.text = "✕"
	x_btn.theme_type_variation = &"GhostButton"
	x_btn.custom_minimum_size = Vector2(52, 42)
	x_btn.focus_mode = Control.FOCUS_NONE
	x_btn.pressed.connect(_close_panel)
	head.add_child(x_btn)
	box.add_child(HSeparator.new())

	for line in (lines if not wide else []):
		var l := Label.new()
		l.text = "· " + line
		l.theme_type_variation = &"PanelLabel"
		box.add_child(l)

	var footer_left: Control = null
	if action == &"blueprint":
		var list := _framed_scroll(box, Vector2(860, 440))
		_fill_shop(list, action)
	elif action == &"wardrobe":
		_build_wardrobe(box)
	elif is_decor:
		var spot := Decor.SPOT_KEYS.find(String(action).trim_prefix("decor_"))
		var list := _framed_scroll(box, Vector2(680, 236 if spot == Decor.Spot.BG else 320))
		if spot == Decor.Spot.BG:
			_fill_bg(list)
		else:
			_fill_decor(list, spot)
	elif action == &"codex":
		_codex_ui._build_codex(box)
		var story_btn := Button.new()
		story_btn.text = "WS_STORY_REPLAY"
		story_btn.focus_mode = Control.FOCUS_NONE
		story_btn.pressed.connect(_story_ui._open_story)
		footer_left = HBoxContainer.new()
		footer_left.add_theme_constant_override("separation", P.U * 2)
		footer_left.add_child(story_btn)
		var tut_btn := Button.new()
		tut_btn.text = "WS_TUTORIAL_REPLAY"
		tut_btn.focus_mode = Control.FOCUS_NONE
		tut_btn.pressed.connect(func() -> void:
			RunConfig.start_tutorial()
			_go(GAME_SCENE))
		footer_left.add_child(tut_btn)
	else:
		var soon := Label.new()
		soon.text = "WS_SOON"
		soon.theme_type_variation = &"SmallLabel"
		box.add_child(soon)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", P.U * 2)
	box.add_child(footer)
	if footer_left:
		footer.add_child(footer_left)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var close := Button.new()
	close.text = "CLOSE"
	close.custom_minimum_size = Vector2(140, 46)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(_close_panel)
	footer.add_child(close)
	_juice_buttons_in(_panel_layer)

	_panel_layer.visible = true
	_juice_buttons_in(_panel_layer)
	Keys.choices(panel, [], _close_panel)
	if ResourceLoader.exists("res://scripts/ui/ui_util.gd"):
		UiUtil.pop_open(panel)


func _framed_scroll_container(parent: Control, min_size: Vector2) -> ScrollContainer:
	var tray := PanelContainer.new()
	tray.theme_type_variation = &"WoodTray"
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(tray)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = min_size
	tray.add_child(scroll)
	return scroll


func _framed_scroll(parent: Control, min_size: Vector2) -> VBoxContainer:
	var scroll := _framed_scroll_container(parent, min_size)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", P.U + 4)
	scroll.add_child(list)
	return list


func _fill_shop(list: VBoxContainer, action: StringName) -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	if action == &"blueprint":
		var found := Recipes.RECIPES.filter(func(r): return Shop.is_recipe_open(r.id)).size()
		var count := Label.new()
		count.text = tr("BP_FOUND_COUNT") % [found, Recipes.RECIPES.size()]
		count.theme_type_variation = &"PanelLabel"
		list.add_child(count)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", P.U + 4)
		grid.add_theme_constant_override("v_separation", P.U + 4)
		list.add_child(grid)
		for r in Recipes.RECIPES:
			grid.add_child(_blueprint_card(r))
	_juice_buttons_in(list)


func _blueprint_card(r: Dictionary) -> Control:
	var known := Shop.is_recipe_open(r.id)
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardSelected" if known else &"Card"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", P.U + 4)
	card.add_child(row)
	var slot := _codex_ui._codex_slot(54, UiIcon.tex(r.icon))
	if not known:
		for t in slot.find_children("*", "TextureRect", true, false):
			(t as TextureRect).modulate = Color(0.16, 0.12, 0.1, 0.82)
	row.add_child(slot)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	var name_lbl := Label.new()
	name_lbl.text = r.name if known else "???"
	name_lbl.theme_type_variation = &"PanelLabel"
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(name_lbl)
	if known:
		var mats := []
		var cost := Recipes.cost(r)
		for m in cost:
			for i in int(cost[m]):
				mats.append(Recipes.MATERIALS[m].icon)
		col.add_child(_icon_row(mats))
	else:
		var where := Label.new()
		where.text = tr("BP_FOUND_IN") % " · ".join(Shop.found_in(r.id))
		where.theme_type_variation = &"PanelLabel"
		where.add_theme_font_size_override("font_size", 15)
		col.add_child(where)
	return card


func _lock_button(b: Button, problem: String) -> void:
	b.text = tr(Shop.lock_text(problem)).replace("|", "\n")
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.add_theme_font_size_override("font_size", P.FONT_MIN)
	b.add_theme_constant_override("line_spacing", 0)
	b.add_theme_color_override("font_disabled_color", Color(P.INK, 0.80))
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.86, 0.80, 0.68, 0.92)
	pill.border_color = Color(P.INK, 0.28)
	pill.set_border_width_all(2)
	pill.set_corner_radius_all(9)
	pill.content_margin_left = 10
	pill.content_margin_right = 10
	pill.content_margin_top = 5
	pill.content_margin_bottom = 6
	b.add_theme_stylebox_override("disabled", pill)
	b.add_theme_stylebox_override("normal", pill)
	b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, 124), maxf(b.custom_minimum_size.y, 48))
	b.disabled = true


func _icon_row(icons: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	for icon in icons:
		var t := TextureRect.new()
		t.texture = UiIcon.tex(icon)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(34, 34)
		h.add_child(t)
	return h


func _show_toolbox() -> void:
	_open = true
	for c in _panel_layer.get_children():
		c.queue_free()
	var tb := ToolboxScreen.new()
	tb.tab = _shop_tab
	tb.buy_upgrade = func(id: String) -> bool:
		if not Shop.buy_upgrade(id):
			return false
		_after_toolbox_buy()
		return true
	tb.buy_toolbox = func() -> bool:
		if not Shop.buy_toolbox():
			return false
		_build_tier_furniture()
		_after_toolbox_buy()
		return true
	tb.tab_changed.connect(func(i: int) -> void: _shop_tab = i)
	tb.closed.connect(func() -> void:
		_close_panel()
		tb.queue_free())
	_panel_layer.add_child(tb)
	_panel_layer.visible = true
	UiUtil.play("open", self)
	Keys.choices(tb, [], tb.close)


func _after_toolbox_buy() -> void:
	AchievementToast.show_all(Achievements.check())
	seaweed = Shop.seaweed()
	if _money_lbl:
		_set_money(seaweed)


var _wardrobe_slot_tab := 0
var _shop_tab := 0


func _build_wardrobe(box: VBoxContainer) -> void:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", P.U * 2)
	box.add_child(split)

	var preview_tray := PanelContainer.new()
	preview_tray.theme_type_variation = &"WoodTray"
	preview_tray.custom_minimum_size = Vector2(280, 390)
	split.add_child(preview_tray)
	_build_wardrobe_manatee(preview_tray)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", P.U + 4)
	split.add_child(right)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", P.U)
	right.add_child(tabs)
	var list := _framed_scroll(right, Vector2(556, 330))

	var tab_btns: Array[Button] = []
	for i in WARDROBE_SLOTS.size():
		var b := Button.new()
		b.text = WARDROBE_SLOTS[i]
		b.custom_minimum_size = Vector2(130, 44)
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = &"TabActiveButton" if i == _wardrobe_slot_tab else &"Button"
		b.pressed.connect(func() -> void:
			_wardrobe_slot_tab = i
			for ti in tab_btns.size():
				tab_btns[ti].theme_type_variation = &"TabActiveButton" if ti == i else &"Button"
			_fill_wardrobe(list))
		tabs.add_child(b)
		tab_btns.append(b)
	_fill_wardrobe(list)


func _build_wardrobe_manatee(holder: Control) -> void:
	if not ResourceLoader.exists(MANATEE_MODEL):
		return
	var preview := ShowcaseManatee.create_wardrobe_preview(holder)
	_wardrobe_pivot = preview.pivot
	_wardrobe_manatee = preview.manatee
	_refresh_wardrobe_manatee()


func _refresh_wardrobe_manatee() -> void:
	if _wardrobe_manatee == null or not is_instance_valid(_wardrobe_manatee):
		return
	if _wardrobe_manatee.has_method("refresh_costumes"):
		_wardrobe_manatee.call("refresh_costumes")
		return
	var hat_socket := _wardrobe_manatee.find_child("HatSocket", true, false) as Node3D
	var back_socket := _wardrobe_manatee.get_node_or_null("BackSocket") as Node3D
	if back_socket == null:
		back_socket = Node3D.new()
		back_socket.name = "BackSocket"
		back_socket.position = Vector3(0.0, 0.47, 0.1)
		_wardrobe_manatee.add_child(back_socket)
	for sock in [hat_socket, back_socket]:
		if sock:
			for c in sock.get_children():
				c.queue_free()
	for slot in WARDROBE_SLOTS.size():
		var cos_res: Costume = Costumes.worn(slot)
		var target := hat_socket if slot == Costume.Slot.HEAD else back_socket
		if cos_res and target and cos_res.model != "" and ResourceLoader.exists(cos_res.model):
			var piece := (load(cos_res.model) as PackedScene).instantiate() as Node3D
			piece.position = cos_res.offset
			piece.rotation_degrees = cos_res.rotation_deg
			piece.scale = cos_res.scale
			if cos_res.vertex_colours:
				_vertex_colour(piece)
			target.add_child(piece)


func _fill_wardrobe(list: VBoxContainer) -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", P.U + 2)
	grid.add_theme_constant_override("v_separation", P.U + 2)
	list.add_child(grid)
	for c in Costumes.of_slot(_wardrobe_slot_tab):
		grid.add_child(_wardrobe_cell(list, c))
	_juice_buttons_in(list)


func _wardrobe_cell(list: VBoxContainer, c: Costume) -> Control:
	var owned := Costumes.is_owned(c)
	var worn := Costumes.is_worn(c)
	var for_sale := c.source == Costume.Source.SHOP and c.price > 0
	var known := owned or for_sale
	var cell := PanelContainer.new()
	cell.theme_type_variation = &"CardSelected" if worn else &"Card"
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card_sb := THEME.get_stylebox("panel", "CardSelected" if worn else "Card").duplicate() as StyleBoxFlat
	if card_sb:
		card_sb.content_margin_left = 12
		card_sb.content_margin_right = 12
		card_sb.content_margin_top = 10
		card_sb.content_margin_bottom = 12
		cell.add_theme_stylebox_override("panel", card_sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", P.U + 2)
	if not known:
		row.modulate.a = 0.6
	cell.add_child(row)

	var icon_box := Panel.new()
	icon_box.custom_minimum_size = Vector2(54, 54)
	icon_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ib_sb := StyleBoxFlat.new()
	ib_sb.bg_color = Color(P.INK, 0.07)
	ib_sb.set_corner_radius_all(12)
	icon_box.add_theme_stylebox_override("panel", ib_sb)
	row.add_child(icon_box)
	var art: Texture2D = null
	if known and c.icon != "" and ResourceLoader.exists("res://assets/ui/icons/%s.png" % c.icon):
		art = UiIcon.tex(c.icon)
	if art:
		_codex_ui._put_art(icon_box, art)
	elif known:
		_thumb_ui._costume_thumb(icon_box, c)
	else:
		var q := Label.new()
		q.text = "?"
		q.theme_type_variation = &"DimLabel"
		q.add_theme_font_size_override("font_size", 22)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_box.add_child(q)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(v)
	var name_lbl := Label.new()
	name_lbl.text = c.display_name if known else "???"
	name_lbl.theme_type_variation = &"PanelLabel"
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name_lbl)
	var bonus_str := Costumes.stat_text(c)
	var has_hint := false
	if known and bonus_str != "":
		var st_lbl := Label.new()
		st_lbl.text = bonus_str
		st_lbl.theme_type_variation = &"PanelLabel"
		st_lbl.add_theme_font_size_override("font_size", P.FONT_MIN - 1)
		st_lbl.add_theme_color_override("font_color", Color("207848"))
		v.add_child(st_lbl)
	elif not known and c.source == Costume.Source.ACHIEVEMENT:
		for ach in Achievements.LIST:
			if str(ach.get("costume", "")) == c.id:
				var ach_lbl := Label.new()
				ach_lbl.text = tr(str(ach.name))
				ach_lbl.theme_type_variation = &"SmallLabel"
				ach_lbl.add_theme_font_size_override("font_size", P.FONT_MIN - 1)
				ach_lbl.add_theme_color_override("font_color", Color(P.INK, 0.72))
				ach_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.add_child(ach_lbl)
				has_hint = true
				break

	if owned or for_sale or not has_hint:
		var b := Button.new()
		b.custom_minimum_size = Vector2(106, 36)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		if owned:
			b.text = "✓" if worn else "WEAR"
			if worn:
				b.theme_type_variation = &"TabActiveButton"
			_compact_btn_pad(b, &"TabActiveButton" if worn else &"Button")
			b.pressed.connect(func():
				Costumes.toggle(c)
				if Costumes.is_worn(c):
					Audio.play_sfx("ui_equip")
				_refresh_wardrobe_manatee()
				_fill_wardrobe(list))
		elif for_sale and Shop.lock_text(Costumes.buy_problem(c)) != "":
			_lock_button(b, Costumes.buy_problem(c))
		elif for_sale:
			b.text = "%d" % c.price
			b.icon = UiIcon.tex("seaweed")
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 24)
			b.disabled = Costumes.buy_problem(c) != ""
			_compact_btn_pad(b, &"Button")
			b.pressed.connect(func():
				if Costumes.buy(c):
					Costumes.toggle(c)
					seaweed = Shop.seaweed()
					if _money_lbl:
						_set_money(seaweed)
					_refresh_wardrobe_manatee()
					_fill_wardrobe(list))
		else:
			b.text = "COSTUME_NOT_FOR_SALE"
			b.add_theme_font_size_override("font_size", 13)
			_compact_btn_pad(b, &"Button")
			b.disabled = true
		v.add_child(b)
	return cell


func _compact_btn_pad(b: Button, variation: StringName) -> void:
	for st in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
		var sb := THEME.get_stylebox(st, variation).duplicate() as StyleBoxFlat
		if sb:
			sb.content_margin_left = 12
			sb.content_margin_right = 12
			sb.content_margin_top = 4 if st != "pressed" and st != "hover_pressed" else 6
			sb.content_margin_bottom = 6 if st != "pressed" and st != "hover_pressed" else 4
			b.add_theme_stylebox_override(st, sb)


var _modes: WorkshopModes
var _codex_ui: WorkshopCodex
var _thumb_ui: WorkshopThumbs
var _story_ui: WorkshopStory

func _codex_count_label(v: VBoxContainer) -> Label:
	return _codex_ui._codex_count_label(v)


func _codex_grid(v: VBoxContainer, columns: int) -> GridContainer:
	return _codex_ui._codex_grid(v, columns)


func _codex_slot(px: int, art: Texture2D) -> Control:
	return _codex_ui._codex_slot(px, art)


func _show_regions() -> void:
	_story_ui._show_regions()


func _show_stages(r: Region, hard := false) -> void:
	_story_ui._show_stages(r, hard)


func _start_stage(r: Region, i: int, hard := false) -> void:
	_story_ui._start_stage(r, i, hard)


func _open_story() -> void:
	_story_ui._open_story()


func _show_modes() -> void:
	_modes._show_modes()


func _show_endless() -> void:
	_modes._show_endless()


func _show_challenge(level := 0) -> void:
	if level > 0:
		WorkshopModes.challenge_pick = level
	_modes._show_challenge()


func _screen(title: String, back: Callable = Callable(), min_width := 0) -> VBoxContainer:
	_open = true
	for c in _panel_layer.get_children():
		_panel_layer.remove_child(c)
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = P.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _close_panel())
	_panel_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	if min_width > 0:
		panel.custom_minimum_size = Vector2(min_width, 0)
	_panel_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", P.U + 4)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", P.U * 2)
	box.add_child(head)
	if back.is_valid():
		var b := Button.new()
		b.text = "←"
		b.theme_type_variation = &"GhostButton"
		b.custom_minimum_size = Vector2(56, 42)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(back)
		head.add_child(b)
	var h := Label.new()
	h.text = title
	h.theme_type_variation = &"TitleLabel"
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h)
	var x_btn := Button.new()
	x_btn.text = "✕"
	x_btn.theme_type_variation = &"GhostButton"
	x_btn.custom_minimum_size = Vector2(52, 42)
	x_btn.focus_mode = Control.FOCUS_NONE
	x_btn.pressed.connect(_close_panel)
	head.add_child(x_btn)
	if title != "":
		box.add_child(HSeparator.new())
	_panel_layer.visible = true
	Keys.choices(panel, [], back if back.is_valid() else _close_panel)
	_juice_buttons_in(_panel_layer)
	if ResourceLoader.exists("res://scripts/ui/ui_util.gd"):
		UiUtil.pop_open(panel)
	return box


func _screen_close(box: VBoxContainer, footer_center: Control = null) -> void:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", P.U * 2)
	box.add_child(footer)
	var left_pad := Control.new()
	left_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if footer_center:
		left_pad.custom_minimum_size.x = 140
	footer.add_child(left_pad)
	if footer_center:
		footer.add_child(footer_center)
		var right_pad := Control.new()
		right_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_child(right_pad)
	var close := Button.new()
	close.text = "CLOSE"
	close.custom_minimum_size = Vector2(140, 46)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(_close_panel)
	footer.add_child(close)
	_juice_buttons_in(_panel_layer)


func _records_node() -> Node:
	return get_node("/root/Records") if has_node("/root/Records") else null


func _shake(c: Control) -> void:
	UiUtil.play("deny", self)
	var x0 := c.position.x
	var tw := c.create_tween()
	for dx in [-10.0, 10.0, -6.0, 6.0, 0.0]:
		tw.tween_property(c, "position:x", x0 + dx, 0.05)


func _icon_tex(icon: String) -> Texture2D:
	return UiIcon.tex(icon) if icon != "" else null


func _small_button(text: String, w := 64.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	return b


func _region_thumb(slot: Control, r: Region) -> void:
	var model := "res://assets/models/misc/seafloor/coral_brain.glb"
	var mat: Material = null
	var view := Vector3(1.0, 0.7, 0.5)
	if r.id == 2:
		model = "res://assets/models/misc/seafloor/treasure_chest.glb"
	elif r.id >= 3:
		model = "res://assets/models/hazards/meteor.glb"
		mat = _vc_mat("base")
		view = Vector3(1.0, 0.65, 0.45)
	if ResourceLoader.exists(model):
		_thumb_ui._thumb_into(slot, "region:%d" % r.id, load(model) as PackedScene, mat, view)


func _story_cell(w: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, 0)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _cell_box(b: Button) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", P.U)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, P.U)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	return v


func _cell_label(v: Control, text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	return l


func _star_count_row(got: int, total: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := TextureRect.new()
	t.texture = _icon_tex("star_on")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(22, 22)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(t)
	_cell_label(h, "%d / %d" % [got, total], &"SmallLabel")
	return h


func _stars_icons(n: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var t := TextureRect.new()
		t.texture = _icon_tex("star_on" if i < n else "star_off")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(28, 28)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(t)
	return h


func _close_panel() -> void:
	if _open:
		UiUtil.play("close", self)
	_open = false
	_panel_spends = false
	_wardrobe_pivot = null
	_wardrobe_manatee = null
	_panel_layer.visible = false
	for p in _props.values():
		_open_lid(p, false)
	create_tween().tween_property(_camera, "global_transform", _cam_home, 0.3).set_trans(Tween.TRANS_SINE)


var _vc := {}


func _vertex_colour(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var src: Material = n.mesh.surface_get_material(i)
			var nm: String = src.resource_name if src else "Base"
			var kind := "glass" if nm.begins_with("Glass") else ("glow" if nm.begins_with("Glow") else "base")
			n.set_surface_override_material(i, _vc_mat(kind))
	for c in n.get_children():
		_vertex_colour(c)


func _vc_mat(kind: String) -> StandardMaterial3D:
	if not _vc.has(kind):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.85
		if kind == "glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.1
		elif kind == "glow":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_vc[kind] = m
	return _vc[kind]


func _go(path: String) -> void:
	if has_node("/root/SceneFader"):
		var fader := get_node("/root/SceneFader")
		if fader.has_method("is_busy") and fader.is_busy():
			return
		fader.change_scene(path)
	else:
		get_tree().change_scene_to_file(path)


var _tier_root: Node3D
var _decor_roots := {}


func _expand() -> void:
	if not WorkshopLayout.applies(self):
		return
	_build_hammock()
	var wr := _place(WorkshopLayout.WARDROBE, self, "Wardrobe")
	if wr:
		_add_prop(wr, &"wardrobe", "NAV_WARDROBE")
	_tier_root = Node3D.new()
	_tier_root.name = "ToolboxFurniture"
	add_child(_tier_root)
	_build_tier_furniture()
	for s in Decor.SPOT_KEYS.size():
		var r := Node3D.new()
		r.name = "DecorSpot_" + Decor.SPOT_KEYS[s]
		add_child(r)
		_decor_roots[s] = r
		_build_decor_spot(s)


func _place(e: Dictionary, parent: Node, node_name := "") -> Node3D:
	var path: String = e.get("model", "")
	if path == "" or not ResourceLoader.exists(path):
		return null
	var n := (load(path) as PackedScene).instantiate() as Node3D
	if node_name != "":
		n.name = node_name
	var rot: Vector3 = e.get("rot", Vector3.ZERO)
	n.transform = Transform3D(Basis.from_euler(rot * PI / 180.0).scaled(Vector3.ONE * float(e.get("scale", 1.0))),
		e.get("pos", Vector3.ZERO))
	parent.add_child(n)
	if bool(e.get("vertex_colours", false)) or bool(e.get("vc", false)):
		_vertex_colour(n)
	return n


func _add_prop(target: Node3D, action: StringName, label: String, idle_glow := false) -> WorkshopProp:
	var p := WorkshopProp.new()
	p.name = "Prop_" + String(action)
	p.action = action
	p.label = label
	p.always_lit = idle_glow
	p.set_meta("ws_extra", true)
	target.add_child(p)
	_props[action] = p
	p.activated.connect(_activate)
	p.hovered.connect(func(prop, on): _show_tip(prop.label if on else ""))
	return p


func _build_tier_furniture() -> void:
	if _tier_root == null:
		return
	for c in _tier_root.get_children():
		c.queue_free()
	var lv := Shop.toolbox_level()
	for e in WorkshopLayout.FURNITURE:
		if int(e.tier) <= lv:
			_place(e, _tier_root)


func _build_hammock() -> void:
	var h: Dictionary = WorkshopLayout.HAMMOCK
	var old := get_node_or_null("Hammock")
	if old:
		remove_child(old)
		old.queue_free()
	var root := Node3D.new()
	root.name = "Hammock"
	root.position = h.pos
	root.rotation_degrees.y = h.yaw
	add_child(root)
	var model: String = h.get("model", "")
	if model != "" and ResourceLoader.exists(model):
		var m_inst := (load(model) as PackedScene).instantiate()
		root.add_child(m_inst)
		if bool(h.get("vertex_colours", false)):
			_vertex_colour(root)
	else:
		_code_hammock(root, h)
	var pet := get_node_or_null("SleepyManatee") as Node3D
	if pet:
		pet.position = h.pos + Vector3(0.0, WorkshopLayout.SLEEPER_LIFT, 0.0)
		pet.rotation_degrees.y = h.yaw
		var body := pet.get_node_or_null("Body") as Node3D
		if body:
			body.basis = (Basis(Vector3.BACK, deg_to_rad(WorkshopLayout.SLEEPER_ROLL))
				* Basis(Vector3.UP, PI * 0.5)).scaled_local(Vector3.ONE * WorkshopLayout.SLEEPER_SCALE)
			_fit_pet_click(pet, body)


func _fit_pet_click(pet: Node3D, body: Node3D) -> void:
	var area := pet.get_node_or_null("Prop_pet") as Area3D
	var mesh := body.find_child("Manatee", true, false) as MeshInstance3D
	if area == null or mesh == null:
		return
	for c in area.get_children():
		if c is CollisionShape3D:
			area.remove_child(c)
			c.queue_free()
	var to_pet := body.transform * _xform_to(mesh, body)
	var box := mesh.get_aabb()
	var axis := (to_pet.basis * Vector3.BACK).normalized()
	var length := (to_pet.basis * Vector3(0, 0, box.size.z)).length()
	var radius := (to_pet.basis * Vector3(box.size.x * 0.5, 0, 0)).length()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = maxf(length, radius * 2.0)
	var cs := CollisionShape3D.new()
	cs.shape = cap
	var side := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	cs.transform = Transform3D(Basis(side, axis, side.cross(axis)), to_pet * box.get_center())
	area.add_child(cs)


func _xform_to(n: Node3D, ancestor: Node3D) -> Transform3D:
	var t := Transform3D()
	var c: Node = n
	while c != ancestor and c is Node3D:
		t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


func _code_hammock(root: Node3D, h: Dictionary) -> void:
	var wood := _plain_mat(Color(0.52, 0.36, 0.24))
	var cloth := _plain_mat(Color(0.86, 0.5, 0.46))
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rope := _plain_mat(Color(0.86, 0.79, 0.62))
	var half: float = h.length * 0.5
	var ph: float = h.post_h
	var end_x := half - 0.4
	var top := ph - 0.32
	for sx: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.09
		cm.height = ph
		cm.radial_segments = 6
		cm.rings = 1
		cm.material = wood
		post.mesh = cm
		post.position = Vector3(sx * half, ph * 0.5, 0.0)
		root.add_child(post)
		for dz: float in [-0.12, 0.12]:
			_rope(root, Vector3(sx * (half - 0.05), ph - 0.1, 0.0), Vector3(sx * end_x, top, dz), rope)
	var nx := 14
	var nz := 4
	var pts := []
	for i in nx + 1:
		var t := float(i) / nx
		var x := lerpf(-end_x, end_x, t)
		var mid := top - float(h.sag) * (1.0 - pow(2.0 * t - 1.0, 2.0))
		var w := float(h.width) * (0.3 + 0.7 * sin(PI * t)) * 0.5
		var row := []
		for j in nz + 1:
			var u := float(j) / nz * 2.0 - 1.0
			row.append(Vector3(x, mid + 0.2 * u * u * sin(PI * t), u * w))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in nx:
		for j in nz:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i + 1][j]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i][j + 1]
			for v: Vector3 in [a, b, c, a, c, d]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = cloth
	root.add_child(mi)


func _rope(parent: Node3D, from: Vector3, to: Vector3, mat: Material, radius := 0.015) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = from.distance_to(to)
	cm.radial_segments = 4
	cm.rings = 1
	cm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	var y := (to - from).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (from + to) * 0.5)
	parent.add_child(mi)


func _plain_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func _build_decor_spot(s: int) -> void:
	var root: Node3D = _decor_roots.get(s)
	if root == null:
		return
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	if s == Decor.Spot.BG:
		_apply_backdrop(root)
		return
	var spot: Dictionary = WorkshopLayout.DECOR_SPOTS[s]
	var yaw := Basis.from_euler(Vector3(0.0, deg_to_rad(float(spot.get("yaw", 0.0))), 0.0))
	var anchor := Node3D.new()
	root.add_child(anchor)
	match s:
		Decor.Spot.AIR:
			anchor.position = spot.top - Vector3(0.0, spot.length, 0.0)
			_rope(root, spot.top, anchor.position, _plain_mat(Color(0.86, 0.79, 0.62)), 0.012)
		_:
			anchor.position = spot.pos
	anchor.basis = yaw
	var id := Decor.placed(s)
	var d := Decor.of(id) if id != "" else null
	var target: Node3D
	if d and ResourceLoader.exists(d.model):
		target = (load(d.model) as PackedScene).instantiate() as Node3D
		target.transform = Transform3D(Basis.from_euler(d.rotation_deg * PI / 180.0).scaled(Vector3.ONE * d.scale), d.offset)
		anchor.add_child(target)
		if d.vertex_colours:
			_vertex_colour(target)
	else:
		target = _decor_marker(s)
		anchor.add_child(target)
	_add_prop(target, StringName("decor_" + Decor.SPOT_KEYS[s]), "DECOR_SPOT_" + String(Decor.SPOT_KEYS[s]).to_upper(), d == null)


func _apply_backdrop(root: Node3D) -> void:
	var bg_id := Decor.placed(Decor.Spot.BG)
	if bg_id == "":
		bg_id = WorkshopLayout.DEFAULT_BG
	var bg := WorkshopLayout.backdrop(bg_id)
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		if not has_meta("env_base"):
			set_meta("env_base", {"fog_density": we.environment.fog_density, "fog_mode": we.environment.fog_mode})
		we.environment.background_color = bg.get("bg_color", we.environment.background_color)
		we.environment.fog_light_color = bg.get("fog_color", we.environment.fog_light_color)
		we.environment.ambient_light_color = bg.get("ambient", we.environment.ambient_light_color)
		we.environment.fog_density = float(bg.get("fog_density", get_meta("env_base").fog_density))
		we.environment.fog_mode = get_meta("env_base").fog_mode
		if bg.has("fog_depth"):
			var fd: Vector2 = bg.fog_depth
			we.environment.fog_mode = Environment.FOG_MODE_DEPTH
			we.environment.fog_depth_begin = fd.x
			we.environment.fog_depth_end = fd.y
			we.environment.fog_depth_curve = 1.0
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.light_color = bg.get("sun_color", sun.light_color)
		sun.light_energy = float(bg.get("sun_energy", sun.light_energy))
	_apply_sand(bg)
	var fx := BackdropFx.new()
	fx.name = "BackdropFx"
	fx.env = we.environment if we else null
	fx.sun = sun
	root.add_child(fx)
	for e in bg.get("props", []):
		var n := _place(e, root)
		if n:
			fx.add_prop(n, e)
	fx.setup(bg.get("fx", {}))


func _apply_sand(bg: Dictionary) -> void:
	var floor_mi := get_node_or_null("Floor") as MeshInstance3D
	if floor_mi == null or floor_mi.mesh == null:
		return
	var m := floor_mi.mesh.surface_get_material(0) as ShaderMaterial
	if m == null:
		return
	if floor_mi.material_override == null:
		floor_mi.material_override = m.duplicate()
	var om := floor_mi.material_override as ShaderMaterial
	var sand: Array = bg.get("sand", [])
	var keys := ["sand_light", "sand_mid", "sand_dark"]
	for i in keys.size():
		om.set_shader_parameter(keys[i], sand[i] if i < sand.size() else m.get_shader_parameter(keys[i]))
	om.set_shader_parameter("caustic_strength", bg.get("caustic", m.get_shader_parameter("caustic_strength")))


func _decor_marker(s: int) -> Node3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.97, 1.0, 0.18)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	match s:
		Decor.Spot.AIR:
			var sm := SphereMesh.new()
			sm.radius = 0.16
			sm.height = 0.32
			sm.radial_segments = 8
			sm.rings = 4
			mi.mesh = sm
			mi.position.y = -0.16
		_:
			var cm := CylinderMesh.new()
			cm.top_radius = 0.45
			cm.bottom_radius = 0.45
			cm.height = 0.04
			cm.radial_segments = 12
			mi.mesh = cm
			mi.position.y = 0.03
	mi.material_override = m
	var holder := Node3D.new()
	holder.add_child(mi)
	return holder


func _fill_decor(list: VBoxContainer, s: int) -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", P.U + 4)
	grid.add_theme_constant_override("v_separation", P.U + 4)
	list.add_child(grid)
	for d: Decor in Decor.for_spot(s):
		var is_placed := Decor.placed(s) == d.id
		var card := PanelContainer.new()
		card.theme_type_variation = &"CardSelected" if is_placed else &"Card"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", P.U + 2)
		card.add_child(row)
		grid.add_child(card)
		var slot := _codex_ui._codex_slot(56, null)
		row.add_child(slot)
		if ResourceLoader.exists(d.model):
			_thumb_ui._thumb_into(slot, "decor:" + d.id, load(d.model) as PackedScene, _vc_mat("base") if d.vertex_colours else null,
				Vector3(0.45, 0.5, 1.0))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(col)
		var name_lbl := Label.new()
		name_lbl.text = d.display_name
		name_lbl.theme_type_variation = &"PanelLabel"
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(name_lbl)
		var b := Button.new()
		b.custom_minimum_size = Vector2(116, 42)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.focus_mode = Control.FOCUS_NONE
		if not Decor.owned(d.id) and Shop.lock_text(Decor.buy_problem(d)) != "":
			_lock_button(b, Decor.buy_problem(d))
		elif not Decor.owned(d.id):
			b.text = "%d" % d.price
			b.icon = UiIcon.tex("seaweed")
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 32)
			b.disabled = Shop.seaweed() < d.price
			b.pressed.connect(func():
				if Decor.buy(d.id):
					Decor.place(s, d.id)
					_after_decor(list, s))
		elif is_placed:
			b.text = "DECOR_TAKE"
			b.theme_type_variation = &"TabActiveButton"
			b.pressed.connect(func():
				Decor.place(s, "")
				_after_decor(list, s))
		else:
			b.text = "DECOR_PUT"
			b.pressed.connect(func():
				Decor.place(s, d.id)
				_after_decor(list, s))
		col.add_child(b)
	_juice_buttons_in(list)


func _after_decor(list: VBoxContainer, s: int) -> void:
	seaweed = Shop.seaweed()
	if _money_lbl:
		_set_money(seaweed)
	_build_decor_spot(s)
	_fill_decor(list, s)


func _fill_bg(list: VBoxContainer) -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", P.U + 4)
	grid.add_theme_constant_override("v_separation", P.U + 4)
	list.add_child(grid)
	var active_id := Decor.placed(Decor.Spot.BG)
	if active_id == "":
		active_id = WorkshopLayout.DEFAULT_BG
	for entry in WorkshopLayout.BACKDROPS:
		var id: String = str(entry.get("id", ""))
		var price: int = int(entry.get("price", 0))
		var is_active := active_id == id
		var is_owned := price == 0 or Decor.owned(id)
		var card := PanelContainer.new()
		card.theme_type_variation = &"CardSelected" if is_active else &"Card"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", P.U + 2)
		card.add_child(row)
		grid.add_child(card)
		var slot := _codex_ui._codex_slot(56, null)
		slot.clip_contents = true
		var swatch := VBoxContainer.new()
		swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swatch.size_flags_vertical = Control.SIZE_EXPAND_FILL
		swatch.add_theme_constant_override("separation", 0)
		var top_sky := ColorRect.new()
		top_sky.color = entry.get("fog_color", Color.AQUA)
		top_sky.custom_minimum_size = Vector2(36, 18)
		top_sky.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_sky.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bot_sea := ColorRect.new()
		bot_sea.color = entry.get("bg_color", Color.DARK_BLUE)
		bot_sea.custom_minimum_size = Vector2(36, 18)
		bot_sea.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bot_sea.size_flags_vertical = Control.SIZE_EXPAND_FILL
		swatch.add_child(top_sky)
		swatch.add_child(bot_sea)
		slot.add_child(swatch)
		row.add_child(slot)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(col)
		var name_lbl := Label.new()
		name_lbl.text = str(entry.get("name", id))
		name_lbl.theme_type_variation = &"PanelLabel"
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(name_lbl)
		var b := Button.new()
		b.custom_minimum_size = Vector2(116, 42)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.focus_mode = Control.FOCUS_NONE
		if is_active:
			b.text = "✓"
			b.theme_type_variation = &"TabActiveButton"
		elif is_owned:
			b.text = "DECOR_PUT"
			b.pressed.connect(func():
				if has_node("/root/Records"):
					get_node("/root/Records").place_decor(Decor.SPOT_KEYS[Decor.Spot.BG], id)
				_after_bg(list))
		else:
			b.text = "%d" % price
			b.icon = UiIcon.tex("seaweed")
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 32)
			b.disabled = Shop.seaweed() < price
			b.pressed.connect(func():
				if has_node("/root/Records"):
					var rec := get_node("/root/Records")
					if rec.buy_decor(id, price):
						rec.place_decor(Decor.SPOT_KEYS[Decor.Spot.BG], id)
				_after_bg(list))
		col.add_child(b)
	_juice_buttons_in(list)


func _after_bg(list: VBoxContainer) -> void:
	seaweed = Shop.seaweed()
	if _money_lbl:
		_set_money(seaweed)
	_build_decor_spot(Decor.Spot.BG)
	_fill_bg(list)
