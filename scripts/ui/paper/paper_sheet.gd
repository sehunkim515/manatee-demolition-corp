class_name PaperSheet
extends PanelContainer

enum Look { PLAIN, LINED, GRID, MEMO, POSTIT, RECEIPT, TAG, CORK, KRAFT }

var look: Look = Look.PLAIN
var color: Color = Paper.PAPER
var torn := 0
var zig := 0
var under := true
var under_offset := Vector2(6, 7)
var under_color: Color = Paper.UNDER
var ink_edge := true
var edge_width := 2.2
var line_gap := 28.0
var margin_line := true
var seed_v := 1
var tilt := 0.0
var string_to := Vector2.ZERO
var tag_up := false
var pad := Vector4(22, 18, 22, 18)


func _init(p_look: Look = Look.PLAIN, p_color: Color = Paper.PAPER, p_seed := 1) -> void:
	look = p_look
	color = p_color
	seed_v = p_seed
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if look == Look.POSTIT and p_color == Paper.PAPER:
		color = Paper.PINK
	elif look == Look.CORK and p_color == Paper.PAPER:
		color = Paper.CORK
	elif look in [Look.TAG, Look.KRAFT] and p_color == Paper.PAPER:
		color = Paper.KRAFT
	if look == Look.RECEIPT:
		zig = Paper.TOP | Paper.BOTTOM
		color = Paper.WHITE_PAPER if p_color == Paper.PAPER else p_color
	if look == Look.MEMO:
		torn = Paper.TOP
	if look == Look.TAG:
		pad = Vector4(54, 14, 20, 14)


func _ready() -> void:
	_apply_pad()
	resized.connect(_on_resized)
	_on_resized()


func set_pad(l: float, t: float, r: float, b: float) -> PaperSheet:
	pad = Vector4(l, t, r, b)
	if is_inside_tree():
		_apply_pad()
	return self


func _apply_pad() -> void:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	add_theme_stylebox_override("panel", sb)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN and look in [Look.LINED, Look.MEMO]:
		queue_redraw.call_deferred()


func _on_resized() -> void:
	pivot_offset = size * 0.5
	rotation_degrees = tilt
	queue_redraw()


func _shape(r: Rect2) -> PackedVector2Array:
	if look == Look.TAG:
		var h := r.size.y
		var pts := PackedVector2Array([r.position + Vector2(h * 0.38, 0), Vector2(r.end.x, r.position.y),
			r.end, Vector2(r.position.x + h * 0.38, r.end.y), r.position + Vector2(0, h * 0.5)])
		if tag_up:
			var w := r.size.x
			pts = PackedVector2Array([r.position + Vector2(w * 0.5, 0), r.position + Vector2(w, w * 0.32), r.end,
				Vector2(r.position.x, r.end.y), r.position + Vector2(0, w * 0.32)])
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		for i in pts.size():
			pts[i] += Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		return pts
	return Paper.outline(r, seed_v, torn, zig, 1.1 if look != Look.CORK else 0.4)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var pts := _shape(r)
	if under:
		var up := Paper.shifted(_shape(r.grow(-1)), under_offset)
		draw_colored_polygon(up, under_color)
		if ink_edge:
			draw_polyline(Paper.closed(up), Color(Paper.INK, 0.7), edge_width * 0.8, true)
	draw_colored_polygon(pts, color)
	match look:
		Look.LINED, Look.MEMO:
			_lines(r, look == Look.LINED and margin_line)
		Look.GRID:
			_grid(r)
		Look.CORK:
			_cork(r)
		Look.KRAFT:
			_fibres(r)
		Look.POSTIT:
			draw_rect(Rect2(4, 3, size.x - 8, minf(26.0, size.y * 0.2)), Color(color.darkened(0.06), 0.6))
		Look.RECEIPT:
			_fibres(r, 0.04)
	if torn:
		draw_polyline(Paper.closed(pts), Color(1, 1, 1, 0.55), 3.0, true)
	if ink_edge:
		draw_polyline(Paper.closed(pts), Paper.INK, edge_width, true)
	if look == Look.TAG:
		var hole := Vector2(size.x * 0.5, size.x * 0.17) if tag_up else Vector2(size.y * 0.36, size.y * 0.5)
		draw_circle(hole, 7.0, Paper.INK)
		draw_circle(hole, 5.0, Color(0.15, 0.2, 0.25, 0.9))
		draw_arc(hole, 9.5, 0, TAU, 16, Color(Paper.WHITE_PAPER, 0.8), 2.0, true)
		var to := string_to if string_to != Vector2.ZERO else hole + (Vector2(0, -80) if tag_up else Vector2(-60, -90))
		Paper.string_line(self, hole, to, 14.0)


