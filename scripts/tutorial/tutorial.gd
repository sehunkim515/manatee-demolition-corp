class_name Tutorial
extends Node

enum Step { MOVE, DASH, SMASH, WARN, GATHER, CRAFT, SHARK, EXIT, END }
const STEP_NAMES := ["MOVE", "DASH", "SMASH", "WARN", "GATHER", "CRAFT", "SHARK", "EXIT", "END"]

const WORKSHOP_SCENE := "res://scenes/workshop/workshop_c.tscn"
const SEAWEED := 250
const MOVE_DIST := 6.0
const HELD_GOAL := 999999
const RECIPE := "flail_ball"
const SPEAKER := "mentortee"
const ARENA_HALF := Vector2(24.0, 16.0)
const CLAM_HP := 8.0
const CLAM_R := 2.4
const CLAM_AT := Vector3(5.5, 0.0, -5.0)
const SMASH_LINGER := 1.4
const WARN_FISH := 2
const WARN_LEAD := 1.3
const WARN_TIME_MAX := 20.0
const GATHER_JUNK := ["bowling_ball", "rope"]
const GATHER_AHEAD := 3.2
const GATHER_SPREAD := 2.0
const GATHER_HELP_AFTER := 35.0
const CRAFT_AFTER := 1.0
const SWARM_SIZE := 12
const SWARM_RING := 10.0
const SHARK_TALK_AFTER := 1.4
const EXIT_AFTER := 1.0
const EXIT_WAIT := 2.0
const WEAK := {
	"clownfish": {"hp": 1.0, "speed": 1.7, "contact_damage": 0},
	"shark": {"hp": 12.0, "speed": 1.8, "contact_damage": 0, "model_scale": 0.7, "radius": 0.65,
		"dash_speed": 8.0, "windup_time": 1.4, "pearls": 2, "drops_chest": false},
}
const DATA := {"clownfish": "res://data/enemies/clownfish.tres", "shark": "res://data/enemies/shark.tres"}
const PLANET := preload("res://scripts/game/planet.gd")
const LINES := {
	"hello": [["TUT_MT_HELLO_1", "smile"], ["TUT_MT_HELLO_2", ""], ["TUT_MT_HELLO_3", ""]],
	"dash": [["TUT_MT_DASH_1", "smile"]],
	"smash": [["TUT_MT_SMASH_1", ""]],
	"smashed": [["TUT_MT_SMASHED_1", "smile"], ["TUT_MT_SMASHED_2", "smile"]],
	"warn": [["TUT_MT_WARN_1", "flustered"], ["TUT_MT_WARN_2", "flustered"], ["TUT_MT_WARN_3", ""],
		["TUT_MT_WARN_4", ""]],
	"gather": [["TUT_MT_GATHER_1", "flustered"], ["TUT_MT_GATHER_2", ""]],
	"craft": [["TUT_MT_CRAFT_1", "smile"], ["TUT_MT_CRAFT_2", ""]],
	"shark": [["TUT_MT_SHARK_1", "smile"], ["TUT_MT_SHARK_3", "smile"]],
	"alone": [["TUT_MT_SHARK_2", "flustered"]],
	"done": [["TUT_MT_DONE_1", "flustered"], ["TUT_MT_DONE_2", "smile"]],
}

signal step_started(step: int, real_s: float, game_s: float)
signal finished(skipped: bool)

var game: Node
var step := -1
var leave_scene := WORKSHOP_SCENE
var hints: HintLayer
var talk: TalkBox
var clam: Node3D
var _types := {}
var _start_ms := 0
var _step_game_t := 0.0
var _last_pos := Vector3.ZERO
var _moved := 0.0
var _foes: Array = []
var _swarm: Array = []
var _shark: Node3D
var _junk: Array = []
var _sub := 0
var _sub_t := 0.0
var _talking := false
var _after := Callable()
var _on_line := Callable()
var _ending := false
var _paid := false
var _dashed := false
var _craft_hint := ""
var _craft_opened := false


