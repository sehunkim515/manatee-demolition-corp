extends "res://scripts/items/float_item.gd"

const TOOL_SCALE := 0.8
const TIP := 1.19
const THRUST := 0.12
const STUCK := 0.35
const YANK := 0.16
const BOMB_FUSE := 0.7
const HAT_TIME := 4.0
const FLY_Y := 1.0
const FISH_PULL_R := 2.5

var _cool := 0.8
var _phase := 0
var _pt := 0.0
var _target: Node3D
var _caught: Array = []
var _tool: Node3D
var _cup: Node3D
var _dir := Vector3.FORWARD
var _from := Vector3.ZERO
var _tip_at := Vector3.ZERO
var _bombs: Array = []


func _ready_item() -> void:
	holder.rotation.x = -0.6
	_tool = ItemCatalog.model(id)
	_tool.scale = Vector3.ONE * TOOL_SCALE
	_tool.visible = false
	game.fx_root.add_child(_tool)
	_cup = _tool.find_child("PlungerCup", true, false) as Node3D


func reach() -> float:
	return s("reach")


func _tick(delta: float) -> void:
	_tick_bombs(delta)
	match _phase:
		0:
			_cool -= delta
			if _cool <= 0.0:
				_target = _pick_target()
				if _target:
					_start()
				else:
					_cool = 0.15
		1:
			_pt += delta / THRUST
			if not _alive(_target):
				_end()
				return
			_tip_at = _target.global_position
			_tip_at.y = FLY_Y
			_place(_from.lerp(_tip_at, minf(_pt, 1.0)))
			if _pt >= 1.0:
				_stick()
		2:
			_pt += delta / STUCK
			_place(_tip_at)
			if _cup:
				_cup.scale.z = lerpf(_cup.scale.z, 1.0, 1.0 - exp(-10.0 * delta))
			if _pt >= 1.0:
				_yank()
		3:
			_pt += delta / YANK
			var k := 1.0 - minf(_pt, 1.0)
			var back := _home().lerp(_tip_at, k)
			_place(back)
			if id == "fishing_plunger":
				for c in _caught:
					var o = c.enemy
					if _alive(o):
						o.hold(back + (c.off as Vector3) * k, 0.1)
			if _pt >= 1.0:
				if id == "fishing_plunger":
					for c in _caught:
						var o = c.enemy
						if _alive(o):
							_hit(o, s("damage"), 4.0)
				_end()


func _pick_target() -> Node3D:
	var p: Vector3 = game.player_position()
	var best: Node3D = null
	var best_d := INF
	for e in game.enemies_in(p, reach()):
		if e.is_held():
			continue
		var d: float = e.global_position.distance_squared_to(p)
		if d < best_d and not (game.arena and game.arena.blocks_segment(p, e.global_position, 0.1)):
			best_d = d
			best = e
	return best


func _home() -> Vector3:
	var p: Vector3 = game.player_position()
	p.y = FLY_Y
	return p + _dir * 0.7


func _start() -> void:
	_phase = 1
	_pt = 0.0
	var p: Vector3 = game.player_position()
	_dir = _target.global_position - p
	_dir.y = 0.0
	_dir = _dir.normalized()
	_from = _home()
	_tool.visible = true
	holder.visible = false
	_place(_from)
	sfx("plunger_shoot")


func _place(tip: Vector3) -> void:
	_tool.global_position = tip - _dir * TIP * TOOL_SCALE
	_tool.look_at(_tool.global_position + _dir, Vector3.UP)


func _stick() -> void:
	_phase = 2
	_pt = 0.0
	if _cup:
		_cup.scale.z = 0.45
	sfx("plunger_stick", _tip_at)
	if not _target.hold(_tip_at, STUCK + YANK + 0.05):
		_hit(_target, s("damage"), 3.0)
		_phase = 3
		return
	_target.take_damage(0.01, Vector3.ZERO, 0.0)
	Fx.spark(game.fx_root, _tip_at)
	if id == "fishing_plunger":
		_caught.clear()
		for o in game.enemies_in(_tip_at, FISH_PULL_R):
			if o == _target:
				_caught.append({"enemy": o, "off": Vector3.ZERO})
			elif not o.is_held() and o.hold(_tip_at, STUCK + YANK + 0.05):
				o.take_damage(0.01, Vector3.ZERO, 0.0)
				var off: Vector3 = o.global_position - _tip_at
				off.y = 0.0
				_caught.append({"enemy": o, "off": off.limit_length(1.2)})
		if _caught.is_empty():
			_caught.append({"enemy": _target, "off": Vector3.ZERO})
		if game.has_method("pull_pearls_in"):
			game.pull_pearls_in(_tip_at, FISH_PULL_R)
	match id:
		"sticky_bomb":
			_attach_bomb(_target)
		"duck_hat":
			_attach_hat(_target)


