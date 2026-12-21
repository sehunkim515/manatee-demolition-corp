extends Control

signal closed

const LOCKED := Color(1, 1, 1, 0.35)
const SILHOUETTE := Color(0.16, 0.12, 0.1, 0.82)
const UNKNOWN := "???"
const P := preload("res://scripts/ui/ui_palette.gd")
const THEME := preload("res://assets/ui/theme.tres")
const FONT := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")

const TEXT := {
	"book": "CRAFT_BOOK",
	"title": "CRAFT_CHEST",
	"title_any": "CRAFT_READ_TITLE",
	"title_tutorial": "CRAFT_TUTORIAL_TITLE",
	"skip": "CRAFT_SKIP",
	"skipped": "CRAFT_SKIPPED",
	"upgrade": "%s Lv%d",
	"bag": "CRAFT_BAG",
	"craft": "CRAFT_MAKE",
	"new": "CRAFT_NEW",
	"pick": "CRAFT_PICK",
	"found": "CRAFT_FOUND",
	"hint": "CRAFT_HINT",
	"unknown_desc": "CRAFT_UNKNOWN_DESC",
	"drop_title": "CRAFT_DROP_TITLE",
	"swap": "CRAFT_SWAP",
}

var crafting: Crafting
var loot: Array = []
var first_finds: Array = []

var picked := ""
var _cells: Array[PanelContainer] = []
var _mats := {}
var _recipe_stickers := {}
var _result: PanelContainer
var _new_badge: PanelContainer
var _craft: Button
var _read_banner: PanelContainer
var _reset: Button
var _close: Button
var _problem: Label
var _drop_row: VBoxContainer
var _drop_box: HBoxContainer
var _drop_sig := ""
var _need_title: Label
var _need_desc: Label
var _need_box: VBoxContainer
var _counts := {}
var _skip: Button
var _grid_row: HBoxContainer
var warmup := false
var _bag_tray: Control
var _drag := {}
var _drop_lit: Control
var _drag_src: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = THEME
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if crafting == null:
		crafting = Crafting.new()
	var dim := ColorRect.new()
	dim.color = P.DIM
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	_build()
	crafting.changed.connect(_refresh)
	_refresh()
	if warmup:
		modulate.a = 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	_open_anim()
	UiUtil.play("open", self)
	if crafting.from_chest:
		InputGuard.attach(self)


