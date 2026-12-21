extends Node3D

var game: Node
var id := ""
var level := 1
var slot := 0
var evo := {}
var parts := {}
var element := ""
var _ice_ready := 0.0

var holder: Node3D
const HOLDER_KEEP := ["rubber_duck", "bomb_duck", "loud_duck", "soda_can"]
var keep_holder := false
var _hover: Node3D
var _t := 0.0
const HOVER_RADIUS := 1.55
const HOVER_HEIGHT := 0.55
const HOVER_SCALE := 0.5


func setup(g: Node, item_id: String, slot_index: int) -> void:
	game = g
	id = item_id
	slot = slot_index
	top_level = true
	keep_holder = HOLDER_KEEP.has(id)
	_hover = Node3D.new()
	_hover.name = "Hover"
	_hover.visible = keep_holder
	add_child(_hover)
	holder = ItemCatalog.model(id)
	holder.scale = Vector3.ONE * HOVER_SCALE
	_hover.add_child(holder)
	_t = slot * 1.7
	_ready_item()


func set_level(l: int) -> void:
	level = l
	_on_level()


func s(key: String) -> float:
	var v := ItemCatalog.stat(id, key, level)
	if not evo.is_empty():
		v = v * float(evo.mult.get(key, 1.0)) + float(evo.add.get(key, 0.0))
	return v


func part_level(_part_id: String) -> int:
	return level


const HIT_SOUNDS := {"flail_ball": "flail_hit", "whirl_ball": "whirl_hit",
	"horseshoe_magnet": "magnet_scrap_hit", "pearl_net": "magnet_scrap_hit"}


func sfx(sound: String, at: Variant = null) -> void:
	Audio.play_sfx(sound, at if at is Vector3 else global_position)


var _loops := {}

func loop_sfx(sound: String, on: bool, follow: Node3D = null) -> void:
	if bool(_loops.get(sound, false)) == on:
		return
	_loops[sound] = on
	Audio.loop(self, sound, on, follow if follow else self)


func _loops_off() -> void:
	for sound in _loops:
		if _loops[sound]:
			loop_sfx(sound, false)


func strike(e: Node3D, dmg: float, dir: Vector3, push: float) -> void:
	if e == null or not is_instance_valid(e) or e.dead:
		return
	if HIT_SOUNDS.has(id):
		sfx(HIT_SOUNDS[id], e.global_position)
	game.set("dmg_src", id)
	_strike(e, dmg, dir, push)
	game.set("dmg_src", "")


func _strike(e: Node3D, dmg: float, dir: Vector3, push: float) -> void:
	match element:
		"fire":
			e.burn(dmg * Elements.FIRE_DPS, Elements.FIRE_TIME,
				Elements.FIRE_SPREAD)
			e.take_damage(dmg, dir, push)
			sfx("elem_fire", e.global_position)
		"electric":
			var d := dmg * Elements.ELECTRIC_DAMAGE
			e.take_damage(d, dir, push)
			e.shock(0.32)
			if randf() < Elements.ELECTRIC_CHANCE:
				_zap(e, d * Elements.ELECTRIC_SHARE)
		"ice":
			e.take_damage(dmg, dir, push)
			if _ice_ready <= 0.0 and not e.dead:
				_ice_ready = Elements.ICE_EVERY
				e.freeze(Elements.ICE_FREEZE)
				sfx("elem_ice", e.global_position)
		_:
			e.take_damage(dmg, dir, push)


func _zap(from: Node3D, dmg: float) -> void:
	var at: Vector3 = from.global_position
	_zap_sfx(at)
	var n := 0
	var most := Elements.ELECTRIC_CHAIN
	for o in game.enemies_in(at, Elements.ELECTRIC_RANGE):
		if o == from or o.dead:
			continue
		Fx.zap(game.fx_root, at + Vector3.UP * 0.3, o.global_position + Vector3.UP * 0.3)
		o.take_damage(dmg, Vector3.ZERO, 0.0)
		o.shock(0.32)
		n += 1
		if n >= most:
			break


func mult(key: String) -> float:
	return float(evo.get("mult", {}).get(key, 1.0)) if not evo.is_empty() else 1.0


func evolve(r: Dictionary) -> void:
	evo = r
	holder.scale = Vector3.ONE * HOVER_SCALE * float(r.get("scale", 1.0))
	_on_level()


func model_scale() -> float:
	return float(evo.get("scale", 1.0))


func _physics_process(delta: float) -> void:
	_t += delta
	var p: Vector3 = game.player_position()
	var ring := 4
	if game.weapons:
		ring = maxi(4, game.weapons.float_slot_count)
	var a := slot * TAU / float(ring) + _t * 0.5
	global_position = p + Vector3(cos(a) * HOVER_RADIUS, HOVER_HEIGHT + sin(_t * 2.2) * 0.08, sin(a) * HOVER_RADIUS)
	holder.rotation.y += delta * 1.2
	_ice_ready -= delta
	if not game.over and game.player.alive:
		_tick(delta)
	elif not _loops.is_empty():
		_loops_off()


func retire() -> void:
	_loops_off()
	_retire()
	queue_free()


func _retire() -> void:
	pass


func go_off() -> void:
	pass


func _ready_item() -> void:
	pass


func _on_level() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


static func arc(a: Vector3, b: Vector3, k: float, h: float) -> Vector3:
	var p := a.lerp(b, k)
	p.y += 4.0 * h * k * (1.0 - k)
	return p


func _zap_sfx(at: Vector3) -> void:
	sfx("elem_electric", at)
