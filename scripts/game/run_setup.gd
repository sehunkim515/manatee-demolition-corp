extends RefCounted
class_name RunSetup


static func configure(g: Node3D) -> void:
	g.endless = RunConfig.is_endless()
	g.stage = RunConfig.stage()
	var chal := RunConfig.is_challenge()
	g.region = RunConfig.region if g.stage or g.endless or chal else null
	if (g.endless or chal) and g.region == null:
		g.region = RunConfig.load_region(1)
	if g.region:
		apply_region(g, g.region)
	ArtLook.apply_rig(g, g.region.id if g.region else 1)
	var stage: Stage = g.stage
	if stage:
		override(g, stage.timeline, "Stage %s" % stage.id)
		g.run_length = stage.length
	if stage or g.endless or chal:
		g.hard = RunConfig.hard_mode()
		var hard: HardMode = g.hard
		var label: String = stage.id if stage else ("challenge %d" if chal else "endless %d") % g.region.id
		if hard:
			apply_hard(g, hard, label)
	ArtLook.apply_grade(g)
	if chal:
		g.octopus_at = INF
		var eb: Array[String] = []
		for k in g.endless_bosses:
			if k != "giant_octopus":
				eb.append(k)
		g.endless_bosses = eb
		_keep_base_timeline(g)
		endless_region_only(g)
		Challenge.configure(g, RunConfig.challenge_level)
	if g.endless:
		endless_region_only(g)
		endless_found_only(g)
	var ar := g.get_node_or_null("Arena")
	if ar:
		ar.layout = MapLayouts.for_run(stage, int(RunConfig.daily.get("date", 0)) if RunConfig.is_daily() else 0)
	if RunConfig.is_tutorial():
		Tutorial.configure(g)
	elif RunConfig.is_custom():
		setup_custom(g, RunConfig.custom)
	elif RunConfig.is_daily():
		setup_daily(g, RunConfig.daily)


static func apply_hard(g: Node3D, hard: HardMode, label: String) -> void:
	override(g, hard.game, "Hard %s game" % label)
	apply_look(g, hard.floor, hard.environment, "Hard %s" % label)
	var sun := g.get_node_or_null("Sun")
	if sun:
		override(sun, hard.sun, "Hard %s sun" % label)


static func _keep_base_timeline(g: Node3D) -> void:
	var base := {}
	for slot in ENDLESS_SLOTS:
		base[ENDLESS_SLOTS[slot]] = g.get(ENDLESS_SLOTS[slot])
	base["octopus_at"] = INF
	base["mid_boss_times"] = g.mid_boss_times.duplicate()
	base["mid_boss_order"] = g.mid_boss_order.duplicate()
	base["endless_bosses"] = g.endless_bosses.duplicate()
	g.set_meta("challenge_base", base)


static func rotate_region(g: Node3D, r: Region) -> void:
	if r == null or r == g.region:
		return
	var base: Dictionary = g.get_meta("challenge_base", {})
	for k in base:
		var v = base[k]
		if v is Array:
			var a: Array = (g.get(k) as Array).duplicate()
			a.assign(v)
			g.set(k, a)
		else:
			g.set(k, v)
	g.region = r
	override(g, r.enemies, "Region %d enemies" % r.id)
	apply_look(g, r.floor, r.environment, "Region %d" % r.id)
	ArtLook.apply_rig(g, r.id)
	g.hard = r.hard
	if r.hard:
		var keep: float = g.run_length
		apply_hard(g, r.hard, "challenge %d" % r.id)
		g.run_length = keep
		var fx := g.get_node_or_null("NightFx")
		if fx:
			fx.every = r.hard.lightning_every if r.hard.lightning_every > 0.0 else 1.0e9
			fx._ready()
		var light: Node = g.player.get_node_or_null("NightLight") if g.player else null
		if light and not r.hard.player_light.is_empty():
			override(light, r.hard.player_light, "Hard player_light")
	ArtLook.apply_grade(g)
	g.octopus_at = INF
	endless_region_only(g)
	if g.spawner:
		var n := 0
		while n < g.mid_boss_times.size() and g.mid_boss_times[n] < g.time:
			n += 1
		g.spawner.next_mid_boss = n
	if g.hazards:
		g.hazards.specs.clear()
		g.hazards._next.clear()
		var haz: Array = []
		if r.hard:
			haz = r.hard.hazards if not r.hard.hazards.is_empty() else r.hazards
		for s in haz:
			if s is HazardSpec:
				g.hazards.add(s)
				g.hazards._next[-1] = g.time + s.first
	Audio.change_playlist(g._playlist())
	print("CHALLENGE rotate region=%d t=%.1f" % [r.id, g.time])


const ENDLESS_SLOTS := {"fish_brown": "brown_from", "mackerel": "mackerel_from",
	"fish_blue": "blue_from", "pufferfish": "puffer_from", "jellyfish": "jelly_from", "crab": "crab_from",
	"eel": "eel_from", "manta_ray": "manta_from", "whale": "whale_at", "giant_octopus": "octopus_at"}


