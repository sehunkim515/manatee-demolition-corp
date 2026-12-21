class_name Melee
extends Node

const MOVES := preload("res://scripts/player/manatee_moves.gd")
const JUNK := preload("res://scripts/game/junk_prop.gd")
const SMASH := preload("res://scripts/game/smash_prop.gd")

const DAMAGE := {&"slap_r": 4.0, &"slap_l": 4.0, &"tail": 5.0, &"headbutt": 8.0}
const PUSH := {&"slap_r": 10.0, &"slap_l": 10.0, &"tail": 13.0, &"headbutt": 16.0}
const JUNK_DAMAGE := {&"slap_r": 1.0, &"slap_l": 1.0, &"tail": 1.3, &"headbutt": 2.0}
const SFX := {&"slap_r": "smack_slap", &"slap_l": "smack_slap", &"tail": "smack_tail", &"headbutt": "smack_headbutt"}
const COMBO_KEEP := 1.2
const COMBO_STEP := 0.1
const COMBO_MAX := 0.5
const AIM_REACH := 3.2
const AIM_FRONT := 0.0
const SCREEN_JUNK := 12
const SCREEN_AREA := 330.0
const ZONE := Vector2(17.0, 12.0)
const JUNK_MAX := 50
const FAR_R := 26.0
const JUNK_TICK := 0.2
const JUNK_PER_TICK := 3
const BY_FISH := 0.5
const BIG_SHARE := 0.07
const BIG_SHARE_REGION := {1: 0.07, 2: 0.11, 3: 0.05}
const BIG_SHARE_BT := 0.08
const CHAIN_DELAY := 0.07
const SPACING := 1.4
const ABSORB_REACH := 4.5
const WEAPON_WEAR := 0.06
const SPLASH_R := 1.2
const BREAKABLE_COUNT := 8
const BREAKABLE_GAP := 6.5

var headbutt_power_mult := 1.0
var absorb_reach_mult := 1.0
var junk_share := 1.0
var chaining := false
var cascade := 0

var game: Node
var moves: Node
var junk: Array = []
var breakables: Array = []
var combo := 0
var _last_land := -99.0
var _next_junk := 0.0
var _next_breakable := 0.0
var stats := {"moves": 0, "enemy_hits": 0, "kills": 0, "smashes": 0, "junk_hits": 0, "broken": 0,
	"chained": 0, "blast_hits": 0, "spawned": 0}


static func attach(g: Node) -> Melee:
	var m := Melee.new()
	m.name = "Melee"
	m.game = g
	g.add_child(m)
	m._setup()
	return m


func _setup() -> void:
	moves = MOVES.new()
	moves.name = "Moves"
	game.player.add_child(moves)
	moves.pick_side = _pick_side
	moves.hit.connect(_on_hit)
	if game.tutorial == null and not RunConfig.is_tutorial():
		for i in _zone_target():
			_spawn_junk(false)
		for i in BREAKABLE_COUNT:
			_spawn_breakable(false)


func _physics_process(_delta: float) -> void:
	if game.over:
		return
	junk = junk.filter(func(j): return is_instance_valid(j) and not j.popped)
	breakables = breakables.filter(func(b): return is_instance_valid(b) and not b.broken)
	var p: Vector3 = game.player_position()
	if game.tutorial == null and game.time >= _next_junk:
		_next_junk = game.time + JUNK_TICK
		_top_up(p)
	if game.tutorial == null and breakables.size() < BREAKABLE_COUNT and game.time >= _next_breakable:
		_next_breakable = game.time + BREAKABLE_GAP
		_spawn_breakable(true)
	var v: Vector3 = game.player.velocity
	for b in breakables:
		var d: Vector3 = b.global_position - p
		d.y = 0.0
		if d.length() < game.player.hit_radius + SMASH.RADIUS and v.length() > 0.5:
			b.nudge_wobble(0.16)


func place_junk(p: Vector3, kind := "") -> Node3D:
	var j := JUNK.new()
	j.name = "Junk"
	j.setup(game, kind if kind != "" else pick_kind())
	j.sure_drop = kind != ""
	game.add_child(j)
	j.global_position = Vector3(p.x, 0.0, p.z)
	junk.append(j)
	stats.spawned += 1
	return j


