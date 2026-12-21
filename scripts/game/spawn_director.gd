class_name SpawnDirector
extends Node

const ENEMY := preload("res://scripts/enemies/enemy.gd")

const RHYTHM_FROM := 20.0
const RHYTHM_CYCLE := 30.0
const SURGE_S := 20.0
const SURGE_X := 1.35
const LULL_X := 0.3
const WAVE_X := 1.2
const ELITE_FIRST := 45.0
const ELITE_EVERY := Vector2(40.0, 60.0)
const ENDLESS_ELITE_FROM := 1200.0
const CUSTOM_ELITE_FIRST := 10.0

var game: Node
var next_mid_boss := 0
var region_boss_done := false
var _swarm_acc := 0.0
var _next_group: Array = []
var _next_wave := 0.0
var _manta_t := 0.0
var _whale_done := false
var _octopus_done := false
var _endless_stage := 0
var _endless_boss_i := 0
var _boss_seen := {}
var _cycle := -1
var _surging := false
var _next_elite := INF
var elite: Node3D = null
var final_boss_done := false
var _chal_region := 0
static var test_off := false


static func attach(g: Node) -> SpawnDirector:
	var d := SpawnDirector.new()
	d.name = "SpawnDirector"
	d.game = g
	g.add_child(d)
	d._setup()
	return d


func _setup() -> void:
	var g := game
	while next_mid_boss < g.mid_boss_times.size() and g.mid_boss_times[next_mid_boss] < g.time:
		next_mid_boss += 1
	_manta_t = 2.0
	_next_wave = maxf(g.wave_first, g.time + 5.0)
	g.waves_elites_chains_on = g.region != null and g.region.waves_elites_chains and g.hard == null and not g.custom 		and not RunConfig.is_tutorial() and not test_off
	if g.waves_elites_chains_on:
		print("WEC on region=%d" % g.region.id)
	if g.custom:
		g.elites_on = not g._custom_elites.is_empty()
		_next_elite = g.time + CUSTOM_ELITE_FIRST
	elif g.challenge > 0:
		g.elites_on = true
		_next_elite = maxf(Challenge.ELITE_FROM, g.time + 10.0)
	elif g.endless:
		g.elites_on = true
		_next_elite = maxf(ENDLESS_ELITE_FROM, g.time + 10.0)
	else:
		g.elites_on = g.hard != null and g.stage != null and not RunConfig.is_tutorial()
		_next_elite = maxf(ELITE_FIRST, g.time + 10.0)
	if test_off or not g.elites_on:
		g.elites_on = false
		_next_elite = INF
	else:
		print("ELITES on from t=%.0f" % _next_elite)
	if g.challenge > 0:
		_chal_region = g.region.id if g.region else 1


