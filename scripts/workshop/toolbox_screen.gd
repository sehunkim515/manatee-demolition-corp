class_name ToolboxScreen
extends Control

signal closed
signal tab_changed(index: int)

const P := preload("res://scripts/ui/ui_palette.gd")
const FONT_BOLD := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")

const RUST := Color(0.62, 0.32, 0.18)
const RUST_D := Color(0.4, 0.19, 0.1)
const RUST_L := Color(0.76, 0.45, 0.27)
const PEG := Color("c99d66")
const TAPE := Color("efe3c2")
const GRID := Color("9fc3d6")
const STEEL := Color("b9bcbf")
const STEEL_D := Color("6e7276")
const PEN := Color("2b2f4a")

const LID := Rect2(150, 18, 980, 160)
const BOX := Rect2(110, 178, 1060, 400)
const DRAWERS := Rect2(110, 578, 1060, 128)
const CLOSE := Rect2(1108, 188, 48, 42)
const HOOK_GAP := 86.0
const OPEN_TIME := 0.32

var tab := 0
var buy_upgrade: Callable
var buy_toolbox: Callable
var instant := false

static var _tex := {}
var _t := 0.0
var _closing := -1.0
var _drawer := [0.0, 0.0, 0.0, 0.0]
var _swing := {}
var _drop := {}
var _pop := {}
var _fly := []
var _tick := {}
var _shake := {}
var _hits := []
var _hover := ""
var _base := Transform2D.IDENTITY
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	top_level = true
	position = Vector2.ZERO
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func() -> void: size = get_viewport_rect().size)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	tab = clampi(tab, 0, Shop.GROUPS.size() - 1)
	if instant:
		_t = 3.0
		_drawer[tab] = 1.0
	else:
		_intro_tab(0.5)


func _process(delta: float) -> void:
	_t += delta
	for i in _drawer.size():
		_drawer[i] = move_toward(_drawer[i], 1.0 if i == tab and _t > 0.42 else 0.0, delta * 6.0)
	if _closing >= 0.0 and _t - _closing > 0.22:
		set_process(false)
		closed.emit()
		return
	queue_redraw()


func close() -> void:
	if _closing >= 0.0:
		return
	_closing = _t
	UiUtil.play("close", self)


func _gui_input(e: InputEvent) -> void:
	if _closing >= 0.0 or _t < OPEN_TIME:
		return
	if e is InputEventMouseMotion:
		var h := _hit_at(e.position)
		var key: String = "" if h.is_empty() else h.kind + ":" + h.id
		if key != _hover:
			_hover = key
			mouse_default_cursor_shape = Control.CURSOR_ARROW if key == "" else Control.CURSOR_POINTING_HAND
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var h := _hit_at(e.position)
		if h.is_empty():
			if not Rect2(BOX.position.x, LID.position.y, BOX.size.x, DRAWERS.end.y - LID.position.y).has_point(e.position):
				close()
			return
		match h.kind:
			"close": close()
			"tab": set_tab(int(h.id))
			"buy": _buy(h.id)
			"toolbox": _buy_toolbox()


func _hit_at(p: Vector2) -> Dictionary:
	for i in range(_hits.size() - 1, -1, -1):
		if (_hits[i].r as Rect2).has_point(p):
			return _hits[i]
	return {}


func set_tab(i: int) -> void:
	if i == tab:
		return
	tab = i
	tab_changed.emit(i)
	UiUtil.play("tab", self)
	_intro_tab(0.12)


func _intro_tab(at: float) -> void:
	var n := 0
	for u in _ups():
		for k in Shop.level(u.id):
			_swing["%s:%d" % [u.id, k]] = [_t + at + n * 0.04, 9.0]
			n += 1
		_pop[u.id] = _t + at + 0.1 + n * 0.03
	_pop["toolbox"] = _t + at + 0.2


func _buy(id: String) -> void:
	var before := Shop.level(id)
	var price := Shop.next_price(id)
	var tier := Shop.next_tier(id)
	var got := Shop.toolbox_bought()
	if not buy_upgrade.is_valid() or not buy_upgrade.call(id):
		_shake[id] = _t
		UiUtil.play("deny", self)
		return
	Audio.play_sfx("ui_buy")
	var key := "%s:%d" % [id, before]
	_fly.append({"pos": _hook_of(id, before), "price": price, "t0": _t})
	_drop[key] = _t + 0.05
	_swing[key] = [_t + 0.3, 16.0]
	_pop[id] = _t + 0.45
	if tier == Shop.toolbox_level() and got < Shop.toolbox_need():
		_tick["need%d" % got] = _t + 0.35


func _buy_toolbox() -> void:
	var lv := Shop.toolbox_level()
	if not buy_toolbox.is_valid() or not buy_toolbox.call():
		_shake["toolbox"] = _t
		UiUtil.play("deny", self)
		return
	Audio.play_sfx("ui_buy")
	_tick["lv%d" % (lv + 1)] = _t + 0.1
	_pop["toolbox"] = _t + 0.5
	_intro_tab(0.3)


