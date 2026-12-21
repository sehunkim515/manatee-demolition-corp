extends Node3D

const ENEMY := preload("res://scripts/enemies/enemy.gd")
const HUD := preload("res://scripts/game/hud.gd")
const INVENTORY := preload("res://scripts/ui/inventory_screen.gd")
const WEAPONS := preload("res://scripts/player/weapon_slots.gd")
const LOW_HP := 0.25
const CHEST := preload("res://scripts/game/chest.gd")
const CHEST_BANNER := preload("res://scripts/ui/chest_banner.gd")
const CRAFT_SCREEN := preload("res://scenes/ui/craft.tscn")
const LEVELUP := preload("res://scripts/ui/sandbox/levelup_a.gd")
const CRAFT_BURST_RADIUS := 7.0
const CRAFT_BURST_DAMAGE := 8.0
const CELL := 2.0

@export_group("Run")
@export var run_length := 900.0
@export var start_time := 0.0
@export var max_enemies := 150
@export var spawn_radius := 18.0
@export var despawn_radius := 34.0

@export_group("Enemy types")
@export var clownfish: EnemyType = preload("res://data/enemies/clownfish.tres")
@export var fish_brown: EnemyType = preload("res://data/enemies/fish_brown.tres")
@export var fish_blue: EnemyType = preload("res://data/enemies/fish_blue.tres")
@export var shark: EnemyType = preload("res://data/enemies/shark.tres")
@export var manta_ray: EnemyType = preload("res://data/enemies/manta_ray.tres")
@export var whale: EnemyType = preload("res://data/enemies/whale.tres")
@export var mackerel: EnemyType = preload("res://data/enemies/mackerel.tres")
@export var pufferfish: EnemyType = preload("res://data/enemies/pufferfish.tres")
@export var jellyfish: EnemyType = preload("res://data/enemies/jellyfish.tres")
@export var blue_marlin: EnemyType = preload("res://data/enemies/blue_marlin.tres")
@export var anglerfish: EnemyType = preload("res://data/enemies/anglerfish.tres")
@export var giant_octopus: EnemyType = preload("res://data/enemies/giant_octopus.tres")
@export var crab: EnemyType = preload("res://data/enemies/crab.tres")
@export var eel: EnemyType = preload("res://data/enemies/eel.tres")

@export_group("Spawn timeline")
@export var swarm_rate_start := 3.0
@export var swarm_rate_per_min := 0.35
@export var opening_swarm := 1.0
@export var opening_ramp := 0.0
@export var brown_from := 0.0
@export var mackerel_from := 20.0
@export var wave_first := 15.0
@export var wave_every := 25.0
@export var wave_size := Vector2i(12, 20)
@export var blue_from := 180.0
@export var puffer_from := 210.0
@export var jelly_from := 300.0
@export var crab_from := 240.0
@export var eel_from := 390.0
@export var mid_boss_times: Array[float] = [120.0, 270.0, 420.0, 570.0, 720.0]
@export var mid_boss_order: Array[String] = ["shark", "blue_marlin", "anglerfish", "shark", "anglerfish"]
@export var mid_boss_repeat_hp := 0.6
@export var manta_from := 360.0
@export var manta_every := 12.0
@export var whale_at := 810.0
@export var octopus_at := 825.0

@export_group("Endless")
@export var endless_from := 900.0
@export var endless_step := 180.0
@export var endless_hp := 1.15
@export var endless_swarm := 1.1
@export var endless_bosses: Array[String] = ["shark", "blue_marlin", "anglerfish", "whale", "giant_octopus"]

@export_group("Pearls")
@export var magnet_radius := 2.6
@export var collect_radius := 0.8
@export var first_goal := 5
@export var goal_step := 7
const BT_FIRST_GOAL := 34
const BT_GOAL_STEP := 12

var time := 0.0
var kills := 0
var boss_kills := 0
var codex_kills := {}
var run_crafts := {}
var misfires := 0
var fast_mid_bosses := 0
var first_hit_at := -1.0
var best_weapon_level := 0
var slots_filled := false
var elements_used := {}
var weapon_damage := {}
var dmg_src := ""
const FAST_BOSS_ACH := 30.0
var _progress_saved := false
var pearls := 0
var level := 1
var xp := 0
var pearl_goal := 8
var magnet_bonus := 0.0
var decoys: Array = []
var weapons: Node3D
var levelup_ui: Control
var rerolls_left := 0
var crafting: Crafting
var craft_ui: Control
var inventory: Control
var _note_from_inventory := false
var _pending_levels := 0
var _hitstop_until := 0
var over := false
var arena: Node3D
var hazards: HazardDirector
const PLANETS := preload("res://scripts/game/planet_director.gd")
var planets: Node = null
var chests: ChestDirector
var melee: Melee
var boss_fight: BossFight
var spawner: SpawnDirector
var waves_elites_chains_on := false
var big_targets_on := false
var elites_on := false
var chains := 0
var chain_best := 0
var elites_down := 0
var player: Node3D
var camera: Camera3D
var hud: CanvasLayer
var fx_root: Node3D

var _enemies: Node3D
var _pearl_root: Node3D
var _pearls: Array = []
var _grid := {}

var endless := false
var _prev_best := 0.0
var _best_passed := false
var stage: Stage = null
var region: Region = null
var hard: HardMode = null
var stars := 0
var min_hp := 0
var junk_broken := 0
var big_broken := {}
var junk_chain_best := 0
var metal_broken := 0
var dropped_broken := 0
var best_multi_kill := 0
var _burst := [-99.0, 0]
var hp_hold_best := 0.0
var _hp_hold_from := 0.0
var mid_boss_slow := false
var region_boss_killed := false
const BOSS_LEAD := 1.0
var _incoming: Array = []
var _boss_watch: Array = []
var _config_applied := false
var custom := false
var no_rewards := false
var daily_rules := {}
var game_speed := 1.0
var pearl_mult := 1
var materials_got := 0
var chests_opened := 0
var chest_seaweed := 0
var buff_damage := 1.0
var pearl_double := 0.0
var chest_mult := 1
var _custom_enemies := false
var _custom_pool: Array = []
var _custom_types := {}
var challenge := 0
var challenge_hp := 1.0
var challenge_swarm := 1.0
var challenge_speed := 1.0
var challenge_junk_hp := 1.0
var challenge_chest_gap := 1.0
var challenge_note := ""
var _fast_types := {}
var rescue: Rescue = null
var tutorial: Tutorial = null
var _custom_ids := {}
var _custom_elites: Array = []


func _enter_tree() -> void:
	if _config_applied:
		return
	_config_applied = true
	RunSetup.configure(self)


