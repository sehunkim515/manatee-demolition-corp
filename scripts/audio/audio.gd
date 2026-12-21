extends Node

const MUSIC_DIR := "res://assets/audio/music/%s.ogg"
const SFX_DIR := "res://assets/audio/sfx/%s"
const XFADE_TRACK := 4.0
const XFADE_BOSS := 2.5
const XFADE_MENU := 1.5
const RESULT_FADE := 1.5
const JINGLE_AFTER := 0.3
const MAX_VARIANTS := 12
const LOOP_FADE := 0.15

const MUSIC := {
	"title": true, "workshop": true, "story_cutscene": true,
	"ocean_gameplay_01": false, "ocean_gameplay_02": false, "ocean_gameplay_03": false,
	"ocean_gameplay_04": false, "ocean_gameplay_05": false,
	"ocean_boss_01": true, "ocean_boss_02": true, "ocean_boss_03": true, "ocean_boss_04": true,
	"ocean_boss_05": true, "ocean_boss_06": true, "ocean_boss_07": true,
	"night_sea_gameplay_01": false, "night_sea_gameplay_02": false, "night_sea_gameplay_03": false,
	"night_sea_gameplay_04": false, "night_sea_gameplay_05": false,
	"pirate_gameplay_01": false, "pirate_gameplay_02": false, "pirate_gameplay_03": false,
	"pirate_gameplay_04": false, "pirate_gameplay_05": false,
	"pirate_boss_01": true, "pirate_boss_02": true, "pirate_boss_03": true, "pirate_boss_04": true,
	"pirate_boss_05": true,
	"space_gameplay_01": false, "space_gameplay_02": false, "space_gameplay_03": false,
	"space_gameplay_04": false, "space_gameplay_05": false,
	"space_boss_01": true, "space_boss_02": true, "space_boss_03": true, "space_boss_04": true,
	"space_boss_05": true,
	"pirate_hard_gameplay_01": false, "pirate_hard_gameplay_02": false, "pirate_hard_gameplay_03": false,
	"pirate_hard_gameplay_04": false, "pirate_hard_gameplay_05": false,
	"space_hard_gameplay_01": false, "space_hard_gameplay_02": false, "space_hard_gameplay_03": false,
	"space_hard_gameplay_04": false, "space_hard_gameplay_05": false,
	"story_ending": true,
	"tutorial": false,
}
const PLAYLISTS := {
	"ocean": ["ocean_gameplay_01", "ocean_gameplay_02", "ocean_gameplay_03", "ocean_gameplay_04",
		"ocean_gameplay_05"],
	"night_sea": ["night_sea_gameplay_01", "night_sea_gameplay_02", "night_sea_gameplay_03",
		"night_sea_gameplay_04", "night_sea_gameplay_05"],
	"pirate": ["pirate_gameplay_01", "pirate_gameplay_02", "pirate_gameplay_03", "pirate_gameplay_04",
		"pirate_gameplay_05"],
	"space": ["space_gameplay_01", "space_gameplay_02", "space_gameplay_03", "space_gameplay_04",
		"space_gameplay_05"],
	"pirate_hard": ["pirate_hard_gameplay_01", "pirate_hard_gameplay_02", "pirate_hard_gameplay_03",
		"pirate_hard_gameplay_04", "pirate_hard_gameplay_05"],
	"space_hard": ["space_hard_gameplay_01", "space_hard_gameplay_02", "space_hard_gameplay_03",
		"space_hard_gameplay_04", "space_hard_gameplay_05"],
	"tutorial": ["tutorial"],
}
const GAMEPLAY: Array = PLAYLISTS.ocean
const FIRST_TRACK := "ocean_gameplay_05"
const BOSS_DEFAULT := "ocean_boss_02"
const TAIL := {}
const JINGLE_WIN := "jingle_victory"
const JINGLE_LOSE := "jingle_defeat"
const JINGLE_STAGE := "jingle_stage_clear"
const JINGLE_REGION := "jingle_region_clear"