func _around_player() -> Variant:
	if game == null or game.camera == null:
		return null
	var c: Vector2 = game.camera.unproject_position(game.player.global_position)
	return Rect2(c - Vector2(70, 40), Vector2(140, 80))


static func configure(g: Node) -> void:
	RunSetup.use_enemies(g, [])
	g.mid_boss_times.assign([])
	g.wave_first = INF
	g.swarm_rate_start = 0.0
	g.swarm_rate_per_min = 0.0
	g.no_rewards = true
	g.first_goal = HELD_GOAL
	g.goal_step = HELD_GOAL
	g.spawn_radius = 11.0
	var ar: Node = g.get_node_or_null("Arena")
	if ar:
		ar.half_size = ARENA_HALF


func setup(g: Node) -> void:
	game = g
	process_mode = Node.PROCESS_MODE_ALWAYS
	Loadout.set_god(game)
	game.weapons.set_pistol(false)
	game.crafting.no_save = true
	if not game.crafting.open_recipes.is_empty() and not game.crafting.open_recipes.has(RECIPE):
		game.crafting.open_recipes.append(RECIPE)
	game.hud._time.visible = false
	game.hud._pearl_bar.get_parent().visible = false
	game.hud._pearl_label.visible = false
	game.hud._hp_bar.visible = false
	for id in WEAK:
		var t: EnemyType = (load(DATA[id]) as EnemyType).duplicate()
		for k in WEAK[id]:
			t.set(k, WEAK[id][k])
		_types[id] = t
	_clear_floor()
	clam = _spawn_clam()
	hints = HintLayer.new()
	game.add_child(hints)
	talk = TalkBox.open(game)
	talk.line_started.connect(func(i: int): if _on_line.is_valid(): _on_line.call(i))
	talk.finished.connect(_on_talk_done)
	_start_ms = Time.get_ticks_msec()
	_last_pos = game.player.global_position
	game.player.dashed.connect(func(_f, _d): _dashed = true)
	_go(Step.MOVE)


func levelup_options() -> Array:
	return []


func real_seconds() -> float:
	return (Time.get_ticks_msec() - _start_ms) / 1000.0


func talk_open() -> bool:
	return talk != null and talk.is_open()


func _talk(key: String, then := Callable(), on_line := Callable()) -> void:
	var lines := []
	for ln in LINES[key]:
		lines.append({"speaker": SPEAKER, "text": fill_keys(tr(ln[0])), "face": ln[1]})
	_talking = true
	_after = then
	_on_line = on_line
	hints.visible = false
	_hud_bottom(false)
	talk.say(lines)


func _on_talk_done() -> void:
	_talking = false
	_on_line = Callable()
	if hints:
		hints.visible = true
	_hud_bottom(true)
	var f := _after
	_after = Callable()
	if f.is_valid() and not _ending:
		f.call()


func _hud_bottom(on: bool) -> void:
	for c in game.hud.get_children():
		if c is SlotBar:
			(c as CanvasItem).visible = on


static func fill_keys(s: String) -> String:
	if s.contains("{move}"):
		var ks: Array = []
		for a in [&"move_up", &"move_left", &"move_down", &"move_right"]:
			ks.append(key_label(a))
		var short: bool = ks.all(func(k): return str(k).length() == 1)
		s = s.replace("{move}", "".join(ks) if short else "/".join(ks))
	return s.replace("{dash}", key_label(&"dash"))


static func key_label(action: StringName) -> String:
	var keys: Array = Keys.keys_of(action)
	if keys.is_empty():
		return "?"
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(keys[0] as Key)
	return Keys.key_name(keys[0])


