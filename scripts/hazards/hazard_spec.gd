class_name HazardSpec
extends Resource

@export var hazard: Script
@export var first := 30.0
@export var every := 25.0
@export var every_late := 0.0
@export var values: Dictionary = {}


static func make(script: Script, first_at: float, gap: float, late := 0.0, vals := {}) -> HazardSpec:
	var s := HazardSpec.new()
	s.hazard = script
	s.first = first_at
	s.every = gap
	s.every_late = late
	s.values = vals
	return s
