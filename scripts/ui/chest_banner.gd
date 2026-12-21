class_name ChestBanner
extends Control

const DURATION := 2.2
const REST_Y := 114.0
const GOLD := Color("ffc83d")
const CORAL := Color("f2615c")
const CREAM := Color("f4e9cd")
const BROWN := Color("7a441e")
const INK := Color("2b2118")

var title := ""
var big := false

var _ribbon: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var anchor := Control.new()
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.anchor_left = 0.5
	anchor.anchor_right = 0.5
	anchor.anchor_top = 0.0
	anchor.anchor_bottom = 0.0
	anchor.offset_top = REST_Y - 16.0
	add_child(anchor)

	_ribbon = PanelContainer.new()
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_ribbon.set_anchors_preset(PRESET_CENTER_TOP)
	var outer := StyleBoxFlat.new()
	outer.bg_color = INK
	outer.set_corner_radius_all(16)
	outer.set_content_margin_all(3)
	outer.shadow_color = Color(INK.r, INK.g, INK.b, 0.45)
	outer.shadow_size = 6
	outer.shadow_offset = Vector2(0, 3)
	_ribbon.add_theme_stylebox_override("panel", outer)
	anchor.add_child(_ribbon)

	var inner := PanelContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := StyleBoxFlat.new()
	face.bg_color = Color(CREAM.r, CREAM.g, CREAM.b, 0.97)
	face.border_color = GOLD
	face.set_border_width_all(3)
	face.set_corner_radius_all(13)
	face.content_margin_left = 18
	face.content_margin_right = 22
	face.content_margin_top = 7
	face.content_margin_bottom = 7
	inner.add_theme_stylebox_override("panel", face)
	_ribbon.add_child(inner)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	inner.add_child(row)

	var icon := _ChestIcon.new()
	icon.big = big
	icon.custom_minimum_size = Vector2(28, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = title if title != "" else tr("ANNOUNCE_SMALL_CHEST")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", INK)
	row.add_child(lbl)

	modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(anchor, "offset_top", REST_Y, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain()
	tw.tween_interval(DURATION - 0.70)
	tw.chain().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(anchor, "offset_top", REST_Y - 10.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)


class _ChestIcon extends Control:
	var big := false

	func _draw() -> void:
		var c := size * 0.5
		var cw := 20.0 if big else 18.0
		var ch := 16.0 if big else 14.0
		var box := Rect2(c - Vector2(cw * 0.5, ch * 0.42), Vector2(cw, ch))
		var body_col := BROWN if big else CORAL
		draw_rect(Rect2(box.position - Vector2(2.0, 2.0), box.size + Vector2(4.0, 4.0)), INK)
		if big:
			var dome := Rect2(box.position + Vector2(2.0, -3.0), Vector2(cw - 4.0, ch * 0.35))
			draw_rect(Rect2(dome.position - Vector2(2.0, 2.0), dome.size + Vector2(4.0, 4.0)), INK)
			draw_rect(dome, body_col)
		draw_rect(box, body_col)
		var seam_y := box.position.y + ch * 0.36
		draw_line(Vector2(box.position.x, seam_y), Vector2(box.end.x, seam_y), GOLD if big else INK, 2.0)
		var clasp := 5.0
		draw_rect(Rect2(Vector2(c.x - clasp * 0.5, seam_y - clasp * 0.35), Vector2(clasp, clasp * 0.85)), GOLD)
