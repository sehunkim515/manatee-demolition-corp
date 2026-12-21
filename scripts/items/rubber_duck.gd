extends "res://scripts/items/float_item.gd"

const THROW_DIST := 3.8
const THROW_TIME := 0.55
const FLOAT_Y := 1.0
const LURE_RADIUS := 13.0
const BITE := 0.25

var _cool := 1.0
var _duck: Node3D
var _duck_hp := 0.0
var _phase := 0
var _fly_t := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _squash := 0.0
var _lure_t := 0.0


func _tick(delta: float) -> void:
	if _duck == null:
		_cool -= delta
		if _cool <= 0.0:
			_throw()
		return
	if _phase == 0:
		_fly_t += delta / THROW_TIME
		_duck.global_position = arc(_from, _to, minf(_fly_t, 1.0), 2.2)
		_duck.rotation.x = -_fly_t * TAU
		if _fly_t >= 1.0:
			_phase = 1
			_duck.rotation.x = 0.0
			_squash = 1.0
			game.decoys.append(self)
			_lure_t = 0.0
		return
	_lure_t -= delta
	if _lure_t <= 0.0:
		_lure_t = 2.5
		sfx("loud_duck_quack" if id == "loud_duck" else "duck_lure", _duck.global_position)
	var bitten := 0.0
	for e in game.enemies_in(_duck.global_position, 0.55):
		bitten += e.type.contact_damage
	if bitten > 0.0:
		_duck_hp -= bitten * BITE * delta
		_squash = maxf(_squash, 0.6)
	_squash = lerpf(_squash, 0.0, 1.0 - exp(-8.0 * delta))
	var sq := 1.0 + 0.25 * _squash * sin(_t * 40.0)
	_duck.scale = Vector3(sq, 2.0 - sq, sq) * model_scale()
	_duck.global_position.y = FLOAT_Y + sin(_t * 3.0) * 0.06
	_duck.rotation.y += sin(_t * 1.3) * delta * 0.6
	if _duck_hp <= 0.0:
		_pop()


func _throw() -> void:
	_from = global_position
	var p: Vector3 = game.player_position()
	var e: Node3D = game.nearest_enemy(p, 12.0)
	var dir := Vector3.ZERO
	if e:
		dir = e.global_position - p
	elif game.player.velocity.length() > 0.3:
		dir = game.player.velocity
	else:
		dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	dir.y = 0.0
	_to = p + dir.normalized() * THROW_DIST
	_to.y = FLOAT_Y
	_duck = ItemCatalog.model(id)
	_duck.scale = Vector3.ONE * model_scale()
	game.fx_root.add_child(_duck)
	_duck.global_position = _from
	_duck.rotation.y = atan2(-dir.x, -dir.z)
	_duck_hp = s("hp")
	_phase = 0
	_fly_t = 0.0
	holder.visible = false
	sfx("duck_throw")


func _pop() -> void:
	var at := _duck.global_position
	game.decoys.erase(self)
	var r := s("pop_radius")
	var dmg := s("pop_damage")
	var bomb := id == "bomb_duck"
	if bomb:
		var lc := part_level("soda_can")
		dmg = (dmg + ItemCatalog.stat("soda_can", "damage", lc) * 1.5)
		r = maxf(r, ItemCatalog.stat("soda_can", "radius", lc) * 1.5)
	for e in game.enemies_in(at, r):
		var away: Vector3 = e.global_position - at
		away.y = 0.0
		strike(e, dmg, away.normalized(), 12.0 if bomb else 9.0)
	Fx.squeak_pop(game.fx_root, at + Vector3.UP * 0.3, r)
	sfx("bomb_duck_blast" if bomb else "duck_hat_pop", at)
	if bomb:
		Fx.foam(game.fx_root, at, r)
	game.camera.shake(0.2 if bomb else 0.1)
	game.camera.kick(game.player_position() - at, 0.25 if bomb else 0.15)
	game.hitstop(0.06 if bomb else 0.04)
	_duck.queue_free()
	_duck = null
	holder.visible = true
	_cool = s("cooldown")


func lures(e: Node3D) -> bool:
	return _duck != null and _phase == 1 and e.type.behavior != EnemyType.Behavior.BOSS and e.type.behavior != EnemyType.Behavior.OCTOPUS and not e.type.mid_boss \
		and e.global_position.distance_to(_duck.global_position) < LURE_RADIUS * mult("lure")


func go_off() -> void:
	if _duck == null:
		_throw()
	elif _phase == 1:
		_pop()


func _retire() -> void:
	game.decoys.erase(self)
	if _duck:
		_duck.queue_free()
		_duck = null


func decoy_position() -> Vector3:
	return _duck.global_position
