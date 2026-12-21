extends Node

const ACTIONS := ["move_left", "move_right", "move_up", "move_down"]
const MIN_STALE_MS := 1100

var _last := {}
var _down := {}
var _repeats_seen := false
var _delay_max := 0
var _press_at := {}
var _was_paused := false
var _newest := -1
var _debug: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.is_debug_build() and "--debug-input" in OS.get_cmdline_user_args():
		var layer := CanvasLayer.new()
		layer.layer = 100
		add_child(layer)
		_debug = Label.new()
		_debug.position = Vector2(8, 8)
		_debug.add_theme_color_override("font_color", Color.YELLOW)
		_debug.add_theme_color_override("font_outline_color", Color.BLACK)
		_debug.add_theme_constant_override("outline_size", 4)
		_debug.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		layer.add_child(_debug)


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null:
		return
	var code := k.physical_keycode
	var now := Time.get_ticks_msec()
	if k.pressed:
		if k.echo:
			_repeats_seen = true
			if _press_at.has(code):
				_delay_max = maxi(_delay_max, now - int(_press_at[code]))
				_press_at.erase(code)
		else:
			_press_at[code] = now
			_newest = code
		_last[code] = now
		_down[code] = true
	else:
		_down.erase(code)
		_last.erase(code)
		_press_at.erase(code)
		if code == _newest:
			_newest = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		release_all()


func _process(_delta: float) -> void:
	var paused := get_tree().paused
	if _was_paused and not paused and _repeats_seen:
		for code in _last:
			_last[code] = 0
	_was_paused = paused
	if _debug:
		var v := vector()
		var raw := Input.get_vector(ACTIONS[0], ACTIONS[1], ACTIONS[2], ACTIONS[3])
		_debug.text = "move %+.2f %+.2f   raw %+.2f %+.2f   keys %s   repeat %s %dms" % [
			v.x, v.y, raw.x, raw.y, str(_down.keys()), _repeats_seen, _delay_max]


func release_all() -> void:
	for a in ACTIONS:
		if Input.is_action_pressed(a):
			Input.action_release(a)
	_down.clear()
	_last.clear()
	_press_at.clear()
	_newest = -1


func vector() -> Vector2:
	var s := [0.0, 0.0, 0.0, 0.0]
	for i in ACTIONS.size():
		if Input.is_action_pressed(ACTIONS[i]) and not _stale(ACTIONS[i]):
			s[i] = 1.0
	return Vector2(s[1] - s[0], s[3] - s[2]).limit_length(1.0)


func _stale(action: String) -> bool:
	if not _repeats_seen:
		return false
	var limit := maxi(MIN_STALE_MS, int(_delay_max * 1.5))
	var now := Time.get_ticks_msec()
	for ev in InputMap.action_get_events(action):
		var k := ev as InputEventKey
		if k == null:
			return false
		var code := k.physical_keycode
		if not Input.is_physical_key_pressed(code):
			continue
		if code != _newest:
			return false
		if now - int(_last.get(code, 0)) <= limit:
			return false
	return true