func _build() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 20)
	add_child(v)

	var cover := _panel("book_cover", 36, Vector4(18, 14, 18, 14))
	cover.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(cover)

	var book := HBoxContainer.new()
	book.alignment = BoxContainer.ALIGNMENT_CENTER
	book.add_theme_constant_override("separation", 0)
	cover.add_child(book)

	var lp := _panel("page_left", 36, Vector4(44, 24, 46, 26))
	lp.custom_minimum_size = Vector2(440, 440)
	lp.rotation_degrees = -0.35
	book.add_child(lp)
	var l := VBoxContainer.new()
	l.add_theme_constant_override("separation", 12)
	lp.add_child(l)
	l.add_child(_label(TEXT.book, P.FONT_TITLE))
	var rg := GridContainer.new()
	rg.columns = 5
	rg.add_theme_constant_override("h_separation", 8)
	rg.add_theme_constant_override("v_separation", 8)
	for id in _note_ids():
		var r := Recipes.get_recipe(id)
		var s := _slot(56, "slot_result")
		_sticker_icon(s, id)
		if not crafting.is_open(id):
			s.modulate = LOCKED
		var extra := _telling_part(r)
		if extra != "" and crafting.is_known(id):
			var holder := Control.new()
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mini := _icon(Recipes.MATERIALS[extra].icon, 28)
			mini.position = Vector2(26, 26)
			mini.size = Vector2(28, 28)
			holder.add_child(mini)
			s.add_child(holder)
		_tap(s, _pick.bind(id))
		rg.add_child(s)
		_recipe_stickers[id] = s
	if _note_ids().size() > 15:
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(5 * 64, 3 * 64 - 4)
		sc.add_child(rg)
		l.add_child(sc)
	else:
		l.add_child(rg)
	l.add_child(HSeparator.new())
	_need_title = _label("", P.FONT_TITLE)
	l.add_child(_need_title)
	_need_desc = _label("", P.FONT_MIN, Color(P.INK, 0.7))
	_need_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_need_desc.custom_minimum_size.x = 340
	l.add_child(_need_desc)
	_need_box = VBoxContainer.new()
	_need_box.add_theme_constant_override("separation", 4)
	l.add_child(_need_box)

	var spine := Control.new()
	spine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spine.z_index = 1
	book.add_child(spine)
	var rings: Array[Sprite2D] = []
	for i in 6:
		var ring := Sprite2D.new()
		ring.texture = load("res://assets/ui/textures/spring_ring.png")
		ring.position = Vector2([0.0, 1.0, -1.0, 1.0, 0.0, -1.0][i], 74.0 + i * 64.0)
		ring.rotation_degrees = [-2.5, 2.0, -1.5, 3.0, -2.0, 1.5][i]
		ring.scale = Vector2(0.84, 0.96)
		spine.add_child(ring)
		rings.append(ring)
	book.resized.connect(func():
		var h := maxf(book.size.y, 440.0)
		for i in rings.size():
			rings[i].position.y = lerpf(72.0, h - 72.0, float(i) / float(rings.size() - 1)))

	for ti in 3:
		var tab := Sprite2D.new()
		tab.texture = load("res://assets/ui/textures/%s.png" % ["tab_teal", "tab_gold", "tab_red"][ti])
		tab.position = Vector2(444, 78 + ti * 66)
		tab.rotation_degrees = [-2.0, 1.5, -1.0][ti]
		tab.z_index = -1
		spine.add_child(tab)

	var rp := _panel("page_right", 36, Vector4(44, 24, 30, 26))
	rp.custom_minimum_size = Vector2(440, 440)
	rp.rotation_degrees = 0.35
	book.add_child(rp)
	var r := VBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	rp.add_child(r)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_label(_title_key(), P.FONT_TITLE))
	if crafting.read_only:
		var ro_pill := PanelContainer.new()
		var ro_sb := StyleBoxFlat.new()
		ro_sb.bg_color = Color("2fa7a0")
		ro_sb.border_color = P.INK
		ro_sb.set_border_width_all(2)
		ro_sb.set_corner_radius_all(8)
		ro_sb.content_margin_left = 10
		ro_sb.content_margin_right = 10
		ro_sb.content_margin_top = 3
		ro_sb.content_margin_bottom = 3
		ro_pill.add_theme_stylebox_override("panel", ro_sb)
		ro_pill.size_flags_vertical = SIZE_SHRINK_CENTER
		var ro_l := _label("CRAFT_READ_ONLY_BADGE", P.FONT_MIN, Color.WHITE)
		ro_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ro_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ro_pill.add_child(ro_l)
		head.add_child(ro_pill)
	head.add_child(_spacer())
	_reset = _icon_button("icon_reset")
	_reset.pressed.connect(_on_reset)
	head.add_child(_reset)
	_close = _icon_button("icon_close")
	_close.pressed.connect(func():
		UiUtil.play("close", self)
		closed.emit())
	head.add_child(_close)
	r.add_child(head)
	var grid_row := HBoxContainer.new()
	grid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	grid_row.add_theme_constant_override("separation", 18)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	g.size_flags_horizontal = SIZE_SHRINK_CENTER
	for i in 9:
		var s := _slot(72)
		_tap(s, _on_cell.bind(i))
		s.set_drag_forwarding(_drag_from.bind(i), _can_drop_at.bind(i), _drop_at.bind(i))
		g.add_child(s)
		_cells.append(s)
	grid_row.add_child(g)
	_grid_row = grid_row
	r.add_child(grid_row)
	var out := HBoxContainer.new()
	out.alignment = BoxContainer.ALIGNMENT_CENTER
	out.add_theme_constant_override("separation", 16)
	var arrow := TextureRect.new()
	arrow.texture = load("res://assets/ui/textures/arrow.png")
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	arrow.size_flags_vertical = SIZE_SHRINK_CENTER
	out.add_child(arrow)
	_result = _slot(88, "slot_result")
	out.add_child(_result)
	_craft = Button.new()
	_craft.text = TEXT.craft
	_craft.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_craft.custom_minimum_size = Vector2(176, 64)
	_craft.size_flags_vertical = SIZE_SHRINK_CENTER
	_style_primary(_craft)
	_craft.pressed.connect(_on_craft)
	out.add_child(_craft)
	_read_banner = PanelContainer.new()
	var rb_sb := StyleBoxFlat.new()
	rb_sb.bg_color = Color(0.88, 0.84, 0.72)
	rb_sb.border_color = Color(P.INK, 0.55)
	rb_sb.set_border_width_all(2)
	rb_sb.set_corner_radius_all(10)
	rb_sb.content_margin_left = 12
	rb_sb.content_margin_right = 12
	rb_sb.content_margin_top = 6
	rb_sb.content_margin_bottom = 6
	_read_banner.add_theme_stylebox_override("panel", rb_sb)
	_read_banner.size_flags_vertical = SIZE_SHRINK_CENTER
	var rb_l := _label("CRAFT_READ_ONLY", P.FONT_MIN, Color(P.INK, 0.85))
	rb_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rb_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_read_banner.add_child(rb_l)
	out.add_child(_read_banner)
	r.add_child(out)
	_drop_row = VBoxContainer.new()
	_drop_row.add_theme_constant_override("separation", 4)
	_drop_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var dt := _label(TEXT.drop_title, P.FONT_MIN, Color(P.INK, 0.8))
	dt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drop_row.add_child(dt)
	_drop_box = HBoxContainer.new()
	_drop_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_drop_box.add_theme_constant_override("separation", 8)
	_drop_row.add_child(_drop_box)
	_drop_row.visible = false
	r.add_child(_drop_row)
	_problem = _label("", P.FONT_MIN, Color(P.INK, 0.7))
	_problem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r.add_child(_problem)
	var fill := Control.new()
	fill.size_flags_vertical = SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(fill)
	_skip = Button.new()
	_skip.text = TEXT.skip
	_skip.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip.size_flags_horizontal = SIZE_SHRINK_END
	_skip.focus_mode = Control.FOCUS_NONE
	_style_secondary(_skip)
	_skip.visible = _skip_allowed()
	_skip.pressed.connect(_on_skip)
	r.add_child(_skip)
	UiUtil.juice_buttons([_craft, _reset, _close, _skip])

	_new_badge = _panel("a_badge", 10, Vector4(10, 3, 10, 6))
	_new_badge.add_child(_label(TEXT.new, P.FONT_BODY))
	_new_badge.visible = false
	_new_badge.top_level = true
	_new_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result.add_child(_new_badge)

	var tray := _panel("tray", 18, Vector4(22, 10, 22, 12))
	tray.size_flags_horizontal = SIZE_SHRINK_CENTER
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 8)
	var bl := _label(TEXT.bag, P.FONT_BODY)
	bl.size_flags_vertical = SIZE_SHRINK_CENTER
	th.add_child(bl)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	var shown := _bag_shown()
	var cols := mini(maxi(shown.size(), 1), 14)
	flow.custom_minimum_size.x = 32 if shown.is_empty() else cols * 64
	var bag_pad := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		bag_pad.add_theme_constant_override(side, 6)
	bag_pad.add_child(flow)
	if shown.size() > 14:
		var bag_sc := ScrollContainer.new()
		bag_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		bag_sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		bag_sc.custom_minimum_size = Vector2(cols * 64 + 18, 138)
		bag_sc.add_child(bag_pad)
		th.add_child(bag_sc)
	else:
		th.add_child(bag_pad)
	if shown.is_empty():
		var empty_lbl := _label("-", P.FONT_BODY, P.DISABLED)
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		flow.add_child(empty_lbl)
	for id in shown:
		var s := _slot(56)
		_set_icon(s, Crafting.icon_of(id), false)
		_hover(s)
		s.set_drag_forwarding(_drag_bag.bind(id), _can_drop_at.bind(-1), _drop_at.bind(-1))
		flow.add_child(s)
		_mats[id] = s
		_counts[id] = _count_bubble(s)
		var got := loot.count(id)
		if got > 0:
			var b := _panel("a_badge", 10, Vector4(8, 1, 8, 4))
			b.add_child(_label("+%d" % got, P.FONT_MIN))
			b.top_level = false
			b.size_flags_horizontal = SIZE_SHRINK_BEGIN
			b.size_flags_vertical = SIZE_SHRINK_BEGIN
			b.position = Vector2(-10, -12)
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var holder := Control.new()
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(b)
			s.add_child(holder)
		if first_finds.has(id):
			s.add_child(FirstFind.make(Vector2(-14, -36)))
	tray.add_child(th)
	tray.set_drag_forwarding(Callable(), _can_drop_at.bind(-1), _drop_at.bind(-1))
	_bag_tray = tray
	v.add_child(tray)
	var picks := []
	for id in _note_ids():
		picks.append(_pick.bind(id))
	if warmup:
		return
	Keys.choices(self, picks, func() -> void:
		if _close.visible:
			_close.pressed.emit(), {"accept": func() -> void:
		if not _craft.disabled:
			_craft.pressed.emit()})