func _ups() -> Array:
	return Shop.UPGRADES.filter(func(u): return u.get("group", "") == Shop.GROUPS[tab][0])


func _cell(i: int) -> Rect2:
	var peg := BOX.grow(-24)
	var c := Vector2(peg.size.x / 2, peg.size.y / 2)
	return Rect2(peg.position + Vector2(i % 2, i / 2) * c, c)


func _hook_of(id: String, k: int) -> Vector2:
	var ups := _ups()
	for i in ups.size():
		if ups[i].id == id:
			var cell := _cell(i)
			return Vector2(cell.position.x + 54 + k * HOOK_GAP, cell.position.y + 78)
	return Vector2.ZERO


func _state(id: String) -> String:
	var p := Shop.upgrade_problem(id)
	if p == "":
		return ""
	if p == "SHOP_MAX":
		return "max"
	if p == "NOT_ENOUGH_SEAWEED":
		return "poor"
	return "lock:" + tr(Shop.lock_text(p)).replace("|", " ")


func _draw() -> void:
	_rng.seed = 7
	_hits.clear()
	var slide := _slide()
	_set_base(Transform2D(0, Vector2(0, slide)))
	var lid_p := _ease_back(clampf((_t - 0.22) / 0.32, 0.0, 1.0))
	var lid_s := lerpf(0.12, 1.0, lid_p)
	var pivot := LID.end.y
	_set_base(Transform2D(0, Vector2(0, slide)) * Transform2D(0, Vector2(1, lid_s), 0, Vector2(0, pivot - pivot * lid_s)))
	_draw_lid(LID)
	_set_base(Transform2D(0, Vector2(0, slide)))
	_draw_box(BOX)
	_draw_drawers(DRAWERS)
	_draw_fly()
	_set_base(Transform2D.IDENTITY)
	_draw_seaweed(Vector2(1180, 42), slide)


func _slide() -> float:
	if _closing >= 0.0:
		var c := clampf((_t - _closing) / 0.22, 0.0, 1.0)
		return 600.0 * c * c
	return 560.0 * (1.0 - _ease_back(clampf(_t / OPEN_TIME, 0.0, 1.0)))


static func _ease_back(p: float) -> float:
	var q := p - 1.0
	return 1.0 + 2.70158 * q * q * q + 1.70158 * q * q


func _set_base(t: Transform2D) -> void:
	_base = t
	draw_set_transform_matrix(t)


func _push(pos: Vector2, deg := 0.0, s := 1.0) -> void:
	draw_set_transform_matrix(_base * Transform2D(deg_to_rad(deg), Vector2(s, s), 0.0, pos))


func _pop_xf() -> void:
	draw_set_transform_matrix(_base)


func _hit(r: Rect2, kind: String, id: String) -> void:
	_hits.append({"r": _base * r, "kind": kind, "id": id})


