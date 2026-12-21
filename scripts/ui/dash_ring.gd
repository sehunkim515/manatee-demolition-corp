class_name DashRing
extends Control

const BAR_W := 90.0
const BAR_H := 8.0
const INK := Color("2b2118")
const TRACK := Color(0.11, 0.13, 0.17, 0.84)
const FILL_LOW := Color(0.24, 0.72, 0.84, 0.94)
const FILL_CHARGING := Color(0.42, 0.94, 0.98, 0.96)
const READY_COLOR := Color(0.48, 0.98, 0.92, 0.98)
const GOLD_GLOW := Color(1.00, 0.84, 0.32, 1.0)
const FLASH_TIME := 0.45

var game: Node
var _was_ready := true
var _flash := 0.0
var _t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if game == null or game.player == null:
		return
	_t += delta
	var ready: bool = game.player.dash_left <= 0.0
	if ready and not _was_ready:
		_flash = FLASH_TIME
	_was_ready = ready
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if game == null or game.player == null or not game.player.alive or game.camera == null:
		return
	var bar_pos: Vector2
	if game.hud and game.hud.get("_hp_bar"):
		var hp: ProgressBar = game.hud.get("_hp_bar")
		bar_pos = Vector2(hp.position.x + (hp.size.x - BAR_W) * 0.5, hp.position.y + hp.size.y + 4.0)
	else:
		var under: Vector2 = game.camera.unproject_position(game.player.global_position + Vector3(0.0, -0.4, 1.0))
		bar_pos = under + Vector2(-BAR_W * 0.5, 22.0)

	var ratio := clampf(game.player.dash_ready_ratio(), 0.0, 1.0)
	var ready := ratio >= 1.0
	var rect := Rect2(bar_pos, Vector2(BAR_W, BAR_H))

	if ready:
		var breathe := 0.45 + 0.55 * sin(_t * 4.2)
		var glow_a := 0.28 + 0.22 * breathe
		var halo := StyleBoxFlat.new()
		halo.bg_color = Color(0, 0, 0, 0)
		halo.border_color = Color(GOLD_GLOW, glow_a)
		halo.set_border_width_all(3)
		halo.set_corner_radius_all(6)
		draw_style_box(halo, rect.grow(2.5))
	if _flash > 0.0:
		var fk := 1.0 - _flash / FLASH_TIME
		var pop := StyleBoxFlat.new()
		pop.bg_color = Color(0, 0, 0, 0)
		pop.border_color = Color(0.85, 1.0, 0.96, (1.0 - fk) * 0.95)
		pop.set_border_width_all(2)
		pop.set_corner_radius_all(7)
		draw_style_box(pop, rect.grow(lerpf(1.0, 9.0, fk)))

	var bg_box := StyleBoxFlat.new()
	bg_box.bg_color = TRACK
	bg_box.border_color = INK
	bg_box.set_border_width_all(2)
	bg_box.set_corner_radius_all(4)
	draw_style_box(bg_box, rect)

	var inner_w := (BAR_W - 4.0) * ratio
	if inner_w > 1.5:
		var fill_r := Rect2(bar_pos + Vector2(2.0, 2.0), Vector2(inner_w, BAR_H - 4.0))
		var col := READY_COLOR if ready else FILL_LOW.lerp(FILL_CHARGING, ratio)
		var fst := StyleBoxFlat.new()
		fst.bg_color = col
		fst.set_corner_radius_all(3)
		draw_style_box(fst, fill_r)

		if ready:
			var sheen_u := fposmod(_t * 0.72, 1.45) - 0.22
			if sheen_u >= 0.0 and sheen_u <= 1.0:
				var sx := fill_r.position.x + sheen_u * (fill_r.size.x - 10.0)
				var s_rect := Rect2(Vector2(sx, fill_r.position.y), Vector2(minf(12.0, fill_r.end.x - sx), fill_r.size.y))
				draw_rect(s_rect, Color(1.0, 0.98, 0.85, 0.72), true)
		else:
			var tip_x := fill_r.end.x
			draw_rect(Rect2(Vector2(tip_x - 2.0, fill_r.position.y), Vector2(2.0, fill_r.size.y)), Color(0.95, 1.0, 1.0, 0.95), true)

	var moves: Node = game.melee.get("moves") if game.get("melee") != null else null
	if moves != null:
		var combo: int = moves.combo_progress()
		var hb: bool = moves.headbutt_ready()
		if combo > 0 or hb:
			var py := bar_pos.y + BAR_H + 4.0
			var total_w := 34.0
			var px := bar_pos.x + (BAR_W - total_w) * 0.5
			for i in 3:
				var pw := 12.0 if i == 2 else 8.0
				var col := Color(1.0, 0.42, 0.34, 0.96) if (hb or (combo == 3 and i == 2)) else (Color(1.0, 0.86, 0.34, 0.96) if combo >= i + 1 else Color(0.18, 0.18, 0.22, 0.65))
				draw_rect(Rect2(Vector2(px - 1.0, py - 1.0), Vector2(pw + 2.0, 6.0)), INK, true)
				draw_rect(Rect2(Vector2(px, py), Vector2(pw, 4.0)), col, true)
				px += pw + 3.0