func _note_ids() -> Array:
	var open := crafting.known.filter(func(id): return crafting.is_open(id))
	return open.filter(func(id): return crafting.is_known(id)) + open.filter(func(id): return not crafting.is_known(id)) \
		+ crafting.known.filter(func(id): return not crafting.is_open(id))


func _bag_shown() -> Array:
	if crafting.read_only:
		return Crafting.bag_ids().filter(func(id): return int(crafting.bag.get(id, 0)) > 0 or int(crafting.inventory.get(id, 0)) > 0)
	var use := Recipes.materials_for(Recipes.recipes_in(crafting.open_recipes))
	return Crafting.bag_ids().filter(func(id): return use.has(id) \
		or int(crafting.bag.get(id, 0)) > 0 or int(crafting.inventory.get(id, 0)) > 0)


func _pick(id: String) -> void:
	if not crafting.is_open(id):
		_shake(_recipe_stickers[id])
		return
	picked = id
	_bounce(_recipe_stickers[id])
	var r := Recipes.get_recipe(id)
	if crafting.unlocked.has(id) and crafting.is_known(id) and crafting.has_materials(r) and not RunConfig.is_tutorial():
		crafting.autofill(id)
	_refresh()


func _on_mat(id: String) -> void:
	if crafting.inventory.get(id, 0) <= 0:
		_shake(_mats[id])
		return
	var i := -1
	var shape := _ghost_cells()
	for c in 9:
		if crafting.grid[c] == "" and shape[c] == id:
			i = c
			break
	if i < 0:
		for c in 9:
			if crafting.grid[c] == "" and shape[c] == "":
				i = c
				break
	if i < 0:
		i = crafting.grid.find("")
	if i < 0:
		_shake(_mats[id])
		return
	crafting.place(i, id)
	_bounce(_cells[i])
	Audio.play_item(id)


