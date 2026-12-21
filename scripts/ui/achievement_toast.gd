class_name AchievementToast

const P := preload("res://scripts/ui/ui_palette.gd")
const LAYER_NAME := "AchievementToasts"
const STAY := 3.2
const WIDTH := 330.0
const TAPE_X := -4.0
const TAPE_Y := 2.0


static func show_all(list: Array) -> void:
	for a in list:
		show(a)


static func _box() -> VBoxContainer:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var layer := tree.root.get_node_or_null(LAYER_NAME) as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = LAYER_NAME
		layer.layer = 90
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child(layer)
		var v := VBoxContainer.new()
		v.name = "Box"
		v.position = Vector2(P.U * 2, P.U * 2 + 64)
		v.add_theme_constant_override("separation", P.U)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(v)
	return layer.get_node("Box") as VBoxContainer


static func show(a: Dictionary) -> void:
	var box := _box()
	if box == null:
		return
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(WIDTH, 92)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(slot)
	var card := PaperSheet.new(PaperSheet.Look.PLAIN, Paper.WHITE_PAPER, 300 + box.get_child_count())
	card.set_pad(14, 14, 16, 12)
	card.tilt = -1.2
	card.under_offset = Vector2(4, 5)
	card.size = Vector2(WIDTH, 0)
	card.custom_minimum_size = Vector2(WIDTH, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", P.U + 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var ic := TextureRect.new()
	ic.texture = UiIcon.tex(str(a.get("icon", "")))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(56, 56)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	var head_text := String(TranslationServer.translate("ACH_TOAST_HEAD"))
	var head_w := Paper.FONT_B.get_string_size(head_text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT_MIN).x + 22
	var head := PaperLabel.new(head_text, Vector2(head_w, 26), P.GAIN)
	head.font_px = P.FONT_MIN
	head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(head)
	var name_l := Paper.label(str(a.get("name", "")), P.FONT_BODY + 2, Paper.INK, true)
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.custom_minimum_size.x = WIDTH - 110
	v.add_child(name_l)
	var reward := ""
	if int(a.get("seaweed", 0)) > 0:
		reward = String(TranslationServer.translate("ACH_TOAST_SEAWEED")) % int(a.seaweed)
	if str(a.get("costume", "")) != "":
		reward += ("  " if reward != "" else "") + String(TranslationServer.translate("ACH_TOAST_COSTUME"))
	if reward != "":
		v.add_child(Paper.label(reward, P.FONT_MIN, Paper.BLUE_INK, true))
	var tape := PaperTape.new(PaperTape.Kind.MASKING, Vector2(70, 22), -40.0)
	slot.add_child(tape)
	tape.position = Vector2(TAPE_X - WIDTH - 40, TAPE_Y)
	if Engine.get_main_loop() and (Engine.get_main_loop() as SceneTree).root.has_node("Audio"):
		Audio.play_sfx("ui_toast")
	card.position.x = -WIDTH - 40
	var tw := slot.create_tween()
	tw.parallel().tween_property(tape, "position:x", TAPE_X, 0.28).from(TAPE_X - WIDTH - 40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(card, "position:x", 0.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(STAY)
	tw.tween_property(tape, "position:x", TAPE_X - WIDTH - 40, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(card, "position:x", -WIDTH - 40, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(slot.queue_free)