func _draw_lid(r: Rect2) -> void:
	var inset := 28.0
	var lid := PackedVector2Array([r.position + Vector2(inset, 0), r.position + Vector2(r.size.x - inset, 0),
		r.end, Vector2(r.position.x, r.end.y)])
	_steel_poly(lid, RUST)
	var inner := PackedVector2Array([lid[0] + Vector2(16, 14), lid[1] + Vector2(-16, 14), lid[2] + Vector2(-20, -12),
		lid[3] + Vector2(20, -12)])
	_steel_poly(inner, RUST_D)
	_outline(inner, Color(0, 0, 0, 0.35), 2)
	_edge_wear(lid[0], lid[1])
	_outline(lid, P.INK, 3)
	for hx in [r.position.x + 120, r.end.x - 160]:
		var h := Rect2(Vector2(hx, r.end.y - 8), Vector2(40, 16))
		draw_rect(h, STEEL_D)
		draw_rect(Rect2(h.position, Vector2(h.size.x, 5)), STEEL)
		draw_rect(h, P.INK, false, 1.5)
	var sheet := Rect2(r.position + Vector2(180, 22), Vector2(620, 118))
	_push(sheet.get_center(), -1.2)
	var sr := Rect2(-sheet.size / 2, sheet.size)
	draw_rect(Rect2(sr.position + Vector2(5, 6), sr.size), Color(0, 0, 0, 0.3))
	draw_rect(sr, Color("fbf8ef"))
	draw_texture_rect(_paper_tex(), sr, true)
	var step := 14.0
	var x := sr.position.x + step
	while x < sr.end.x:
		draw_line(Vector2(x, sr.position.y), Vector2(x, sr.end.y), Color(GRID, 0.5), 1)
		x += step
	var y := sr.position.y + step
	while y < sr.end.y:
		draw_line(Vector2(sr.position.x, y), Vector2(sr.end.x, y), Color(GRID, 0.5), 1)
		y += step
	draw_line(Vector2(sr.position.x + 10, sr.position.y), Vector2(sr.position.x + 10, sr.end.y), Color(P.SELECT, 0.35), 1.5)
	draw_rect(sr, Color(P.INK, 0.45), false, 1.5)
	var tlv := Shop.toolbox_level()
	var max_tlv := Shop.TOOLBOX_PRICES.size() + 1
	_text(tr("TOOLBOX_CHECKLIST"), sr.position + Vector2(24, 34), 22, PEN)
	draw_line(sr.position + Vector2(22, 41), sr.position + Vector2(172, 39), Color(PEN, 0.6), 1.5)
	for i in max_tlv:
		var bx := sr.position + Vector2(26 + i * 112, 56)
		_checkbox(bx, i + 1 <= tlv, 26.0, "lv%d" % (i + 1))
		_text("Lv%d" % (i + 1), bx + Vector2(34, 21), 19, PEN if i + 1 <= tlv else Color(PEN, 0.45))
	if tlv < max_tlv:
		var got := Shop.toolbox_bought()
		var need := Shop.toolbox_need()
		var nx := sr.position + Vector2(370, 32)
		_text(tr("TOOLBOX_NEXT_NEED") % need, nx, 18, PEN)
		for i in need:
			_checkbox(nx + Vector2(i * 30, 14), i < got, 22.0, "need%d" % i)
		_text("%d/%d" % [got, need], nx + Vector2(need * 30 + 6, 32), 18, PEN)
	_pop_xf()
	_tape(sheet.position + Vector2(34, 2), 76, -14)
	_tape(Vector2(sheet.end.x - 30, sheet.position.y + 10), 72, 11)
	if tlv < max_tlv:
		var p := Shop.toolbox_problem()
		var hole := Vector2(sheet.end.x + 40, sheet.position.y + 22)
		_rivet(hole)
		if p == "SHOP_NEED_3_3":
			_padlock(hole - Vector2(0, 6), tr(Shop.lock_text(p)).replace("|", " "), "toolbox")
		else:
			_price_tag(hole, Shop.toolbox_next_price(), p == "", -5, "toolbox", "toolbox")


func _draw_box(r: Rect2) -> void:
	_steel_rect(r, RUST)
	var peg := r.grow(-24)
	var o := r.grow(-8)
	_quad(o.position, Vector2(o.end.x, o.position.y), Vector2(peg.end.x, peg.position.y), peg.position, RUST_D.lightened(0.12))
	_quad(o.position, peg.position, Vector2(peg.position.x, peg.end.y), Vector2(o.position.x, o.end.y), RUST_D)
	_quad(Vector2(o.end.x, o.position.y), Vector2(o.end.x, o.end.y), peg.end, Vector2(peg.end.x, peg.position.y), RUST_D)
	_quad(Vector2(o.position.x, o.end.y), Vector2(peg.position.x, peg.end.y), peg.end, o.end, RUST_D.darkened(0.25))
	draw_texture_rect(_peg_tex(), peg, true, PEG)
	draw_texture_rect(_holes_tex(), peg, true)
	for i in 8:
		draw_rect(Rect2(peg.position + Vector2(0, i * 2), Vector2(peg.size.x, 2)), Color(0, 0, 0, 0.16 * (1.0 - i / 8.0)))
		draw_rect(Rect2(peg.position + Vector2(i * 1.5, 0), Vector2(1.5, peg.size.y)), Color(0, 0, 0, 0.1 * (1.0 - i / 8.0)))
	draw_rect(peg, Color(0, 0, 0, 0.5), false, 1.5)
	_edge_wear(r.position, Vector2(r.end.x, r.position.y))
	_edge_wear(Vector2(r.position.x, r.end.y), r.end)
	for c in [r.position + Vector2(13, 13), Vector2(r.end.x - 13, r.position.y + 13),
			Vector2(r.position.x + 13, r.end.y - 13), r.end - Vector2(13, 13)]:
		_rivet(c)
	draw_rect(r, P.INK, false, 3)
	var ups := _ups()
	for i in ups.size():
		_draw_upgrade(_cell(i), ups[i])
	for i in ups.size():
		var name := tr(ups[i].name)
		_tape_label(_cell(i).position + Vector2(22, 16), Vector2(_text_width(name, 22) + 34, 36), name,
			-1.2 + sin(i * 2.3) * 0.8)
		if _state(ups[i].id) == "max":
			var sw := _text_width(tr("TOOLBOX_ALL_DONE"), 20) + 24
			_stamp(tr("TOOLBOX_ALL_DONE"), _cell(i).position + Vector2(22 + _text_width(name, 22) + 34 + 18 + sw / 2, 34))