func _ready() -> void:
	time = start_time
	Audio.run_started(_playlist())
	Audio.prefetch_boss_music(_boss_types().map(func(t: EnemyType) -> String: return t.music))
	ArtLook.watch(self)
	Quality.apply(self)
	Settings.quality_changed.connect(func() -> void: Quality.apply(self))
	_warm_craft_screen.call_deferred()
	player = $Manatee
	camera = $Camera
	arena = $Arena
	player.arena = arena
	player.position = Vector3(arena.start.x, player.position.y, arena.start.y)
	camera.global_position = player.position + camera.offset
	Costumes.apply_run(player)
	if hard:
		NightFx.setup(self, hard)
	var h: Vector2 = arena.half_size
	camera.bounds = Rect2(-h.x + 8.0, -h.y + 8.0, (h.x - 8.0) * 2.0, (h.y - 8.0) + (h.y - 4.0))
	_add_key("restart", KEY_R)
	_enemies = _child("Enemies")
	_pearl_root = _child("Pearls")
	fx_root = _child("Fx")
	weapons = WEAPONS.new()
	weapons.name = "Weapons"
	weapons.game = self
	weapons.float_slot_count += Shop.level("slot")
	player.add_child(weapons)
	crafting = Crafting.new()
	crafting.weapons = weapons
	RunSetup.apply_shop(self)
	hud = HUD.new()
	hud.game = self
	add_child(hud)
	inventory = INVENTORY.new()
	inventory.game = self
	hud.add_child(inventory)
	player.hp_changed.connect(hud.set_hp)
	player.hp_changed.connect(_low_hp_sound)
	player.died.connect(_on_player_died)
	player.dashed.connect(_on_dashed)
	var ring := DashRing.new()
	ring.game = self
	hud.add_child(ring)
	hud.move_child(ring, 0)
	hud.set_hp(player.hp, player.max_hp)
	min_hp = player.hp
	player.hp_changed.connect(func(hp: int, _m: int) -> void: min_hp = mini(min_hp, hp))
	_hp_hold_from = time
	player.hp_changed.connect(_hold_hp)
	var last_hp := [player.hp]
	player.hp_changed.connect(func(hp: int, _m: int) -> void:
		if hp < last_hp[0] and first_hit_at < 0.0:
			first_hit_at = time
		last_hp[0] = hp)
	pearl_goal = first_goal
	hud.set_pearls(0, pearl_goal, level)
	spawner = SpawnDirector.attach(self)
	var haz_list: Array = []
	if hard:
		haz_list = hard.hazards if not hard.hazards.is_empty() else (region.hazards if region else [])
	hazards = HazardDirector.attach(self, haz_list)
	RunSetup.apply_loadout(self)
	crafting.material_gained.connect(_on_material_gained)
	chests = ChestDirector.attach(self)
	melee = Melee.attach(self)
	boss_fight = BossFight.attach(self)
	var bt_mode := stage != null or endless or custom
	big_targets_on = region != null and region.big_targets and bt_mode and challenge == 0 and not PLANETS.test_off and daily_rules.is_empty() and not RunConfig.is_tutorial()
	planets = PLANETS.attach(self)
	if big_targets_on:
		first_goal = BT_FIRST_GOAL
		goal_step = BT_GOAL_STEP
		pearl_goal = first_goal
		hud.set_pearls(xp, pearl_goal, level)
	RunSetup.apply_junk_upgrades(self)
	if endless and not no_rewards and has_node("/root/Records"):
		_prev_best = float(get_node("/root/Records").endless_best.get("time", 0.0))
		hud.set_endless_best(_prev_best)
	if stage != null and not RunConfig.is_tutorial() and not custom and daily_rules.is_empty():
		if stage.intro_card != "" and hard == null:
			_stage_card.call_deferred()
		else:
			_maybe_start_pick.call_deferred()
	if RunConfig.is_tutorial():
		tutorial = Tutorial.new()
		add_child(tutorial)
		tutorial.setup(self)


func _physics_process(delta: float) -> void:
	if over:
		return
	time += delta
	_build_grid()
	_boss_tick()
	spawner.tick(delta)
	_update_pearls(delta)
	if tutorial:
		return
	if endless or custom:
		hud.set_time(time)
		if endless and not no_rewards and not _best_passed and _prev_best > 0.0 and time - start_time > _prev_best:
			_best_passed = true
			hud.flash_best()
			Audio.play_sfx("endless_best")
			print("ENDLESS_BEST passed %.1f at %.1f" % [_prev_best, time - start_time])
		if endless and not no_rewards:
			hud.set_time_note(tr("HUD_ENDLESS_MULT") % String.num(RunScore.endless_mult(time - start_time)
				* RunScore.story_mult(region.id if region else 1, hard != null), 2))
		return
	hud.set_time(maxf(run_length - time, 0.0))
	if challenge > 0:
		return
	if time >= run_length:
		_finish(true)


func player_position() -> Vector3:
	return player.global_position


func chase_point(e: Node3D) -> Vector3:
	for d in decoys:
		if d.lures(e):
			return d.decoy_position()
	return player.global_position


func enemies_in(pos: Vector3, r: float) -> Array:
	var out := []
	var c := Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
	var reach := ceili((r + 2.0) / CELL)
	for dx in range(-reach, reach + 1):
		for dz in range(-reach, reach + 1):
			for e in _grid.get(c + Vector2i(dx, dz), []):
				if not is_instance_valid(e) or e.dead:
					continue
				var d: Vector3 = e.global_position - pos
				d.y = 0.0
				var rr: float = r + e.type.radius
				if d.length_squared() < rr * rr:
					out.append(e)
	return out


func player_radius() -> float:
	return player.hit_radius


func player_touched(e: Node3D) -> void:
	if e.type.bursts_on_touch:
		if player.take_hit(e.type.contact_damage, e.global_position):
			hud.flash_damage()
			camera.shake(0.2)
		e.take_damage(9999.0, Vector3.ZERO, 0.0)
		return
	if player.take_hit(e.type.contact_damage, e.global_position):
		if e.type.slows_on_touch > 0.0:
			player.sting(e.type.slows_on_touch)
			Audio.play_sfx("jelly_sting", e.global_position)
		camera.shake(0.12 + 0.01 * e.type.contact_damage)
		camera.kick(player_position() - e.global_position, 0.2)
		camera.zoom_punch(-1.6)
		hitstop(0.05)
		hud.flash_damage()


func player_bitten(e: Node3D, dmg: int) -> void:
	if player.take_hit(dmg, e.global_position):
		camera.shake(0.35)
		camera.kick(player_position() - e.global_position, 0.3)
		camera.zoom_punch(-2.4)
		hitstop(0.07)
		hud.flash_damage()