const FALLBACK := {
	"enemy_pop_big": "enemy_pop", "jingle_stage_clear": "jingle_victory",
	"jingle_region_clear": "jingle_victory", "card_pick": "ui_click", "ui_tab": "ui_click",
	"ui_close": "ui_cancel", "ocean_boss_01": "ocean_boss_02",
	"hit_mackerel": "hit_sacabambaspis", "hit_blue_marlin": "hit_coelacanth", "hit_anglerfish": "hit_dunkleosteus",
	"hit_space_alien_jelly": "hit_space_ufo_scout", "hit_space_probe_drone": "hit_space_ufo_scout",
	"hit_space_crystal_crab": "hit_space_asteroid_goof", "hit_space_midboss_drill": "hit_space_midboss_cruiser",
	"mat_horseshoe": "charm_magnet", "rescue_tube_drop": "chest_appear", "rescue_tube_land": "bomb_duck_blast", "start_pick": "card_pick",
	"endless_best": "toast_new_weapon",
	"craft_gauge_full": "toast_new_weapon",
	"craft_thud": "mat_bowling_ball",
	"hammer_slam": "mat_bowling_ball",
	"smack_slap": "flail_hit", "smack_tail": "whirl_hit", "smack_headbutt": "mat_bowling_ball",
	"junk_hit_heavy": "flail_hit", "junk_hit_metal": "flail_hit", "junk_hit_glass": "flail_hit",
	"junk_hit_paper": "foam_pop", "junk_hit_rubber": "foam_pop", "junk_hit_soft": "foam_pop",
	"junk_break_heavy": "mat_bowling_ball", "junk_break_paper": "mat_toilet_paper", "junk_break_rubber": "mat_balloon",
	"junk_break_metal": "mat_soda_can", "junk_break_glass": "mat_message_bottle", "junk_break_soft": "mat_ketchup_bottle",
	"junk_material_pop": "pearl", "junk_material_in": "pearl",
	"comic_thud": "mat_bowling_ball", "comic_stamp": "octopus_slam",
	"clam_hit": "junk_hit_heavy", "clam_break": "junk_break_heavy",
	"watchtower_hit": "junk_hit_heavy", "watchtower_break": "junk_break_heavy",
	"planet_rock_hit": "junk_hit_heavy", "planet_rock_break": "junk_break_heavy",
	"planet_ice_hit": "junk_hit_glass", "planet_ice_break": "junk_break_glass",
	"planet_jelly_hit": "junk_hit_soft", "planet_jelly_break": "junk_break_soft",
	"planet_scrap_hit": "junk_hit_metal", "planet_scrap_break": "junk_break_metal",
	"planet_stripe_hit": "junk_hit_paper", "planet_stripe_break": "junk_break_paper",
}