func _draw_upgrade(cell: Rect2, u: Dictionary) -> void:
	var lv := Shop.level(u.id)
	var n: int = u.prices.size()
	var st := _state(u.id)
	var hy := cell.position.y + 78
	var x0 := cell.position.x + 54
	for k in n:
		var hook := Vector2(x0 + k * HOOK_GAP, hy)
		var ic: String = "hammer_t%d" % (k + 1) if u.id == "hammer" else u.icon
		var spot := Rect2(hook + Vector2(-36, 10), Vector2(72, 72))
		var rest := _rng.randf_range(-6, 6)
		var key := "%s:%d" % [u.id, k]
		var dropping: bool = _drop.has(key) and _t - float(_drop[key]) < 0.3
		if k >= lv or dropping:
			draw_texture_rect(_outline_tex(ic), spot, false, Color(1, 0.98, 0.93, 0.9))
		_hook(hook)
		if k < lv:
			_hanging_tool(ic, hook, spot.grow(8), rest + _swing_deg(key), _drop_dy(key))
	if st != "max" and lv < n:
		var tag_hook := Vector2(x0 + lv * HOOK_GAP, hy)
		if st.begins_with("lock:"):
			_padlock(tag_hook, st.trim_prefix("lock:"), u.id)
		else:
			_price_tag(tag_hook, Shop.next_price(u.id), st == "", _rng.randf_range(-6, 6), u.id, u.id)


func _swing_deg(key: String) -> float:
	if not _swing.has(key):
		return 0.0
	var dt := _t - float(_swing[key][0])
	if dt < 0.0:
		return 0.0
	return float(_swing[key][1]) * exp(-2.6 * dt) * sin(dt * 11.0)


func _drop_dy(key: String) -> float:
	if not _drop.has(key):
		return 0.0
	var p := clampf((_t - float(_drop[key])) / 0.24, 0.0, 1.0)
	return -70.0 * (1.0 - p) * (1.0 - p)


func _hanging_tool(icon: String, hook: Vector2, spot: Rect2, deg: float, dy := 0.0) -> void:
	_push(hook + Vector2(0, dy), deg)
	var local := Rect2(spot.position - hook, spot.size)
	draw_texture_rect(_shadow_tex(icon), Rect2(local.position + Vector2(5, 7 - dy * 0.4), local.size), false,
		Color(0.15, 0.08, 0.03, 0.4))
	draw_texture_rect(_tool_tex(icon), local, false)
	_pop_xf()


func _draw_drawers(r: Rect2) -> void:
	var face := Rect2(r.position, Vector2(r.size.x, r.size.y - 16))
	_steel_rect(face, RUST_D)
	draw_rect(face, P.INK, false, 3)
	var n := Shop.GROUPS.size()
	var dw := (r.size.x - 20) / n
	var order := range(n)
	order.sort_custom(func(a, b): return _drawer[a] < _drawer[b])
	for i: int in order:
		var out: float = _drawer[i]
		var i_: int = i
		var hov: bool = _hover == "tab:%d" % i_ and i_ != tab
		var closed_r := Rect2(r.position + Vector2(10 + i * dw + 6, 12), Vector2(dw - 12, 84))
		var open_r := Rect2(r.position + Vector2(10 + i * dw, 30), Vector2(dw, 90))
		var d := Rect2(closed_r.position.lerp(open_r.position, out) + Vector2(0, 3 if hov else 0),
			closed_r.size.lerp(open_r.size, out))
		if out > 0.02:
			var depth := 22.0 * out
			var inside := PackedVector2Array([d.position + Vector2(14, -depth), Vector2(d.end.x - 14, d.position.y - depth),
				Vector2(d.end.x - 6, d.position.y), d.position + Vector2(6, 0)])
			draw_colored_polygon(inside, Color(0.16, 0.08, 0.05))
			draw_line(inside[0], inside[3], Color(0, 0, 0, 0.6), 3)
			draw_line(inside[1], inside[2], Color(0, 0, 0, 0.6), 3)
			draw_rect(Rect2(d.position + Vector2(8, 10), d.size), Color(0, 0, 0, 0.35 * out))
		_drawer_face(d, i, i == tab)
		_hit(closed_r.merge(open_r), "tab", str(i))


