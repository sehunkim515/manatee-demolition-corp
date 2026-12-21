extends "res://scripts/items/float_item.gd"

const RANGE := 10.0
const FLY_TIME := 0.7
const PEAK := 2.6

var _cool := 1.5
var _cans: Array = []


func _tick(delta: float) -> void:
	_cool -= delta
	if _cool <= 0.0:
		_cool = s("cooldown")
		var targets: Array = game.enemies_in(game.player_position(), RANGE)
		targets.shuffle()
		for i in int(s("count")):
			if i < targets.size():
				_lob(targets[i].global_position + targets[i].velocity * FLY_TIME * 0.8)
			elif not targets.is_empty():
				_lob(targets[0].global_position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
	for i in range(_cans.size() - 1, -1, -1):
		var c: Dictionary = _cans[i]
		c.t += delta / FLY_TIME
		var n: Node3D = c.node
		n.global_position = arc(c.from, c.to, minf(c.t, 1.0), PEAK)
		n.rotate_object_local(Vector3.RIGHT, delta * 11.0)
		if c.t >= 1.0:
			_burst(c.to)
			n.queue_free()
			_cans.remove_at(i)


func _retire() -> void:
	for c in _cans:
		c.node.queue_free()
	_cans.clear()


func _lob(at: Vector3) -> void:
	var n := ItemCatalog.model(id)
	n.scale = Vector3.ONE * 0.8
	game.fx_root.add_child(n)
	n.global_position = global_position
	n.rotation.y = randf() * TAU
	at.y = 0.9
	_cans.append({"node": n, "from": global_position, "to": at, "t": 0.0})


func _burst(at: Vector3) -> void:
	var r := s("radius")
	for e in game.enemies_in(at, r):
		var away: Vector3 = e.global_position - at
		away.y = 0.0
		strike(e, s("damage"), away.normalized(), 5.0)
	Fx.foam(game.fx_root, at, r)
	sfx("foam_pop", at)
	game.camera.shake(0.07)
	game.camera.kick(game.player_position() - at, 0.12)