func _go(s: int) -> void:
	step = s
	_step_game_t = game.time
	_sub = 0
	_sub_t = game.time
	hints.clear()
	step_started.emit(s, real_seconds(), game.time)
	if s != Step.MOVE:
		Audio.play_sfx("tutorial_step")
	match s:
		Step.MOVE:
			_talk("hello", func():
				_moved = 0.0
				hints.move_keys(game.player))
		Step.DASH:
			_talk("dash", func():
				_dashed = false
				hints.keycap(&"dash", _around_player, "left")
				hints.keycap(&"dash", _around_player, "right", INF, true))
		Step.SMASH:
			_talk("smash", func():
				if is_instance_valid(clam):
					clam.max_hp = CLAM_HP
					clam.hp = CLAM_HP
					_sparkle(clam)
				_smack_keys())
		Step.WARN:
			game.boss_warning(false)
			Audio.play_sfx("boss_warning")
			_foes = _ring("clownfish", WARN_FISH, 12.0, 0.6)
		Step.GATHER:
			_talk("gather", _after_gather_talk, _gather_line)
		Step.CRAFT:
			_top_up()
			_craft_hint = ""
			_craft_opened = false
			_talk("craft")
		Step.SHARK:
			_talk("shark", func():
				_sub = 1
				_sub_t = game.time
				game.boss_incoming(_types["shark"], func(e): _shark = e))
		Step.EXIT:
			_talk("done", func():
				_sub = 1
				_sub_t = game.time)
		Step.END:
			_end(false)


func _process(delta: float) -> void:
	if game == null or _ending:
		return
	var p: Vector3 = game.player.global_position
	_moved += Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length()
	_last_pos = p
	if _talking:
		return
	match step:
		Step.MOVE:
			if _moved >= MOVE_DIST:
				_go(Step.DASH)
		Step.DASH:
			if _dashed:
				_go(Step.SMASH)
		Step.SMASH:
			if not is_instance_valid(clam) or clam.get("popped"):
				if _sub == 0:
					_sub = 1
					_sub_t = game.time
					hints.clear()
				elif _sub == 1 and game.time - _sub_t >= SMASH_LINGER:
					_sub = 2
					_talk("smashed", func(): _go(Step.WARN))
		Step.WARN:
			_tick_warn()
		Step.GATHER:
			_tick_gather()
		Step.CRAFT:
			_craft_hints()
		Step.SHARK:
			_tick_shark()
		Step.EXIT:
			if _sub == 1 and game.time - _sub_t >= EXIT_WAIT:
				_go(Step.END)


func _physics_process(_delta: float) -> void:
	if game == null or _ending or not is_instance_valid(clam) or clam.get("popped"):
		return
	var pl: Node3D = game.player
	var d: Vector3 = pl.global_position - clam.global_position
	d.y = 0.0
	var r: float = CLAM_R + float(pl.get("hit_radius") if pl.get("hit_radius") != null else 0.8) * 0.8
	if d.length() < r:
		var n := d.normalized() if d.length_squared() > 0.0001 else Vector3.BACK
		pl.global_position += n * (r - d.length())
		var v: Vector3 = pl.velocity
		pl.velocity = v - n * minf(v.dot(n), 0.0)


func _tick_warn() -> void:
	match _sub:
		0:
			if game.time - _sub_t >= WARN_LEAD:
				_sub = 1
				_talk("warn", _after_warn_talk, _warn_line)
		2:
			if _alive(_foes) == 0 or game.time - _sub_t > WARN_TIME_MAX:
				_free(_foes)
				_foes = []
				_go(Step.GATHER)


func _warn_line(i: int) -> void:
	if i == 1:
		_give_pistol()


func _after_warn_talk() -> void:
	_give_pistol()
	_sub = 2
	_sub_t = game.time
	hints.arcs(game.player, 3.0)


func _gather_line(i: int) -> void:
	if i == 0:
		_swarm = _ring("clownfish", SWARM_SIZE, SWARM_RING, TAU)
	elif i == 1:
		_spawn_gather()


func _after_gather_talk() -> void:
	if _junk.is_empty():
		_spawn_gather()
	_sub_t = game.time
	for j in _junk:
		_sparkle(j)
	_smack_keys()


func _give_pistol() -> void:
	if game.weapons.has_pistol():
		return
	game.weapons.set_pistol(true)
	Audio.play_sfx("toast_new_weapon")