const WEAPON_BACK := 0.5


func place_weapon_junk(item_id: String, near: Vector3) -> Node3D:
	var p := near
	for i in 16:
		var a := randf() * TAU
		var q: Vector3 = game.arena.confine(near + Vector3(cos(a), 0.0, sin(a)) * randf_range(2.0, 3.5), 1.2)
		q.y = 0.0
		if game.arena.is_free(q, 1.8):
			p = q
			break
	var j := place_junk(p, JunkKinds.WEAPON + item_id)
	j.sure_drop = false
	j.drops = weapon_back(item_id)
	j.keep = true
	stats.spawned -= 1
	return j


static func weapon_back(item_id: String) -> Array:
	var r: Dictionary = {}
	for x in Recipes.RECIPES:
		if x.item == item_id:
			r = x
			break
	if r.is_empty():
		return []
	var all := []
	var need := Recipes.cost(r)
	for m in need:
		for i in int(need[m]):
			all.append(m)
	all.shuffle()
	return all.slice(0, ceili(all.size() * WEAPON_BACK))


func pick_kind() -> String:
	var pool: Array = Shop.material_pool().filter(func(m): return JunkKinds.has(m))
	if pool.is_empty():
		return "bowling_ball"
	var bigs: Array = pool.filter(func(m): return JunkKinds.big(m))
	var smalls: Array = pool.filter(func(m): return not JunkKinds.big(m))
	var share: float = BIG_SHARE_REGION.get(game.region.id if game.get("region") != null else 0, BIG_SHARE)
	if game.get("big_targets_on"):
		share = BIG_SHARE_BT
	if not bigs.is_empty() and (smalls.is_empty() or randf() < share):
		pool = bigs
	else:
		pool = smalls
	var open: Array = game.crafting.open_recipes if game.get("crafting") != null else []
	var useful: Array = Recipes.materials_for(Recipes.recipes_in(open)).filter(func(m): return pool.has(m))
	if useful.is_empty():
		useful = pool
	var bag: Dictionary = game.crafting.bag if game.get("crafting") != null else {}
	var want := Recipes.random_material(bag, open)
	return want if pool.has(want) else str(useful.pick_random())


func junk_in(pos: Vector3, r: float) -> Array:
	var out := []
	for j in junk:
		if not is_instance_valid(j) or j.popped:
			continue
		var d: Vector3 = j.global_position - pos
		d.y = 0.0
		if d.length() <= r + float(j.radius):
			out.append(j)
	return out


func hit_junk(at: Vector3, r: float, power: float) -> int:
	var n := 0
	for j in junk_in(at, r):
		var dir: Vector3 = j.global_position - at
		dir.y = 0.0
		stats.junk_hits += 1
		if j.hit(power, dir):
			n += 1
	for b in breakables.duplicate():
		if not is_instance_valid(b) or b.broken:
			continue
		var d: Vector3 = b.global_position - at
		d.y = 0.0
		if d.length() <= r + SMASH.RADIUS:
			b.smash(d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD)
			stats.smashes += 1
	return n


func chain(at: Vector3, r: float, power: float) -> void:
	if junk_in(at, r).is_empty():
		return
	get_tree().create_timer(CHAIN_DELAY, false).timeout.connect(func():
		if is_instance_valid(self) and not game.over:
			chaining = true
			stats.chained = int(stats.get("chained", 0)) + hit_junk(at, r, power)
			chaining = false)


func weapon_wear(pos: Vector3, amount: float, r := SPLASH_R) -> bool:
	var any := false
	for j in junk_in(pos, r):
		var dir: Vector3 = j.global_position - pos
		if j.get("is_planet") and game.get("big_targets_on"):
			j.damage(amount * j.BT_WEAR, dir, 0.35)
		else:
			j.damage(maxf(amount * WEAPON_WEAR, 0.02), dir, 0.35)
		any = true
	return any


func place_breakable(p: Vector3, path := "", pearl_n := -1) -> Node3D:
	var b := SMASH.new()
	b.name = "SmashProp"
	b.pearl_drop = pearl_n
	var th: String = str(game.arena.theme) if game.get("arena") != null else "sea"
	b.setup(game, th, path)
	game.add_child(b)
	b.global_position = Vector3(p.x, 0.0, p.z)
	breakables.append(b)
	return b