const SFX := {
	"ui_hover": {"gap": 0.04, "voices": 2, "db": -10.0},
	"ui_click": {"gap": 0.05, "voices": 2, "db": -4.0},
	"ui_open": {"gap": 0.1, "voices": 1, "db": -4.0},
	"ui_close": {"gap": 0.1, "voices": 1, "db": -4.0},
	"ui_tab": {"gap": 0.06, "voices": 1, "db": -5.0},
	"ui_move": {"gap": 0.04, "voices": 2, "db": -6.0},
	"ui_cancel": {"gap": 0.1, "voices": 1, "db": -4.0},
	"ui_deny": {"gap": 0.2, "voices": 1, "db": -3.0},
	"ui_slider": {"gap": 0.05, "voices": 1, "db": -10.0},
	"ui_buy": {"gap": 0.2, "voices": 1, "db": 0.0},
	"ui_equip": {"gap": 0.2, "voices": 1, "db": -2.0},
	"ui_page": {"gap": 0.15, "voices": 1, "db": -3.0},
	"ui_toast": {"gap": 0.4, "voices": 1, "db": -3.0},
	"ui_star": {"gap": 0.1, "voices": 1, "db": 0.0},
	"ui_unlock": {"gap": 0.5, "voices": 1, "db": 0.0},
	"seaweed_gain": {"gap": 0.06, "voices": 2, "db": -6.0},
	"pet_spin": {"gap": 0.8, "voices": 1, "db": -2.0},
	"gun_fire": {"gap": 0.05, "voices": 3, "db": -6.0},
	"gun_misfire": {"gap": 0.2, "voices": 1, "db": 0.0},
	"gun_hit": {"gap": 0.05, "voices": 3, "db": -10.0},
	"duck_throw": {"gap": 0.2, "voices": 2, "db": -4.0},
	"duck_lure": {"gap": 1.0, "voices": 1, "db": -8.0},
	"bomb_duck_blast": {"gap": 0.15, "voices": 2, "db": 0.0},
	"loud_duck_quack": {"gap": 1.0, "voices": 1, "db": -4.0},
	"plunger_shoot": {"gap": 0.1, "voices": 2, "db": -5.0},
	"plunger_stick": {"gap": 0.1, "voices": 2, "db": -4.0},
	"sticky_bomb_blast": {"gap": 0.15, "voices": 2, "db": 0.0},
	"duck_hat_pop": {"gap": 0.15, "voices": 2, "db": -2.0},
	"fishing_reel": {"gap": 0.4, "voices": 1, "db": -4.0},
	"flail_swing_loop": {"gap": 0.0, "voices": 1, "db": -14.0},
	"flail_hit": {"gap": 0.08, "voices": 2, "db": -4.0},
	"ball_roll_loop": {"gap": 0.0, "voices": 2, "db": -12.0},
	"foam_pop": {"gap": 0.08, "voices": 3, "db": -4.0},
	"whirl_spin_loop": {"gap": 0.0, "voices": 2, "db": -12.0},
	"whirl_hit": {"gap": 0.08, "voices": 2, "db": -6.0},
	"strike_pins": {"gap": 0.3, "voices": 1, "db": 0.0},
	"magnet_scrap_hit": {"gap": 0.08, "voices": 2, "db": -9.0},
	"heal": {"gap": 0.5, "voices": 1, "db": -4.0},
	"shell_pulse": {"gap": 0.3, "voices": 1, "db": -3.0},
	"elem_fire": {"gap": 0.25, "voices": 1, "db": -8.0},
	"elem_electric": {"gap": 0.15, "voices": 2, "db": -8.0},
	"elem_ice": {"gap": 0.25, "voices": 1, "db": -6.0},
	"enemy_hit": {"gap": 0.04, "voices": 4, "db": -8.0, "group": "hit"},
	"enemy_pop": {"gap": 0.03, "voices": 5, "db": -3.0},
	"enemy_pop_big": {"gap": 0.2, "voices": 2, "db": 0.0},
	"enemy_flee": {"gap": 0.2, "voices": 2, "db": -6.0},
	"puffer_burst": {"gap": 0.1, "voices": 2, "db": -2.0},
	"jelly_sting": {"gap": 0.3, "voices": 1, "db": -3.0},
	"crab_snap": {"gap": 0.5, "voices": 2, "db": -8.0},
	"shark_warn": {"gap": 0.5, "voices": 1, "db": -2.0},
	"shark_dash": {"gap": 0.5, "voices": 1, "db": -2.0},
	"coelacanth_call": {"gap": 0.5, "voices": 1, "db": -2.0},
	"dunk_bite": {"gap": 0.5, "voices": 1, "db": 0.0},
	"whale_appear": {"gap": 2.0, "voices": 1, "db": 0.0},
	"octopus_throw": {"gap": 0.3, "voices": 1, "db": -2.0},
	"octopus_ink": {"gap": 0.1, "voices": 2, "db": -4.0},
	"octopus_slam": {"gap": 0.5, "voices": 1, "db": 0.0},
	"boss_warning": {"gap": 1.0, "voices": 1, "db": 0.0},
	"boss_defeat": {"gap": 1.0, "voices": 1, "db": 0.0},
	"player_hit": {"gap": 0.15, "voices": 1, "db": 0.0},
	"player_low_hp": {"gap": 0.0, "voices": 1, "db": -10.0},
	"player_down": {"gap": 1.0, "voices": 1, "db": 0.0},
	"dash": {"gap": 0.2, "voices": 1, "db": -2.0},
	"pearl": {"gap": 0.03, "voices": 3, "db": -6.0},
	"level_up": {"gap": 0.3, "voices": 1, "db": 0.0},
	"card_pick": {"gap": 0.1, "voices": 1, "db": -3.0},
	"chest_appear": {"gap": 0.5, "voices": 1, "db": 0.0},
	"chest": {"gap": 0.3, "voices": 1, "db": 0.0},
	"craft": {"gap": 0.2, "voices": 1, "db": 0.0},
	"craft_emergency": {"gap": 0.5, "voices": 1, "db": 0.0},
	"toast_new_weapon": {"gap": 0.3, "voices": 1, "db": -2.0},
	"hazard_warning": {"gap": 0.3, "voices": 2, "db": -4.0},
	"wave_rush": {"gap": 0.5, "voices": 1, "db": -2.0},
	"thunder": {"gap": 1.0, "voices": 1, "db": -2.0},
	"rain_loop": {"gap": 0.0, "voices": 1, "db": -12.0},
	"cannon_fire": {"gap": 0.2, "voices": 2, "db": -6.0},
	"cannon_fall": {"gap": 0.2, "voices": 2, "db": -6.0},
	"cannon_blast": {"gap": 0.15, "voices": 2, "db": -2.0},
	"meteor_whoosh": {"gap": 0.1, "voices": 3, "db": -6.0},
	"meteor_impact": {"gap": 0.15, "voices": 2, "db": -2.0},
	"hard_mode_open": {"gap": 1.0, "voices": 1, "db": 0.0},
	"hard_toggle_on": {"gap": 0.2, "voices": 1, "db": -2.0},
	"hard_toggle_off": {"gap": 0.2, "voices": 1, "db": -2.0},
	"tutorial_step": {"gap": 0.3, "voices": 1, "db": -3.0},
	"tutorial_hint": {"gap": 2.0, "voices": 1, "db": -6.0},
	"rescue_tube_drop": {"gap": 0.5, "voices": 1, "db": 0.0},
	"rescue_tube_land": {"gap": 0.5, "voices": 1, "db": 0.0},
	"start_pick": {"gap": 0.1, "voices": 1, "db": -3.0},
	"craft_gauge_full": {"gap": 0.3, "voices": 1, "db": -2.0},
	"jingle_victory": {"gap": 1.0, "voices": 1, "db": 0.0},
	"jingle_defeat": {"gap": 1.0, "voices": 1, "db": 0.0},
	"jingle_stage_clear": {"gap": 1.0, "voices": 1, "db": 0.0},
	"jingle_region_clear": {"gap": 1.0, "voices": 1, "db": 0.0},
}
const TRIM := {
	"mat_bowling_ball": -2.0, "mat_plunger": -2.5, "mat_rope": 4.5, "mat_rubber_duck": -1.0,
	"mat_soda_can": 4.0,
	"charm_magnet": -1.5, "charm_seaweed": 6.0, "charm_shell": 2.0,
	"hit_clownfish": 4.5, "hit_fish_blue": 3.0, "hit_coelacanth": -2.0,
	"elem_electric": 4.0, "elem_ice": 4.0,
	"toast_new_weapon": 4.0, "craft_emergency": 5.0,
}
const MENU_ONLY := ["ui_hover", "ui_tab", "ui_slider", "ui_buy", "ui_equip", "ui_page", "ui_unlock",
	"seaweed_gain", "pet_spin", "rescue_tube_drop", "rescue_tube_land"]