func _drag_bag(_at: Vector2, id: String) -> Variant:
	if crafting.skipped or int(crafting.inventory.get(id, 0)) <= 0:
		return null
	return _start_drag(id, -1, _mats[id])


func _drag_from(_at: Vector2, from: int) -> Variant:
	var id: String = crafting.grid[from]
	if id == "" or crafting.skipped:
		return null
	return _start_drag(id, from, _cells[from])


func _start_drag(id: String, from: int, src: Control) -> Dictionary:
	var px := 64.0
	var ic := _icon(Crafting.icon_of(id), int(px))
	ic.position = Vector2(-px, -px) * 0.5
	ic.size = Vector2(px, px)
	ic.modulate.a = 0.85
	var holder := Control.new()
	holder.add_child(ic)
	set_drag_preview(holder)
	_scale(src, 0.9, 0.05)
	_drag_src = src
	_drag = {"id": id, "from": from}
	UiUtil.play("click", self)
	return _drag


func _can_drop_at(_at: Vector2, data: Variant, to: int) -> bool:
	if not (data is Dictionary and data.has("id")):
		return false
	if to == -1:
		return data.from != -1
	return true


func _drop_at(_at: Vector2, data: Variant, to: int) -> void:
	var id: String = data.id
	var from: int = data.from
	_drag = {}
	if to == -1:
		crafting.take(from)
		UiUtil.play("cancel", self)
		return
	if from == to:
		_bounce(_cells[to])
		return
	var there: String = crafting.grid[to]
	if from >= 0:
		crafting.take(from)
		crafting.take(to)
		crafting.place(to, id)
		if there != "":
			crafting.place(from, there)
	else:
		crafting.place(to, id)
	_bounce(_cells[to])
	Audio.play_item(id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_light_drop(null)
		if not _drag.is_empty():
			if not get_viewport().gui_is_drag_successful():
				if _drag.from >= 0:
					crafting.take(_drag.from)
					UiUtil.play("cancel", self)
			_drag = {}
		if is_instance_valid(_drag_src):
			_scale(_drag_src, 1.0, 0.08)
		_drag_src = null
		_refresh()


func _process(_delta: float) -> void:
	if _drag.is_empty():
		return
	var mouse := get_global_mouse_position()
	var lit: Control = null
	for i in _cells.size():
		var c: Control = _cells[i]
		if c.get_global_rect().has_point(mouse) and _can_drop_at(Vector2.ZERO, _drag, i):
			lit = c
	_light_drop(lit)


func _light_drop(c: Control) -> void:
	if c == _drop_lit:
		return
	if is_instance_valid(_drop_lit):
		_restyle(_drop_lit, "slot")
		_scale(_drop_lit, 1.0, 0.06)
	_drop_lit = c
	if c != null:
		_restyle(c, "slot_glow")
		_scale(c, 1.08, 0.06)


func _on_cell(i: int) -> void:
	if crafting.take(i) != "":
		UiUtil.play("cancel", self)


func _on_skip() -> void:
	var got := crafting.skip()
	if got.is_empty():
		_shake(_skip)
		return
	_skip.disabled = true
	_craft.disabled = true
	picked = ""
	_refresh()
	_problem.text = TEXT.skipped
	for id in got:
		if _mats.has(id):
			_bounce(_mats[id])
	_thud_and_close()


func _title_key() -> String:
	if RunConfig.is_tutorial() and not crafting.read_only:
		return TEXT.title_tutorial
	return TEXT.title if crafting.from_chest else TEXT.title_any


func _skip_allowed() -> bool:
	return crafting.from_chest and not RunConfig.is_tutorial()


func _style_primary(b: Button) -> void:
	var states := {"normal": P.RED, "hover": P.RED.lightened(0.12), "pressed": P.RED_DARK,
		"focus": P.RED.lightened(0.12), "disabled": P.DISABLED}
	for st in states:
		var sb := StyleBoxFlat.new()
		sb.bg_color = states[st]
		sb.border_color = P.INK if st != "disabled" else Color(P.INK, 0.45)
		sb.set_border_width_all(3)
		sb.border_width_bottom = 6
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", P.FONT_TITLE)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.75))
	b.add_theme_color_override("font_outline_color", P.INK)
	b.add_theme_constant_override("outline_size", 4)


func _style_secondary(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(P.PAPER_DARK, 0.55) if st == "hover" else Color(0, 0, 0, 0)
		sb.border_color = Color(P.INK, 0.4)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", P.FONT_MIN)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color(P.INK, 0.72))
	b.add_theme_color_override("font_disabled_color", Color(P.INK, 0.35))


func _refresh_drop() -> void:
	var show := crafting.swap_needed() and not crafting.used() and not crafting.skipped
	_drop_row.visible = show
	if not show:
		return
	var ids := crafting.swap_choices()
	var sig := ",".join(ids) + "|" + crafting.drop_target
	if sig == _drop_sig:
		return
	_drop_sig = sig
	for c in _drop_box.get_children():
		_drop_box.remove_child(c)
		c.queue_free()
	for id in ids:
		var s := _slot(60, "slot_sel" if id == crafting.drop_target else "slot")
		s.name = "Drop_" + id
		_set_icon(s, str(ItemCatalog.ITEMS[id].icon), false)
		var lv := _label("Lv%d" % crafting.weapons.weapon_level(id), P.FONT_MIN, P.INK, 3)
		lv.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(lv)
		s.add_child(holder)
		_tap(s, func() -> void:
			crafting.pick_drop(id)
			UiUtil.play("select", self))
		_drop_box.add_child(s)


func _on_reset() -> void:
	crafting.clear_grid()
	picked = ""
	_refresh()


func _on_craft() -> void:
	var m := crafting.current_match()
	var first: bool = not m.is_empty() and not crafting.unlocked.has(m.id)
	var found: bool = not m.is_empty() and not crafting.is_known(m.id)
	var r := crafting.craft()
	if r.is_empty():
		_shake(_craft)
		return
	picked = ""
	_refresh()
	_show_result(r, first, found)
	if crafting.from_chest:
		_thud_and_close()


func _thud_and_close() -> void:
	UiUtil.play("thud", self)
	_craft.disabled = true
	_skip.disabled = true
	var sheet: Control = self
	var tw := create_tween()
	for k in [8.0, -6.0, 3.0, 0.0]:
		tw.tween_property(sheet, "position:y", k, 0.05)
	get_tree().create_timer(0.5, true, false, true).timeout.connect(func() -> void:
		if is_inside_tree():
			closed.emit())


func _ghost_cells() -> Array:
	if picked == "" or (not crafting.is_known(picked) and not crafting.hint_ready(picked)):
		return ["", "", "", "", "", "", "", "", ""]
	return Recipes.pattern_cells(Recipes.get_recipe(picked))


func _refresh() -> void:
	var shape := _ghost_cells()
	for i in 9:
		var m: String = crafting.grid[i]
		if crafting.read_only:
			_blueprint_cell(_cells[i])
		if m != "":
			_set_icon(_cells[i], Recipes.MATERIALS[m].icon, false)
		elif shape[i] != "":
			_set_icon(_cells[i], Recipes.MATERIALS[shape[i]].icon, true)
		else:
			_set_icon(_cells[i], "", false)
	var made := crafting.used()
	_skip.visible = _skip_allowed() and not crafting.skipped and not made
	_close.visible = not crafting.from_chest or made
	var glow := crafting.glowing()
	for id in _mats:
		var n: int = crafting.inventory.get(id, 0)
		_set_icon(_mats[id], Crafting.icon_of(id), n <= 0)
		(_counts[id] as Label).text = str(n)
		_set_glow(_mats[id], glow.has(id) and n > 0)
	for id in _recipe_stickers:
		var rec := Recipes.get_recipe(id)
		_sticker_icon(_recipe_stickers[id], id)
		var can_now: bool = crafting.crafts_left() > 0 and crafting.is_open(id) and crafting.has_materials(rec)
		if can_now and crafting.weapons != null:
			var lv: int = crafting.weapons.weapon_level(rec.item)
			if lv > 0 or (not crafting.weapons.has_free_slot() and crafting.swap_choices().is_empty()):
				can_now = false
		_set_recipe_glow(_recipe_stickers[id], can_now, id == picked)

	var m := crafting.current_match()
	var problem := crafting.craft_problem()
	var empty: bool = crafting.grid.count("") == 9
	if not m.is_empty():
		if not crafting.is_known(m.id):
			_set_icon(_result, m.icon, false)
			(_result.get_node("Icon") as TextureRect).modulate = SILHOUETTE
		elif Shop.is_recipe_open(m.id) or crafting.is_open(m.id):
			_set_icon(_result, m.icon, problem != "")
		else:
			_set_icon(_result, "", false)
	elif picked != "":
		_set_icon(_result, Recipes.get_recipe(picked).icon, true)
		if not crafting.is_known(picked):
			(_result.get_node("Icon") as TextureRect).modulate = Color(SILHOUETTE, 0.3)
	else:
		_set_icon(_result, "", false)
	_restyle(_result, "slot_ready" if problem == "" else "slot_result", 8)
	var left := crafting.crafts_left()
	_craft.text = TEXT.craft
	_craft.disabled = problem != "" or crafting.skipped or left <= 0
	_craft.visible = not crafting.read_only
	if _read_banner:
		_read_banner.visible = crafting.read_only
	_reset.visible = not crafting.read_only
	_problem.text = "" if crafting.read_only or (empty and left > 0) or problem == "" else problem
	var pv := crafting.preview()
	_problem.add_theme_color_override("font_color", Color(P.INK, 0.7))
	if problem == "" and not pv.is_empty():
		var label: String = (TEXT.upgrade % [tr(pv.recipe.name), pv.level]) if pv.upgrade else tr(pv.recipe.name)
		if not crafting.is_known(pv.recipe.id):
			label = UNKNOWN
		if str(pv.get("drop", "")) != "":
			label = tr(TEXT.swap) % [tr(ItemCatalog.ITEMS[pv.drop].name), label]
		_problem.text = label
	_refresh_drop()
	_refresh_need()


func _refresh_need() -> void:
	for c in _need_box.get_children():
		c.queue_free()
	if picked == "":
		_need_title.text = TEXT.pick
		_need_desc.text = TEXT.hint if crafting.hidden.any(func(id): return crafting.hint_ready(id)) else ""
		return
	var r := Recipes.get_recipe(picked)
	if not crafting.is_known(picked):
		_refresh_need_unknown(r)
		return
	var owned_lv: int = crafting.weapons.weapon_level(r.item) if crafting.weapons else 0
	var title_str: String = tr(r.name)
	if owned_lv > 0:
		title_str += " (Lv%d)" % owned_lv
	_need_title.text = title_str
	_need_desc.text = r.desc
	var need := Recipes.cost(r)
	for id in need:
		var have: int = crafting.inventory.get(id, 0) + crafting.grid.count(id)
		var row := HBoxContainer.new()
		var ic := _icon(Recipes.MATERIALS[id].icon, 36)
		if have < need[id]:
			ic.modulate.a = 0.35
		row.add_child(ic)
		var nm := _label(Recipes.MATERIALS[id].name, P.FONT_BODY)
		nm.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(nm)
		row.add_child(_label("%d / %d" % [have, need[id]], P.FONT_BODY, P.INK if have >= need[id] else P.DISABLED))
		for c in row.get_children():
			c.size_flags_vertical = SIZE_SHRINK_CENTER
		_need_box.add_child(row)


func _refresh_need_unknown(r: Dictionary) -> void:
	var hint := crafting.hint_ready(r.id)
	_need_title.text = UNKNOWN
	_need_desc.text = TEXT.hint if hint else TEXT.unknown_desc
	var shown := Recipes.revealed_material(r)
	var need := Recipes.cost(r)
	for id in need:
		var have: int = crafting.inventory.get(id, 0) + crafting.grid.count(id)
		var row := HBoxContainer.new()
		if hint or id == shown:
			var ic := _icon(Recipes.MATERIALS[id].icon, 36)
			if have < need[id]:
				ic.modulate.a = 0.35
			row.add_child(ic)
			var nm := _label(Recipes.MATERIALS[id].name, P.FONT_BODY)
			nm.size_flags_horizontal = SIZE_EXPAND_FILL
			row.add_child(nm)
		else:
			var q := _label("?", P.FONT_TITLE, Color(P.INK, 0.55))
			q.custom_minimum_size = Vector2(36, 36)
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(q)
			var nm := _label(UNKNOWN, P.FONT_BODY, Color(P.INK, 0.55))
			nm.size_flags_horizontal = SIZE_EXPAND_FILL
			row.add_child(nm)
		row.add_child(_label("×%d" % need[id], P.FONT_BODY, P.INK if (hint or have >= need[id]) else P.DISABLED))
		for c in row.get_children():
			c.size_flags_vertical = SIZE_SHRINK_CENTER
		_need_box.add_child(row)


func _sticker_icon(s: PanelContainer, id: String) -> void:
	var rec := Recipes.get_recipe(id)
	if crafting.is_known(id):
		_set_icon(s, rec.icon, not crafting.unlocked.has(id))
	else:
		_set_icon(s, rec.icon, false)
		(s.get_node("Icon") as TextureRect).modulate = SILHOUETTE


func _show_result(r: Dictionary, first: bool, found := false) -> void:
	_set_icon(_result, r.icon, false)
	_restyle(_result, "slot_ready", 8)
	_result.scale = Vector2.ONE * 0.6
	var tw := _result.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_result, "scale", Vector2.ONE * 1.15, 0.18)
	tw.tween_property(_result, "scale", Vector2.ONE, 0.12)
	var lv: int = crafting.weapons.weapon_level(r.item) if crafting.weapons else 1
	_problem.add_theme_color_override("font_color", Color(P.INK, 0.7))
	_problem.text = r.name if lv <= 1 else TEXT.upgrade % [tr(r.name), lv]
	if found:
		(_new_badge.get_child(0) as Label).text = TEXT.found
		Audio.play_sfx("ui_unlock")
	if first or found:
		_new_badge.visible = true
		_new_badge.reset_size()
		var rect := _result.get_global_rect()
		_new_badge.global_position = Vector2(rect.get_center().x - _new_badge.size.x * 0.5, rect.position.y - _new_badge.size.y * 0.7)
		_new_badge.pivot_offset = _new_badge.size * 0.5
		_new_badge.rotation_degrees = -6
		_new_badge.scale = Vector2.ZERO
		var tb := _new_badge.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tb.tween_interval(0.12)
		tb.tween_property(_new_badge, "scale", Vector2.ONE, 0.2)
	if not crafting.from_chest:
		UiUtil.play("craft", self)


func _slot(px: int, style := "slot") -> PanelContainer:
	var p := _panel(style, 14, Vector4(6, 6, 6, 6))
	p.custom_minimum_size = Vector2(px, px)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var ic := TextureRect.new()
	ic.name = "Icon"
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ic)
	p.resized.connect(func(): p.pivot_offset = p.size * 0.5)
	return p


