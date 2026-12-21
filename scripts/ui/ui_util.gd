class_name UiUtil


static func juice_buttons(buttons: Array, focus_scale := 1.04, tilt_deg := 0.35) -> void:
	var idx := 0
	for b in buttons:
		var btn := b as Button
		if btn == null or btn.has_meta(&"_juiced"):
			continue
		btn.set_meta(&"_juiced", true)
		var tilt := tilt_deg if (idx % 2 == 0) else -tilt_deg
		idx += 1
		btn.resized.connect(func(): btn.pivot_offset = btn.size * 0.5)
		btn.pivot_offset = btn.size * 0.5
		btn.mouse_entered.connect(func():
			if btn.disabled:
				return
			if btn.focus_mode != Control.FOCUS_NONE:
				btn.grab_focus()
			_to_juice(btn, focus_scale, tilt, 0.13, true))
		btn.mouse_exited.connect(func():
			_to_juice(btn, 1.0, 0.0, 0.11, false))
		btn.focus_entered.connect(func():
			if not btn.disabled:
				_to_juice(btn, focus_scale, tilt, 0.13, true))
		btn.focus_exited.connect(func():
			_to_juice(btn, 1.0, 0.0, 0.11, false))
		btn.button_down.connect(func():
			if not btn.disabled:
				_to_juice(btn, 0.94, 0.0, 0.05, false))
		btn.button_up.connect(func():
			var hot := btn.is_hovered() or btn.has_focus()
			_to_juice(btn, focus_scale if hot else 1.0, tilt if hot else 0.0, 0.14, true))


static func title_rule(label: Label) -> void:
	var sb := StyleBoxFlat.new()
	sb.content_margin_bottom = 8.0
	sb.bg_color = Color(0.95686275, 0.9137255, 0.8039216, 1)
	sb.border_width_bottom = 2
	sb.border_color = Color(0.8509804, 0.7490196, 0.6392157, 1)
	sb.expand_margin_left = 17.0
	sb.expand_margin_right = 17.0
	label.add_theme_stylebox_override("normal", sb)


static func link_vertical(buttons: Array) -> void:
	var n := buttons.size()
	for i in n:
		var b := buttons[i] as Control
		b.focus_neighbor_top = b.get_path_to(buttons[(i - 1 + n) % n])
		b.focus_neighbor_bottom = b.get_path_to(buttons[(i + 1) % n])
		b.focus_previous = b.focus_neighbor_top
		b.focus_next = b.focus_neighbor_bottom


static func pop_open(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * 0.85
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.1)


static func play(sound: String, from: Node) -> void:
	var audio := from.get_node_or_null("/root/Audio") if from.is_inside_tree() else null
	if audio:
		audio.play_sfx(audio.UI_SOUNDS.get(sound, "ui_" + sound))


static func _to_juice(c: Control, s: float, deg: float, time: float, spring := false) -> void:
	if not c.is_inside_tree():
		return
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween().set_parallel()
	if spring:
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2(s, s), time)
	tw.tween_property(c, "rotation_degrees", deg, time)


static func _to(c: Control, s: float, time: float, spring := false) -> void:
	_to_juice(c, s, 0.0, time, spring)