const HIT_IDS := ["clownfish", "fish_brown", "fish_blue", "sacabambaspis", "pufferfish", "jellyfish", "crab",
	"eel", "manta_ray", "shark", "coelacanth", "dunkleosteus", "whale", "giant_octopus"]
const MAT_IDS := ["rubber_duck", "soda_can", "plunger", "bowling_ball", "tape", "rope"]
const UI_SOUNDS := {"select": "ui_click", "open": "ui_open", "close": "ui_close", "move": "ui_move",
	"cancel": "ui_cancel", "craft": "craft", "deny": "ui_deny", "tab": "ui_tab",
	"thud": "craft_thud"}
const CHARM_SOUNDS := {"horseshoe_magnet": "charm_magnet", "seaweed_bundle": "charm_seaweed",
	"pretty_shell": "charm_shell"}
const VOICES_2D := 12
const VOICES_3D := 16
const MUSIC_PLAYERS := 3

var test_beeps := false
var counts := {}
var music_id := ""
var log_music := false
var _music: Array[AudioStreamPlayer] = []
var _gain: Array[float] = []
var _from: Array[float] = []
var _to: Array[float] = []
var _ft: Array[float] = []
var _fd: Array[float] = []
var _cur := 0
var _xf_min := INF
var _xf_name := ""
var _xf_hole_ok := false
var _last_us := 0
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _streams := {}
var _variants := {}
var _last_variant := {}
var _last := {}
var _loops := {}
var _warned := false
var missing := {}
var _mode := ""
var _playlist: Array = GAMEPLAY
var _queue: Array = []
var _last_gameplay := ""
var _resume := {}
var _boss_stack: Array = []
var _jingle := ""
var _jingle_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	test_beeps = OS.get_cmdline_user_args().has("--test-beeps")
	log_music = test_beeps or OS.get_cmdline_user_args().has("--audio-log")
	for i in MUSIC_PLAYERS:
		var m := AudioStreamPlayer.new()
		m.bus = &"Music"
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)
		_gain.append(0.0)
		_from.append(0.0)
		_to.append(0.0)
		_ft.append(0.0)
		_fd.append(0.0)
	for i in VOICES_2D:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool_2d.append(p)
	for i in VOICES_3D:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.unit_size = 25.0
		p.max_distance = 60.0
		add_child(p)
		_pool_3d.append(p)
	_last_us = Time.get_ticks_usec()
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	for p in _music + _pool_2d:
		p.stop()
		p.stream = null
	for p in _pool_3d:
		p.stop()
		p.stream = null
	_streams.clear()
	_variants.clear()


