class_name ChestArrows
extends Control

const MARGIN := 44.0
const RAD_SMALL := 17.0
const RAD_BIG := 22.0
const GOLD := Color("ffc83d")
const CORAL := Color("f2615c")
const CREAM := Color("f4e9cd")
const BROWN := Color("7a441e")
const INK := Color("2b2118")
const TEAL := Color("3fb8c4")
const BOLD_FONT := preload("res://assets/fonts/nowar_rounded_ui_700.ttf")

var game: Node
var _t := 0.0


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func arrows() -> Array:
	var out := []
	if game == null or game.camera == null:
		return out
	var cam: Camera3D = game.camera
	var rect := get_viewport_rect()
	var center := rect.size * 0.5
	var pp: Vector3 = game.player_position()
	for c in get_tree().get_nodes_in_group(&"chests") + get_tree().get_nodes_in_group(&"exit_door"):
		var at: Vector3 = c.global_position + Vector3.UP * 0.5
		if cam.is_position_in_frustum(at) and rect.has_point(cam.unproject_position(at)):
			continue
		var d := Vector2(at.x - pp.x, at.z - pp.z)
		var dist_m := roundi(d.length())
		if d.length() < 0.01:
			continue
		d = d.normalized()
		var half := center - Vector2(MARGIN, MARGIN)
		var k := minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
		var p := center + d * k
		if absf(p.x - center.x) < 130.0 and p.y < 92.0:
			p.x = clampf(center.x + (132.0 if p.x >= center.x else -132.0), MARGIN, rect.size.x - MARGIN)
		if absf(p.x - center.x) < 310.0 and p.y > rect.size.y - 122.0:
			p.y = minf(p.y, rect.size.y - 122.0)
		var door: bool = c.is_in_group(&"exit_door")
		out.append([p, d, false if door else bool(c.big), dist_m, door])
	return out


func _draw() -> void:
	for a in arrows():
		var p: Vector2 = a[0]
		var d: Vector2 = a[1]
		var is_big: bool = a[2]
		var dist_m: int = a[3] if a.size() > 3 else 0
		var r := RAD_BIG if is_big else RAD_SMALL
		var door: bool = a[4] if a.size() > 4 else false
		var accent := TEAL if door else (GOLD if is_big else CORAL)
		p += d * sin(_t * 5.5) * 4.0

		var side := Vector2(-d.y, d.x)
		var tip := p + d * (r + (14.0 if is_big else 11.0))
		var b_half := 9.0 if is_big else 7.0
		var tri_pts := PackedVector2Array([tip, p + d * (r - 3.0) + side * b_half, p + d * (r - 3.0) - side * b_half])
		var tri_ink := PackedVector2Array([
			tip + d * 3.0,
			tri_pts[1] + side * 2.5 - d * 1.0,
			tri_pts[2] - side * 2.5 - d * 1.0,
		])
		draw_colored_polygon(tri_ink, INK)
		draw_colored_polygon(tri_pts, accent)

		draw_circle(p, r + 3.0, INK)
		draw_circle(p, r, accent)
		draw_circle(p, r - (3.5 if is_big else 2.8), CREAM)

		if door:
			var dw := r * 0.8
			var dh := r * 1.1
			var dr := Rect2(p - Vector2(dw * 0.5, dh * 0.5), Vector2(dw, dh))
			draw_rect(dr.grow(1.5), INK)
			draw_rect(dr, BROWN)
			draw_rect(dr.grow(-dw * 0.2), TEAL)
		else:
			var cw := r * 0.96
			var ch := r * 0.96
			var box_rect := Rect2(p - Vector2(cw * 0.5, ch * 0.45), Vector2(cw, ch))
			var body_col := BROWN if is_big else CORAL
			var ink_box := Rect2(box_rect.position - Vector2(1.5, 1.5), box_rect.size + Vector2(3.0, 3.0))
			draw_rect(ink_box, INK)
			if is_big:
				var dome := Rect2(box_rect.position + Vector2(1.5, -2.5), Vector2(cw - 3.0, ch * 0.42))
				draw_rect(Rect2(dome.position - Vector2(1.5, 1.5), dome.size + Vector2(3.0, 3.0)), INK)
				draw_rect(dome, body_col)
			draw_rect(box_rect, body_col)
			var seam_y := box_rect.position.y + ch * 0.36
			draw_line(Vector2(box_rect.position.x, seam_y), Vector2(box_rect.end.x, seam_y), INK if not is_big else GOLD, 2.2)
			var clasp_s := cw * 0.28
			draw_rect(Rect2(Vector2(p.x - clasp_s * 0.5, seam_y - clasp_s * 0.35), Vector2(clasp_s, clasp_s * 0.85)), GOLD)

		if dist_m > 0:
			var txt := "%dm" % dist_m
			var pill_pos := p + Vector2(0, r + 15.0)
			var pw := maxf(30.0, float(txt.length()) * 8.5 + 10.0)
			var pill_rect := Rect2(pill_pos - Vector2(pw * 0.5, 9.0), Vector2(pw, 17.0))
			draw_rect(Rect2(pill_rect.position - Vector2(1.5, 1.5), pill_rect.size + Vector2(3.0, 3.0)), INK)
			draw_rect(pill_rect, INK)
			var fsz := 12
			var t_sz := BOLD_FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
			var t_pos := Vector2(pill_pos.x - t_sz.x * 0.5, pill_pos.y + t_sz.y * 0.32)
			draw_string(BOLD_FONT, t_pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, GOLD if is_big else CREAM)
