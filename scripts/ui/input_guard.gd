class_name InputGuard
extends Node

const TIME := 0.5
const MOVE := [&"move_left", &"move_right", &"move_up", &"move_down"]

var _until := 0.0
var _held := {}
var _owner_ref: WeakRef


static func attach(owner: Node, time := TIME) -> InputGuard:
	var g := InputGuard.new()
	g.name = "InputGuard"
	g.process_mode = Node.PROCESS_MODE_ALWAYS
	g._until = _now() + time
	g._owner_ref = weakref(owner)
	for b in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		if Input.is_mouse_button_pressed(b):
			g._held["m%d" % b] = true
	var tree := owner.get_tree() if owner.is_inside_tree() else Engine.get_main_loop() as SceneTree
	tree.root.add_child.call_deferred(g)
	return g


static func fade_in(items: Array, time := TIME) -> void:
	var n := items.size()
	if n == 0:
		return
	var each := time * 0.6
	var gap := (time - each) / maxf(n - 1, 1)
	for i in n:
		var c := items[i] as CanvasItem
		if c == null:
			continue
		c.modulate.a = 0.0
		var tw := c.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(gap * i)
		tw.tween_property(c, "modulate:a", 1.0, each).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func active(tree: SceneTree) -> bool:
	for c in tree.root.get_children():
		if c is InputGuard and (c as InputGuard).guarding():
			return true
	return false


func guarding() -> bool:
	return _now() < _until


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _input(e: InputEvent) -> void:
	var key := ""
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			if guarding():
				get_viewport().set_input_as_handled()
			return
		key = "m%d" % e.button_index
	elif e is InputEventScreenTouch:
		key = "t%d" % e.index
	elif e is InputEventKey or e is InputEventJoypadButton:
		if guarding() and e.is_pressed() and not _is_move(e):
			get_viewport().set_input_as_handled()
		return
	else:
		return
	if e.is_pressed():
		if guarding():
			_held[key] = true
			get_viewport().set_input_as_handled()
		else:
			_held.erase(key)
	elif _held.has(key):
		_held.erase(key)
		get_viewport().set_input_as_handled()


static func _is_move(e: InputEvent) -> bool:
	for a in MOVE:
		if InputMap.has_action(a) and e.is_action(a):
			return true
	return false


func _process(_d: float) -> void:
	var o: Object = _owner_ref.get_ref() if _owner_ref else null
	if o == null or not (o as Node).is_inside_tree():
		queue_free()
		return
	if not guarding() and _held.is_empty():
		queue_free()