func play_music(id: String, fade := XFADE_MENU) -> void:
	_mode = ""
	_boss_stack.clear()
	_switch(id, fade)


func has_music(id: String) -> bool:
	return ResourceLoader.exists(MUSIC_DIR % id)


func stop_music(fade := XFADE_MENU) -> void:
	music_id = ""
	for i in _music.size():
		if _music[i].playing:
			_fade_to(i, 0.0, fade)


func run_started(playlist := "ocean") -> void:
	_mode = "gameplay"
	_boss_stack.clear()
	_resume = {}
	_queue.clear()
	_jingle = ""
	var list: Array = PLAYLISTS.get(playlist, GAMEPLAY).filter(func(id): return ResourceLoader.exists(MUSIC_DIR % id))
	_playlist = list if not list.is_empty() else GAMEPLAY
	_switch(_next_gameplay(true), XFADE_MENU)


func change_playlist(playlist: String) -> void:
	var list: Array = PLAYLISTS.get(playlist, GAMEPLAY).filter(func(id): return ResourceLoader.exists(MUSIC_DIR % id))
	_playlist = list if not list.is_empty() else GAMEPLAY
	_queue.clear()
	if _mode == "gameplay":
		_switch(_next_gameplay(), XFADE_MENU)
	else:
		_resume = {}


func boss_appeared(music: String) -> void:
	if _mode != "gameplay" and _mode != "boss":
		return
	music = _boss_track(music)
	if _mode == "gameplay":
		_resume = {"id": music_id, "pos": _music[_cur].get_playback_position()}
	_mode = "boss"
	_boss_stack.append(music)
	_switch(music, XFADE_BOSS)


func boss_gone(music: String) -> void:
	_drop_boss(music)
	if _mode != "boss":
		return
	if not _boss_stack.is_empty():
		_switch(_boss_stack.back(), XFADE_BOSS)
		return
	_mode = "gameplay"
	if _resume.is_empty():
		_switch(_next_gameplay(), XFADE_BOSS)
	else:
		_switch(_resume.id, XFADE_BOSS, float(_resume.pos))
		_resume = {}


func boss_left(music: String) -> void:
	_drop_boss(music)


func play_result(win: bool, kind := "") -> void:
	_mode = "result"
	_boss_stack.clear()
	stop_music(RESULT_FADE)
	_jingle = JINGLE_LOSE
	if win:
		_jingle = JINGLE_REGION if kind == "region" else (JINGLE_STAGE if kind == "stage" else JINGLE_WIN)
	_jingle_t = JINGLE_AFTER
	_log("result: music out over %.1fs, %s at +%.2fs" % [RESULT_FADE, _jingle, JINGLE_AFTER])


const HARD_BOSS_TRACK := {
	"ocean_boss_03": "ocean_boss_06",
	"ocean_boss_01": "ocean_boss_07",
	"pirate_boss_01": "pirate_boss_05",
	"space_boss_01": "space_boss_05",
}


