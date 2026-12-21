class_name PlanetCompass
extends Control

const MARGIN := 44.0
const RAD := 17.0
const TEAL := Color("2ec4b6")
const CREAM := Color("f4e9cd")
const PEARL := Color("fbf3f6")
const PEARL_SHADE := Color("d9c7d6")
const INK := Color("2b2118")

var game: Node
var director: Node
var _t := 0.0


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func arrow() -> Array:
	if game == null or game.camera == null or director == null or not is_instance_valid(director):
		return []
	var cam: Camera3D = game.camera
	var rect := get_viewport_rect()
	var pp: Vector3 = game.player_position()
	var best: Node3D = null
	var best_d := INF
	for p in director.planets:
		if not is_instance_valid(p) or p.popped:
			continue
		var at: Vector3 = p.global_position
		if _on_screen(cam, rect, at, float(p.radius)):
			return []
		var d := Vector2(at.x - pp.x, at.z - pp.z).length()
		if d < best_d:
			best_d = d
			best = p
	if best == null:
		return []
	var dir := Vector2(best.global_position.x - pp.x, best.global_position.z - pp.z)
	if dir.length() < 0.01:
		return []
	dir = dir.normalized()
	var center := rect.size * 0.5
	var half := center - Vector2(MARGIN, MARGIN)
	var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	var p2 := center + dir * k
	if absf(p2.x - center.x) < 130.0 and p2.y < 92.0:
		p2.x = clampf(center.x + (132.0 if p2.x >= center.x else -132.0), MARGIN, rect.size.x - MARGIN)
	if absf(p2.x - center.x) < 310.0 and p2.y > rect.size.y - 104.0:
		p2.y = rect.size.y - 104.0
	return [p2, dir]


static func _on_screen(cam: Camera3D, rect: Rect2, at: Vector3, r: float) -> bool:
	for off in [Vector3.ZERO, Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
		var q: Vector3 = at + off + Vector3.UP * 0.5
		if cam.is_position_in_frustum(q) and rect.has_point(cam.unproject_position(q)):
			return true
	return false


func _draw() -> void:
	var a := arrow()
	if a.is_empty():
		return
	var d: Vector2 = a[1]
	var p: Vector2 = a[0] + d * sin(_t * 5.5) * 4.0
	var side := Vector2(-d.y, d.x)
	var tip := p + d * (RAD + 12.0)
	var tri := PackedVector2Array([tip, p + d * (RAD - 3.0) + side * 8.0, p + d * (RAD - 3.0) - side * 8.0])
	draw_colored_polygon(PackedVector2Array([tip + d * 3.0, tri[1] + side * 2.5 - d, tri[2] - side * 2.5 - d]), INK)
	draw_colored_polygon(tri, TEAL)
	draw_circle(p, RAD + 3.0, INK)
	draw_circle(p, RAD, TEAL)
	draw_circle(p, RAD - 2.8, CREAM)
	draw_circle(p, RAD * 0.52 + 1.5, INK)
	draw_circle(p, RAD * 0.52, PEARL)
	draw_circle(p + Vector2(2.0, 2.5), RAD * 0.3, PEARL_SHADE)
	draw_circle(p - Vector2(2.5, 2.5), RAD * 0.14, Color.WHITE)
