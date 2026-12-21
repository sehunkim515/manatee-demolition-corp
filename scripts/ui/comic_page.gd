class_name ComicPage
extends Control

signal finished

const OPEN_GUARD := 0.5
const STEP_GAP := 0.25
const BEATS := 4
const POP := 0.16
const POP_FROM := 1.18
const SHAKE := 10.0
const SHAKE_TIME := 0.12
const STAMP_POP := 0.14
const STAMP_FROM := 1.9
const STAMP_SHAKE := 16.0
const STAMP_SHAKE_TIME := 0.15
const GUARD := 1.0
const FADE := 0.2

@export var page := "sea"
@export var mark_seen := true

var _t := 0.0
var _close_at := INF
var _closing := false
var _landed := [false, false, false, false]
var _start := [INF, INF, INF, INF]
var _shown := 0
var _last_step := -INF
var _root: Node2D
var _panels: Array[Node2D] = []
var _stamp: Sprite2D
var _hint: Label
var _prev_music := ""


static func build(page_id: String, full := true) -> Node2D:
	var root := Node2D.new()
	root.name = "ComicPage_" + page_id
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var paper := Polygon2D.new()
	paper.color = StoryCuts.PAPER
	paper.polygon = PackedVector2Array([Vector2.ZERO, Vector2(StoryCuts.PAGE_SIZE.x, 0), StoryCuts.PAGE_SIZE,
		Vector2(0, StoryCuts.PAGE_SIZE.y)])
	root.add_child(paper)
	for i in 3:
		var poly: Array = StoryCuts.POLYS[i]
		var c := Vector2.ZERO
		for p in poly:
			c += p
		c /= poly.size()
		var holder := Node2D.new()
		holder.name = "Panel%d" % (i + 1)
		holder.position = c
		holder.visible = full
		root.add_child(holder)
		var tex: Texture2D = load(StoryCuts.panel_path(page_id, i + 1))
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
		var box := hi - lo
		var ts := tex.get_size()
		var s := maxf(box.x / ts.x, box.y / ts.y)
		var origin := lo - (ts * s - box) * 0.5
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for p in poly:
			pts.append(p - c)
			uvs.append((p - origin) / s)
		var pic := Polygon2D.new()
		pic.texture = tex
		pic.polygon = pts
		pic.uv = uvs
		pic.antialiased = true
		holder.add_child(pic)
		var line := Line2D.new()
		line.points = pts
		line.closed = true
		line.width = StoryCuts.OUTLINE_W
		line.default_color = StoryCuts.OUTLINE
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.antialiased = true
		holder.add_child(line)
	var st := Sprite2D.new()
	st.name = "Stamp"
	st.texture = load(StoryCuts.STAMP)
	st.position = StoryCuts.STAMP_POS.get(page_id, StoryCuts.PAGE_SIZE * 0.5)
	st.visible = full
	root.add_child(st)
	return root


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = StoryCuts.PAPER
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	_root = build(page, false)
	add_child(_root)
	for i in 3:
		_panels.append(_root.get_node("Panel%d" % (i + 1)) as Node2D)
	_stamp = _root.get_node("Stamp") as Sprite2D

	_hint = Label.new()
	_hint.text = tr("COMIC_HINT")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", UiPalette.FONT_BODY)
	_hint.add_theme_color_override("font_color", UiPalette.PAPER)
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.add_theme_color_override("font_outline_color", UiPalette.INK)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -48
	_hint.offset_bottom = -40
	_hint.modulate.a = 0.0
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hint)

	resized.connect(_fit)
	_fit()
	if Audio.has_music("story_cutscene"):
		_prev_music = Audio.music_id
		Audio.play_music("story_cutscene")
	var rec := get_node_or_null("/root/Records")
	if mark_seen and rec and rec.has_method("mark_comic_seen"):
		rec.mark_comic_seen(page)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)
	_apply()