func _boss_track(music: String) -> String:
	if music == "":
		return BOSS_DEFAULT
	if RunConfig.hard and HARD_BOSS_TRACK.has(music) and ResourceLoader.exists(MUSIC_DIR % HARD_BOSS_TRACK[music]):
		music = HARD_BOSS_TRACK[music]
	if not ResourceLoader.exists(MUSIC_DIR % music) and not test_beeps:
		return FALLBACK.get(music, BOSS_DEFAULT)
	return music


func _drop_boss(music: String) -> void:
	var i := _boss_stack.rfind(_boss_track(music))
	if i >= 0:
		_boss_stack.remove_at(i)


func _next_gameplay(first := false) -> String:
	if _queue.is_empty():
		var q: Array = _playlist.duplicate()
		q.shuffle()
		if first and q.has(FIRST_TRACK):
			q.erase(FIRST_TRACK)
			q.push_front(FIRST_TRACK)
		elif q.size() > 1 and q[0] == _last_gameplay:
			q.push_back(q.pop_front())
		_queue = q
	_last_gameplay = _queue.pop_front()
	return _last_gameplay


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := minf((now - _last_us) / 1000000.0, 0.1)
	_last_us = now
	_update_fades(dt)
	if _jingle != "":
		_jingle_t -= dt
		if _jingle_t <= 0.0:
			_log("jingle " + _jingle)
			play_sfx(_jingle)
			_jingle = ""
	if _mode != "gameplay":
		return
	var p := _music[_cur]
	if p.stream == null or not p.playing or _fd[_cur] > 0.0:
		return
	var left := p.stream.get_length() - p.get_playback_position() - float(TAIL.get(music_id, 0.0))
	if left <= XFADE_TRACK:
		_switch(_next_gameplay(), maxf(left, 0.5))


func _switch(id: String, fade: float, from := 0.0) -> void:
	if id == music_id and _music[_cur].playing:
		return
	music_id = id
	counts[id] = int(counts.get(id, 0)) + 1
	_log("music -> %s (%s) from %.1f, cross-fade %.1fs" % [id, _mode if _mode != "" else "menu", from, fade])
	var old := _cur
	var nxt := -1
	for i in _music.size():
		if i != old and (nxt < 0 or _gain[i] < _gain[nxt]):
			nxt = i
	_cur = nxt
	var p := _music[nxt]
	p.stop()
	_gain[nxt] = 0.0
	_fd[nxt] = 0.0
	p.volume_db = -80.0
	var had_old := false
	for i in _music.size():
		if i != nxt and _music[i].playing and _music[i].stream != null:
			had_old = true
			_fade_to(i, 0.0, fade)
	var stream := _music_stream(id)
	_xf_name = "%s (%.1fs)" % [id, fade]
	_xf_min = INF
	_xf_hole_ok = stream == null or not had_old
	if stream == null:
		p.stream = null
		return
	p.stream = stream
	p.play(from)
	_fade_to(nxt, 1.0, fade)


func _fade_to(i: int, to: float, t: float) -> void:
	_from[i] = _gain[i]
	_to[i] = to
	_ft[i] = 0.0
	_fd[i] = maxf(t, 0.01)


func _update_fades(dt: float) -> void:
	var fading := false
	for i in _music.size():
		if _fd[i] <= 0.0:
			continue
		fading = true
		_ft[i] += dt
		var u := clampf(_ft[i] / _fd[i], 0.0, 1.0)
		if _to[i] >= _from[i]:
			_gain[i] = _from[i] + (_to[i] - _from[i]) * sin(u * PI * 0.5)
		else:
			_gain[i] = _to[i] + (_from[i] - _to[i]) * cos(u * PI * 0.5)
		_music[i].volume_db = linear_to_db(maxf(_gain[i], 0.0001))
		if u >= 1.0:
			_fd[i] = 0.0
			if _to[i] <= 0.0:
				_music[i].stop()
	if not fading:
		if _xf_name != "" and _xf_min < INF:
			_log("cross-fade %s done: min summed gain %.2f%s" % [_xf_name, _xf_min,
				"" if _xf_min > 0.05 or _xf_hole_ok or _mode == "result" or music_id == "" else "  GAP!"])
		_xf_name = ""
		return
	var sum := 0.0
	for i in _music.size():
		if _music[i].playing and _music[i].stream != null:
			sum += _gain[i]
	_xf_min = minf(_xf_min, sum)


