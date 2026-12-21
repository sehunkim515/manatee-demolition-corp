extends "res://scripts/items/float_item.gd"

const BIT_RADIUS := 2.0
const BIT_SPEED := 2.6
const BIT_HIT := 0.45
const HIT_EVERY := 0.5

var _bits: Array[Node3D] = []
var _orbit := 0.0
var _last_hit := {}
const NET_EVERY := 6.0
const NET_RADIUS := 22.0
var _net_cool := NET_EVERY


func _ready_item() -> void:
	holder.rotation.x = -1.1


func _on_level() -> void:
	game.magnet_bonus = s("pull")
	while _bits.size() < int(s("bits")):
		var b := MeshInstance3D.new()
		b.mesh = _bit_mesh(_bits.size())
		game.fx_root.add_child(b)
		_bits.append(b)


func _tick(delta: float) -> void:
	_orbit += delta * BIT_SPEED
	var p: Vector3 = game.player_position()
	var n := _bits.size()
	var now := _t
	for i in n:
		var a := _orbit + i * TAU / n
		var b := _bits[i]
		var at := p + Vector3(cos(a) * BIT_RADIUS, -0.2 + sin(_t * 3.0 + i) * 0.1, sin(a) * BIT_RADIUS)
		if game.arena:
			at.y = maxf(at.y, game.arena.obstacle_height_at(at, 0.15) + 0.3)
		b.global_position = at
		b.rotation += Vector3(3.1, 2.3, 1.7) * delta
		for e in game.enemies_in(b.global_position, BIT_HIT):
			var key: int = e.get_instance_id()
			if now - float(_last_hit.get(key, -10.0)) < HIT_EVERY:
				continue
			_last_hit[key] = now
			var away: Vector3 = e.global_position - p
			away.y = 0.0
			strike(e, s("bit_damage"), away.normalized(), 4.0)
			Fx.spark(game.fx_root, b.global_position)
	if _last_hit.size() > 200:
		_last_hit.clear()
	if id == "pearl_net":
		_net_cool -= delta
		if _net_cool <= 0.0:
			go_off()


func go_off() -> void:
	_net_cool = NET_EVERY
	var p: Vector3 = game.player_position()
	game.sweep_pearls(p, NET_RADIUS)
	Fx.net_sweep(game.fx_root, p, NET_RADIUS)


func _retire() -> void:
	for b in _bits:
		b.queue_free()
	_bits.clear()
	game.magnet_bonus = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	holder.rotation.y = sin(_t * 1.5) * 0.5


static func _bit_mesh(i: int) -> Mesh:
	var m := BoxMesh.new()
	var sizes := [Vector3(0.28, 0.12, 0.12), Vector3(0.18, 0.18, 0.1), Vector3(0.32, 0.05, 0.2)]
	m.size = sizes[i % 3]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.70, 0.73, 0.76) if i % 2 == 0 else Color(0.78, 0.42, 0.22)
	mat.roughness = 0.6
	mat.metallic = 0.3
	m.material = mat
	return m