func tick(delta: float) -> void:
	var g := game
	var t_now: float = g.time
	var alive: int = g._enemies.get_child_count()
	if g.endless or g.challenge > 0:
		_endless_tick()
	if g.challenge > 0:
		_challenge_tick()
	_swarm_acc += (g.swarm_rate_start + g.swarm_rate_per_min * t_now / 60.0) * delta * swarm_mult() * rhythm_mult() * opening_mult()
	if _next_group.is_empty():
		var t := pick_swarm()
		if t:
			_next_group = [t, randi_range(t.group_min, t.group_max)]
		else:
			_swarm_acc = 0.0
	if not _next_group.is_empty() and _swarm_acc >= _next_group[1]:
		_swarm_acc -= _next_group[1]
		var center: Vector3 = g.offscreen_point()
		for i in _next_group[1]:
			if alive >= g.max_enemies:
				break
			spawn_enemy(_next_group[0], g.arena.confine(center + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), 1.0))
			alive += 1
		_next_group = []

	if t_now >= _next_elite:
		_next_elite = t_now + randf_range(ELITE_EVERY.x, ELITE_EVERY.y)
		if elite == null or not is_instance_valid(elite) or elite.dead:
			for i in (2 if g.challenge > 0 and Challenge.has(g.challenge, "elite_pairs") else 1):
				spawn_elite()
	if g.waves_elites_chains_on:
		_rhythm_tick()
	elif t_now >= _next_wave:
		_next_wave = t_now + g.wave_every
		_wave()
	if next_mid_boss < g.mid_boss_times.size() and t_now >= g.mid_boss_times[next_mid_boss]:
		var kind: String = g.mid_boss_order[next_mid_boss]
		next_mid_boss += 1
		var t: EnemyType = g._custom_types[kind] if g._custom_types.has(kind) else g.get(kind)
		var seen := 0
		for k in range(next_mid_boss - 1):
			if g.mid_boss_order[k] == kind:
				seen += 1
		g.boss_incoming(t, func(e: Node3D) -> void:
			e.hp *= 1.0 + g.mid_boss_repeat_hp * seen
			e.max_hp = e.hp
			e.set_meta("came_at", g.time)
			elite_boss(e))
	if g.stage and g.stage.boss_stage and g.region and not region_boss_done and t_now >= g.stage.boss_at:
		region_boss_done = true
		var bt: EnemyType = g.get(g.region.boss)
		if bt:
			g.boss_incoming(bt, func(b: Node3D) -> void:
				b.hp *= g.stage.boss_hp
				b.max_hp = b.hp
				b.set_meta("region_boss", true))
	if t_now >= g.manta_from:
		_manta_t -= delta
		if _manta_t <= 0.0 and alive < g.max_enemies:
			spawn_enemy(g.manta_ray, g.offscreen_point())
			_manta_t = g.manta_every
	if not _whale_done and t_now >= g.whale_at:
		_whale_done = true
		g.boss_incoming(g.whale)
	if not _octopus_done and t_now >= g.octopus_at:
		_octopus_done = true
		g.boss_incoming(g.giant_octopus)


func _wave(size_x := 1.0) -> void:
	var g := game
	var n := int(lerpf(g.wave_size.x, g.wave_size.y, clampf(g.time / 240.0, 0.0, 1.0)) * swarm_mult() * size_x)
	var t: EnemyType
	if g._custom_enemies:
		if g._custom_pool.is_empty():
			return
		t = g._custom_pool[randi() % mini(3, g._custom_pool.size())]
	else:
		var weak := [g.clownfish, g.fish_brown, g.mackerel]
		t = weak[randi() % (2 if g.time < g.mackerel_from else 3)]
	var center: Vector3 = g.offscreen_point(4.0)
	for i in n:
		if g._enemies.get_child_count() >= g.max_enemies:
			break
		var at: Vector3 = g.arena.confine(center + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5)), 1.0)
		spawn_enemy(t, at)


func pick_swarm() -> EnemyType:
	var g := game
	if g._custom_enemies:
		var cp := []
		for t in g._custom_pool:
			cp.append([t, 1.0 / sqrt(maxf(t.hp, 1.0))])
		return weighted(cp)
	var time: float = g.time
	var pool := [[g.clownfish, 1.0]]
	if time >= g.brown_from:
		pool.append([g.fish_brown, 0.8])
	if time >= g.mackerel_from:
		pool.append([g.mackerel, 0.7])
	if time >= g.blue_from:
		pool.append([g.fish_blue, 0.6])
	if time >= g.puffer_from:
		pool.append([g.pufferfish, 0.4])
	if time >= g.jelly_from:
		pool.append([g.jellyfish, 0.3])
	if time >= g.crab_from:
		pool.append([g.crab, 0.35])
	if time >= g.eel_from:
		pool.append([g.eel, 0.35])
	return weighted(pool)


static func weighted(pool: Array) -> EnemyType:
	if pool.is_empty():
		return null
	var total := 0.0
	for p in pool:
		total += p[1]
	var r := randf() * total
	for p in pool:
		r -= p[1]
		if r <= 0.0:
			return p[0]
	return pool[0][0]


func spawn_enemy(t: EnemyType, pos: Vector3) -> Node3D:
	var g := game
	var e: Node3D = ENEMY.new()
	g._enemies.add_child(e)
	e.setup(t, g, pos)
	if _endless_stage > 0:
		e.hp *= hp_mult()
		e.max_hp = e.hp
	if g.hard:
		e.hp *= g.hard.enemy_hp
		e.max_hp = e.hp
	g.challenge_enemy(e)
	return e