func _tick_gather() -> void:
	var broken := _junk.all(func(j): return not is_instance_valid(j) or j.get("popped"))
	var got := GATHER_JUNK.all(func(m): return int(game.crafting.bag.get(m, 0)) >= 1)
	if broken and got:
		if _sub == 0:
			_sub = 1
			_sub_t = game.time
			hints.clear()
		elif game.time - _sub_t >= CRAFT_AFTER:
			_go(Step.CRAFT)
	elif _sub == 0 and game.time - _step_game_t > GATHER_HELP_AFTER:
		_top_up()
		_go(Step.CRAFT)


func _tick_shark() -> void:
	match _sub:
		1:
			if _shark != null and is_instance_valid(_shark) and game.time - _sub_t >= SHARK_TALK_AFTER + 1.0:
				_sub = 2
				_talk("alone", func():
					_sub = 3
					_sparkle(_shark))
		3:
			if _shark == null or not is_instance_valid(_shark) or _shark.dead:
				_sub = 4
				_sub_t = game.time
				hints.clear()
		4:
			if game.time - _sub_t >= EXIT_AFTER:
				_free(_swarm)
				_swarm = []
				_go(Step.EXIT)


func _craft_hints() -> void:
	var ui: Control = game.craft_ui
	if ui == null:
		if not _craft_opened:
			game.open_crafting()
			_craft_opened = game.craft_ui != null
			return
		if game.run_crafts.is_empty():
			Loadout.give_weapon(game, RECIPE)
		_go(Step.SHARK)
		return
	var made: bool = not game.crafting.crafted.is_empty() or game.weapons.weapon_level(Recipes.get_recipe(RECIPE).item) > 0
	var want := ""
	if made:
		want = "close"
	elif str(ui.get("picked")) != RECIPE:
		want = "recipe"
	elif game.crafting.current_match().get("id", "") != RECIPE:
		want = "place:" + str(_next_place())
	else:
		want = "craft"
	if want == _craft_hint:
		return
	_craft_hint = want
	hints.clear()
	match want:
		"recipe":
			hints.sparkle(func(): return _ui_part(&"_recipe_stickers", RECIPE))
			hints.finger(func(): return _ui_part(&"_recipe_stickers", RECIPE))
		_ when want.begins_with("place:"):
			var i := int(want.get_slice(":", 1))
			if i >= 0:
				var m: String = Recipes.pattern_cells(Recipes.get_recipe(RECIPE))[i]
				var tex := UiIcon.tex(Crafting.icon_of(m))
				hints.drag_drop(func(): return _ui_part(&"_mats", m), func():
					var cells: Variant = _ui_part(&"_cells")
					return cells[i] if cells is Array and i < cells.size() else null, tex)
		"craft":
			hints.finger(func(): return _ui_part(&"_craft"))
			hints.sparkle(func(): return _ui_part(&"_craft"))
		"close":
			hints.finger(func(): return _ui_part(&"_close"))


func _end(skipped: bool) -> void:
	if _ending:
		return
	_ending = true
	hints.clear()
	if talk:
		talk.close()
	var first := pay()
	if first and not skipped:
		game.hud.toast("+%d" % SEAWEED, "seaweed")
		Audio.play_sfx("level_up")
	game.over = true
	finished.emit(skipped)
	if leave_scene == "":
		return
	if skipped:
		game.go_to(leave_scene)
	else:
		game.go_to(leave_scene)


func pay() -> bool:
	if _paid:
		return false
	_paid = true
	var rec := get_node_or_null("/root/Records")
	var first: bool = rec != null and not rec.flag("tutorial_done")
	if first:
		rec.add_seaweed(SEAWEED)
	if rec:
		rec.set_flag("tutorial_done")
	game._save_progress(true, false)
	return first


func skip() -> void:
	step_started.emit(Step.END, real_seconds(), game.time)
	_end(true)


func bot_target() -> Variant:
	match step:
		Step.SMASH:
			if is_instance_valid(clam) and not clam.get("popped"):
				return clam.global_position
		Step.GATHER:
			for j in _junk:
				if is_instance_valid(j) and not j.get("popped"):
					return j.global_position
	return null