func _count_bubble(s: PanelContainer) -> Label:
	var sb := StyleBoxFlat.new()
	sb.bg_color = P.INK
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 0
	sb.content_margin_bottom = 1
	var n := _label("0", P.FONT_MIN, P.PAPER)
	n.add_theme_stylebox_override("normal", sb)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.size_flags_horizontal = SIZE_SHRINK_END
	n.size_flags_vertical = SIZE_SHRINK_END
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(n)
	return n


static func _telling_part(r: Dictionary) -> String:
	var same := 0
	for o in Recipes.RECIPES:
		if o.icon == r.icon:
			same += 1
	if same < 2:
		return ""
	var parts: Array = Recipes.cost(r).keys().filter(func(m): return Recipes.MATERIALS[m].icon != r.icon)
	var not_tape := parts.filter(func(m): return m != "tape")
	return (not_tape if not not_tape.is_empty() else parts)[0] if not parts.is_empty() else ""


func _set_glow(s: PanelContainer, on: bool) -> void:
	if s.get_meta("glow", false) == on:
		return
	s.set_meta("glow", on)
	_restyle(s, "slot_glow" if on else "slot")
	if s.has_meta("pulse"):
		(s.get_meta("pulse") as Tween).kill()
		s.remove_meta("pulse")
	if on:
		var tw := s.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "scale", Vector2.ONE * 1.07, 0.45)
		tw.tween_property(s, "scale", Vector2.ONE, 0.45)
		s.set_meta("pulse", tw)
	else:
		s.scale = Vector2.ONE