func separation(e: Node3D) -> Vector3:
	var p: Vector3 = e.global_position
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	var out := Vector3.ZERO
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var cell: Array = _grid.get(c + Vector2i(dx, dz), [])
			for o in cell:
				if o == e or not is_instance_valid(o) or o.dead:
					continue
				var d: Vector3 = p - o.global_position
				d.y = 0.0
				var r: float = e.type.radius + o.type.radius
				var l2 := d.length_squared()
				if l2 < r * r and l2 > 0.0001:
					var l := sqrt(l2)
					out += d / l * (r - l) * (o.type.radius / r)
	return out.limit_length(0.12) * 0.5


func nearest_enemy(from: Vector3, max_dist: float, accept := Callable()) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist * max_dist
	for e in _enemies.get_children():
		if e.dead:
			continue
		var d: Vector3 = e.global_position - from
		d.y = 0.0
		var l2 := d.length_squared()
		if l2 < best_d and (not accept.is_valid() or accept.call(e.global_position)):
			best_d = l2
			best = e
	return best


func enemy_hit_by(pos: Vector3, r: float) -> Node3D:
	var c := Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for e in _grid.get(c + Vector2i(dx, dz), []):
				if not is_instance_valid(e) or e.dead:
					continue
				var d: Vector3 = e.global_position - pos
				d.y = 0.0
				var rr: float = e.type.radius + r
				if d.length_squared() < rr * rr:
					return e
	return null


func relocate(e: Node3D) -> void:
	var p := offscreen_point()
	e.global_position = Vector3(p.x, e.type.swim_height, p.z)


func enemy_died(e: Node3D) -> void:
	kills += 1
	if time - float(_burst[0]) > Stage.MULTI_KILL_WINDOW:
		_burst = [time, 0]
	_burst[1] = int(_burst[1]) + 1
	best_multi_kill = maxi(best_multi_kill, int(_burst[1]))
	hud.set_kills(kills)
	var cid: String = e.get_meta("codex_id", _custom_ids.get(e.type, e.type.resource_path.get_file().get_basename()))
	if cid != "":
		codex_kills[cid] = int(codex_kills.get(cid, 0)) + 1
	if e.type.mid_boss or e.type.behavior == EnemyType.Behavior.BOSS or e.type.behavior == EnemyType.Behavior.OCTOPUS:
		boss_kills += 1
		if e.type.behavior == EnemyType.Behavior.OCTOPUS:
			if e.type.boss_script == null:
				hud.announce("ANNOUNCE_OCTOPUS_DOWN")
			else:
				hud.announce(tr("ANNOUNCE_DEFEATED") % tr(e.type.display_name))
	if e.has_meta("came_at") and time - float(e.get_meta("came_at")) <= FAST_BOSS_ACH:
		fast_mid_bosses += 1
	if e.has_meta("came_at") and stage and stage.mission == Stage.Mission.FAST_MID_BOSS:
		if time - float(e.get_meta("came_at")) > stage.mission_value:
			mid_boss_slow = true
	_check_achievements()
	if e.has_meta("region_boss") and (stage and stage.boss_stage or challenge > 0):
		region_boss_killed = true
		get_tree().create_timer(1.6).timeout.connect(_finish.bind(true))
	if not big_targets_on:
		for i in e.type.pearls:
			_spawn_pearl(e.global_position, e.type.pearl_value * pearl_mult)
	if e.get("elite"):
		_elite_down(e)
	if e.type.drops_chest:
		for i in chest_mult:
			spawn_chest(Vector3(e.global_position.x + i * 1.6, 0.0, e.global_position.z), true)
		chest_banner(tr("ANNOUNCE_CHEST"), true)
		Audio.play_sfx("chest_appear", e.global_position)


func spawn_chest(at: Vector3, big: bool) -> Node3D:
	var c: Node3D = CHEST.new()
	c.game = self
	c.big = big
	fx_root.add_child(c)
	c.global_position = arena.confine(Vector3(at.x, 0.0, at.z), 1.0)
	return c


func big_chest_loot() -> Array:
	var loot := []
	for i in randi_range(3, 4) + Shop.level("chest"):
		loot.append(Recipes.random_material(crafting.bag, crafting.open_recipes))
	return loot


func chest_opened(big := true) -> void:
	chests_opened += 1
	var loot: Array = big_chest_loot() if big else []
	var firsts := loot.filter(func(id): return is_first_find(str(id)))
	if not loot.is_empty():
		crafting.add_materials(loot)
		Audio.play_item(String(loot[0]))
	if big and not no_rewards and tutorial == null:
		var sw := RunScore.chest_seaweed(region.id if region else 1, hard != null) if stage else RunScore.CHEST_SEAWEED
		chest_seaweed += sw
		hud.toast("+%d" % sw, "seaweed")
	open_crafting(loot, firsts)


func open_crafting(loot: Array = [], firsts: Array = [], read_only := false) -> void:
	if over or craft_ui != null or levelup_ui != null or not player.alive:
		return
	crafting.open(not read_only)
	_note_from_inventory = read_only
	get_tree().paused = true
	var ui := CRAFT_SCREEN.instantiate() as Control
	ui.set("crafting", crafting)
	ui.set("loot", loot)
	ui.set("first_finds", firsts)
	ui.connect("closed", close_crafting)
	craft_ui = ui
	hud.add_child(ui)


func _warm_craft_screen() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if hud == null or craft_ui != null:
		return
	var ui := CRAFT_SCREEN.instantiate() as Control
	ui.set("warmup", true)
	ui.set("crafting", Crafting.new())
	ui.name = "CraftWarmup"
	hud.add_child(ui)
	var tree := get_tree()
	for i in 2:
		await tree.process_frame
	if not is_instance_valid(ui):
		return
	ui.visible = false
	ui.process_mode = Node.PROCESS_MODE_DISABLED


func close_crafting() -> void:
	if craft_ui == null:
		return
	crafting.close()
	if crafting.skipped:
		for id in crafting.reward:
			hud.toast("+ " + Crafting.display_name(id), Crafting.icon_of(id))
		crafting.skipped = false
		crafting.reward = []
	craft_ui.queue_free()
	craft_ui = null
	if levelup_ui == null:
		get_tree().paused = false
	if _note_from_inventory:
		_note_from_inventory = false
		crafting.read_only = false
		if inventory and inventory.can_open():
			inventory.open()
	for item in crafting.dropped:
		if melee != null:
			melee.place_weapon_junk(item, player_position())
	crafting.dropped.clear()
	if not crafting.crafted.is_empty():
		for id in crafting.crafted:
			run_crafts[id] = int(run_crafts.get(id, 0)) + 1
		_note_weapons()
		_check_achievements()
		craft_burst(crafting.crafted.duplicate())
		crafting.crafted.clear()
	if levelup_ui == null:
		if _pending_levels > 0:
			_open_levelup()