func _drawer_face(d: Rect2, i: int, sel: bool) -> void:
	_steel_rect(d, RUST_L if sel else RUST)
	var pnl := d.grow(-7)
	draw_line(pnl.position, Vector2(pnl.end.x, pnl.position.y), Color(0, 0, 0, 0.3), 2)
	draw_line(pnl.position, Vector2(pnl.position.x, pnl.end.y), Color(0, 0, 0, 0.3), 2)
	draw_line(Vector2(pnl.position.x, pnl.end.y), pnl.end, Color(1, 1, 1, 0.2), 2)
	draw_line(Vector2(pnl.end.x, pnl.position.y), pnl.end, Color(1, 1, 1, 0.2), 2)
	draw_rect(d, P.INK, false, 2.5)
	var label := tr(Shop.GROUPS[i][1])
	var tw := _text_width(label, 21) + 30
	var lp := Rect2(Vector2(d.get_center().x - tw / 2, d.position.y + 10), Vector2(tw, 34))
	draw_rect(lp.grow(3), STEEL_D)
	draw_rect(lp, TAPE)
	draw_texture_rect(_paper_tex(), lp, true)
	draw_rect(Rect2(lp.position - Vector2(3, 3), Vector2(lp.size.x + 6, 5)), STEEL)
	draw_rect(lp.grow(3), P.INK, false, 1.5)
	_text(label, lp.position + Vector2(15, 25), 21, P.INK)
	var hp := Vector2(d.get_center().x, d.end.y - 18)
	for px in [-34, 34]:
		draw_rect(Rect2(hp + Vector2(px - 4, -7), Vector2(8, 12)), STEEL_D)
	draw_rect(Rect2(hp - Vector2(44, 6), Vector2(88, 11)), STEEL)
	draw_rect(Rect2(hp - Vector2(44, 6), Vector2(88, 3)), Color(1, 1, 1, 0.6))
	draw_rect(Rect2(hp - Vector2(44, 6), Vector2(88, 11)), P.INK, false, 1.5)
	var can := 0
	for u in Shop.UPGRADES:
		if u.get("group", "") == Shop.GROUPS[i][0] and Shop.upgrade_problem(u.id) == "":
			can += 1
	if can > 0:
		var tp := hp + Vector2(58, 6)
		_string(hp + Vector2(42, 0), tp)
		var t := Rect2(tp + Vector2(-2, -12), Vector2(30, 26))
		draw_rect(Rect2(t.position + Vector2(2, 3), t.size), Color(0, 0, 0, 0.3))
		draw_rect(t, P.GAIN)
		draw_rect(t, P.INK, false, 1.5)
		_text(str(can), t.position + Vector2(9, 20), 18, P.INK)


func _draw_seaweed(at: Vector2, slide: float) -> void:
	var r := Rect2(at - Vector2(70, 20), Vector2(160, 48))
	_push(r.get_center(), 2)
	var rr := Rect2(-r.size / 2, r.size)
	draw_rect(Rect2(rr.position + Vector2(4, 5), rr.size), Color(0, 0, 0, 0.35))
	draw_rect(rr, P.PAPER)
	draw_texture_rect(_paper_tex(), rr, true)
	draw_rect(rr, P.INK, false, 2)
	draw_texture_rect(UiIcon.tex("seaweed"), Rect2(rr.position + Vector2(8, 6), Vector2(36, 36)), false)
	_text("%d" % Shop.seaweed(), rr.position + Vector2(52, 34), 26, P.INK)
	_pop_xf()
	_tape(r.position + Vector2(r.size.x / 2, -2), 54, -4)
	_set_base(Transform2D(0, Vector2(0, slide)))
	var hov := _hover == "close:"
	_tape_label(CLOSE.position + Vector2(4, 0), CLOSE.size - Vector2(8, 4), "✕", 3.0 if not hov else -2.0, 26)
	_hit(CLOSE, "close", "")
	_set_base(Transform2D.IDENTITY)


func _draw_fly() -> void:
	var keep := []
	for f in _fly:
		var p := (_t - float(f.t0)) / 0.4
		if p >= 1.0:
			continue
		keep.append(f)
		var pos: Vector2 = f.pos + Vector2(30 * p, -90 * p + 120 * p * p)
		_price_tag(pos, int(f.price), true, -40 * p, "", "", 1.0 - p)
	_fly = keep


func _steel_rect(r: Rect2, c: Color) -> void:
	draw_rect(r, c)
	draw_texture_rect(_rust_tex(), r, true, c.lightened(0.15))


func _steel_poly(poly: PackedVector2Array, c: Color) -> void:
	var uv := PackedVector2Array()
	var cols := PackedColorArray()
	for v in poly:
		uv.append(v / 256.0)
		cols.append(c.lightened(0.15))
	draw_polygon(poly, cols, uv, _rust_tex())


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	_steel_poly(PackedVector2Array([a, b, c, d]), col)


func _edge_wear(a: Vector2, b: Vector2) -> void:
	var len := a.distance_to(b)
	var dir := (b - a) / len
	var t := 0.0
	while t < len:
		var seg := _rng.randf_range(6, 26)
		if _rng.randf() < 0.55:
			draw_line(a + dir * t + Vector2(0, 2), a + dir * minf(t + seg, len) + Vector2(0, 2), Color(1, 0.85, 0.7, 0.35), 2)
		t += seg + _rng.randf_range(4, 30)


func _rivet(c: Vector2) -> void:
	draw_circle(c + Vector2(1, 1.5), 5, Color(0, 0, 0, 0.35))
	draw_circle(c, 5, STEEL_D)
	draw_circle(c - Vector2(1.2, 1.2), 3, STEEL)
	draw_arc(c, 5, 0, TAU, 12, P.INK, 1)