func _fit() -> void:
	var sz := size if size != Vector2.ZERO else get_viewport_rect().size
	var k := minf(sz.x / StoryCuts.PAGE_SIZE.x, sz.y / StoryCuts.PAGE_SIZE.y)
	_root.scale = Vector2.ONE * k
	_root.set_meta("base", (sz - StoryCuts.PAGE_SIZE * k) * 0.5)
	_root.position = _root.get_meta("base")


func _process(delta: float) -> void:
	if _closing:
		return
	_t += delta
	_apply()


static func _ease_out(u: float) -> float:
	return 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), 3.0)


func _apply() -> void:
	var shake := 0.0
	for i in 3:
		var t0: float = _start[i]
		var p := _panels[i]
		p.visible = _t >= t0
		if not p.visible:
			continue
		var u := (_t - t0) / POP
		p.scale = Vector2.ONE * (1.0 if u >= 1.0 else POP_FROM - (POP_FROM - 1.0) * _ease_out(u))
		var after := _t - t0 - POP
		if after >= 0.0:
			_land(i, "comic_thud")
			if after < SHAKE_TIME:
				shake = maxf(shake, SHAKE * (1.0 - after / SHAKE_TIME))
	var ts: float = _start[3]
	_stamp.visible = _t >= ts
	if _stamp.visible:
		var u := (_t - ts) / STAMP_POP
		_stamp.scale = Vector2.ONE * (STAMP_FROM - (STAMP_FROM - 1.0) * _ease_out(u))
		_stamp.modulate.a = clampf(u, 0.0, 1.0)
		var after := _t - ts - STAMP_POP
		if after >= 0.0:
			if not _landed[3]:
				_close_at = _t + GUARD
			_land(3, "comic_stamp")
			if after < STAMP_SHAKE_TIME:
				shake = maxf(shake, STAMP_SHAKE * (1.0 - after / STAMP_SHAKE_TIME))
	var off := Vector2(sin(_t * 90.0), cos(_t * 70.0)) * shake * _root.scale.x
	_root.position = (_root.get_meta("base", Vector2.ZERO) as Vector2) + off.round()
	if _t >= OPEN_GUARD and _hint.modulate.a == 0.0:
		create_tween().tween_property(_hint, "modulate:a", 0.85, 0.3)


func _land(i: int, sfx: String) -> void:
	if _landed[i]:
		return
	_landed[i] = true
	Audio.play_sfx(sfx)


func done() -> bool:
	return _landed[3]


func _input(e: InputEvent) -> void:
	var press := false
	if e is InputEventMouseButton:
		press = e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
	elif e is InputEventScreenTouch:
		press = e.pressed
	elif e is InputEventKey:
		press = e.pressed and not e.echo
	elif e is InputEventJoypadButton:
		press = e.pressed
	if not (e is InputEventMouseMotion):
		get_viewport().set_input_as_handled()
	if not press or _closing:
		return
	if _t < OPEN_GUARD:
		return
	if not done():
		if _t - _last_step >= STEP_GAP:
			step()
	elif _t >= _close_at:
		close()


func step() -> void:
	if _shown >= BEATS:
		return
	_start[_shown] = _t
	_shown += 1
	_last_step = _t
	_apply()


func show_landed(n: int) -> void:
	for i in mini(n, BEATS):
		_start[i] = _t - STAMP_POP - STAMP_SHAKE_TIME - 0.01
		_landed[i] = true
	_shown = maxi(_shown, mini(n, BEATS))
	if _shown >= BEATS:
		_close_at = _t + GUARD
	_apply()


func close() -> void:
	if _closing:
		return
	_closing = true
	var rec := get_node_or_null("/root/Records")
	if mark_seen:
		if rec and rec.has_method("mark_story_seen"):
			rec.mark_story_seen()
		AchievementToast.show_all(Achievements.check())
	if _prev_music != "":
		Audio.play_music(_prev_music)
	await StoryCuts.fade_out(self).finished
	finished.emit()
	queue_free()
