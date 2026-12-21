extends "res://scripts/ui/sandbox/levelup_base.gd"

var _cards: Array[PanelContainer] = []
var _card_ids: Array[int] = []
var _up := {}
var _mouse_on_up := false


func _build() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 32)
	add_child(v)

	var title := label(TEXT.title, F_BIG, PAPER, 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.rotation_degrees = -2.0
	v.add_child(title)

	var pool := [0, 1, 2, 3, 4]
	pool.shuffle()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	v.add_child(row)
	for i in options.size():
		var o: Dictionary = options[i]
		var pid: int = pool[i % pool.size()]
		_card_ids.append(pid)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 12)
		row.add_child(col)
		var up: bool = o.has("upgrade")
		var card := panel(tex_box("a_card_%d" % pid, 28, Vector4(22, 22, 22, 24)))
		card.custom_minimum_size = Vector2(310, 444) if up else Vector2(248, 286)
		card.size_flags_vertical = SIZE_SHRINK_CENTER
		card.rotation_degrees = [-1.5, 1.0, -0.6][i]
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(card)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 6 if up else 8)
		if not up:
			c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(c)
		var badge: PanelContainer = null
		var badge_lbl: Label = null
		if up:
			badge = PanelContainer.new()
			badge.size_flags_horizontal = SIZE_SHRINK_CENTER
			badge.add_theme_stylebox_override("panel", _tex_tint("slot", 10, Vector4(12, 3, 12, 5), Color(0.32, 0.86, 0.84)))
			badge_lbl = label("LVUP_UPGRADE_BADGE", F_MIN, PAPER, 3, INK)
			badge_lbl.add_theme_font_override("font", FONT)
			badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			badge.add_child(badge_lbl)
			c.add_child(badge)
			var hdr := HBoxContainer.new()
			hdr.add_theme_constant_override("separation", 10)
			hdr.add_child(icon(o.icon, 62))
			var hdr_txt := VBoxContainer.new()
			hdr_txt.size_flags_horizontal = SIZE_EXPAND_FILL
			hdr_txt.size_flags_vertical = SIZE_SHRINK_CENTER
			hdr_txt.add_theme_constant_override("separation", 3)
			var nm_u := label(o.name, F_TITLE if tr(o.name).length() < 9 else 19)
			nm_u.add_theme_font_override("font", FONT)
			hdr_txt.add_child(nm_u)
			hdr_txt.add_child(_level_row(int(o.level) - 1))
			hdr.add_child(hdr_txt)
			c.add_child(hdr)
		else:
			var ic := icon(o.icon, 108)
			ic.size_flags_horizontal = SIZE_SHRINK_CENTER
			c.add_child(ic)
			var name_row := HBoxContainer.new()
			var nm := label(o.name, F_TITLE if tr(o.name).length() < 8 else 20)
			nm.size_flags_horizontal = SIZE_EXPAND_FILL
			name_row.add_child(nm)
			badge = panel(tex_box("a_badge", 10, Vector4(10, 3, 10, 6)))
			var bt: String = o.get("badge", "BOOST_BADGE" if _is_charm(o) else (TEXT.new if o.new else TEXT.lv % o.level))
			badge_lbl = label(bt, F_MIN)
			badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			badge.add_child(badge_lbl)
			badge.size_flags_vertical = SIZE_SHRINK_CENTER
			name_row.add_child(badge)
			c.add_child(name_row)
			if _is_charm(o):
				c.add_child(_level_row(int(o.level) - 1))
		var d := label(o.desc, F_MIN + 1 if up else F_BODY, Color(INK, 0.8))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.add_child(d)
		if not up:
			var stats: Array = o.get("stats", [])
			for si in mini(stats.size(), 2):
				c.add_child(stat_row(stats[si], F_MIN))
		if up:
			var gap := Control.new()
			gap.size_flags_vertical = SIZE_EXPAND_FILL
			c.add_child(gap)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 6)
			c.add_child(box)
			var used := {}
			for m in o.stock:
				used[m] = 0
			_up[i] = {"item": o.upgrade, "need": int(o.need), "stock": o.stock, "used": used, "box": box,
				"card": card, "pid": pid, "badge": badge, "badge_lbl": badge_lbl}
			_draw_upgrade(i)
		var tape := Sprite2D.new()
		tape.texture = load("res://assets/ui/textures/tape.png")
		tape.position = Vector2(155 if up else 124, 2)
		tape.rotation_degrees = [-6.0, 4.0, -3.0][i]
		card.add_child(tape)
		_cards.append(card)
		_items.append(card)