func _hook(at: Vector2) -> void:
	draw_circle(at, 4.5, Color(0.2, 0.15, 0.1))
	draw_line(at + Vector2(1.5, 2), at + Vector2(1.5, 13), Color(0, 0, 0, 0.3), 3.5)
	draw_line(at, at + Vector2(0, 11), STEEL_D, 3.5)
	draw_line(at + Vector2(-0.8, 0), at + Vector2(-0.8, 10), STEEL, 1.5)
	draw_circle(at, 2.5, STEEL)


func _string(a: Vector2, b: Vector2) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		pts.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * 5))
	draw_polyline(pts, Color(P.INK, 0.8), 1.5, true)


func _pop_scale(key: String) -> float:
	if key == "" or not _pop.has(key):
		return 1.0
	var dt := _t - float(_pop[key])
	return 0.0 if dt < 0.0 else _ease_back(clampf(dt / 0.24, 0.0, 1.0))


func _shake_dx(key: String) -> float:
	if not _shake.has(key):
		return 0.0
	var dt := _t - float(_shake[key])
	return 0.0 if dt > 0.45 else sin(dt * 55.0) * 7.0 * exp(-7.0 * dt)


func _price_tag(hook: Vector2, price: int, buy: bool, rot := 4.0, hit := "", anim := "", alpha := 1.0) -> void:
	var s := _pop_scale(anim)
	if s <= 0.01:
		return
	var hov: bool = hit != "" and _hover == ("toolbox:toolbox" if hit == "toolbox" else "buy:" + hit)
	var size := Vector2(maxf(80, _text_width("%d" % price, 20) + 52), 34)
	var hole := hook + Vector2(-22 + _shake_dx(anim), 42)
	if alpha >= 1.0:
		_string(hook + Vector2(0, 9), hole)
	_push(hole, rot + (-3.0 if hov else 0.0), s * (1.07 if hov else 1.0))
	var o := Vector2(-10, -size.y / 2)
	var poly := PackedVector2Array([o + Vector2(0, 8), o + Vector2(10, 0), o + Vector2(size.x, 0), o + size,
		o + Vector2(10, size.y), o + Vector2(0, size.y - 8)])
	var shadow := PackedVector2Array()
	for v in poly:
		shadow.append(v + Vector2(2.5, 4.5 + (2 if hov else 0)))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.3 * alpha))
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	for v in poly:
		cols.append(Color(P.GAIN if buy else TAPE, alpha))
		uvs.append(v / 128.0)
	draw_polygon(poly, cols, uvs, _paper_tex())
	_outline(poly, Color(P.INK, alpha), 1.5)
	draw_arc(Vector2.ZERO, 5.0, 0, TAU, 14, Color(1, 1, 1, 0.8 * alpha), 2.2)
	draw_circle(Vector2.ZERO, 2.8, Color(0.15, 0.1, 0.06, alpha))
	draw_texture_rect(UiIcon.tex("seaweed"), Rect2(o + Vector2(15, 5), Vector2(24, 24)), false,
		Color(1, 1, 1, (1.0 if buy else 0.55) * alpha))
	_text("%d" % price, o + Vector2(41, 25), 20, Color(P.INK, (1.0 if buy else 0.6) * alpha))
	_pop_xf()
	if hit != "":
		_hit(Rect2(hole + o - Vector2(4, 6), size + Vector2(8, 12)), "toolbox" if hit == "toolbox" else "buy", hit)


func _padlock(hook: Vector2, why: String, anim: String) -> void:
	var at := hook + Vector2(_shake_dx(anim), 6)
	var s := _pop_scale(anim)
	if s <= 0.01:
		return
	draw_arc(at + Vector2(1.5, 18), 10, PI, TAU, 14, Color(0, 0, 0, 0.3), 5)
	draw_arc(at + Vector2(0, 16), 10, PI, TAU, 14, STEEL_D, 5)
	draw_arc(at + Vector2(-1, 15), 10, PI * 1.05, PI * 1.5, 6, STEEL, 2)
	var body := Rect2(at + Vector2(-16, 16), Vector2(32, 26))
	draw_rect(Rect2(body.position + Vector2(3, 4), body.size), Color(0, 0, 0, 0.3))
	draw_rect(body, Color("8f8a83"))
	draw_rect(Rect2(body.position, Vector2(body.size.x, 6)), Color("b6b1a9"))
	draw_rect(body, P.INK, false, 1.5)
	draw_circle(body.get_center() + Vector2(0, -1), 3.5, P.INK)
	draw_line(body.get_center() + Vector2(0, -1), body.get_center() + Vector2(0, 6), P.INK, 2)
	var tw := _text_width(why, 15) + 20
	_tape_label(at + Vector2(-tw / 2, 46), Vector2(tw, 26), why, _rng.randf_range(-3, 3), 15, Color("d9d3c6"))
	_hit(Rect2(at + Vector2(-tw / 2, 4), Vector2(tw, 70)), "toolbox" if anim == "toolbox" else "buy", anim)


