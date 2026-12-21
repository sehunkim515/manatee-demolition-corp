class_name WorkshopGuide
extends Node

var ws: Node
var hints: HintLayer
var toolbox_only := false
var _state := ""
var _dimmed: Array = []


static func attach(workshop: Node) -> WorkshopGuide:
	var rec := workshop.get_node_or_null("/root/Records")
	if rec == null:
		return null
	var first: bool = rec.flag("tutorial_done") and not rec.flag("workshop_tutorial_done")
	var toolbox: bool = rec.flag("workshop_tutorial_done") and not rec.flag("toolbox_hint_done") \
		and rec.stage_stars("1-1") > 0
	if not first and not toolbox:
		return null
	var g := WorkshopGuide.new()
	g.ws = workshop
	g.toolbox_only = toolbox
	workshop.add_child(g)
	return g


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hints = HintLayer.new()
	add_child(hints)


func _process(_delta: float) -> void:
	var rec := get_node("/root/Records")
	var buttons: Dictionary = ws.get("_buttons")
	var open: bool = ws.get("_open")
	var want := ""
	if toolbox_only:
		want = "toolbox" if not open else "toolbox_done"
	elif not open:
		want = "door"
	elif not (ws.get("_modes").get("_mode_cards") as Array).is_empty() and is_instance_valid(ws.get("_modes").get("_mode_go_btn")) \
			and (ws.get("_modes").get("_mode_go_btn") as Control).is_visible_in_tree():
		want = "mode"
	else:
		want = "close"
	if want == _state:
		return
	var was := _state
	_state = want
	hints.clear()
	_dim([])
	match want:
		"close":
			hints.finger(func(): return _panel_button("CLOSE"))
		"door":
			hints.sparkle(buttons.get(&"door"))
			hints.finger(buttons.get(&"door"))
			hints.keycap(&"pick_5", buttons.get(&"door"), "right")
			_dim(buttons.values().filter(func(b): return b != buttons.get(&"door")))
		"mode":
			var cards: Array = ws.get("_modes").get("_mode_cards")
			hints.finger(cards[0])
			rec.set_flag("workshop_tutorial_done")
		"toolbox":
			hints.sparkle(buttons.get(&"toolbox"))
		"toolbox_done":
			rec.set_flag("toolbox_hint_done")
			queue_free()
	if was == "mode" and want != "mode":
		queue_free()


func _exit_tree() -> void:
	_dim([])


func _dim(list: Array) -> void:
	for b in _dimmed:
		if is_instance_valid(b):
			b.modulate = Color.WHITE
	_dimmed = list
	for b in _dimmed:
		b.modulate = Color(0.6, 0.6, 0.6)


func _panel_button(text: String) -> Variant:
	for b in (ws.get("_panel_layer") as Node).find_children("*", "Button", true, false):
		if (b as Button).text == text and (b as Button).is_visible_in_tree():
			return b
	return null