const ENDLESS_BOSS_SLOTS := ["shark", "blue_marlin", "anglerfish", "whale", "giant_octopus"]


static func endless_region_only(g: Node3D) -> void:
	var r: Region = g.region
	if r == null or r.id <= 1:
		return
	var has := func(slot: String) -> bool: return r.enemies.has(slot) or slot == "clownfish"
	for slot in ENDLESS_SLOTS:
		if not has.call(slot):
			g.set(ENDLESS_SLOTS[slot], INF)
	var times: Array[float] = []
	var order: Array[String] = []
	for i in mini(g.mid_boss_times.size(), g.mid_boss_order.size()):
		if has.call(g.mid_boss_order[i]):
			times.append(g.mid_boss_times[i])
			order.append(g.mid_boss_order[i])
	g.mid_boss_times = times
	g.mid_boss_order = order
	var eb: Array[String] = []
	for k in g.endless_bosses:
		if has.call(k):
			eb.append(k)
	g.endless_bosses = eb


static func endless_found_only(g: Node3D) -> void:
	if Shop.unlock_all:
		return
	var found := func(slot: String) -> bool:
		var t: EnemyType = g.get(slot)
		return t != null and Sandbox.enemy_found(t.resource_path.get_file().get_basename())
	for slot in ENDLESS_SLOTS:
		if not found.call(slot):
			g.set(ENDLESS_SLOTS[slot], INF)
	var times: Array[float] = []
	var order: Array[String] = []
	for i in mini(g.mid_boss_times.size(), g.mid_boss_order.size()):
		if found.call(g.mid_boss_order[i]):
			times.append(g.mid_boss_times[i])
			order.append(g.mid_boss_order[i])
	g.mid_boss_times = times
	g.mid_boss_order = order
	var eb: Array[String] = []
	for k in g.endless_bosses:
		if found.call(k):
			eb.append(k)
	g.endless_bosses = eb


static func setup_custom(g: Node3D, s: Dictionary) -> void:
	g.custom = true
	g.no_rewards = true
	g.region = RunConfig.load_region(int(s.get("region", 1)))
	if g.region:
		apply_region(g, g.region)
	if s.has("start"):
		g.start_time = float(s.start)
	g.game_speed = float(s.get("speed", 1.0))
	var bosses := use_enemies(g, s.get("enemies", []))
	var times: Array = []
	var order: Array = []
	if not bosses.is_empty():
		for i in 60:
			times.append(g.start_time + Sandbox.BOSS_FIRST + Sandbox.BOSS_EVERY * i)
			order.append(bosses[i % bosses.size()])
	g.mid_boss_times.assign(times)
	g.mid_boss_order.assign(order)


static func setup_daily(g: Node3D, r: Dictionary) -> void:
	g.daily_rules = r
	g.region = RunConfig.load_region(int(r.get("region", 1)))
	if g.region:
		apply_region(g, g.region)
	g.run_length = float(r.get("length", Daily.LENGTH))
	var v: String = r.get("variant", "")
	var bosses := use_enemies(g, r.get("enemies", []) + r.get("bosses", []),
		Daily.ENEMY_SPEED if v == "fast" else 1.0)
	g.mid_boss_times.assign(Daily.BOSS_TIMES.get(bosses.size(), []))
	g.mid_boss_order.assign(bosses)
	g.pearl_mult = 2 if v == "pearls2" else 1
	g.chest_mult = 2 if v == "chests2" else 1


static func use_enemies(g: Node3D, ids: Array, speed := 1.0) -> Array:
	g._custom_enemies = true
	g.manta_from = INF
	g.whale_at = INF
	g.octopus_at = INF
	g.endless_from = INF
	var bosses := []
	for e in RunConfig.enemy_types(true):
		var id: String = e[0]
		if ids.has(Elite.id_of(id)) and Elite.eligible(e[1]):
			g._custom_elites.append(e[1])
			g._custom_ids[e[1]] = id
		if not ids.has(id):
			continue
		var t: EnemyType = e[1]
		if speed != 1.0:
			t = t.duplicate()
			t.speed *= speed
			t.dash_speed *= speed
		g._custom_types[id] = t
		g._custom_ids[t] = id
		if RunConfig.is_boss_kind(t):
			bosses.append(id)
		else:
			g._custom_pool.append(t)
	return bosses