func _tape(c: Vector2, w: float, deg: float, h := 22.0, col := TAPE) -> void:
	_push(c, deg)
	draw_colored_polygon(_torn(Vector2(-w / 2, -h / 2), Vector2(w, h)), Color(col, 0.82))
	_pop_xf()


func _tape_label(pos: Vector2, size: Vector2, text: String, deg: float, font := 22, col := TAPE) -> void:
	_push(pos, deg)
	var poly := _torn(Vector2.ZERO, size)
	var sh := PackedVector2Array()
	for v in poly:
		sh.append(v + Vector2(2, 3))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.25))
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	for v in poly:
		cols.append(col)
		uvs.append(v / 128.0)
	draw_polygon(poly, cols, uvs, _paper_tex())
	_text(text, Vector2((size.x - _text_width(text, font)) / 2, size.y / 2 + font * 0.36), font, P.INK)
	_pop_xf()


func _torn(o: Vector2, s: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array([o, o + Vector2(s.x, 0)])
	var teeth := int(s.y / 5)
	for i in range(1, teeth):
		pts.append(o + Vector2(s.x + (3.0 if i % 2 else -1.0), s.y * i / teeth))
	pts.append(o + s)
	pts.append(o + Vector2(0, s.y))
	for i in range(teeth - 1, 0, -1):
		pts.append(o + Vector2((-3.0 if i % 2 else 1.0), s.y * i / teeth))
	return pts


func _checkbox(at: Vector2, on: bool, s: float, key: String) -> void:
	draw_rect(Rect2(at, Vector2(s, s)), Color(1, 1, 1, 0.7))
	draw_rect(Rect2(at, Vector2(s, s)), Color(PEN, 0.85), false, 1.8)
	var pts := PackedVector2Array()
	for q in [Vector2(0.12, 0.45), Vector2(0.3, 0.62), Vector2(0.42, 0.82), Vector2(0.7, 0.3), Vector2(1.08, -0.18)]:
		pts.append(at + q * s + Vector2(_rng.randf_range(-1.2, 1.2), _rng.randf_range(-1.2, 1.2)))
	if not on:
		return
	var p := 1.0
	if _tick.has(key):
		p = clampf((_t - float(_tick[key])) / 0.22, 0.0, 1.0)
	if p <= 0.0:
		return
	var n := 1.0 + p * (pts.size() - 1)
	var part := PackedVector2Array()
	for i in int(ceil(n)):
		part.append(pts[i])
	if n < pts.size():
		part[part.size() - 1] = pts[int(n) - 1].lerp(pts[mini(int(n), pts.size() - 1)], n - int(n))
	if part.size() >= 2:
		draw_polyline(part, P.SELECT, 3.2, true)


func _stamp(text: String, c: Vector2) -> void:
	var w := _text_width(text, 20) + 24
	_push(c, -8)
	draw_rect(Rect2(Vector2(-w / 2, -18), Vector2(w, 36)), Color(P.SELECT, 0.8), false, 3)
	_text(text, Vector2(-w / 2 + 12, 8), 20, Color(P.SELECT, 0.85))
	_pop_xf()


func _draw_shadow(r: Rect2, blur: float) -> void:
	for i in 6:
		draw_rect(r.grow(blur * (1.0 - i / 6.0)), Color(0, 0, 0, 0.05))


func _outline(poly: PackedVector2Array, c: Color, wdt: float) -> void:
	var closed_poly := poly.duplicate()
	closed_poly.append(poly[0])
	draw_polyline(closed_poly, c, wdt, true)


func _text(s: String, at: Vector2, size: int, c: Color) -> void:
	draw_string(FONT_BOLD, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func _text_width(s: String, size: int) -> float:
	return FONT_BOLD.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func _rust_tex() -> Texture2D:
	if _tex.has("rust"):
		return _tex.rust
	var big := FastNoiseLite.new()
	big.seed = 3
	big.frequency = 0.02
	big.fractal_octaves = 4
	var fine := FastNoiseLite.new()
	fine.seed = 9
	fine.frequency = 0.25
	var a := big.get_seamless_image(256, 256).get_data()
	var b := fine.get_seamless_image(256, 256).get_data()
	var step := a.size() / (256 * 256)
	var out := PackedByteArray()
	out.resize(256 * 256 * 3)
	for i in 256 * 256:
		var n := a[i * step] / 255.0
		var f := b[i * step] / 255.0
		var c := Color(1, 1, 1).darkened((n - 0.5) * 0.25)
		if n > 0.7:
			c = Color(0.9, 0.8, 0.7).darkened((f - 0.5) * 0.3)
		elif f > 0.8:
			c = c.darkened(0.18)
		out[i * 3] = c.r8
		out[i * 3 + 1] = c.g8
		out[i * 3 + 2] = c.b8
	_tex.rust = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RGB8, out))
	return _tex.rust


