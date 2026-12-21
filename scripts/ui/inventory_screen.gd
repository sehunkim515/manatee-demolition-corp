extends Control

const P := preload("res://scripts/ui/ui_palette.gd")
const THEME := preload("res://assets/ui/theme.tres")
const CS := preload("res://scripts/ui/craft_screen.gd")
const ICON_PATH := "res://assets/ui/icons/%s.png"

var game: Node
var _open := false
var _box: Control
var _pivot: Node3D
var _body_mat: ShaderMaterial
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = THEME
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	if not InputMap.has_action("inventory"):
		InputMap.add_action("inventory")
		for k in [KEY_TAB, KEY_I]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event("inventory", e)


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _open:
		if event.is_action_pressed("inventory") or event.is_action_pressed("pause") \
				or event.is_action_pressed("ui_cancel"):
			close()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") and can_open():
		open()
		get_viewport().set_input_as_handled()


func can_open() -> bool:
	return game != null and not game.over and game.craft_ui == null and game.levelup_ui == null \
		and not get_tree().paused


func is_open() -> bool:
	return _open


func open() -> void:
	if _open:
		return
	_open = true
	get_tree().paused = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	visible = true
	UiUtil.pop_open(_box)
	UiUtil.play("open", self)


func close() -> void:
	if not _open:
		return
	_open = false
	UiUtil.play("close", self)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in get_children():
		c.queue_free()
	_pivot = null
	_body_mat = null
	get_tree().paused = false


func _process(delta: float) -> void:
	if not _open or _pivot == null:
		return
	_t += delta
	_pivot.rotation.y += delta * 0.5
	_pivot.position.y = sin(_t * 1.6) * 0.06
	if _body_mat:
		_body_mat.set_shader_parameter("wave_phase", _t * TAU / 2.2)
		_body_mat.set_shader_parameter("wave_strength", 0.07)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = P.DIM
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", P.U * 2)
	center.add_child(row)
	_box = row
	row.resized.connect(func(): row.pivot_offset = row.size * 0.5)

	var left := CS._panel("page", 32, Vector4(20, 20, 20, 20))
	row.add_child(left)
	left.add_child(_manatee_view(Vector2i(380, 420)))

	var right := CS._panel("page", 32, Vector4(28, 22, 28, 22))
	right.custom_minimum_size = Vector2(460, 0)
	row.add_child(right)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", P.U)
	right.add_child(v)

	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", P.U * 3)
	stats.add_theme_constant_override("v_separation", 2)
	v.add_child(stats)
	_stat(stats, "INV_SCORE", str(_score()))
	_stat(stats, "INV_KILLS", str(game.kills))
	_stat(stats, "INV_TIME", _clock(maxf(game.time - game.start_time, 0.0)))
	_stat(stats, "INV_LV", "%d   %d / %d" % [game.level, game.xp, game.pearl_goal])

	var w = game.weapons
	var weapons := []
	if w:
		weapons.append([ItemCatalog.ITEMS.pistols.icon, int(w.levels.get("pistols", 1))])
		for f in w.floats:
			if f:
				weapons.append([ItemCatalog.ITEMS[f.id].icon, f.level])
	_section(v, "INV_WEAPONS", weapons, true)
	var charms := []
	if w:
		for f in w.charms:
			if f:
				charms.append([ItemCatalog.ITEMS[f.id].icon, f.level])
	_section(v, "INV_CHARMS", charms, true)
	var bag := []
	if game.crafting:
		for id in game.crafting.bag:
			var n := int(game.crafting.bag[id])
			if n > 0:
				bag.append([Crafting.icon_of(id), n])
	_section(v, "INV_BAG", bag, false)
	var note := Button.new()
	note.name = "NotebookButton"
	note.text = "INV_NOTEBOOK"
	note.custom_minimum_size = Vector2(0, P.U * 6)
	note.pressed.connect(open_notebook)
	v.add_child(note)


func open_notebook() -> void:
	if not _open or game == null:
		return
	close()
	game.open_crafting([], [], true)


