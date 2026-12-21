class_name HazardDirector
extends Node3D

var game: Node
var specs: Array[HazardSpec] = []
var _next: Array[float] = []
var made := 0


static func attach(g: Node, list: Array) -> HazardDirector:
	var d := HazardDirector.new()
	d.name = "Hazards"
	d.game = g
	g.add_child(d)
	for s in list:
		if s is HazardSpec:
			d.add(s)
	return d


func add(s: HazardSpec) -> void:
	if s.hazard == null or not _is_hazard(s.hazard):
		push_error("HazardSpec: %s does not extend Hazard, skipped" % s.hazard)
		return
	specs.append(s)
	_next.append(maxf(s.first, game.time))


func _physics_process(_delta: float) -> void:
	if game == null or game.over:
		return
	for i in specs.size():
		if game.time < _next[i]:
			continue
		spawn(specs[i])
		_next[i] = game.time + _gap(specs[i])


func _gap(s: HazardSpec) -> float:
	if s.every_late <= 0.0:
		return s.every
	var k := clampf(game.time / maxf(game.run_length, 1.0), 0.0, 1.0)
	return lerpf(s.every, s.every_late, k)


func spawn(s: HazardSpec) -> Hazard:
	var h := s.hazard.new() as Hazard
	h.game = game
	for k in s.values:
		if not str(k) in h:
			push_error("HazardSpec: %s has no '%s', ignored" % [s.hazard.resource_path.get_file(), k])
			continue
		h.set(str(k), s.values[k])
	add_child(h)
	made += 1
	return h


static func _is_hazard(script: Script) -> bool:
	var s := script
	while s:
		if s == Hazard:
			return true
		s = s.get_base_script()
	return false