func _spawn_breakable(offscreen: bool) -> void:
	var p := Vector3.INF
	for i in 24:
		var q: Vector3 = game.offscreen_point(1.5) if offscreen else game.arena.random_point(3.0)
		q.y = 0.0
		if game.arena.is_free(q, 1.3) and q.distance_to(game.player_position() * Vector3(1, 0, 1)) > 6.5:
			p = q
			break
	if p == Vector3.INF:
		return
	place_breakable(p)


func _zone_target() -> int:
	return int(round(SCREEN_JUNK * junk_share * (ZONE.x * 2.0) * (ZONE.y * 2.0) / SCREEN_AREA))


func _in_zone(q: Vector3, c: Vector3) -> bool:
	return absf(q.x - c.x) < ZONE.x and absf(q.z - c.z) < ZONE.y


func _top_up(c: Vector3) -> void:
	var near := 0
	var far: Array = []
	for j in junk:
		if j.get("is_planet"):
			continue
		if _in_zone(j.global_position, c):
			near += 1
		elif not j.keep and Vector2(j.global_position.x - c.x, j.global_position.z - c.z).length() > FAR_R \
				and not game.seen(j.global_position):
			far.append(j)
	var want := mini(_zone_target() - near, JUNK_PER_TICK)
	for i in want:
		if junk.size() >= JUNK_MAX:
			if far.is_empty():
				return
			var f: Node3D = far.pop_back()
			junk.erase(f)
			f.queue_free()
		_spawn_junk(true)


func _spawn_junk(offscreen: bool) -> void:
	var p := Vector3.INF
	var c: Vector3 = game.player_position() * Vector3(1, 0, 1)
	var fish: Array = []
	if offscreen and randf() < BY_FISH:
		for e in game.enemies_in(c, ZONE.x + 4.0):
			if not e.dead and _in_zone(e.global_position, c) and not game.seen(e.global_position):
				fish.append(e)
	for i in 16:
		var q: Vector3
		if not fish.is_empty():
			var e: Node3D = fish.pick_random()
			var a := randf() * TAU
			q = e.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(0.8, 3.0)
		else:
			q = c + Vector3(randf_range(-ZONE.x, ZONE.x), 0, randf_range(-ZONE.y, ZONE.y))
		q = game.arena.confine(q, 1.0)
		q.y = 0.0
		if offscreen and game.seen(q):
			continue
		if not game.arena.is_free(q, 0.9) or q.distance_to(c) < 3.0 or not junk_in(q, SPACING).is_empty():
			continue
		p = q
		break
	if p == Vector3.INF:
		return
	var j := place_junk(p)
	j.sure_drop = false