func restart() -> void:
	go_to(get_tree().current_scene.scene_file_path)


func go_to(path: String) -> void:
	var fader := get_node_or_null("/root/SceneFader")
	if fader:
		fader.change_scene(path)
	else:
		get_tree().paused = false
		get_tree().change_scene_to_file(path)


func challenge_enemy(e: Node3D) -> void:
	if challenge <= 0:
		return
	if challenge_hp != 1.0:
		e.hp *= challenge_hp
		e.max_hp = e.hp
	if challenge_speed != 1.0 and e.type and not _fast_types.values().has(e.type):
		var base: EnemyType = e.type
		if not _fast_types.has(base):
			var f := base.duplicate() as EnemyType
			f.speed *= challenge_speed
			f.dash_speed *= challenge_speed
			_custom_ids[f] = _custom_ids.get(base, base.resource_path.get_file().get_basename())
			_fast_types[base] = f
		e.type = _fast_types[base]


func _spawn_enemy(t: EnemyType, pos: Vector3) -> Node3D:
	return spawner.spawn_enemy(t, pos)


func _pick_swarm() -> EnemyType:
	return spawner.pick_swarm()


func endless_stage() -> int:
	return spawner.endless_stage() if spawner else 0


func hp_mult() -> float:
	return spawner.hp_mult()


func swarm_mult() -> float:
	return spawner.swarm_mult()


func summon_ring(t: EnemyType, n: int, r: float) -> void:
	var p := player_position()
	var a0 := randf() * TAU
	for i in n:
		if _enemies.get_child_count() >= max_enemies:
			break
		var a := a0 + i * TAU / n
		var at: Vector3 = arena.confine(p + Vector3(cos(a), 0, sin(a)) * r, 1.0)
		_spawn_enemy(t, at)
		Fx.smoke(fx_root, Vector3(at.x, 0.8, at.z))
	camera.shake(0.15)


func offscreen_point(margin := 2.0) -> Vector3:
	var pp := player.global_position
	var v: Vector3 = player.velocity
	for i in 24:
		var a := randf() * TAU
		if v.length() > 0.5 and randf() < 0.5:
			a = atan2(v.z, v.x) + randf_range(-0.9, 0.9)
		var p := pp + Vector3(cos(a), 0, sin(a)) * randf_range(spawn_radius, spawn_radius + 12.0)
		p.y = 0.0
		if arena.is_free(p, margin) and not seen(p):
			return p
	for i in 24:
		var p: Vector3 = arena.random_point(margin)
		if arena.is_free(p, margin) and not seen(p):
			return p
	var far := Vector3(-signf(pp.x) * (arena.half_size.x - margin), 0, -signf(pp.z) * (arena.half_size.y - margin))
	return arena.confine(far, margin)


func seen(p: Vector3) -> bool:
	for o in [Vector3.ZERO, Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
		if camera.is_position_in_frustum(p + o + Vector3.UP):
			return true
	return false


func _build_grid() -> void:
	_grid.clear()
	for e in _enemies.get_children():
		if e.dead or e.type == null:
			continue
		var p: Vector3 = e.global_position
		var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		if _grid.has(c):
			_grid[c].append(e)
		else:
			_grid[c] = [e]


func _spawn_pearl(pos: Vector3, value: int) -> void:
	if pearl_double > 0.0 and randf() < pearl_double:
		value *= 2
	var m := MeshInstance3D.new()
	m.mesh = Fx.pearl_mesh(value > 1)
	_pearl_root.add_child(m)
	m.global_position = Vector3(pos.x, 1.0, pos.z)
	var v := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(1.0, 2.5)
	_pearls.append({"node": m, "vel": v, "value": value, "t": randf() * TAU, "pull": false, "recoil_t": 0.0, "pull_t": 0.0})


func pull_pearls_in(at: Vector3, r: float) -> void:
	var r2 := r * r
	for d in _pearls:
		if d.pull:
			continue
		var n: Node3D = d.node
		if n and is_instance_valid(n):
			var delta := n.global_position - at
			delta.y = 0.0
			if delta.length_squared() <= r2:
				d.pull = true
				d.recoil_t = 0.0
				d.pull_t = 0.15


func pearl_spot(from: Vector3, reach: float, least: int) -> Variant:
	var near := magnet_radius + magnet_bonus + 0.5
	var loose: Array[Vector3] = []
	for d in _pearls:
		var n: Node3D = d.node
		if d.pull or not is_instance_valid(n):
			continue
		var dist := Vector2(n.global_position.x - from.x, n.global_position.z - from.z).length()
		if dist > near and dist < reach:
			loose.append(n.global_position)
			if loose.size() >= 40:
				break
	var best: Variant = null
	var best_n := least - 1
	for a in loose:
		var c := 0
		for b in loose:
			if a.distance_to(b) < 2.5:
				c += 1
		if c > best_n:
			best_n = c
			best = a
	return best


func _update_pearls(delta: float) -> void:
	var pp := player.global_position
	for i in range(_pearls.size() - 1, -1, -1):
		var d: Dictionary = _pearls[i]
		var n: Node3D = d.node
		d.t += delta
		var to := pp - n.global_position
		to.y = 0.0
		var dist := to.length()
		var hop_y := 0.0
		if player.alive and (d.pull or dist < magnet_radius + magnet_bonus):
			if not d.pull:
				d.pull = true
				d.recoil_t = 0.09
				d.pull_t = 0.0
				var away := -to.normalized() if dist > 0.01 else Vector3.BACK
				d.vel = away * 4.4
			elif d.recoil_t > 0.0:
				d.recoil_t = maxf(d.recoil_t - delta, 0.0)
				d.vel = (d.vel as Vector3).lerp(Vector3.ZERO, 1.0 - exp(-10.0 * delta))
				hop_y = sin((1.0 - d.recoil_t / 0.09) * PI) * 0.25
			else:
				d.pull_t += delta
				var pull_spd := minf(22.0, 8.0 + d.pull_t * 36.0)
				d.vel = (d.vel as Vector3).lerp(to.normalized() * pull_spd, 1.0 - exp(-12.0 * delta))
		else:
			d.vel = (d.vel as Vector3).lerp(Vector3.ZERO, 1.0 - exp(-3.0 * delta))
		var p: Vector3 = n.global_position + d.vel * delta
		if not d.pull:
			p = arena.confine(p, 0.3)
		p.y = 1.0 + sin(d.t * 3.0) * 0.08 + hop_y
		n.global_position = p
		n.rotation.y += delta * 2.0
		if player.alive and dist < collect_radius:
			pearls += d.value
			xp += d.value
			while xp >= pearl_goal:
				xp -= pearl_goal
				level += 1
				pearl_goal += goal_step
				_pending_levels += 1
			hud.set_pearls(xp, pearl_goal, level)
			if _pending_levels > 0 and levelup_ui == null:
				_open_levelup.call_deferred()
			_pearls.remove_at(i)
			_absorb(n)


var materials_from_junk := 0
func collect_material(m: String) -> void:
	if not Recipes.MATERIALS.has(m):
		return
	crafting.add(m)
	materials_from_junk += 1
	Audio.play_sfx("junk_material_in", player.global_position)
	Fx.twinkle(fx_root, player.global_position + Vector3(0, 0.5, 0))


func give_material(m: String) -> void:
	crafting.add(m)
	hud.toast("+ " + tr(Recipes.MATERIALS[m].name), Recipes.MATERIALS[m].icon)


const ELITE_PEARLS := 3
const ELITE_PEARL_VALUE := 2
const ELITE_MATERIAL := 0.25
func _elite_down(e: Node3D) -> void:
	elites_down += 1
	for i in (0 if big_targets_on else ELITE_PEARLS):
		var off := Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(-0.8, 0.8))
		_spawn_pearl(e.global_position + off, ELITE_PEARL_VALUE * pearl_mult)
	var m := ""
	if big_targets_on or randf() < ELITE_MATERIAL:
		m = Recipes.random_material(crafting.bag, crafting.open_recipes)
	if m != "":
		give_material(m)
	Fx.foam(fx_root, e.global_position + Vector3.UP * 0.4, 2.2)
	camera.shake(0.12)
	print("ELITE down %s t=%.1f took=%.1fs fight=%.1fs mat=%s" % [e.sound_id, time,
		time - float(e.get_meta("elite_at", time)), time - float(e.get_meta("elite_hit", time)), m])