func _challenge_tick() -> void:
	var g := game
	var rid := Challenge.region_at(g.challenge, g.time)
	if rid != _chal_region:
		_chal_region = rid
		RunSetup.rotate_region(g, RunConfig.load_region(rid))
	if not final_boss_done and g.time >= g.run_length and g.region:
		final_boss_done = true
		var bt: EnemyType = g.get(g.region.boss)
		var last: Stage = g.region.stages[-1] if not g.region.stages.is_empty() else null
		var hp_x: float = (last.boss_hp if last else 2.0) * Challenge.final_boss_hp(g.challenge)
		if bt:
			print("CHALLENGE final boss %s t=%.1f hp_x=%.2f" % [g.region.boss, g.time, hp_x])
			g.boss_incoming(bt, func(b: Node3D) -> void:
				b.hp *= hp_x
				b.max_hp = b.hp
				b.set_meta("region_boss", true))


func elite_boss(e: Node3D) -> void:
	if game.challenge <= 0 or not Challenge.has(game.challenge, "elite_pairs") or e.has_meta("region_boss"):
		return
	e.hp *= Challenge.ELITE_BOSS_HP
	e.max_hp = e.hp
	e.make_elite()
	e.set_meta("elite_at", game.time)
	print("CHALLENGE elite boss %s hp=%.0f" % [e.sound_id, e.hp])


func endless_stage() -> int:
	return _endless_stage


func hp_mult() -> float:
	return pow(game.endless_hp, _endless_stage)


func swarm_mult() -> float:
	return pow(game.endless_swarm, _endless_stage) * game.challenge_swarm


func _endless_tick() -> void:
	var g := game
	var s := 0 if g.time < g.endless_from else 1 + int((g.time - g.endless_from) / g.endless_step)
	if s <= _endless_stage:
		return
	_endless_stage = s
	if g.endless_bosses.is_empty():
		return
	var kind: String = g.endless_bosses[_endless_boss_i % g.endless_bosses.size()]
	_endless_boss_i += 1
	var t: EnemyType = g.get(kind)
	if t == null:
		return
	var seen: int = _boss_seen.get(t, 0)
	_boss_seen[t] = seen + 1
	g.boss_incoming(t, func(e: Node3D) -> void:
		e.hp *= 1.0 + g.mid_boss_repeat_hp * seen
		e.max_hp = e.hp
		elite_boss(e))


func opening_mult() -> float:
	var g := game
	if g.opening_ramp <= 0.0 or g.time >= g.opening_ramp:
		return 1.0
	return lerpf(g.opening_swarm, 1.0, g.time / g.opening_ramp)


func rhythm_mult() -> float:
	if not game.waves_elites_chains_on or game.time < RHYTHM_FROM:
		return 1.0
	return SURGE_X if fmod(game.time - RHYTHM_FROM, RHYTHM_CYCLE) < SURGE_S else LULL_X


func _rhythm_tick() -> void:
	var t: float = game.time
	if t < RHYTHM_FROM:
		return
	var c := int((t - RHYTHM_FROM) / RHYTHM_CYCLE)
	if c > _cycle:
		_cycle = c
		_surging = true
		print("RHYTHM surge %d t=%.1f" % [c, t])
		_wave(WAVE_X)
	elif _surging and fmod(t - RHYTHM_FROM, RHYTHM_CYCLE) >= SURGE_S:
		_surging = false
		print("RHYTHM lull %d t=%.1f" % [c, t])


func spawn_elite(at = null, base: EnemyType = null) -> Node3D:
	var g := game
	var t: EnemyType = base
	if t == null and g.custom and not g._custom_elites.is_empty():
		t = g._custom_elites.pick_random()
	for i in 12:
		if t != null:
			break
		var c := pick_swarm()
		if c and c != g.pufferfish and c != g.jellyfish and Elite.eligible(c):
			t = c
	if t == null:
		return null
	var base_id: String = g._custom_ids.get(t, t.resource_path.get_file().get_basename())
	var et := Elite.make_type(t, g.time)
	g._custom_ids[et] = base_id
	var p: Vector3 = at if at is Vector3 else g.offscreen_point(3.0)
	var e := spawn_enemy(et, p)
	e.make_elite()
	e.set_meta("codex_id", Elite.id_of(base_id))
	e.set_meta("elite_at", g.time)
	elite = e
	print("ELITE spawn %s t=%.1f hp=%.0f" % [e.sound_id, g.time, e.hp])
	return e