func _strike_fx(move: StringName, at: Vector3, radius: float, hit_count: int) -> void:
	var root: Node = game.fx_root
	if root == null or not is_instance_valid(root):
		return
	var p: Vector3 = game.player_position()
	var fwd: Vector3 = -game.player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
	var yaw := atan2(-fwd.x, -fwd.z)

	if move == &"tail":
		var outer := Color(0.75, 0.96, 1.0, 0.88) if hit_count == 0 else Color(1.0, 0.94, 0.62, 0.92)
		var ring := Fx.curved_ripple_ring(root, at, radius * 0.92, outer, Color(0.98, 0.99, 1.0, 0.92))
		ring.position.y = 0.22
		ring.scale = Vector3(0.45, 0.85, 0.45)
		var tw := ring.create_tween().set_parallel()
		tw.tween_property(ring, "scale", Vector3(1.08, 0.85, 1.08), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(ring, "rotation:y", ring.rotation.y + 1.25, 0.28)
		tw.chain().tween_callback(ring.queue_free)
		Fx.wave_crown_fx(root, at, radius * 0.72, Color(0.92, 0.99, 1.0, 0.85), Color(0.56, 0.92, 1.0, 0.78))
	elif move == &"headbutt":
		Fx.wake_plume(root, p + fwd * 0.4, fwd, 1.45, Color(1.0, 0.96, 0.82, 0.88))
		var crown_c := Color(1.0, 0.86, 0.42, 0.92) if hit_count > 0 else Color(0.92, 0.99, 1.0, 0.82)
		Fx.wave_crown_fx(root, at, radius * 0.78, crown_c, Color(0.72, 0.95, 1.0, 0.78))
		_crescent_swipe(root, at, yaw, radius * 1.05, 1.0, crown_c)
	else:
		var side := 1.0 if move == &"slap_r" else -1.0
		var col := Color(1.0, 0.92, 0.56, 0.90) if hit_count > 0 else Color(0.84, 0.98, 1.0, 0.84)
		_crescent_swipe(root, at, yaw - side * 0.55, radius * 0.95, side, col)
		if hit_count > 0:
			Fx.wave_crown_fx(root, at, radius * 0.55, Color(1.0, 0.94, 0.68, 0.86), Color(0.72, 0.96, 1.0, 0.72))

	if hit_count > 0:
		Fx.spark(root, at + Vector3(0.0, 0.35, 0.0))


func _crescent_swipe(root: Node, at: Vector3, yaw: float, radius: float, spin_dir: float, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 20
	var arc := PI * 0.95
	for i in segs:
		var u0 := float(i) / segs
		var u1 := float(i + 1) / segs
		var a0 := -arc * 0.5 + u0 * arc
		var a1 := -arc * 0.5 + u1 * arc
		var taper0 := sin(u0 * PI) * 0.34
		var taper1 := sin(u1 * PI) * 0.34
		var r0 := 0.82 + sin(u0 * PI) * 0.16
		var r1 := 0.82 + sin(u1 * PI) * 0.16
		var p0i := Vector3(sin(a0) * (r0 - taper0), 0.0, -cos(a0) * (r0 - taper0))
		var p0o := Vector3(sin(a0) * (r0 + taper0 * 0.55), 0.06, -cos(a0) * (r0 + taper0 * 0.55))
		var p1o := Vector3(sin(a1) * (r1 + taper1 * 0.55), 0.06, -cos(a1) * (r1 + taper1 * 0.55))
		var p1i := Vector3(sin(a1) * (r1 - taper1), 0.0, -cos(a1) * (r1 - taper1))
		st.set_normal(Vector3.UP)
		st.add_vertex(p0i); st.add_vertex(p0o); st.add_vertex(p1o)
		st.add_vertex(p0i); st.add_vertex(p1o); st.add_vertex(p1i)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = col
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = Vector3(at.x, 0.24, at.z)
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * (radius * 0.58)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * (radius * 1.15), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mi, "rotation:y", yaw - spin_dir * 0.85, 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(mi.queue_free)


func aim_target(reach := AIM_REACH) -> Node3D:
	var p: Vector3 = game.player_position()
	var fwd: Vector3 = -game.player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
	var front: Node3D = null
	var front_d := INF
	var any: Node3D = null
	var any_d := INF
	for j in junk:
		if not is_instance_valid(j) or j.popped:
			continue
		var d: Vector3 = j.global_position - p
		d.y = 0.0
		var l := d.length()
		if l > reach + float(j.radius):
			continue
		if d.normalized().dot(fwd) >= AIM_FRONT and l < front_d:
			front = j
			front_d = l
		if l < any_d:
			any = j
			any_d = l
	if front != null:
		return front
	var e: Node3D = game.nearest_enemy(p, reach)
	if e != null and e.global_position.distance_to(p) < any_d:
		return e
	return any


func _pick_side() -> float:
	var best := aim_target()
	if best == null:
		for b in breakables:
			if is_instance_valid(b) and b.global_position.distance_to(game.player_position()) < AIM_REACH:
				best = b
				break
	if best == null:
		return 0.0
	var local: Vector3 = game.player.global_transform.affine_inverse() * best.global_position
	return 1.0 if local.x >= 0.0 else -1.0


func _power(move: StringName) -> float:
	return headbutt_power_mult if move == &"headbutt" else 1.0


func combo_mult() -> float:
	return 1.0 + minf(COMBO_STEP * maxi(combo - 1, 0), COMBO_MAX)


func _on_hit(move: StringName, at: Vector3, radius: float) -> void:
	if moves.is_slam(move):
		_hammer_hit(move, at, radius)
		return
	var p: Vector3 = game.player_position()
	var fwd: Vector3 = -game.player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var empty: bool = game.enemies_in(at, radius).is_empty() and junk_in(at, radius).is_empty()
	if empty:
		var t := aim_target(maxf(AIM_REACH, radius))
		if t != null:
			at = Vector3(t.global_position.x, at.y, t.global_position.z)
			radius = minf(radius, 1.3)
			var lunge: Vector3 = at - p
			lunge.y = 0.0
			if lunge.length() > 1.4 and game.player.get("velocity") != null:
				game.player.velocity += lunge.normalized() * 4.0
	var landed: bool = not (game.enemies_in(at, radius).is_empty() and junk_in(at, radius).is_empty())
	if landed:
		combo = combo + 1 if game.time - _last_land <= COMBO_KEEP else 1
		_last_land = game.time
	var hits := 0
	for e in game.enemies_in(at, radius):
		var away: Vector3 = e.global_position - p
		away.y = 0.0
		var dir := away.normalized() if move == &"tail" else (away.normalized() + fwd).normalized()
		e.take_damage(DAMAGE[move] * _power(move), dir, PUSH[move])
		stats.enemy_hits += 1
		if e.dead:
			stats.kills += 1
		hits += 1
	for j in junk_in(at, radius):
		var away: Vector3 = j.global_position - p
		away.y = 0.0
		var dir := away.normalized() if move == &"tail" else (away.normalized() * 0.4 + fwd).normalized()
		stats.junk_hits += 1
		hits += 1
		j.hit(JUNK_DAMAGE[move] * _power(move) * combo_mult(), dir)
	for b in breakables.duplicate():
		if not is_instance_valid(b) or b.broken:
			continue
		var d: Vector3 = b.global_position - at
		d.y = 0.0
		if d.length() > radius + SMASH.RADIUS:
			continue
		var away: Vector3 = b.global_position - p
		away.y = 0.0
		var dir := away.normalized() if move == &"tail" else (away.normalized() * 0.4 + fwd).normalized()
		b.smash(dir)
		stats.smashes += 1
		hits += 1
	stats.moves += 1
	Audio.play_sfx(SFX[move], at)
	_strike_fx(move, at, radius, hits)
	if hits > 0:
		if combo >= 3 and game.get("fx_root") != null:
			Fx.spark(game.fx_root, at + Vector3(0.0, 0.5, 0.0))
			if combo >= 5:
				Fx.wave_crown_fx(game.fx_root, at, 0.6 + 0.08 * mini(combo, 8), Color(1.0, 0.78, 0.36, 0.9), Color(1.0, 0.95, 0.7, 0.8))
		var base_shake := 0.22 if move == &"headbutt" else 0.13
		game.camera.shake(minf(0.30, base_shake + float(hits - 1) * 0.02 + 0.01 * mini(combo, 6)))
		game.hitstop(0.035 if hits <= 2 else 0.048)


const HAMMER_ENEMY_SHARE := 0.25
const HAMMER_ENEMY_SHARE_BT := 0.15
const HAMMER_ENEMY_BASE := 8.0
const HAMMER_BOSS_MULT := 0.5
const HAMMER_PUSH := 10.0
const HAMMER_SFX := "hammer_slam"


func _hammer_hit(move: StringName, at: Vector3, radius: float) -> void:
	var p: Vector3 = game.player_position()
	var near_junk: Node3D = null
	if junk_in(at, radius).is_empty():
		var best := INF
		for j in junk_in(p, AIM_REACH):
			var dj: float = Vector2(j.global_position.x - p.x, j.global_position.z - p.z).length()
			if dj < best:
				best = dj
				near_junk = j
	if near_junk != null or (game.enemies_in(at, radius).is_empty() and junk_in(at, radius).is_empty() 			and _breakables_in(at, radius).is_empty()):
		var t: Node3D = near_junk if near_junk != null else aim_target(maxf(AIM_REACH, radius))
		if t != null:
			var to: Vector3 = Vector3(t.global_position.x, 0.0, t.global_position.z)
			var lunge: Vector3 = to - p
			lunge.y = 0.0
			if lunge.length() > 1.4 and game.player.get("velocity") != null:
				game.player.velocity += lunge.normalized() * 4.0
			at = to
	var hits := 0
	var power: float = moves.hammer_power()
	var landed: bool = not (game.enemies_in(at, radius).is_empty() and junk_in(at, radius).is_empty())
	if landed:
		combo = combo + 1 if game.time - _last_land <= COMBO_KEEP else 1
		_last_land = game.time
	for e in game.enemies_in(at, radius):
		var away: Vector3 = e.global_position - at
		away.y = 0.0
		var dir: Vector3 = away.normalized() if away.length_squared() > 0.0001 else -game.player.global_transform.basis.z
		var dmg: float = power * HAMMER_ENEMY_BASE * (HAMMER_ENEMY_SHARE_BT if game.get("big_targets_on") else HAMMER_ENEMY_SHARE) * (HAMMER_BOSS_MULT if _is_boss(e) else 1.0)
		e.take_damage(dmg, dir, HAMMER_PUSH)
		stats.enemy_hits += 1
		if e.dead:
			stats.kills += 1
		hits += 1
	var junk_power := power * combo_mult()
	if has_method("hit_junk"):
		hits += junk_in(at, radius).size() + _breakables_in(at, radius).size()
		call("hit_junk", at, radius, junk_power)
	else:
		for j in junk_in(at, radius):
			var dir: Vector3 = j.global_position - at
			dir.y = 0.0
			stats.junk_hits += 1
			hits += 1
			j.damage(junk_power, dir, 1.0 + 0.25 * mini(combo - 1, 4))
		for b in _breakables_in(at, radius):
			var d: Vector3 = b.global_position - at
			d.y = 0.0
			b.smash(d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD)
			stats.smashes += 1
			hits += 1
	stats.moves += 1
	Audio.play_sfx(HAMMER_SFX, at)
	_hammer_ring(at, radius, hits > 0)
	if game.get("fx_root") != null and is_instance_valid(game.fx_root):
		Fx.wave_crown_fx(game.fx_root, at, 0.55, Color(1.0, 0.97, 0.88, 0.9), Color(0.75, 0.95, 1.0, 0.8))
		if hits > 0:
			Fx.spark(game.fx_root, at + Vector3(0.0, 0.35, 0.0))
	var big := move == &"slam3"
	game.camera.shake(minf(0.32, (0.18 if big else 0.13) + float(maxi(hits - 1, 0)) * 0.02))
	if hits > 0:
		game.hitstop(0.05 if big else 0.035)


func _is_boss(e: Node) -> bool:
	var t = e.get("type")
	if e.has_meta("region_boss"):
		return true
	return t != null and (t.mid_boss or t.behavior == EnemyType.Behavior.BOSS or t.behavior == EnemyType.Behavior.OCTOPUS
		or not t.boss_patterns.is_empty())


func _breakables_in(at: Vector3, r: float) -> Array:
	var out := []
	for b in breakables:
		if not is_instance_valid(b) or b.broken:
			continue
		var d: Vector3 = b.global_position - at
		d.y = 0.0
		if d.length() <= r + SMASH.RADIUS:
			out.append(b)
	return out


func _hammer_ring(at: Vector3, radius: float, landed: bool) -> void:
	var root: Node = game.fx_root
	if root == null or not is_instance_valid(root):
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 56
	var w := 0.09
	for i in segs:
		var a0 := float(i) * TAU / segs
		var a1 := float(i + 1) * TAU / segs
		var c0 := Vector3(cos(a0), 0.0, sin(a0))
		var c1 := Vector3(cos(a1), 0.0, sin(a1))
		st.set_normal(Vector3.UP)
		st.add_vertex(c0 * (1.0 - w)); st.add_vertex(c0); st.add_vertex(c1)
		st.add_vertex(c0 * (1.0 - w)); st.add_vertex(c1); st.add_vertex(c1 * (1.0 - w))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.95, 0.72, 0.95) if landed else Color(1.0, 1.0, 1.0, 0.9)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = Vector3(at.x, 0.14, at.z)
	mi.scale = Vector3.ONE * radius * 0.45
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * radius, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.32).set_delay(0.08)
	tw.chain().tween_callback(mi.queue_free)