func _show_selected(old: int, new: int) -> void:
	_cards[old].add_theme_stylebox_override("panel", tex_box("a_card_%d" % _card_ids[old], 28, Vector4(24, 24, 24, 30)))
	_cards[new].add_theme_stylebox_override("panel", tex_box("a_card_sel_%d" % _card_ids[new], 28, Vector4(24, 24, 24, 30)))
	if old != new:
		_hover_scale(_cards[old], false)
	_hover_scale(_cards[new], true)


static func _is_charm(o: Dictionary) -> bool:
	return str(ItemCatalog.ITEMS.get(str(o.get("id", "")), {}).get("kind", "")) == "charm"


func _level_row(lv: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var pips := LevelPips.make(lv + 1, ItemCatalog.MAX_LEVEL, 16)
	var cell: Panel = pips.get_child(clampi(lv, 0, ItemCatalog.MAX_LEVEL - 1))
	var next_pip := StyleBoxFlat.new()
	next_pip.bg_color = Color(GAIN, 0.35)
	next_pip.border_color = SELECT
	next_pip.set_border_width_all(3)
	next_pip.set_corner_radius_all(6)
	cell.add_theme_stylebox_override("panel", next_pip)
	row.add_child(pips)
	var l := label("Lv %d → %d" % [lv, lv + 1] if lv > 0 else TEXT.lv % 1, F_MIN + 1, INK)
	l.add_theme_font_override("font", FONT)
	row.add_child(l)
	return row


static func _tex_tint(tex_name: String, margin: int, pad := Vector4.ZERO, tint := Color.WHITE) -> StyleBoxTexture:
	var sb := tex_box(tex_name, margin, pad)
	sb.modulate_color = tint
	return sb


func is_upgrade(i: int) -> bool:
	return _up.has(i)


func placed(i: int) -> int:
	var n := 0
	for m in _up[i].used:
		n += int(_up[i].used[m])
	return n


func upgrade_ready(i: int) -> bool:
	return _up.has(i) and placed(i) == int(_up[i].need)


func change(i: int, m: String, d: int) -> bool:
	var u: Dictionary = _up[i]
	var now: int = u.used[m]
	if d > 0 and (now >= int(u.stock[m]) or placed(i) >= int(u.need)):
		return false
	if d < 0 and now <= 0:
		return false
	u.used[m] = now + d
	select(i)
	_draw_upgrade(i)
	return true


func fill_default(i: int) -> void:
	var u: Dictionary = _up[i]
	while placed(i) < int(u.need):
		var best := ""
		for m in u.used:
			var left: int = int(u.stock[m]) - int(u.used[m])
			if left > 0 and (best == "" or left > int(u.stock[best]) - int(u.used[best])):
				best = m
		if best == "":
			break
		u.used[best] += 1
	_draw_upgrade(i)


func _draw_upgrade(i: int) -> void:
	var u: Dictionary = _up[i]
	var box: VBoxContainer = u.box
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()
	var full := placed(i) >= int(u.need)
	if u.has("badge") and u.badge != null:
		var bg_p: PanelContainer = u.badge
		var bg_l: Label = u.badge_lbl
		var badge_sb := _tex_tint("a_badge", 10, Vector4(12, 3, 12, 5), Color.WHITE) if full \
			else _tex_tint("slot", 10, Vector4(12, 3, 12, 5), Color(0.32, 0.86, 0.84))
		bg_p.add_theme_stylebox_override("panel", badge_sb)
		bg_l.text = "LVUP_UPGRADE_READY" if full else "LVUP_UPGRADE_BADGE"
		bg_l.add_theme_color_override("font_color", INK if full else PAPER)
		bg_l.add_theme_constant_override("outline_size", 0 if full else 3)
		bg_l.add_theme_color_override("font_outline_color", INK)
	if u.has("card") and u.card != null:
		var card_p: PanelContainer = u.card
		if full:
			card_p.add_theme_stylebox_override("panel", _tex_tint("a_card_sel_%d" % int(u.pid), 28, Vector4(22, 22, 22, 24), Color(1.02, 0.99, 0.88)))
		else:
			card_p.add_theme_stylebox_override("panel", tex_box("a_card_%d" % int(u.pid), 28, Vector4(22, 22, 22, 24)))

	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 22)
	var back := Panel.new()
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back.add_theme_stylebox_override("panel", _tex_tint("bar_bg", 6, Vector4.ZERO, Color.WHITE))
	bar.add_child(back)
	if placed(i) > 0:
		var fill := Panel.new()
		fill.anchor_bottom = 1.0
		fill.anchor_right = float(placed(i)) / int(u.need)
		fill.offset_left = 2
		fill.offset_top = 2
		fill.offset_right = -2
		fill.offset_bottom = -2
		var fill_sb := _tex_tint("a_badge", 8, Vector4.ZERO, Color.WHITE) if full \
			else _tex_tint("slot", 8, Vector4.ZERO, Color(0.48, 0.94, 0.46))
		fill.add_theme_stylebox_override("panel", fill_sb)
		bar.add_child(fill)
	var t := label("%d / %d" % [placed(i), u.need], F_MIN, PAPER, 4, INK)
	t.add_theme_font_override("font", FONT)
	t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(t)
	box.add_child(bar)

	var sq := 32 if u.used.size() >= 4 else 36
	for m in u.used:
		var left: int = int(u.stock[m]) - int(u.used[m])
		var row_p := PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", _tex_tint("slot", 12, Vector4(8, 5, 8, 5), Color(1.05, 1.03, 0.98)))
		box.add_child(row_p)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		row_p.add_child(r)
		var ic := icon(Recipes.MATERIALS[m].icon, sq - 4)
		if int(u.stock[m]) == 0:
			ic.modulate = Color(1, 1, 1, 0.35)
		r.add_child(ic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.size_flags_vertical = SIZE_SHRINK_CENTER
		info.add_theme_constant_override("separation", 0)
		var mn := label(Recipes.MATERIALS[m].name, F_MIN, INK)
		mn.add_theme_font_override("font", FONT)
		info.add_child(mn)
		var st := label(tr("LVUP_MAT_COUNTS") % [left, int(u.used[m])], F_MIN - 2, Color(INK, 0.7))
		info.add_child(st)
		r.add_child(info)
		var minus := _button(Vector2(sq, sq), int(u.used[m]) > 0, false, "−", PAPER)
		minus.name = "Minus_" + m
		minus.add_theme_font_size_override("font_size", F_BODY)
		minus.pressed.connect(change.bind(i, m, -1))
		r.add_child(minus)
		var mb := _button(Vector2(sq, sq), left > 0 and not full, int(u.used[m]) > 0, "+1", Color("74d67a"))
		mb.name = "Mat_" + m
		mb.tooltip_text = tr(Recipes.MATERIALS[m].name)
		mb.pressed.connect(change.bind(i, m, 1))
		r.add_child(mb)

	var go := _button(Vector2(0, 42), upgrade_ready(i), false, tr("LVUP_UPGRADE_GO"), GAIN if full else SUB)
	go.name = "UpgradeGo"
	go.pressed.connect(func() -> void:
		select(i)
		confirm())
	box.add_child(go)
	_pass_mouse(box)


func _button(px: Vector2, on: bool, sel: bool, text := "", fill := PAPER) -> Button:
	var b := Button.new()
	b.custom_minimum_size = px
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not on
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var big := text != "" and px.y >= 40 and px.x == 0
	var margin := 18 if big else 14
	var pad := Vector4(8, 4, 8, 6) if big else Vector4(4, 2, 4, 4)
	var press_pad := Vector4(pad.x, pad.y + 2, pad.z, maxf(pad.w - 2, 1.0))
	var tint := Color.WHITE
	if fill == GAIN:
		tint = Color(1.04, 0.86, 0.30)
	elif fill != PAPER:
		tint = Color(0.54, 0.95, 0.56)
	var dis_tint := Color(0.86, 0.94, 0.93) if big else Color.WHITE
	var disabled_sb := _tex_tint("btn_disabled", margin, pad, dis_tint)
	var normal := _tex_tint("btn_sel" if sel else "btn", margin, pad, tint) if on else disabled_sb
	var hover := _tex_tint("btn_sel", margin, pad, tint.lightened(0.08)) if on else disabled_sb
	var pressed := _tex_tint("btn_pressed", margin, press_pad, tint) if on else disabled_sb
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("focus", normal)
	b.add_theme_stylebox_override("disabled", disabled_sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	if text != "":
		b.text = text
		b.add_theme_font_override("font", FONT)
		b.add_theme_font_size_override("font_size", F_BODY if big else F_MIN)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, INK)
		b.add_theme_color_override("font_disabled_color", Color(INK, 0.45))
	return b


func _press(i: int) -> void:
	if is_upgrade(i):
		_mouse_on_up = true
		select(i)
		return
	_mouse_on_up = false
	super(i)


func confirm() -> void:
	if _mouse_on_up:
		_mouse_on_up = false
		return
	if is_upgrade(selected):
		if not upgrade_ready(selected):
			_shake(_items[selected])
			return
		options[selected]["pay"] = _up[selected].used.duplicate()
	super()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		for n in _items.size():
			if is_upgrade(n) and e.is_action_pressed(StringName("pick_%d" % (n + 1))):
				select(n)
				if placed(n) == 0:
					fill_default(n)
				get_viewport().set_input_as_handled()
				return
	super(e)


func _shake(c: Control) -> void:
	var x := c.position.x
	var tw := c.create_tween()
	for k in [6.0, -6.0, 3.0, 0.0]:
		tw.tween_property(c, "position:x", x + k, 0.04)
