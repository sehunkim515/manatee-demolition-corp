extends Node

const PATH := "user://settings.cfg"
var path := PATH
const MUSIC := &"Music"
const SFX := &"SFX"
const LOCALES := ["ko", "en"]
const LOCALE_NAMES := {"ko": "한국어", "en": "English"}
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(2560, 1440)]

signal changed
signal quality_changed

var locale := "ko"
var music := 0.8
var sfx := 0.8
var window := -1
var fullscreen := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		locale = str(cfg.get_value("general", "locale", locale))
		music = clampf(float(cfg.get_value("sound", "music", music)), 0.0, 1.0)
		sfx = clampf(float(cfg.get_value("sound", "sfx", sfx)), 0.0, 1.0)
		window = int(cfg.get_value("display", "window", window))
		fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))
	keep_korean_words()
	_apply_locale()
	_apply_volume(MUSIC, music)
	_apply_volume(SFX, sfx)
	if window >= 0 or fullscreen:
		_apply_window.call_deferred()
	_fit_cursor()
	get_window().size_changed.connect(_fit_cursor)


func _fit_cursor() -> void:
	GameCursor.apply(get_window().size.y)


func set_locale(l: String) -> void:
	locale = l if LOCALES.has(l) else "ko"
	_apply_locale()
	_save()


func set_volume(bus: StringName, v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if bus == MUSIC:
		music = v
	else:
		sfx = v
	_apply_volume(bus, v)
	_save()


func set_window(i: int) -> void:
	window = clampi(i, 0, WINDOW_SIZES.size() - 1)
	fullscreen = false
	_apply_window()
	_save()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_window()
	_save()


func set_quality(t: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("graphics", "quality", Quality.NAMES[clampi(t, 0, Quality.NAMES.size() - 1)])
	cfg.save(path)
	quality_changed.emit()
	changed.emit()


func can_resize() -> bool:
	return OS.has_feature("pc") and DisplayServer.get_name() != "headless"


func player(stream: AudioStream, bus: StringName = SFX) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = bus
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


const NO_BREAK := "⁠"
static var _hangul_pair: RegEx


static func keep_words(s: String) -> String:
	if _hangul_pair == null:
		_hangul_pair = RegEx.create_from_string("([가-힣])(?=[가-힣])")
	return _hangul_pair.sub(s, "$1" + NO_BREAK, true)


func keep_korean_words() -> void:
	var t: Translation = TranslationServer.get_translation_object("ko")
	if t == null or t is OptimizedTranslation:
		push_warning("Settings: ko translation missing or compressed (ui.csv.import compress=0): Korean words may break")
		return
	for k in t.get_message_list():
		var v := String(t.get_message(k))
		var w := keep_words(v)
		if w != v:
			t.add_message(k, w)


func _apply_locale() -> void:
	TranslationServer.set_locale(locale)
	changed.emit()


func _apply_volume(bus: StringName, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, v <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))


func _apply_window() -> void:
	if not can_resize():
		return
	var w := get_window()
	if fullscreen:
		w.mode = Window.MODE_FULLSCREEN
		return
	if w.mode != Window.MODE_WINDOWED:
		w.mode = Window.MODE_WINDOWED
		await get_tree().process_frame
		await get_tree().process_frame
	var size := WINDOW_SIZES[window] if window >= 0 else w.size
	fit_window(size)


func fit_window(size: Vector2i) -> void:
	var w := get_window()
	var id := w.get_window_id()
	var frame := DisplayServer.window_get_size_with_decorations(id) - DisplayServer.window_get_size(id)
	var lead := DisplayServer.window_get_position(id) - DisplayServer.window_get_position_with_decorations(id)
	frame = frame.clamp(Vector2i.ZERO, Vector2i(200, 200))
	lead = lead.clamp(Vector2i.ZERO, frame)
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var room := area.size - frame
	var k := minf(1.0, minf(float(room.x) / size.x, float(room.y) / size.y))
	w.size = Vector2i(int(size.x * k), int(size.y * k))
	w.position = area.position + (area.size - w.size - frame) / 2 + lead


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("general", "locale", locale)
	cfg.set_value("sound", "music", music)
	cfg.set_value("sound", "sfx", sfx)
	cfg.set_value("display", "window", window)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.save(path)
	changed.emit()