func _stat(grid: GridContainer, name: String, value: String) -> void:
	grid.add_child(CS._label(name, P.FONT_MIN, P.DISABLED))
	grid.add_child(CS._label(value, P.FONT_TITLE))


func _section(parent: Control, title: String, items: Array, show_dots: bool) -> void:
	parent.add_child(CS._label(title, P.FONT_MIN, P.DISABLED))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	parent.add_child(flow)
	if items.is_empty():
		flow.add_child(CS._label("-", P.FONT_BODY, P.DISABLED))
		return
	for it in items:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		flow.add_child(cell)
		var slot := CS._panel("slot", 16, Vector4(4, 4, 4, 4))
		slot.custom_minimum_size = Vector2(56, 56)
		cell.add_child(slot)
		var icon: String = it[0] if ResourceLoader.exists(ICON_PATH % it[0]) else "pipe_pistol"
		slot.add_child(CS._icon(icon, 48))
		if show_dots:
			var dots := LevelPips.make(it[1], ItemCatalog.MAX_LEVEL, 11)
			dots.alignment = BoxContainer.ALIGNMENT_CENTER
			cell.add_child(dots)
		else:
			var n := CS._label(str(it[1]), P.FONT_MIN, P.PAPER)
			var sb := StyleBoxFlat.new()
			sb.bg_color = P.INK
			sb.set_corner_radius_all(12)
			sb.content_margin_left = 7
			sb.content_margin_right = 7
			n.add_theme_stylebox_override("normal", sb)
			n.size_flags_horizontal = SIZE_SHRINK_END
			n.size_flags_vertical = SIZE_SHRINK_END
			slot.add_child(n)


func _manatee_view(px: Vector2i) -> Control:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.custom_minimum_size = px
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_2X
	box.add_child(vp)
	var we := WorldEnvironment.new()
	var src := game.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sea_col := Color(0.10, 0.36, 0.52)
	we.environment = src.environment.duplicate() if (src and src.environment) else Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = sea_col
	we.environment.fog_enabled = true
	we.environment.fog_mode = Environment.FOG_MODE_DEPTH
	we.environment.fog_light_color = sea_col
	we.environment.fog_depth_begin = 5.5
	we.environment.fog_depth_end = 15.0
	we.environment.fog_sky_affect = 1.0
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 30, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(20, -145, 0)
	rim.light_color = Color(0.62, 0.92, 1.0)
	rim.light_energy = 0.45
	vp.add_child(rim)
	var floor_src := game.get_node_or_null("Floor") as MeshInstance3D
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_mesh.mesh = plane
	if floor_src:
		floor_mesh.material_override = floor_src.get_active_material(0)
	vp.add_child(floor_mesh)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0, 2.35, 5.2)
	cam.rotation_degrees = Vector3(-14.5, 0, 0)
	vp.add_child(cam)
	_pivot = Node3D.new()
	vp.add_child(_pivot)
	var holder := Node3D.new()
	holder.position = Vector3(0, 1.0, 0)
	_pivot.add_child(holder)
	var visual := game.player.get_node_or_null("Visual") as Node3D
	if visual:
		var copy := visual.duplicate() as Node3D
		_strip_scripts(copy)
		copy.transform = Transform3D.IDENTITY
		copy.rotation_degrees.y = 180.0
		holder.add_child(copy)
		var body := copy.find_child("Manatee", true, false) as MeshInstance3D
		if body and body.material_override is ShaderMaterial:
			_body_mat = body.material_override.duplicate()
			body.material_override = _body_mat
	_pivot.rotation.y = deg_to_rad(28.0)
	return box


func _strip_scripts(n: Node) -> void:
	for c in n.get_children():
		_strip_scripts(c)
	if n.get_script() != null:
		n.set_script(null)
		n.set_process(false)
		n.set_physics_process(false)


func _score() -> int:
	var left := RunScore.count_bag(game.crafting.bag) if game.crafting else 0
	return RunScore.compute(maxf(game.time - game.start_time, 0.0), game.kills, game.boss_kills,
		game.pearls, left, false).total


static func _clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