func _log(text: String) -> void:
	if log_music:
		print("AUDIO t=%.1f %s" % [Time.get_ticks_msec() / 1000.0, text])


func prefetch_boss_music(musics: Array) -> void:
	for m in musics:
		var path := MUSIC_DIR % _boss_track(str(m))
		if _streams.has("music:" + _boss_track(str(m))) or _prefetch.has(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path, "AudioStream") == OK:
			_prefetch[path] = true


var _prefetch := {}


func _music_stream(id: String) -> AudioStream:
	var key := "music:" + id
	if not _streams.has(key):
		var path := MUSIC_DIR % id
		var s: AudioStream = null
		if _prefetch.has(path):
			_prefetch.erase(path)
			s = ResourceLoader.load_threaded_get(path) as AudioStream
		if s == null:
			s = _load(path, id)
		if s == null and test_beeps:
			s = _beep(id, 0.6, MUSIC.get(id, true))
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = MUSIC.get(id, true)
		_streams[key] = s
	return _streams[key]


func play_sfx(id: String, pos: Variant = null, variant := -1) -> void:
	var cfg := _cfg(id)
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -100000)) < int(cfg.gap * 1000.0):
		return
	var stream := _pick(id, variant)
	if stream == null:
		return
	var group: String = cfg.get("group", id)
	if _playing(group) >= int(cfg.voices):
		return
	_last[id] = now
	counts[id] = int(counts.get(id, 0)) + 1
	var p: Node = _free_voice(pos != null)
	if p == null:
		return
	p.set_meta("group", group)
	p.stream = stream
	p.volume_db = float(cfg.db)
	p.pitch_scale = randf_range(0.95, 1.05)
	if pos is Vector3:
		(p as AudioStreamPlayer3D).global_position = pos
	p.play()


func item_sound(item_id: String) -> String:
	var id := item_id.trim_prefix("mat:")
	if CHARM_SOUNDS.has(id):
		return CHARM_SOUNDS[id]
	return "mat_" + id


func all_sfx_ids() -> Array:
	var ids: Array = SFX.keys()
	for e in HIT_IDS:
		ids.append("hit_" + e)
	for m in MAT_IDS:
		ids.append("mat_" + m)
	ids.append_array(CHARM_SOUNDS.values())
	return ids


func play_item(item_id: String) -> void:
	play_sfx(item_sound(item_id))


func loop(owner: Node, id: String, on: bool, follow: Node3D = null) -> void:
	if owner == null:
		return
	var key := "%d:%s" % [owner.get_instance_id(), id]
	var got = _loops.get(key)
	var p: Node = null
	if got != null and is_instance_valid(got):
		p = got
	elif got != null:
		_loops.erase(key)
	if not on:
		if p != null:
			_loops.erase(key)
			p.reparent(self)
			var tw := p.create_tween()
			tw.tween_property(p, "volume_db", -60.0, LOOP_FADE)
			tw.tween_callback(p.queue_free)
		return
	if p != null or not owner.is_inside_tree():
		return
	var stream := _loop_stream(id)
	if stream == null:
		return
	counts[id] = int(counts.get(id, 0)) + 1
	var db := float(_cfg(id).db)
	if follow != null:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 25.0
		p3.max_distance = 60.0
		p = p3
		follow.add_child(p3)
	else:
		p = AudioStreamPlayer.new()
		owner.add_child(p)
	p.bus = &"SFX"
	p.stream = stream
	p.volume_db = -60.0
	p.play()
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", db, LOOP_FADE)
	_loops[key] = p