const CHAIN_GAP := 1.0
func chain_hit(target: Node3D, chain: Dictionary) -> void:
	if time - float(chain.last) > CHAIN_GAP:
		chain.n = 0
	chain.n = int(chain.n) + 1
	chain.last = time
	chains += 1
	chain_best = maxi(chain_best, int(chain.n))
	var at := target.global_position + Vector3.UP * 0.5
	Fx.spark(fx_root, at)
	if int(chain.n) >= 3:
		Fx.foam(fx_root, at, 0.9 + 0.15 * mini(int(chain.n), 6))
		camera.shake(0.05 + 0.02 * mini(int(chain.n), 6))
		print("CHAIN x%d t=%.1f" % [chain.n, time])


func hitstop(sec: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _hitstop_until + 90 or get_tree().paused:
		return
	_hitstop_until = now + int(sec * 1000.0)
	Engine.time_scale = 0.05
	get_tree().create_timer(sec, true, false, true).timeout.connect(func(): Engine.time_scale = game_speed)


func sweep_pearls(center: Vector3, r: float) -> void:
	for d in _pearls:
		var n: Node3D = d.node
		if n.global_position.distance_to(center) < r:
			d.pull = true


func craft_burst(ids: Array) -> void:
	var p := player_position()
	for e in enemies_in(p, CRAFT_BURST_RADIUS):
		var away: Vector3 = e.global_position - p
		away.y = 0.0
		e.take_damage(CRAFT_BURST_DAMAGE, away.normalized(), 14.0)
	Fx.squeak_pop(fx_root, p, CRAFT_BURST_RADIUS)
	camera.shake(0.3)
	camera.zoom_punch(2.4)
	hitstop(0.08)
	weapons.fire_crafted(ids)


func add_weapon_damage(src: String, amount: float) -> void:
	if src != "" and amount > 0.0:
		weapon_damage[src] = float(weapon_damage.get(src, 0.0)) + amount


func on_enemy_hit(e: Node3D, amount: float, push_dir: Vector3) -> void:
	if dmg_src != "" and melee != null:
		melee.weapon_wear(e.global_position, amount)
	if amount >= 15.0 and fx_root:
		Fx.spark(fx_root, e.global_position + Vector3(0.0, 0.6, 0.0))
	if amount >= 18.0:
		camera.kick(push_dir, 0.04)


func _absorb(n: Node3D) -> void:
	Audio.play_sfx("pearl")
	var start := n.global_position
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		var to: Vector3 = player.global_position
		n.global_position = start.lerp(to, k * k)
		n.scale = Vector3.ONE * (1.0 - 0.85 * k), 0.0, 1.0, 0.14)
	tw.tween_callback(func() -> void:
		Fx.twinkle(fx_root, player.global_position + Vector3(0, 0.5, 0))
		n.queue_free())


func _on_material_gained(_id: String, n: int) -> void:
	materials_got += n


func craft_chances() -> int:
	return chests_opened


func _open_levelup() -> void:
	if _pending_levels <= 0 or over or levelup_ui != null or craft_ui != null or not player.alive:
		return
	Audio.play_sfx("level_up")
	var options: Array = tutorial.levelup_options() if tutorial else []
	if options.is_empty():
		options = weapons.level_options(3)
	if options.is_empty():
		_pending_levels = 0
		return
	_pending_levels -= 1
	get_tree().paused = true
	levelup_ui = LEVELUP.new()
	levelup_ui.options = options
	levelup_ui.chosen.connect(_on_levelup_chosen.bind(options))
	hud.add_child(levelup_ui)
	_mark_first_finds(levelup_ui, options)
	if rerolls_left > 0:
		var rb := Button.new()
		rb.theme = preload("res://assets/ui/menu_theme.tres")
		rb.text = "%s (%d)" % [tr("LVUP_REROLL"), rerolls_left]
		rb.focus_mode = Control.FOCUS_NONE
		rb.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 48)
		rb.grow_horizontal = Control.GROW_DIRECTION_BOTH
		rb.grow_vertical = Control.GROW_DIRECTION_BEGIN
		rb.pressed.connect(reroll_levelup)
		levelup_ui.reroll_requested.connect(reroll_levelup)
		levelup_ui.add_child(rb)


func _boss_types() -> Array[EnemyType]:
	var out: Array[EnemyType] = []
	for p in get_property_list():
		var v = get(p.name)
		if v is EnemyType and not out.has(v) and (v.mid_boss or v.behavior == EnemyType.Behavior.BOSS
				or v.behavior == EnemyType.Behavior.OCTOPUS):
			out.append(v)
	return out