func bot_smack() -> bool:
	return not _talking and step in [Step.SMASH, Step.GATHER] and bot_target() != null


func _clear_floor() -> void:
	if game.melee == null:
		return
	for j in game.melee.junk:
		if is_instance_valid(j):
			j.queue_free()
	game.melee.junk.clear()
	for b in game.melee.breakables:
		if is_instance_valid(b):
			b.queue_free()
	game.melee.breakables.clear()


func _spawn_clam() -> Node3D:
	if game.melee == null:
		return null
	var r: Region = RunConfig.load_region(1)
	var set_id := str(r.big_target_set) if r != null and PLANET.SETS.has(str(r.big_target_set)) else "clams"
	var kinds: Dictionary = PLANET.set_kinds(set_id)
	if kinds.is_empty():
		return null
	var k: String = str(kinds.keys()[0])
	var p: Node3D = PLANET.new()
	p.name = "BigTarget"
	p.setup(game, k, CLAM_R, set_id)
	game.add_child(p)
	var at: Vector3 = game.player.global_position * Vector3(1, 0, 1) + CLAM_AT
	p.global_position = game.arena.confine(at, CLAM_R + 3.0)
	p.max_hp = 1.0e9
	p.hp = p.max_hp
	game.melee.junk.append(p)
	return p


func _spawn_gather() -> void:
	_junk.clear()
	if game.melee == null:
		return
	var p: Vector3 = game.player.global_position
	var fwd := _facing()
	var right: Vector3 = Vector3.UP.cross(fwd).normalized()
	for i in GATHER_JUNK.size():
		var side := -1.0 if i == 0 else 1.0
		var j: Node3D = game.melee.place_junk(game.arena.confine(p + fwd * GATHER_AHEAD + right * side * GATHER_SPREAD, 1.0), GATHER_JUNK[i])
		j.set("sure_drop", true)
		j.set("keep", true)
		_junk.append(j)


func _sparkle(target: Node3D) -> void:
	var wr: WeakRef = weakref(target)
	hints.sparkle(func():
		var obj: Variant = wr.get_ref()
		return obj if obj != null and is_instance_valid(obj) and not obj.get("popped") and not obj.get("dead") else null)


func _smack_keys() -> void:
	hints.keycap(&"smack", _around_player, "left")
	hints.keycap(&"smack", _around_player, "right", INF, true)


func _facing() -> Vector3:
	var fwd: Vector3 = -game.player.global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD


func _ring(id: String, n: int, r: float, spread: float) -> Array:
	var out := []
	var t: EnemyType = _types[id]
	var p: Vector3 = game.player.global_position
	var a0 := randf() * TAU
	for i in n:
		var a := a0 + (spread * (float(i) / maxf(n - 1, 1) - 0.5) if spread < TAU - 0.01 else TAU * i / n)
		var at: Vector3 = game.arena.confine(p + Vector3(cos(a), 0, sin(a)) * r, 1.0)
		out.append(game._spawn_enemy(t, at))
	return out


func _alive(list: Array) -> int:
	return list.filter(func(e): return is_instance_valid(e) and not e.dead).size()


func _free(list: Array) -> void:
	for e in list:
		if is_instance_valid(e) and not e.dead:
			e.queue_free()


func _top_up() -> void:
	var cr: Crafting = game.crafting
	for m in GATHER_JUNK:
		if int(cr.bag.get(m, 0)) < 1:
			cr.add(m)
	cr.sync()


func _next_place() -> int:
	var want := Recipes.pattern_cells(Recipes.get_recipe(RECIPE))
	for i in 9:
		if want[i] != "" and game.crafting.grid[i] != want[i]:
			return i
	return -1


func _ui_part(member: StringName, key := "") -> Variant:
	var ui: Control = game.craft_ui
	if ui == null:
		return null
	var v: Variant = ui.get(member)
	if key != "" and v is Dictionary:
		v = (v as Dictionary).get(key)
	return v