static func apply_shop(g: Node3D) -> void:
	var crafting: Crafting = g.crafting
	var player = g.player
	var pistol_lv := 1 + Shop.level("pistols")
	if pistol_lv > 1:
		g.weapons.apply(ItemCatalog.option("pistols", pistol_lv))
	crafting.open_recipes = Shop.open_recipes()
	if RunConfig.is_tutorial() and not crafting.open_recipes.has(Tutorial.RECIPE):
		crafting.open_recipes.append(Tutorial.RECIPE)
	crafting.known = crafting.open_recipes.duplicate()
	if RunConfig.is_story():
		crafting.story_set = true
		crafting.hidden = crafting.open_recipes.filter(func(id): return not Shop.is_recipe_open(id))
	for i in Shop.level("start_mat"):
		crafting.add(Recipes.random_material(crafting.bag, crafting.open_recipes))
	g.magnet_radius *= (1.0 + Shop.PULL_PER_LEVEL * Shop.level("pull")) * Costumes.magnet_mult
	g.rerolls_left = Shop.level("reroll")
	player.base_max_hp += Shop.HP_PER_LEVEL * Shop.level("max_hp")
	player.base_max_hp = roundi(float(player.base_max_hp) * Costumes.max_hp_mult)
	player.max_hp = player.base_max_hp + player.bonus_hp
	player.hp = player.max_hp
	player.speed *= (1.0 + Shop.SPEED_PER_LEVEL * Shop.level("speed")) * Costumes.speed_mult
	player.dash_cooldown = maxf((player.dash_cooldown - Shop.DASH_PER_LEVEL * Shop.level("dash")) * Costumes.dash_cut_mult, 0.5)


static func apply_junk_upgrades(g: Node3D) -> void:
	var melee: Melee = g.melee
	if melee == null:
		return
	melee.absorb_reach_mult = 1.0 + Shop.ABSORB_PER_LEVEL * Shop.level("absorb")
	melee.moves.set_hammer_tier(Shop.level("hammer"))
	if melee.moves.hammer_tier > 0 or melee.absorb_reach_mult > 1.0:
		print("JUNK_UPGRADE hammer=%d absorb=%.2f" % [melee.moves.hammer_tier, melee.absorb_reach_mult])


static func apply_loadout(g: Node3D) -> void:
	var crafting: Crafting = g.crafting
	var player = g.player
	if g.custom:
		var s: Dictionary = RunConfig.custom
		crafting.no_save = true
		crafting.bag = {}
		crafting.sync()
		Loadout.give_materials(g, s.get("materials", {}))
		for w in s.get("weapons", []):
			Loadout.give_weapon(g, str(w.recipe), int(w.get("level", 1)))
		if s.get("god", false):
			Loadout.set_god(g)
	elif not g.daily_rules.is_empty():
		var rules: Dictionary = g.daily_rules
		var w: Dictionary = rules.get("weapon", {})
		Loadout.give_weapon(g, str(w.get("recipe", "")), int(w.get("level", 1)))
		match str(rules.get("variant", "")):
			"half_hp":
				player.base_max_hp = int(player.base_max_hp / 2)
				player.max_hp = player.base_max_hp
				player.hp = player.max_hp
				player.heal_mult = Daily.HEAL_MULT
				player.hp_changed.emit(player.hp, player.max_hp)
			"mats_only":
				g.weapons.materials_only = true
	if g.game_speed != 1.0:
		Engine.time_scale = g.game_speed


static func apply_region(g: Node3D, r: Region) -> void:
	override(g, r.enemies, "Region %d enemies" % r.id)
	override(g, r.game, "Region %d game" % r.id)
	var ar := g.get_node_or_null("Arena")
	if ar:
		override(ar, r.arena, "Region %d arena" % r.id)
	apply_look(g, r.floor, r.environment, "Region %d" % r.id)


static func apply_look(g: Node3D, floor_values: Dictionary, env_values: Dictionary, what: String) -> void:
	var fl := g.get_node_or_null("Floor") as MeshInstance3D
	if fl and not floor_values.is_empty() and fl.mesh:
		var cur := fl.material_override if fl.material_override else fl.mesh.surface_get_material(0)
		if cur is ShaderMaterial:
			var mat := (cur as ShaderMaterial).duplicate() as ShaderMaterial
			if floor_values.has("shader"):
				var sh := load(str(floor_values["shader"])) as Shader
				if sh:
					mat.shader = sh
			for k in floor_values:
				if str(k) == "shader":
					continue
				mat.set_shader_parameter(str(k), floor_values[k])
			fl.material_override = mat
	var we := g.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment and not env_values.is_empty():
		we.environment = we.environment.duplicate()
		override(we.environment, env_values, what + " environment")


static func override(obj: Object, values: Dictionary, what: String) -> void:
	var names := {}
	for p in obj.get_property_list():
		names[p.name] = true
	for k in values:
		var key := str(k)
		if not names.has(key):
			push_warning("%s: no property '%s', skipped" % [what, key])
			continue
		var v = values[k]
		var cur = obj.get(key)
		if cur is Array and v is Array:
			var a: Array = (cur as Array).duplicate()
			a.assign(v)
			obj.set(key, a)
		else:
			obj.set(key, v)


static func start_pool(st: Stage, region_id: int) -> Array:
	if st != null and not st.start_weapons.is_empty():
		return Array(st.start_weapons)
	var ok: Array = Array(st.recipes) if st != null and not st.recipes.is_empty() else Recipes.recipes_for_region(region_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(st.id if st else "x")
	for i in range(ok.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = ok[i]
		ok[i] = ok[j]
		ok[j] = t
	return ok.slice(0, 6)