func _set_recipe_glow(s: PanelContainer, can_now: bool, selected: bool) -> void:
	_restyle(s, "slot_sel" if selected else ("slot_glow" if can_now else "slot_result"))
	var pulsing := can_now and not selected
	if s.get_meta("rglow", false) == pulsing:
		return
	s.set_meta("rglow", pulsing)
	if s.has_meta("rpulse"):
		(s.get_meta("rpulse") as Tween).kill()
		s.remove_meta("rpulse")
	if pulsing:
		var tw := s.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "scale", Vector2.ONE * 1.06, 0.5)
		tw.tween_property(s, "scale", Vector2.ONE, 0.5)
		s.set_meta("rpulse", tw)
	else:
		s.scale = Vector2.ONE


func _blueprint_cell(s: PanelContainer) -> void:
	var bp := StyleBoxFlat.new()
	bp.bg_color = Color(0.92, 0.88, 0.78, 0.35)
	bp.set_corner_radius_all(8)
	bp.set_content_margin_all(6)
	s.add_theme_stylebox_override("panel", bp)
	if s.get_node_or_null("Dash") == null:
		var d := _Dash.new()
		d.name = "Dash"
		s.add_child(d)
		s.move_child(d, 0)


class _Dash extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		var c := Color(UiPalette.INK, 0.45)
		var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
		for i in 4:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg := a.distance_to(b)
			var dir := (b - a) / seg
			var t := 0.0
			while t < seg:
				draw_line(a + dir * t, a + dir * minf(t + 8.0, seg), c, 2.0)
				t += 14.0


