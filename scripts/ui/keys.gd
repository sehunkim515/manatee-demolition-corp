extends Node

var path := "user://settings.cfg"
const SECTION := "keys"
const LIST := [
	[&"move_up", "KEY_MOVE_UP", [KEY_W, KEY_UP]],
	[&"move_down", "KEY_MOVE_DOWN", [KEY_S, KEY_DOWN]],
	[&"move_left", "KEY_MOVE_LEFT", [KEY_A, KEY_LEFT]],
	[&"move_right", "KEY_MOVE_RIGHT", [KEY_D, KEY_RIGHT]],
	[&"dash", "KEY_DASH", [KEY_SHIFT]],
	[&"smack", "KEY_SMACK", [KEY_SPACE]],
	[&"inventory", "KEY_INVENTORY", [KEY_TAB, KEY_I]],
	[&"pause", "KEY_PAUSE", [KEY_ESCAPE]],
	[&"reroll", "KEY_REROLL", [KEY_R]],
	[&"pick_1", "KEY_PICK_1", [KEY_1, KEY_KP_1]],
	[&"pick_2", "KEY_PICK_2", [KEY_2, KEY_KP_2]],
	[&"pick_3", "KEY_PICK_3", [KEY_3, KEY_KP_3]],
	[&"pick_4", "KEY_PICK_4", [KEY_4, KEY_KP_4]],
	[&"pick_5", "KEY_PICK_5", [KEY_5, KEY_KP_5]],
	[&"pick_6", "KEY_PICK_6", [KEY_6, KEY_KP_6]],
	[&"pick_7", "KEY_PICK_7", [KEY_7, KEY_KP_7]],
	[&"pick_8", "KEY_PICK_8", [KEY_8, KEY_KP_8]],
	[&"pick_9", "KEY_PICK_9", [KEY_9, KEY_KP_9]],
]
const MOUSE := {&"dash": MOUSE_BUTTON_RIGHT, &"smack": MOUSE_BUTTON_LEFT}
const SLOTS := 2

signal changed

var _sets: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	cfg.load(path)
	for row in LIST:
		var keys: Array = row[2]
		if cfg.has_section_key(SECTION, String(row[0])) and cfg.get_value(SECTION, String(row[0])) is Array:
			keys = cfg.get_value(SECTION, String(row[0]))
		_set_keys(row[0], keys)
	for action in MOUSE:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE[action]
		InputMap.action_add_event(action, m)


func keys_of(action: StringName) -> Array:
	var out := []
	if InputMap.has_action(action):
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				out.append(int((e as InputEventKey).physical_keycode))
	return out


func defaults_of(action: StringName) -> Array:
	for row in LIST:
		if row[0] == action:
			return row[2]
	return []


func bind(action: StringName, slot: int, key: int) -> void:
	if key != 0:
		for row in LIST:
			if row[0] != action and keys_of(row[0]).has(key):
				var other := keys_of(row[0])
				other.erase(key)
				_set_keys(row[0], other)
	var ks := keys_of(action)
	ks.erase(key)
	while ks.size() <= slot:
		ks.append(0)
	ks[slot] = key
	_set_keys(action, ks.filter(func(k): return k != 0))
	save()


func reset_all() -> void:
	for row in LIST:
		_set_keys(row[0], row[2])
	save()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	if cfg.has_section(SECTION):
		cfg.erase_section(SECTION)
	for row in LIST:
		if keys_of(row[0]) != row[2]:
			cfg.set_value(SECTION, String(row[0]), keys_of(row[0]))
	cfg.save(path)
	changed.emit()


static func key_name(key: int) -> String:
	if key == 0:
		return "—"
	var label := DisplayServer.keyboard_get_label_from_physical(key as Key)
	return OS.get_keycode_string(label if label != KEY_NONE else key as Key)


func _set_keys(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			InputMap.action_erase_event(action, e)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = int(k) as Key
		InputMap.action_add_event(action, ev)


func choices(owner: Control, items: Array, cancel := Callable(), opts := {}) -> void:
	_sets = _sets.filter(func(s): return is_instance_valid(s.owner) and s.owner != owner)
	_sets.append({"owner": owner, "items": items, "cancel": cancel, "opts": opts})
	var buttons := items.filter(func(it): return it is BaseButton)
	for i in buttons.size():
		var b: BaseButton = buttons[i]
		b.focus_mode = Control.FOCUS_ALL
		var prev: BaseButton = buttons[(i - 1 + buttons.size()) % buttons.size()]
		var next: BaseButton = buttons[(i + 1) % buttons.size()]
		b.focus_neighbor_left = b.get_path_to(prev)
		b.focus_neighbor_top = b.get_path_to(prev)
		b.focus_previous = b.get_path_to(prev)
		b.focus_neighbor_right = b.get_path_to(next)
		b.focus_neighbor_bottom = b.get_path_to(next)
		b.focus_next = b.get_path_to(next)


func current() -> Dictionary:
	for i in range(_sets.size() - 1, -1, -1):
		var s: Dictionary = _sets[i]
		if not is_instance_valid(s.owner):
			_sets.remove_at(i)
			continue
		if s.owner.is_visible_in_tree():
			return s
	return {}


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed():
		return
	var f := get_viewport().gui_get_focus_owner()
	if f == null:
		return
	var s := current()
	if s.is_empty() or s.owner == f or s.owner.is_ancestor_of(f):
		return
	for o in _sets:
		if is_instance_valid(o.owner) and o.owner != s.owner and (o.owner == f or o.owner.is_ancestor_of(f)):
			f.release_focus()
			return


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var s := current()
	if s.is_empty():
		return
	if event.is_action_pressed("ui_cancel") and s.cancel.is_valid():
		s.cancel.call()
		get_viewport().set_input_as_handled()
		return
	for n in 9:
		if event.is_action_pressed(StringName("pick_%d" % (n + 1))):
			if n < s.items.size():
				_press(s.items[n])
				get_viewport().set_input_as_handled()
			return
	var opts: Dictionary = s.opts
	for dir in ["left", "right"]:
		if opts.has(dir) and event.is_action_pressed(StringName("ui_" + dir)):
			opts[dir].call()
			get_viewport().set_input_as_handled()
			return
	if opts.has("accept") and event.is_action_pressed("ui_accept"):
		opts.accept.call()
		get_viewport().set_input_as_handled()
		return
	for a in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next"]:
		if event.is_action_pressed(StringName(a)):
			var live: Array = s.items.filter(func(it): return it is BaseButton and it.is_visible_in_tree() \
					and not it.disabled)
			var f := get_viewport().gui_get_focus_owner()
			if not live.is_empty() and (f == null or not s.items.has(f)):
				(live[0] as Control).grab_focus()
				get_viewport().set_input_as_handled()
			return


func _press(item: Variant) -> void:
	if item is Callable:
		(item as Callable).call()
	elif item is BaseButton:
		var b := item as BaseButton
		if b.disabled or not b.is_visible_in_tree():
			return
		b.grab_focus()
		if b.toggle_mode:
			b.button_pressed = true if b.button_group else not b.button_pressed
		b.pressed.emit()