func boss_incoming(t: EnemyType, after = null) -> void:
	if t == null:
		return
	var sid := t.resource_path.get_file().get_basename()
	if _custom_ids is Dictionary and _custom_ids.has(t):
		sid = _custom_ids[t]
	Audio.play_sfx("whale_appear" if sid == "whale" else "boss_warning")
	boss_warning(not t.mid_boss, tr("ANNOUNCE_APPEARS") % tr(t.display_name))
	print("BOSS_WARN %s t=%.2f" % [sid, time])
	_incoming.append([time + BOSS_LEAD, t, after, time])


func _boss_tick() -> void:
	for i in range(_incoming.size() - 1, -1, -1):
		var inc: Array = _incoming[i]
		if time < inc[0]:
			continue
		_incoming.remove_at(i)
		var e := ENEMY.new()
		e.set_meta("boss_warned", true)
		_enemies.add_child(e)
		e.setup(inc[1], self, boss_edge_point(inc[1].radius))
		if endless_stage() > 0:
			e.hp *= hp_mult()
			e.max_hp = e.hp
		if hard:
			e.hp *= hard.enemy_hp
			e.max_hp = e.hp
		challenge_enemy(e)
		if inc[2] is Callable:
			inc[2].call(e)
		print("BOSS_SPAWN %s t=%.2f lead=%.2f dist=%.1f" % [e.sound_id, time, time - inc[3],
				e.global_position.distance_to(player.global_position)])
		_boss_watch.append([e, inc[3]])
	for i in range(_boss_watch.size() - 1, -1, -1):
		var e = _boss_watch[i][0]
		if not is_instance_valid(e) or e.dead:
			_boss_watch.remove_at(i)
		elif camera.is_position_in_frustum(e.global_position + Vector3.UP):
			print("BOSS_SEEN %s t=%.2f after_warn=%.2f" % [e.sound_id, time, time - _boss_watch[i][1]])
			_boss_watch.remove_at(i)


func boss_edge_point(r := 1.0) -> Vector3:
	var pp := player.global_position
	var v: Vector3 = player.velocity
	for i in 16:
		var a := randf() * TAU
		if v.length() > 0.5 and randf() < 0.5:
			a = atan2(v.z, v.x) + randf_range(-0.9, 0.9)
		var dir := Vector3(cos(a), 0, sin(a))
		var d := 6.0
		while d < 40.0:
			var p := pp + dir * d
			p.y = 0.0
			if not camera.is_position_in_frustum(p + Vector3.UP):
				p += dir * r
				if arena.is_free(p, 2.0):
					return p
				break
			d += 0.75
	return offscreen_point()


func boss_warning(big := false, subtitle := "") -> void:
	if hud == null or over or hud.has_node("BossWarning"):
		return
	var w := BossWarning.new()
	w.name = "BossWarning"
	w.game = self
	w.big = big
	w.subtitle = subtitle
	hud.add_child(w)


func chest_banner(text := "", big := false) -> void:
	if hud == null or over:
		return
	var prev := hud.get_node_or_null("ChestBanner")
	if prev:
		prev.queue_free()
	var b := CHEST_BANNER.new()
	b.name = "ChestBanner"
	b.title = text
	b.big = big
	hud.add_child(b)


func _mark_first_finds(ui: Node, options: Array) -> void:
	var cards: Array = ui.get("_items")
	for i in mini(options.size(), cards.size()):
		var id := str(options[i].get("id", ""))
		if is_first_find(id):
			cards[i].add_child(FirstFind.make())


func is_first_find(id: String) -> bool:
	id = id.trim_prefix("mat:")
	if id.begins_with("up:"):
		return false
	if id == "" or id == "pistols" or custom or not has_node("/root/Records"):
		return false
	if crafting and crafting.found_items.has(id):
		return false
	if weapons and weapons.levels.has(id):
		return false
	return not get_node("/root/Records").has_seen(id)


func _maybe_start_pick() -> void:
	if Shop.level("start_pick") > 0:
		_start_pick()


func _stage_card() -> void:
	if not is_inside_tree():
		return
	get_tree().paused = true
	print("STAGE_CARD %s %s" % [stage.id, stage.intro_card])
	StageCard.open(hud, stage, func() -> void:
		get_tree().paused = false
		_maybe_start_pick())


func _start_pick() -> void:
	var pool := RunSetup.start_pool(stage, region.id if region else 1)
	pool.shuffle()
	var options := []
	for rid in pool.slice(0, 3):
		var r := Recipes.get_recipe(rid)
		var o := ItemCatalog.option(str(r.item), 1)
		o["recipe"] = rid
		options.append(o)
	if options.is_empty() or levelup_ui != null or not is_inside_tree():
		return
	get_tree().paused = true
	levelup_ui = LEVELUP.new()
	levelup_ui.options = options
	levelup_ui.chosen.connect(_on_start_picked.bind(options))
	hud.add_child(levelup_ui)
	for l in levelup_ui.find_children("*", "Label", true, false):
		if (l as Label).text == "LVUP_TITLE":
			(l as Label).text = "START_PICK_TITLE"
	_mark_first_finds(levelup_ui, options)


func _on_start_picked(i: int, options: Array) -> void:
	if levelup_ui == null:
		return
	Loadout.give_weapon(self, str(options[i].recipe), 1)
	crafting.mark_found(str(options[i].recipe))
	print("START_PICK %s of %s" % [options[i].recipe, options.map(func(o): return o.recipe)])
	Audio.play_sfx("start_pick")
	var ui := levelup_ui
	levelup_ui = null
	get_tree().create_timer(0.15, true, false, true).timeout.connect(func() -> void:
		ui.queue_free()
		get_tree().paused = false
		if _pending_levels > 0:
			_open_levelup())


func reroll_levelup() -> void:
	if levelup_ui == null or rerolls_left <= 0 or levelup_ui.options[0].has("recipe"):
		return
	rerolls_left -= 1
	levelup_ui.queue_free()
	levelup_ui = null
	_pending_levels += 1
	_open_levelup()


func _on_levelup_chosen(i: int, options: Array) -> void:
	if levelup_ui == null:
		return
	weapons.apply(options[i])
	Audio.play_sfx("card_pick")
	Audio.play_item(String(options[i].id))
	var ui := levelup_ui
	levelup_ui = null
	get_tree().create_timer(0.15, true, false, true).timeout.connect(func() -> void:
		ui.queue_free()
		get_tree().paused = false
		if _pending_levels > 0:
			_open_levelup())