func _text_rules() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var inv := get_global_transform().affine_inverse()
	for n in find_children("*", "Label", true, false):
		var lab := n as Label
		if not lab.is_visible_in_tree() or lab.text.strip_edges() == "" or _inside_other_sheet(lab):
			continue
		var f := lab.get_theme_font("font")
		var px := lab.get_theme_font_size("font_size")
		var lines := maxi(1, lab.get_line_count())
		var step := f.get_height(px) + lab.get_theme_constant("line_spacing")
		var y0 := 0.0
		if lab.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
			y0 = (lab.size.y - step * lines) * 0.5
		elif lab.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
			y0 = lab.size.y - step * lines
		var xf := inv * lab.get_global_transform()
		for k in lines:
			var base := y0 + k * step + f.get_ascent(px)
			var top_p: Vector2 = xf * Vector2(0, base - f.get_ascent(px) * 0.8)
			var rule_p: Vector2 = xf * Vector2(0, base + 3.0)
			out.append(Vector2(top_p.y, rule_p.y))
	return out


func _inside_other_sheet(n: Node) -> bool:
	var p := n.get_parent()
	while p and p != self:
		if p is PaperSheet:
			return true
		p = p.get_parent()
	return false


func _lines(r: Rect2, margin: bool) -> void:
	var under := _text_rules()
	var top := 34.0 if look == Look.MEMO else line_gap * 1.3
	var y := top
	while y < r.size.y - 8:
		var clear := true
		for u in under:
			if y > u.x - 8.0 and y < u.y + 8.0:
				clear = false
				break
		if clear:
			draw_line(Vector2(6, y), Vector2(r.size.x - 6, y), Paper.LINE_BLUE, 1.2)
		y += line_gap
	for u in under:
		draw_line(Vector2(6, u.y), Vector2(r.size.x - 6, u.y), Paper.LINE_BLUE, 1.2)
	if margin:
		draw_line(Vector2(40, 6), Vector2(40, r.size.y - 6), Paper.LINE_RED, 1.4)
	if look == Look.MEMO:
		var x := 18.0
		while x < r.size.x - 10:
			draw_circle(Vector2(x, 14), 2.2, Color(Paper.INK, 0.25))
			x += 16.0


func _grid(r: Rect2) -> void:
	var x := line_gap * 0.5
	while x < r.size.x - 4:
		draw_line(Vector2(x, 5), Vector2(x, r.size.y - 5), Color(Paper.LINE_BLUE, 0.3), 1.0)
		x += line_gap * 0.75
	var y := line_gap * 0.5
	while y < r.size.y - 4:
		draw_line(Vector2(5, y), Vector2(r.size.x - 5, y), Color(Paper.LINE_BLUE, 0.3), 1.0)
		y += line_gap * 0.75


func _cork(r: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 31 + 7
	var n := int(r.size.x * r.size.y / 260.0)
	for i in n:
		var p := Vector2(rng.randf_range(10, r.size.x - 10), rng.randf_range(10, r.size.y - 10))
		var c := color.darkened(rng.randf_range(0.08, 0.3)) if rng.randf() < 0.7 else color.lightened(0.15)
		draw_circle(p, rng.randf_range(0.8, 2.2), c)
	var fw := 16.0
	var wood := Color("7a5232")
	draw_rect(Rect2(0, 0, r.size.x, fw), wood)
	draw_rect(Rect2(0, r.size.y - fw, r.size.x, fw), wood)
	draw_rect(Rect2(0, 0, fw, r.size.y), wood)
	draw_rect(Rect2(r.size.x - fw, 0, fw, r.size.y), wood)
	draw_rect(Rect2(fw, fw, r.size.x - fw * 2, r.size.y - fw * 2), Paper.INK, false, 2.0)
	for i in 4:
		var y := 4.0 + i * 3.0
		draw_line(Vector2(10, y), Vector2(r.size.x - 10, y + 1), wood.darkened(0.2), 1.0)
		draw_line(Vector2(10, r.size.y - y), Vector2(r.size.x - 10, r.size.y - y - 1), wood.darkened(0.2), 1.0)


func _fibres(r: Rect2, a := 0.08) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 13 + 3
	for i in int(r.size.x * r.size.y / 900.0):
		var p := Vector2(rng.randf_range(6, r.size.x - 6), rng.randf_range(10, r.size.y - 10))
		draw_line(p, p + Vector2(rng.randf_range(4, 12), rng.randf_range(-2, 2)), Color(Paper.INK, a), 1.0)