func _loop_stream(id: String) -> AudioStream:
	var key := "loop:" + id
	if not _streams.has(key):
		var src := _pick(id, 0)
		var s: AudioStream = null
		if src is AudioStreamWAV:
			var w := (src as AudioStreamWAV).duplicate() as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
			s = w
		elif src is AudioStreamOggVorbis:
			var o := (src as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
			o.loop = true
			s = o
		elif src == null and test_beeps:
			s = _beep(id, 0.6, true)
		else:
			s = src
		_streams[key] = s
	return _streams[key]


func _cfg(id: String) -> Dictionary:
	var c: Dictionary = _cfg_base(id)
	if TRIM.has(id):
		c = c.duplicate()
		c.db = float(c.get("db", 0.0)) + TRIM[id]
	return c


func _cfg_base(id: String) -> Dictionary:
	if SFX.has(id):
		return SFX[id]
	if id.begins_with("hit_"):
		return {"gap": 0.04, "voices": 4, "db": -8.0, "group": "hit"}
	if id.begins_with("mat_") or id.begins_with("charm_"):
		return {"gap": 0.05, "voices": 2, "db": -4.0}
	return {"gap": 0.05, "voices": 2, "db": 0.0}


func _fallback(id: String) -> String:
	if FALLBACK.has(id):
		return FALLBACK[id]
	if id.begins_with("hit_"):
		return "enemy_hit"
	if id.begins_with("mat_") or id.begins_with("charm_"):
		return "ui_move"
	return ""


func _pick(id: String, variant := -1) -> AudioStream:
	var tried := id
	while tried != "":
		var list := _sfx_variants(tried)
		if not list.is_empty():
			var n := list.size()
			var i := variant if variant >= 0 else randi() % n
			if variant < 0 and n > 1 and i == int(_last_variant.get(tried, -1)):
				i = (i + 1 + randi() % (n - 1)) % n
			i = clampi(i, 0, n - 1)
			_last_variant[tried] = i
			return list[i]
		tried = _fallback(tried)
	missing[id] = int(missing.get(id, 0)) + 1
	if test_beeps:
		var key := "beep:" + id
		if not _streams.has(key):
			_streams[key] = _beep(id, 0.07, false)
		return _streams[key]
	if not _warned:
		_warned = true
		push_warning("Audio: no file for '%s' (and maybe others) yet - silent. See assets/audio/README.md" % id)
	return null


func _sfx_variants(id: String) -> Array:
	if not _variants.has(id):
		var list: Array = []
		var one := _sfx_file(id)
		if one:
			list.append(one)
		else:
			for i in range(1, MAX_VARIANTS + 1):
				var v := _sfx_file("%s_%02d" % [id, i])
				if v == null:
					break
				list.append(v)
		_variants[id] = list
	return _variants[id]


func _sfx_file(name: String) -> AudioStream:
	for ext in [".wav", ".ogg"]:
		var path: String = SFX_DIR % name + ext
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


func _playing(group: String) -> int:
	var n := 0
	for p in _pool_2d:
		if p.playing and p.get_meta("group", "") == group:
			n += 1
	for p in _pool_3d:
		if p.playing and p.get_meta("group", "") == group:
			n += 1
	return n


func _free_voice(positional: bool) -> Node:
	for p in (_pool_3d if positional else _pool_2d):
		if not p.playing:
			return p
	return null


func _load(path: String, id: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	if id != "":
		missing[id] = int(missing.get(id, 0)) + 1
	if id != "" and not _warned and not test_beeps:
		_warned = true
		push_warning("Audio: no file for '%s' (and maybe others) yet - silent. See assets/audio/README.md" % id)
	return null


func _on_node_added(n: Node) -> void:
	if not (n is Control) or n.has_meta("no_ui_sound"):
		return
	if n is BaseButton:
		var b := n as BaseButton
		b.mouse_entered.connect(func() -> void:
			if not b.disabled and not b.has_meta("no_ui_sound"):
				play_sfx("ui_hover"))
		b.pressed.connect(func() -> void:
			if not b.has_meta("no_ui_sound"):
				play_sfx("ui_tab" if b.toggle_mode and b.button_group != null else "ui_click"))
	elif n is Slider:
		(n as Slider).value_changed.connect(func(_v: float) -> void: play_sfx("ui_slider"))
	elif n is TabBar:
		(n as TabBar).tab_changed.connect(func(_i: int) -> void: play_sfx("ui_tab"))
	elif n is TabContainer:
		(n as TabContainer).tab_changed.connect(func(_i: int) -> void: play_sfx("ui_tab"))


func _beep(id: String, sec: float, loop_it: bool) -> AudioStreamWAV:
	var rate := 22050
	var hz := 220.0 + float(abs(id.hash()) % 600)
	var n := int(rate * sec)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var env := 1.0 if loop_it else 1.0 - float(i) / n
		var v := int(sin(TAU * hz * i / rate) * env * (4000.0 if loop_it else 9000.0))
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	if loop_it:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w