func _on_dashed(from: Vector3, dir: Vector3) -> void:
	Audio.play_sfx("dash", from)
	Fx.dash_bubbles(fx_root, from + Vector3.UP * 0.2, Costumes.dash_fx, 6)
	get_tree().create_timer(player.dash_time).timeout.connect(func() -> void:
		if is_instance_valid(player):
			Fx.dash_bubbles(fx_root, player.global_position + Vector3.UP * 0.2 - dir * 0.6, Costumes.dash_fx, 4))


func _on_player_died() -> void:
	camera.shake(0.5)
	Audio.loop(self, "player_low_hp", false)
	Audio.play_sfx("player_down")
	if rescue == null:
		rescue = Rescue.new()
		rescue.game = self
		add_child(rescue)
	if rescue.can_offer():
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if not over and not player.alive:
				rescue.offer(_finish.bind(false)))
		return
	get_tree().create_timer(1.4).timeout.connect(_finish.bind(false))


func _finish(survived: bool) -> void:
	if over:
		return
	over = true
	Audio.loop(self, "player_low_hp", false)
	Audio.loop(self, "rain_loop", false)
	if region_boss_killed:
		survived = true
	var elapsed := maxf(time - start_time, 0.0)
	var leftover := RunScore.count_bag(crafting.bag) if crafting else 0
	var score := RunScore.compute(elapsed, kills, boss_kills, pearls, leftover, survived)
	score = RunScore.apply_rules(score, _score_kind(), _score_ctx(survived))
	if float(score.seconds) >= RunScore.MIN_SECONDS:
		score.chest_seaweed = chest_seaweed
		score.seaweed += chest_seaweed
	var rank := -1
	var total_seaweed: int = score.seaweed
	if no_rewards:
		score.seaweed = 0
		hud.show_result(survived, elapsed, kills, pearls, -1, score, Shop.seaweed())
		get_tree().paused = true
		return
	_save_progress(survived)
	var rewards: Array = []
	if stage:
		stars = story_stars(survived, score.total)
		hud.set_stars(stars, stage)
	if has_node("/root/Records"):
		var rec := get_node("/root/Records")
		if stage:
			rewards = _save_story(rec)
		elif endless:
			var is_new: bool = rec.submit_endless({"time": elapsed, "score": score.total, "kills": kills})
			var bt := int(rec.endless_best.get("time", 0.0))
			var pt := int(_prev_best)
			if is_new and pt > 0:
				hud.result_note = tr("RESULT_ENDLESS_NEW_BEST") % [bt / 60, bt % 60, pt / 60, pt % 60]
			elif is_new:
				hud.result_note = tr("RESULT_ENDLESS_FIRST_BEST") % [bt / 60, bt % 60]
			else:
				hud.result_note = tr("RESULT_ENDLESS_BEST") % [bt / 60, bt % 60]
		elif challenge > 0:
			rewards = _save_challenge(rec, elapsed, survived)
		elif not daily_rules.is_empty():
			var date := int(daily_rules.get("date", Daily.today()))
			if rec.submit_daily(date, score.total, survived):
				rec.add_seaweed(Daily.FIRST_CLEAR_SEAWEED)
				rewards.append(["+%d" % Daily.FIRST_CLEAR_SEAWEED, "seaweed"])
			hud.result_note = tr("DAILY_NOTE") % [Daily.short_date(date), rec.daily_best(date),
				rec.daily_streak(Daily.today())]
			if score.get("daily_repeat", false):
				hud.result_note += "
" + tr("DAILY_REPEAT_NOTE")
		total_seaweed = rec.add_seaweed(score.seaweed)
		for r in rewards:
			hud.toast(r[0], r[1])
		AchievementToast.show_all(Achievements.check())
		rank = rec.submit({
			"mode": "story" if stage else ("endless" if endless else ("challenge" if challenge > 0 else ("daily" if not daily_rules.is_empty() else "classic"))),
			"level": challenge,
			"stage": RunConfig.current_key() if stage else "",
			"stars": stars,
			"time": elapsed,
			"kills": kills,
			"boss_kills": boss_kills,
			"pearls": pearls,
			"leftover_materials": leftover,
			"score": score.total,
			"seaweed": score.seaweed,
			"cleared": survived,
		})
	hud.show_result(survived, elapsed, kills, pearls, rank, score, total_seaweed)
	get_tree().paused = true


func _score_kind() -> String:
	if stage:
		return "story"
	if endless:
		return "endless"
	if challenge > 0:
		return "challenge"
	if not daily_rules.is_empty():
		return "daily"
	return ""


func _score_ctx(survived: bool) -> Dictionary:
	if endless or challenge > 0:
		return {"region": region.id if region else 1, "hard": hard != null}
	if stage == null:
		if not daily_rules.is_empty() and has_node("/root/Records"):
			var date := int(daily_rules.get("date", Daily.today()))
			return {"daily_repeat": get_node("/root/Records").daily_best(date) >= 0}
		return {}
	var first := false
	if survived and has_node("/root/Records"):
		first = get_node("/root/Records").stage_stars(RunConfig.current_key()) <= 0
	return {"length": run_length, "region": region.id if region else 1, "hard": hard != null, "first_clear": first,
		"big_chests": _mid_boss_count()}


func _mid_boss_count() -> int:
	if stage == null:
		return 0
	return (stage.timeline.get("mid_boss_times", []) as Array).size()


func story_stars(survived: bool, score: int) -> int:
	if stage == null or not survived:
		return 0
	if stage.boss_stage and region_boss_killed:
		return 3
	if score < stage.score_a:
		return 1
	if stage.boss_stage:
		return 2
	return 3 if mission_done(score) else 2


func on_junk_broken(kind: String, category: String) -> void:
	junk_broken += 1
	if category == "metal":
		metal_broken += 1
	if kind.begins_with("weapon:"):
		dropped_broken += 1


func on_big_broken(set_id: String) -> void:
	big_broken[set_id] = int(big_broken.get(set_id, 0)) + 1


func _hold_hp(hp: int, max_hp: int) -> void:
	var ok := hp >= max_hp * Stage.HOLD_HP_SHARE
	if not ok and _hp_hold_from >= 0.0:
		hp_hold_best = maxf(hp_hold_best, time - _hp_hold_from)
		_hp_hold_from = -1.0
	elif ok and _hp_hold_from < 0.0:
		_hp_hold_from = time


func hp_hold_time() -> float:
	return maxf(hp_hold_best, time - _hp_hold_from) if _hp_hold_from >= 0.0 else hp_hold_best


