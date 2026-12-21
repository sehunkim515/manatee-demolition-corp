class_name Elements
extends RefCounted

const ALL := ["fire", "electric", "ice"]
const DATA := {
	"fire": {"name": "ELEM_FIRE", "color": Color(1.0, 0.42, 0.12),
		"desc": "ELEM_FIRE_DESC"},
	"electric": {"name": "ELEM_ELECTRIC", "color": Color(1.0, 0.9, 0.2),
		"desc": "ELEM_ELECTRIC_DESC"},
	"ice": {"name": "ELEM_ICE", "color": Color(0.55, 0.88, 1.0),
		"desc": "ELEM_ICE_DESC"},
}

const FIRE_TIME := 3.0
const FIRE_DPS := 0.3
const FIRE_SPREAD := 1
const FIRE_SPREAD_RANGE := 3.5
const FIRE_SPREAD_KEEP := 0.8
const ELECTRIC_DAMAGE := 0.9
const ELECTRIC_CHANCE := 0.4
const ELECTRIC_CHAIN := 2
const ELECTRIC_RANGE := 3.5
const ELECTRIC_SHARE := 0.7
const ICE_EVERY := 2.5
const ICE_FREEZE := 1.0
const ICE_SLOW := 0.5
const ICE_SLOW_TIME := 2.0
