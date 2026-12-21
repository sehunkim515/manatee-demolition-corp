extends RefCounted

var w: Node3D
var _list: Array = []


func _init(weapon: Node3D) -> void:
	w = weapon


static func densest(game: Node, center: Vector3, reach: float, r: float, skip: Node3D = null) -> Node3D:
	var best: Node3D = null
	var best_n := -1
	var seen := 0
	for e in game.enemies_in(center, reach):
		if e == skip or e.dead:
			continue
		seen += 1
		if seen > 24:
			break
		var n := 0
		for o in game.enemies_in(e.global_position, r):
			if o != skip and not o.dead:
				n += 1
		if n > best_n:
			best_n = n
			best = e
	return best


func add(e: Node3D, dir: Vector3, speed: float, dmg: float, time := 0.5, land := 0.0) -> bool:
	if e == null or e.dead or e.type.knockback_resist >= 0.8:
		return false
	e._push = dir * speed
	_list.append({"e": e, "t": time, "dmg": dmg, "dir": dir, "land": land, "hit": {e.get_instance_id(): true}})
	return true


func busy() -> bool:
	return not _list.is_empty()


func tick(delta: float) -> void:
	for i in range(_list.size() - 1, -1, -1):
		var f: Dictionary = _list[i]
		var e: Node3D = f.e
		f.t -= delta
		if f.t <= 0.0 or not is_instance_valid(e) or e.dead:
			_list.remove_at(i)
			if float(f.land) > 0.0 and is_instance_valid(e) and not e.dead:
				w.hit(e, f.land, Vector3.ZERO, 0.0)
				Fx.pop(w.game.fx_root, e.global_position + Vector3.UP * 0.3, 0.4)
			continue
		if int(f.t * 30.0) % 3 == 0:
			Fx.twinkle(w.game.fx_root, e.global_position + Vector3.UP * 0.5)
		for o in w.game.enemies_in(e.global_position, e.type.radius + 0.7):
			var k: int = o.get_instance_id()
			if f.hit.has(k) or o.dead:
				continue
			f.hit[k] = true
			w.hit(o, f.dmg, f.dir, 9.0)
			Fx.squeak_pop(w.game.fx_root, o.global_position + Vector3.UP * 0.3, 0.7)


func clear() -> void:
	_list.clear()