func mission_done(score: int) -> bool:
	var crafts := 0
	for id in run_crafts:
		crafts += int(run_crafts[id])
	match stage.mission:
		Stage.Mission.KEEP_HP:
			return min_hp >= int(stage.mission_value)
		Stage.Mission.FAST_MID_BOSS:
			for e in _enemies.get_children():
				if e.has_meta("came_at") and not e.dead:
					return false
			return not mid_boss_slow
		Stage.Mission.HIGH_SCORE:
			return score >= stage.score_b
		Stage.Mission.CRAFTS:
			return crafts >= int(stage.mission_value)
		Stage.Mission.NO_CRAFT:
			return crafts == 0
		Stage.Mission.BREAK_JUNK:
			return junk_broken >= int(stage.mission_value)
		Stage.Mission.FIND_RECIPES:
			return crafting != null and crafting.found_now.size() >= int(stage.mission_value)
		Stage.Mission.BOSS_NO_RESCUE:
			return region_boss_killed and (rescue == null or rescue.used == 0)
		Stage.Mission.BREAK_DROPPED:
			return dropped_broken >= int(stage.mission_value)
		Stage.Mission.MULTI_KILL:
			return best_multi_kill >= int(stage.mission_value)
		Stage.Mission.WEAPON_LEVEL:
			_note_weapons()
			return best_weapon_level >= int(stage.mission_value)
		Stage.Mission.BREAK_METAL:
			return metal_broken >= int(stage.mission_value)
		Stage.Mission.HOLD_HP:
			return hp_hold_time() >= stage.mission_value
		Stage.Mission.UNLOCK_HARD:
			return region_boss_killed
	return false


func _save_story(rec: Node) -> Array:
	var out := []
	var key := RunConfig.current_key()
	var before: int = rec.stage_stars(key)
	rec.set_stage_stars(key, stars)
	for n in range(before + 1, stars + 1):
		var reward: Dictionary = stage.rewards.get("star%d" % n, {})
		var sw := int(reward.get("seaweed", 0))
		if sw > 0:
			rec.add_seaweed(sw)
			out.append(["+%d" % sw, "seaweed"])
		var cos := str(reward.get("costume", ""))
		if cos != "" and Costumes.get_costume(cos) != null:
			rec.give_costume(cos)
			out.append([Costumes.get_costume(cos).display_name, Costumes.get_costume(cos).icon])
		var rcp := str(reward.get("recipe", ""))
		if rcp != "":
			rec.give_recipe(rcp)
	if region_boss_killed and region and region.key_item != "":
		rec.give_key(region.key_item)
	return out


func _save_challenge(rec: Node, elapsed: float, cleared: bool) -> Array:
	var out := []
	var first: bool = rec.submit_challenge(challenge, elapsed, cleared)
	var bt := int(rec.challenge.get(str(challenge), {}).get("time", 0.0))
	challenge_note = tr("RESULT_CHALLENGE_NOTE") % [challenge, bt / 60, bt % 60]
	if cleared:
		challenge_note += "  " + tr("CHALLENGE_CLEARED")
	hud.result_note = challenge_note
	if first and challenge == Challenge.LEVELS:
		var d := Decor.of(Challenge.REWARD_DECOR)
		if d and not rec.decor_owned.has(d.id):
			rec.give_decor(d.id)
			out.append([tr(d.display_name), "flower_crown"])
	print("CHALLENGE result level=%d cleared=%s first=%s best=%d" % [challenge, cleared, first, bt])
	return out


func run_stats(cleared := false) -> Dictionary:
	var st := {
		"kills": kills,
		"boss_kills": boss_kills,
		"best_time": int(maxf(time - start_time, 0.0)),
	}
	if endless:
		st["best_endless_time"] = int(maxf(time - start_time, 0.0))
	var n := 0
	for id in run_crafts:
		st["craft:" + str(id)] = int(run_crafts[id])
		n += int(run_crafts[id])
	st["crafts"] = n
	if cleared:
		st["clears"] = 1
		if n == 0 and run_length >= 900.0 and not endless:
			st["no_craft_clears"] = 1
	if region_boss_killed and RunConfig.hard and challenge <= 0:
		st["hard_clears"] = 1
	if cleared and challenge > 0:
		st["challenge_%d" % challenge] = 1
	st["best_run_kills"] = kills
	st["best_no_hit_time"] = int(maxf((first_hit_at if first_hit_at >= 0.0 else time) - start_time, 0.0))
	st["fast_mid_boss"] = fast_mid_bosses
	st["misfires"] = misfires
	st["junk_broken"] = junk_broken
	var big := 0
	for set_id in big_broken:
		st["big_broken:" + str(set_id)] = int(big_broken[set_id])
		big += int(big_broken[set_id])
	st["big_broken"] = big
	st["best_junk_chain"] = junk_chain_best
	st["best_weapon_level"] = best_weapon_level
	if slots_filled:
		st["best_slots_full"] = 1
	for el in elements_used:
		st["element:" + str(el)] = 1
	return st


func _note_weapons() -> void:
	if weapons == null:
		return
	for f in weapons.floats:
		if f:
			best_weapon_level = maxi(best_weapon_level, f.level)
			if f.element != "":
				elements_used[f.element] = true
	if not weapons.floats.is_empty() and not weapons.has_free_slot():
		slots_filled = true


func _check_achievements(cleared := false, show := true) -> void:
	if not has_node("/root/Records") or _progress_saved or no_rewards:
		return
	var got := Achievements.check(run_stats(cleared), codex_kills)
	if show:
		AchievementToast.show_all(got)


func _save_progress(cleared := false, show := true) -> void:
	if not _progress_saved and not custom and has_node("/root/Records"):
		var got: Array = weapons.levels.keys() if weapons else []
		if crafting:
			got.append_array(crafting.found_items.keys())
		get_node("/root/Records").add_items_seen(got)
	if _progress_saved or not has_node("/root/Records") or no_rewards:
		_progress_saved = _progress_saved or no_rewards
		return
	_check_achievements(cleared, show)
	_progress_saved = true
	var rec := get_node("/root/Records")
	var st := run_stats(cleared)
	st["runs"] = 1
	rec.add_kills(codex_kills)
	rec.add_stats(st)


func _exit_tree() -> void:
	_save_progress(false, false)
	Engine.time_scale = 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_progress(false, false)


func _playlist() -> String:
	if RunConfig.is_tutorial():
		return "tutorial"
	if hard and hard.playlist != "":
		return hard.playlist
	if region and region.playlist != "":
		return region.playlist
	return "ocean"


func _low_hp_sound(hp: int, max_hp: int) -> void:
	Audio.loop(self, "player_low_hp", hp > 0 and hp <= max_hp * LOW_HP and not over)


func _child(n: String) -> Node3D:
	var node := Node3D.new()
	node.name = n
	add_child(node)
	return node


func _add_key(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