static func _peg_tex() -> Texture2D:
	if _tex.has("peg"):
		return _tex.peg
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 0.03
	n.fractal_octaves = 3
	var src := n.get_seamless_image(512, 64).get_data()
	var step := src.size() / (512 * 64)
	var out := PackedByteArray()
	out.resize(256 * 256 * 3)
	for y in 256:
		for x in 256:
			var v := src[((y / 4) * 512 + (x * 2) % 512) * step] / 255.0
			var c := Color(1, 1, 1).darkened((v - 0.5) * 0.22)
			var i := (y * 256 + x) * 3
			out[i] = c.r8
			out[i + 1] = c.g8
			out[i + 2] = c.b8
	_tex.peg = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RGB8, out))
	return _tex.peg


static func _holes_tex() -> Texture2D:
	if _tex.has("holes"):
		return _tex.holes
	var s := 22
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c := Vector2(s / 2.0, s / 2.0)
	for y in s:
		for x in s:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var d2 := Vector2(x + 0.5, y + 0.5).distance_to(c + Vector2(0.8, 0.8))
			if d <= 2.7:
				img.set_pixel(x, y, Color("5e4429"))
			elif d2 <= 3.3:
				img.set_pixel(x, y, Color(1, 0.9, 0.75, 0.35))
	_tex.holes = ImageTexture.create_from_image(img)
	return _tex.holes


static func _paper_tex() -> Texture2D:
	if _tex.has("paper"):
		return _tex.paper
	var n := FastNoiseLite.new()
	n.seed = 11
	n.frequency = 0.15
	var src := n.get_seamless_image(128, 128).get_data()
	var step := src.size() / (128 * 128)
	var out := PackedByteArray()
	out.resize(128 * 128 * 3)
	for i in 128 * 128:
		var c := Color(1, 1, 1).darkened((src[i * step] / 255.0 - 0.5) * 0.12)
		out[i * 3] = c.r8
		out[i * 3 + 1] = c.g8
		out[i * 3 + 2] = c.b8
	_tex.paper = ImageTexture.create_from_image(Image.create_from_data(128, 128, false, Image.FORMAT_RGB8, out))
	return _tex.paper


static func _image_of(icon: String, s: int) -> Image:
	var path := "res://assets/ui/icons/raw/%s.png" % icon
	var src: Texture2D = load(path) if ResourceLoader.exists(path) else UiIcon.tex(icon)
	var img := src.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(s, s, Image.INTERPOLATE_BILINEAR)
	return img


static func _tool_tex(icon: String) -> Texture2D:
	var key := "tl_" + icon
	if not _tex.has(key):
		_tex[key] = ImageTexture.create_from_image(_image_of(icon, 160))
	return _tex[key]


static func _shadow_tex(icon: String) -> Texture2D:
	_make_shapes(icon)
	return _tex["sh_" + icon]


static func _outline_tex(icon: String) -> Texture2D:
	_make_shapes(icon)
	return _tex["ol_" + icon]


static func _make_shapes(icon: String) -> void:
	if _tex.has("ol_" + icon):
		return
	var s := 128
	var r := 5
	var data := _image_of(icon, s).get_data()
	var inside := PackedByteArray()
	inside.resize(s * s)
	var sh := PackedByteArray()
	sh.resize(s * s * 4)
	for i in s * s:
		var a := data[i * 4 + 3]
		inside[i] = 1 if a > 100 else 0
		sh[i * 4] = 255
		sh[i * 4 + 1] = 255
		sh[i * 4 + 2] = 255
		sh[i * 4 + 3] = a
	var row := PackedByteArray()
	row.resize(s * s)
	for y in s:
		for x in s:
			var hit := 0
			for dx in range(maxi(0, x - r), mini(s, x + r + 1)):
				if inside[y * s + dx] == 1:
					hit = 1
					break
			row[y * s + x] = hit
	var noise := FastNoiseLite.new()
	noise.frequency = 0.2
	var ol := PackedByteArray()
	ol.resize(s * s * 4)
	for y in s:
		for x in s:
			if inside[y * s + x] == 1:
				continue
			for dy in range(maxi(0, y - r), mini(s, y + r + 1)):
				if row[dy * s + x] == 1:
					var i := (y * s + x) * 4
					ol[i] = 255
					ol[i + 1] = 255
					ol[i + 2] = 255
					ol[i + 3] = int(255 * clampf(0.9 + noise.get_noise_2d(x, y) * 0.3, 0.6, 1.0))
					break
	_tex["sh_" + icon] = ImageTexture.create_from_image(Image.create_from_data(s, s, false, Image.FORMAT_RGBA8, sh))
	_tex["ol_" + icon] = ImageTexture.create_from_image(Image.create_from_data(s, s, false, Image.FORMAT_RGBA8, ol))