func _set_icon(s: Control, icon_name: String, faded: bool) -> void:
	var ic: TextureRect = s.get_node("Icon")
	ic.texture = UiIcon.tex(icon_name) if icon_name != "" else null
	ic.modulate = Color(1, 1, 1, 0.3) if faded else Color.WHITE


func _restyle(s: PanelContainer, style: String, pad := 6) -> void:
	s.add_theme_stylebox_override("panel", _tex(style, 14, Vector4(pad, pad, pad, pad)))


func _icon_button(tex: String) -> Button:
	var b := Button.new()
	b.icon = load("res://assets/ui/textures/%s.png" % tex)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(56, 56)
	return b


func _hover(c: Control) -> void:
	c.mouse_entered.connect(func(): _scale(c, 1.05, 0.08))
	c.mouse_exited.connect(func(): _scale(c, 1.0, 0.08))


func _tap(c: Control, f: Callable) -> void:
	c.mouse_entered.connect(func(): _scale(c, 1.05, 0.08))
	c.mouse_exited.connect(func(): _scale(c, 1.0, 0.08))
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_scale(c, 0.95, 0.05)
			else:
				_scale(c, 1.05, 0.12, true)
				f.call())


func _scale(c: Control, to: float, t: float, back := false) -> void:
	var tw := c.create_tween()
	if back:
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE * to, t)


func _bounce(c: Control) -> void:
	var tw := c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE * 0.9, 0.04)
	tw.tween_property(c, "scale", Vector2.ONE, 0.12)


func _shake(c: Control) -> void:
	UiUtil.play("deny", self)
	var x := c.position.x
	var tw := c.create_tween()
	for d in [6, -6, 4, -4, 0]:
		tw.tween_property(c, "position:x", x + d, 0.03)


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


static func _tex(name: String, margin: int, pad: Vector4) -> StyleBoxTexture:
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


static func _panel(style: String, margin: int, pad: Vector4) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _tex(style, margin, pad))
	return p


static func _label(text: String, size: int, color := P.INK, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", P.INK)
	return l


static func _icon(icon_name: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiIcon.tex(icon_name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _tape(parent: Node, pos: Vector2, rot: float) -> void:
	var t := Sprite2D.new()
	t.texture = load("res://assets/ui/textures/tape.png")
	t.position = pos
	t.rotation_degrees = rot
	t.z_index = 1
	parent.add_child(t)