func _yank() -> void:
	_phase = 3
	_pt = 0.0
	if not _alive(_target):
		return
	match id:
		"plunger":
			_hit(_target, s("damage"), s("fling"))
		"sticky_bomb", "duck_hat":
			strike(_target, s("damage"), _dir, 2.0)
		"fishing_plunger":
			sfx("fishing_reel", _tip_at)
	game.camera.kick(_dir, 0.08)


func _hit(e: Node3D, dmg: float, fling: float) -> void:
	strike(e, dmg, _dir, fling)
	Fx.spark(game.fx_root, e.global_position + Vector3.UP * 0.3)


func _end() -> void:
	_phase = 0
	_tool.visible = false
	holder.visible = true
	if _cup:
		_cup.scale.z = 1.0
	_cool = s("cooldown")
	_target = null
	_caught.clear()


static func _alive(e) -> bool:
	return e != null and is_instance_valid(e) and not e.dead


func _attach_bomb(e: Node3D) -> void:
	var can := ItemCatalog.model("soda_can")
	can.scale = Vector3.ONE * 0.6
	e.add_child(can)
	can.position = Vector3(0, 0.35, 0)
	e.hold(_tip_at, STUCK + YANK + BOMB_FUSE)
	_bombs.append({"enemy": e, "can": can, "t": BOMB_FUSE + STUCK + YANK, "at": _tip_at})


func _tick_bombs(delta: float) -> void:
	for i in range(_bombs.size() - 1, -1, -1):
		var b: Dictionary = _bombs[i]
		b.t -= delta
		var e = b.enemy
		if _alive(e):
			b.at = e.global_position
			(b.can as Node3D).rotation.z = sin(b.t * 60.0) * 0.3
		if b.t <= 0.0 or not _alive(e):
			_bombs.remove_at(i)
			if is_instance_valid(b.can):
				(b.can as Node3D).queue_free()
			_burst_bomb(b.at)


func _burst_bomb(at: Vector3) -> void:
	var lc := part_level("soda_can")
	var r := ItemCatalog.stat("soda_can", "radius", lc) * 1.5
	var dmg := (s("damage") + ItemCatalog.stat("soda_can", "damage", lc)) * 1.5
	for e in game.enemies_in(at, r):
		var away: Vector3 = e.global_position - at
		away.y = 0.0
		strike(e, dmg, away.normalized(), 9.0)
	Fx.foam(game.fx_root, at, r)
	sfx("sticky_bomb_blast", at)
	game.camera.shake(0.12)
	game.camera.kick(game.player_position() - at, 0.15)
	game.hitstop(0.05)


class HatDecoy:
	extends RefCounted
	var enemy: Node3D
	var duck: Node3D
	var t := 0.0
	func lures(e: Node3D) -> bool:
		return e != enemy and is_instance_valid(enemy) and not enemy.dead and not e.type.mid_boss \
			and e.type.behavior != EnemyType.Behavior.BOSS \
			and e.global_position.distance_to(enemy.global_position) < 15.0
	func decoy_position() -> Vector3:
		return enemy.global_position

var _hats: Array = []


func _attach_hat(e: Node3D) -> void:
	var d := HatDecoy.new()
	d.enemy = e
	d.t = HAT_TIME
	d.duck = ItemCatalog.model("rubber_duck")
	d.duck.scale = Vector3.ONE * 0.6
	e.add_child(d.duck)
	d.duck.position = Vector3(0, 0.45, 0)
	e.hold(_tip_at, HAT_TIME)
	game.decoys.append(d)
	_hats.append(d)


func _physics_process(delta: float) -> void:
	super(delta)
	for i in range(_hats.size() - 1, -1, -1):
		var d: HatDecoy = _hats[i]
		d.t -= delta
		var alive := _alive(d.enemy)
		if alive:
			d.duck.rotation.y += delta * 3.0
		if d.t <= 0.0 or not alive:
			_hats.remove_at(i)
			game.decoys.erase(d)
			var at: Vector3 = d.enemy.global_position if alive else _tip_at
			if is_instance_valid(d.duck):
				d.duck.queue_free()
			_pop_hat(at)


func _pop_hat(at: Vector3) -> void:
	var ld := part_level("rubber_duck")
	var r := ItemCatalog.stat("rubber_duck", "pop_radius", ld) * 1.5
	var dmg := (s("damage") + ItemCatalog.stat("rubber_duck", "pop_damage", ld)) * 1.5
	for e in game.enemies_in(at, r):
		var away: Vector3 = e.global_position - at
		away.y = 0.0
		strike(e, dmg, away.normalized(), 10.0)
	Fx.squeak_pop(game.fx_root, at + Vector3.UP * 0.3, r)
	sfx("duck_hat_pop", at)
	game.camera.kick(game.player_position() - at, 0.15)
	game.hitstop(0.05)


func go_off() -> void:
	if _phase == 0:
		_cool = 0.0


func _retire() -> void:
	for d in _hats:
		game.decoys.erase(d)
		if is_instance_valid(d.duck):
			d.duck.queue_free()
	_hats.clear()
	for b in _bombs:
		if is_instance_valid(b.can):
			b.can.queue_free()
	_bombs.clear()
	_tool.queue_free()
