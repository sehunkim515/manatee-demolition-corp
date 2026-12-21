class_name Rescue
extends CanvasLayer

const TUBE := preload("res://assets/models/items/swim_tube.glb")
const HP_FRAC := [0.0, 0.2, 0.3, 0.5, 0.5]
const RADIUS := [0.0, 8.0, 12.0, 12.0, 12.0]
const DMG_FRAC := [0.0, 0.1, 0.1, 0.25, 0.25]
const BOSS_FRAC := 0.04
const BOSS_FLOOR := 0.05
const PUSH := 40.0
const INVULN := 2.0

static var level_override := -1
static var auto := ""

var game: Node
var used := 0
var _panel: Control
var _on_give_up: Callable


static func level() -> int:
	return level_override if level_override >= 0 else Shop.level("rescue")


static func uses_for(lv: int) -> int:
	return 0 if lv <= 0 else (2 if lv >= 4 else 1)


func can_offer() -> bool:
	var chal_ok: bool = game.challenge > 0 and not Challenge.has(game.challenge, "no_rescue")
	return (game.stage != null or chal_ok) and game.tutorial == null and not game.no_rewards 		and used < uses_for(level())


func offer(give_up: Callable) -> void:
	print("RESCUE offer lv=%d used=%d" % [level(), used])
	_on_give_up = give_up
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	game.get_tree().paused = true
	_build()
	InputGuard.attach(self)
	if auto != "":
		get_tree().create_timer(1.0, true, false, true).timeout.connect(_rescue if auto == "press" else _give_up)


const BTN := preload("res://assets/ui/textures/btn.png")
const BTN_PRESSED := preload("res://assets/ui/textures/btn_pressed.png")


func _tex_box(tex: Texture2D, tint: Color, m := 14.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.modulate_color = tint
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	return sb


func _build() -> void:
	if _panel:
		_panel.queue_free()
	_panel = VBoxContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -UiPalette.U * 14
	_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_theme_constant_override("separation", UiPalette.U * 2)
	add_child(_panel)
	var b := Button.new()
	b.text = tr("RESCUE_BUTTON")
	b.custom_minimum_size = Vector2(UiPalette.U * 40, UiPalette.U * 11)
	b.add_theme_font_size_override("font_size", UiPalette.FONT_BIG)
	b.focus_mode = Control.FOCUS_ALL
	var red := UiPalette.RED
	for st in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(st, _tex_box(BTN, red if st == "normal" else red.lightened(0.08)))
	b.add_theme_stylebox_override("pressed", _tex_box(BTN_PRESSED, UiPalette.RED_DARK))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_outline_color", UiPalette.INK)
	b.add_theme_constant_override("outline_size", 8)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_rescue)
	_panel.add_child(b)
	var left := uses_for(level()) - used
	if left > 1:
		var n := Label.new()
		n.text = tr("RESCUE_LEFT") % left
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.theme_type_variation = &"HudLabel"
		_panel.add_child(n)
	var g := Button.new()
	g.text = tr("RESCUE_GIVE_UP")
	g.custom_minimum_size = Vector2(UiPalette.U * 18, UiPalette.U * 6)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.pressed.connect(_give_up)
	_panel.add_child(g)
	b.grab_focus()
	b.pivot_offset = b.custom_minimum_size / 2.0
	var tw := b.create_tween().set_loops()
	tw.tween_property(b, "scale", Vector2.ONE * 1.06, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)


func _close() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null
	game.get_tree().paused = false
	if game.has_method("_open_levelup"):
		game.call_deferred("_open_levelup")


func _give_up() -> void:
	if _panel == null:
		return
	_close()
	_on_give_up.call()


func _rescue() -> void:
	if _panel == null:
		return
	_close()
	used += 1
	var lv := maxi(level(), 1)
	var p: Node3D = game.player
	p.revive(HP_FRAC[lv], INVULN + 0.8)
	Audio.play_sfx("rescue_tube_drop")
	var tube: Node3D = TUBE.instantiate()
	tube.scale = Vector3.ONE * 2.2
	game.add_child(tube)
	var at := p.global_position
	tube.global_position = at + Vector3(0, 14, 0)
	var tw := tube.create_tween()
	tw.tween_property(tube, "global_position", at + Vector3(0, 0.4, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_land.bind(at, lv))
	tw.tween_property(tube, "global_position:y", at.y + 1.4, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(tube, "global_position:y", at.y + 0.4, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.2)
	tw.tween_property(tube, "scale", Vector3.ZERO, 0.3)
	tw.tween_callback(tube.queue_free)


func _land(at: Vector3, lv: int) -> void:
	game.camera.shake(0.9)
	game.camera.zoom_punch(6.0)
	Audio.play_sfx("rescue_tube_land", at)
	var r: float = RADIUS[lv]
	for e in game._enemies.get_children():
		if not e.has_method("take_damage") or e.dead:
			continue
		var d: Vector3 = e.global_position - at
		d.y = 0.0
		if d.length() > r:
			continue
		var dir := d.normalized() if d.length() > 0.05 else Vector3(1, 0, 0)
		var t = e.type
		var big: bool = t.mid_boss or t.boss_script != null or t.behavior == EnemyType.Behavior.BOSS or t.behavior == EnemyType.Behavior.OCTOPUS
		var dmg: float
		if big:
			dmg = minf(e.max_hp * BOSS_FRAC, maxf(e.hp - e.max_hp * BOSS_FLOOR, 0.0))
		else:
			dmg = e.max_hp * DMG_FRAC[lv]
		var falloff := 1.0 - 0.5 * clampf(d.length() / r, 0.0, 1.0)
		e.take_damage(dmg, dir, PUSH * falloff)
