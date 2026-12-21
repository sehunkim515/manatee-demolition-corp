class_name JunkKinds
extends RefCounted

const CATEGORIES := {
	"heavy": {"hp": 3.5},
	"paper": {"hp": 2.0},
	"rubber": {"hp": 2.0},
	"metal": {"hp": 2.5},
	"glass": {"hp": 2.5},
	"soft": {"hp": 2.0},
}
const BIG_HP := 3.5

const BLAST := {
	"small": {"r": 2.0, "dmg": 8.0, "push": 5.0, "junk": 2.0},
	"big": {"r": 3.0, "dmg": 16.0, "push": 8.0, "junk": 3.0},
}
const BOSS_CAP := 4.0
const PEARL_CHANCE := 0.35
const SMALL_MATERIAL := 0.02

const KINDS := {
	"bowling_ball": {"model": "bowling_ball", "cat": "heavy"},
	"frying_pan": {"model": "frying_pan", "cat": "heavy"},
	"wheel": {"model": "wheel", "cat": "heavy"},
	"horseshoe": {"model": "horseshoe_magnet", "cat": "heavy"},
	"mini_cannon": {"model": "mini_cannon", "cat": "heavy"},
	"pirate_bomb": {"model": "pirate_bomb", "cat": "heavy"},
	"toilet_paper": {"model": "toilet_paper", "cat": "paper"},
	"tape": {"model": "duct_tape", "cat": "paper"},
	"pencil": {"model": "pencil", "cat": "paper"},
	"banana_peel": {"model": "banana_peel", "cat": "paper"},
	"umbrella": {"model": "umbrella", "cat": "paper", "big": true},
	"rope": {"model": "rope", "cat": "rubber"},
	"rubber_band": {"model": "rubber_band", "cat": "rubber"},
	"balloon": {"model": "balloon", "cat": "rubber"},
	"rubber_duck": {"model": "rubber_duck", "cat": "rubber"},
	"swim_tube": {"model": "swim_tube", "cat": "rubber", "big": true},
	"swim_fins": {"model": "swim_fins", "cat": "rubber"},
	"plunger": {"model": "weapons/plunger", "chunks": "plunger", "cat": "rubber"},
	"soda_can": {"model": "soda_can", "cat": "metal"},
	"battery": {"model": "battery", "cat": "metal"},
	"spring": {"model": "spring", "cat": "metal"},
	"alarm_clock": {"model": "alarm_clock", "cat": "metal"},
	"pirate_compass": {"model": "pirate_compass", "cat": "metal"},
	"pirate_hook": {"model": "pirate_hook", "cat": "metal"},
	"laser_pointer": {"model": "laser_pointer", "cat": "metal"},
	"toaster": {"model": "toaster", "cat": "metal", "big": true},
	"desk_fan": {"model": "desk_fan", "cat": "metal", "big": true},
	"megaphone": {"model": "megaphone", "cat": "metal", "big": true},
	"jetpack_thruster": {"model": "jetpack_thruster", "cat": "metal", "big": true},
	"message_bottle": {"model": "message_bottle", "cat": "glass"},
	"magnifying_glass": {"model": "magnifying_glass", "cat": "glass"},
	"spyglass": {"model": "spyglass", "cat": "glass"},
	"dice": {"model": "dice", "cat": "glass"},
	"fishing_bobber": {"model": "fishing_bobber", "cat": "glass"},
	"plasma_globe": {"model": "plasma_globe", "cat": "glass"},
	"space_helmet": {"model": "space_helmet", "cat": "glass", "big": true},
	"mini_lighthouse": {"model": "mini_lighthouse", "cat": "glass", "big": true},
	"blackhole_orb": {"model": "blackhole_orb", "cat": "glass"},
	"ketchup_bottle": {"model": "ketchup_bottle", "cat": "soft"},
	"toothpaste": {"model": "toothpaste", "cat": "soft"},
	"soap_bar": {"model": "soap_bar", "cat": "soft"},
}

const WEAPON := "weapon:"
const WEAPON_CAT := "metal"
const WEAPON_HP := 4.0


static func is_weapon(m: String) -> bool:
	return m.begins_with(WEAPON)


static func hit_sfx(cat: String) -> String:
	return "junk_hit_" + cat


static func break_sfx(cat: String) -> String:
	return "junk_break_" + cat


static func has(m: String) -> bool:
	return KINDS.has(m)


static func category(m: String) -> String:
	if is_weapon(m):
		return WEAPON_CAT
	return str(KINDS.get(m, {}).get("cat", "heavy"))


static func data(m: String) -> Dictionary:
	return CATEGORIES[category(m)]


static func hp(m: String) -> float:
	if is_weapon(m):
		return WEAPON_HP
	return BIG_HP if big(m) else float(data(m).hp)


static func big(m: String) -> bool:
	return is_weapon(m) or category(m) == "heavy" or bool(KINDS.get(m, {}).get("big", false))


static func blast(m: String) -> Dictionary:
	return BLAST.big if big(m) else BLAST.small


static func model(m: String) -> String:
	return str(KINDS.get(m, {}).get("model", m))


static func chunks(m: String) -> String:
	var k: Dictionary = KINDS.get(m, {})
	return str(k.get("chunks", k.get("model", m)))
