class_name Recipes
extends RefCounted

const MATERIALS := {
	"rubber_duck": {"name": "ITEM_RUBBER_DUCK", "icon": "rubber_duck"},
	"soda_can": {"name": "ITEM_SODA_CAN", "icon": "soda_can"},
	"plunger": {"name": "ITEM_PLUNGER", "icon": "plunger"},
	"bowling_ball": {"name": "ITEM_BOWLING_BALL", "icon": "bowling_ball"},
	"tape": {"name": "MAT_TAPE", "icon": "mat_tape"},
	"rope": {"name": "MAT_ROPE", "icon": "mat_rope"},
	"alarm_clock": {"name": "MAT_ALARM_CLOCK", "icon": "alarm_clock", "region": 1},
	"balloon": {"name": "MAT_BALLOON", "icon": "balloon", "region": 1},
	"banana_peel": {"name": "MAT_BANANA_PEEL", "icon": "banana_peel", "region": 1},
	"battery": {"name": "MAT_BATTERY", "icon": "battery", "region": 1},
	"desk_fan": {"name": "MAT_DESK_FAN", "icon": "desk_fan", "region": 1},
	"dice": {"name": "MAT_DICE", "icon": "dice", "region": 1},
	"fishing_bobber": {"name": "MAT_FISHING_BOBBER", "icon": "fishing_bobber", "region": 1},
	"frying_pan": {"name": "MAT_FRYING_PAN", "icon": "frying_pan", "region": 1},
	"horseshoe": {"name": "ITEM_HORSESHOE_MAGNET", "icon": "horseshoe_magnet", "region": 1},
	"ketchup_bottle": {"name": "MAT_KETCHUP_BOTTLE", "icon": "ketchup_bottle", "region": 1},
	"magnifying_glass": {"name": "MAT_MAGNIFYING_GLASS", "icon": "magnifying_glass", "region": 1},
	"megaphone": {"name": "MAT_MEGAPHONE", "icon": "megaphone", "region": 1},
	"pencil": {"name": "MAT_PENCIL", "icon": "pencil", "region": 1},
	"rubber_band": {"name": "MAT_RUBBER_BAND", "icon": "rubber_band", "region": 1},
	"soap_bar": {"name": "MAT_SOAP_BAR", "icon": "soap_bar", "region": 1},
	"spring": {"name": "MAT_SPRING", "icon": "spring", "region": 1},
	"swim_fins": {"name": "MAT_SWIM_FINS", "icon": "swim_fins", "region": 1},
	"swim_tube": {"name": "MAT_SWIM_TUBE", "icon": "swim_tube", "region": 1},
	"toaster": {"name": "MAT_TOASTER", "icon": "toaster", "region": 1},
	"toilet_paper": {"name": "MAT_TOILET_PAPER", "icon": "toilet_paper", "region": 1},
	"toothpaste": {"name": "MAT_TOOTHPASTE", "icon": "toothpaste", "region": 1},
	"umbrella": {"name": "MAT_UMBRELLA", "icon": "umbrella", "region": 1},
	"wheel": {"name": "MAT_WHEEL", "icon": "wheel", "region": 1},
	"message_bottle": {"name": "MAT_MESSAGE_BOTTLE", "icon": "message_bottle", "region": 2},
	"mini_cannon": {"name": "MAT_MINI_CANNON", "icon": "mini_cannon", "region": 2},
	"mini_lighthouse": {"name": "MAT_MINI_LIGHTHOUSE", "icon": "mini_lighthouse", "region": 2},
	"pirate_bomb": {"name": "MAT_PIRATE_BOMB", "icon": "pirate_bomb", "region": 2},
	"pirate_compass": {"name": "MAT_PIRATE_COMPASS", "icon": "pirate_compass", "region": 2},
	"pirate_hook": {"name": "MAT_PIRATE_HOOK", "icon": "pirate_hook", "region": 2},
	"spyglass": {"name": "MAT_SPYGLASS", "icon": "spyglass", "region": 2},
	"blackhole_orb": {"name": "MAT_BLACKHOLE_ORB", "icon": "blackhole_orb", "region": 3},
	"jetpack_thruster": {"name": "MAT_JETPACK_THRUSTER", "icon": "jetpack_thruster", "region": 3},
	"laser_pointer": {"name": "MAT_LASER_POINTER", "icon": "laser_pointer", "region": 3},
	"plasma_globe": {"name": "MAT_PLASMA_GLOBE", "icon": "plasma_globe", "region": 3},
	"space_helmet": {"name": "MAT_SPACE_HELMET", "icon": "space_helmet", "region": 3},
}
const SUPPLIES := ["tape", "rope"]
const START_BAG := {"tape": 1, "rope": 1}
const START_SUPPLIES := START_BAG

const KEYS := {"D": "rubber_duck", "C": "soda_can", "P": "plunger", "B": "bowling_ball",
	"T": "tape", "R": "rope",
	"a": "alarm_clock", "L": "balloon", "N": "banana_peel", "E": "battery", "F": "desk_fan", "X": "dice",
	"b": "fishing_bobber", "p": "frying_pan", "H": "horseshoe", "K": "ketchup_bottle", "G": "magnifying_glass", "M": "megaphone",
	"I": "pencil", "U": "rubber_band", "S": "soap_bar", "W": "spring", "f": "swim_fins", "O": "swim_tube",
	"Z": "toaster", "u": "toilet_paper", "i": "toothpaste", "Y": "umbrella", "w": "wheel", "m": "message_bottle",
	"c": "mini_cannon", "h": "mini_lighthouse", "o": "pirate_bomb", "q": "pirate_compass", "k": "pirate_hook", "y": "spyglass",
	"V": "blackhole_orb", "J": "jetpack_thruster", "l": "laser_pointer", "g": "plasma_globe", "e": "space_helmet",}
const RECIPES := [
	{
		"id": "bomb_duck", "name": "ITEM_BOMB_DUCK", "icon": "rubber_duck", "item": "bomb_duck",
		"desc": "RECIPE_BOMB_DUCK_DESC",
		"pattern": ["DTC", "...", "..."],
		"mult": {"pop_damage": 1.5, "pop_radius": 1.5, "cooldown": 0.8}, "add": {}, "scale": 1.2,
	},
	{
		"id": "loud_duck", "name": "ITEM_LOUD_DUCK", "icon": "rubber_duck", "item": "loud_duck",
		"desc": "RECIPE_LOUD_DUCK_DESC",
		"pattern": ["DR.", ".L.", "..."],
		"mult": {"pop_damage": 2.0, "pop_radius": 1.5, "cooldown": 0.7, "hp": 1.5, "lure": 2.5}, "add": {},
		"scale": 1.2,
	},
	{
		"id": "sticky_bomb", "name": "ITEM_STICKY_BOMB", "icon": "plunger", "item": "sticky_bomb",
		"desc": "RECIPE_STICKY_BOMB_DESC",
		"pattern": ["P..", "C..", "..."],
		"mult": {"damage": 1.5}, "add": {}, "scale": 1.0,
	},
	{
		"id": "duck_hat", "name": "ITEM_DUCK_HAT", "icon": "plunger", "item": "duck_hat",
		"desc": "RECIPE_DUCK_HAT_DESC",
		"pattern": ["P..", "D..", "..."],
		"mult": {"damage": 1.5}, "add": {}, "scale": 1.0,
	},
	{
		"id": "foam_ball", "name": "ITEM_FOAM_BALL", "icon": "bowling_ball", "item": "foam_ball",
		"desc": "RECIPE_FOAM_BALL_DESC",
		"pattern": ["CBC", "...", "..."],
		"mult": {"damage": 1.0, "cooldown": 0.9}, "add": {}, "scale": 1.0,
	},
	{
		"id": "fishing_plunger", "name": "ITEM_FISHING_PLUNGER", "icon": "plunger", "item": "fishing_plunger",
		"desc": "RECIPE_FISHING_PLUNGER_DESC",
		"pattern": ["PR.", ".U.", "..."],
		"mult": {"reach": 2.5, "damage": 2.4, "cooldown": 0.55}, "add": {}, "scale": 1.0,
	},
	{
		"id": "flail_ball", "name": "ITEM_FLAIL_BALL", "icon": "bowling_flail", "item": "flail_ball",
		"desc": "RECIPE_FLAIL_BALL_DESC",
		"pattern": ["B..", "R..", "..."],
		"mult": {"damage": 1.5}, "add": {}, "scale": 1.0,
	},
	{
		"id": "whirl_ball", "name": "ITEM_WHIRL_BALL", "icon": "bowling_ball", "item": "whirl_ball",
		"desc": "RECIPE_WHIRL_BALL_DESC",
		"pattern": ["PBP", "...", "..."],
		"mult": {"damage": 1.6, "speed": 1.15, "cooldown": 0.85}, "add": {}, "scale": 1.1,
	},
	{
		"id": "strike_pins", "name": "ITEM_STRIKE_PINS", "icon": "soda_six_pack", "item": "strike_pins",
		"desc": "RECIPE_STRIKE_PINS_DESC",
		"pattern": ["CC.", ".B.", "..."],
		"mult": {"damage": 1.3, "cooldown": 0.9}, "add": {}, "scale": 1.1,
	},
	{"id": "bowling_slingshot", "name": "ITEM_BOWLING_SLINGSHOT", "icon": "bowling_slingshot", "item": "bowling_slingshot", "desc": "ITEM_BOWLING_SLINGSHOT_DESC", "region": 1,
		"pattern": ["BU.", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "tesla_orbit", "name": "ITEM_TESLA_ORBIT", "icon": "tesla_orbit", "item": "tesla_orbit", "desc": "ITEM_TESLA_ORBIT_DESC", "region": 1,
		"pattern": ["ETE", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "battery_railgun", "name": "ITEM_BATTERY_RAILGUN", "icon": "battery_railgun", "item": "battery_railgun", "desc": "ITEM_BATTERY_RAILGUN_DESC", "region": 1,
		"pattern": ["EE.", ".T.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "pencil_gatling", "name": "ITEM_PENCIL_GATLING", "icon": "pencil_gatling", "item": "pencil_gatling", "desc": "ITEM_PENCIL_GATLING_DESC", "region": 1,
		"pattern": ["FTI", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "pencil_hedgehog", "name": "ITEM_PENCIL_HEDGEHOG", "icon": "pencil_hedgehog", "item": "pencil_hedgehog", "desc": "ITEM_PENCIL_HEDGEHOG_DESC", "region": 1,
		"pattern": ["IUI", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "shock_soda", "name": "ITEM_SHOCK_SODA", "icon": "shock_soda", "item": "shock_soda", "desc": "ITEM_SHOCK_SODA_DESC", "region": 1,
		"pattern": ["CTE", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "quack_cannon", "name": "ITEM_QUACK_CANNON", "icon": "quack_cannon", "item": "quack_cannon", "desc": "ITEM_QUACK_CANNON_DESC", "region": 1,
		"pattern": ["DW.", ".T.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "squeaky_minefield", "name": "ITEM_SQUEAKY_MINEFIELD", "icon": "squeaky_minefield", "item": "squeaky_minefield", "desc": "ITEM_SQUEAKY_MINEFIELD_DESC", "region": 1,
		"pattern": ["L..", "R..", "D.."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "soap_skateboard", "name": "ITEM_SOAP_SKATEBOARD", "icon": "soap_skateboard", "item": "soap_skateboard", "desc": "ITEM_SOAP_SKATEBOARD_DESC", "region": 1,
		"pattern": ["S..", "Tw.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "toast_homing", "name": "ITEM_TOAST_HOMING", "icon": "toast_homing", "item": "toast_homing", "desc": "ITEM_TOAST_HOMING_DESC", "region": 1,
		"pattern": ["Z..", "HE.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "plunger_grapple", "name": "ITEM_PLUNGER_GRAPPLE", "icon": "plunger_grapple", "item": "plunger_grapple", "desc": "ITEM_PLUNGER_GRAPPLE_DESC", "region": 1,
		"pattern": ["PRU", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "sonic_megaphone", "name": "ITEM_SONIC_MEGAPHONE", "icon": "sonic_megaphone", "item": "sonic_megaphone", "desc": "ITEM_SONIC_MEGAPHONE_DESC", "region": 1,
		"pattern": ["GM.", ".E.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "umbrella_shield", "name": "ITEM_UMBRELLA_SHIELD", "icon": "umbrella_shield", "item": "umbrella_shield", "desc": "ITEM_UMBRELLA_SHIELD_DESC", "region": 1,
		"pattern": ["Y..", "W..", "w.."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "banana_boomerang", "name": "ITEM_BANANA_BOOMERANG", "icon": "banana_boomerang", "item": "banana_boomerang", "desc": "ITEM_BANANA_BOOMERANG_DESC", "region": 1,
		"pattern": ["NU.", ".N.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "toilet_paper_tornado", "name": "ITEM_TOILET_PAPER_TORNADO", "icon": "toilet_paper_tornado", "item": "toilet_paper_tornado", "desc": "ITEM_TOILET_PAPER_TORNADO_DESC", "region": 1,
		"pattern": ["Fu.", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "spicy_ketchup", "name": "ITEM_SPICY_KETCHUP", "icon": "spicy_ketchup", "item": "spicy_ketchup", "desc": "ITEM_SPICY_KETCHUP_DESC", "region": 1,
		"pattern": ["F..", "KG.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "time_bomb_clock", "name": "ITEM_TIME_BOMB_CLOCK", "icon": "time_bomb_clock", "item": "time_bomb_clock", "desc": "ITEM_TIME_BOMB_CLOCK_DESC", "region": 1,
		"pattern": ["aTC", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "minty_whip", "name": "ITEM_MINTY_WHIP", "icon": "minty_whip", "item": "minty_whip", "desc": "ITEM_MINTY_WHIP_DESC", "region": 1,
		"pattern": ["i..", "U..", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "frying_pan_slam", "name": "ITEM_FRYING_PAN_SLAM", "icon": "frying_pan_slam", "item": "frying_pan_slam", "desc": "ITEM_FRYING_PAN_SLAM_DESC", "region": 1,
		"pattern": ["pW.", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "lucky_dice", "name": "ITEM_LUCKY_DICE", "icon": "lucky_dice", "item": "lucky_dice", "desc": "ITEM_LUCKY_DICE_DESC", "region": 1,
		"pattern": ["X..", "H..", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "tube_pinball", "name": "ITEM_TUBE_PINBALL", "icon": "tube_pinball", "item": "tube_pinball", "desc": "ITEM_TUBE_PINBALL_DESC", "region": 1,
		"pattern": ["OW.", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "auto_angler", "name": "ITEM_AUTO_ANGLER", "icon": "auto_angler", "item": "auto_angler", "desc": "ITEM_AUTO_ANGLER_DESC", "region": 1,
		"pattern": ["b..", "WH.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "super_flipper_kick", "name": "ITEM_SUPER_FLIPPER_KICK", "icon": "super_flipper_kick", "item": "super_flipper_kick", "desc": "ITEM_SUPER_FLIPPER_KICK_DESC", "region": 1,
		"pattern": ["fWw", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "lighthouse_turret", "name": "ITEM_LIGHTHOUSE_TURRET", "icon": "lighthouse_turret", "item": "lighthouse_turret", "desc": "ITEM_LIGHTHOUSE_TURRET_DESC", "region": 2,
		"pattern": ["h..", "T..", "P.."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "bottle_bomber", "name": "ITEM_BOTTLE_BOMBER", "icon": "bottle_bomber", "item": "bottle_bomber", "desc": "ITEM_BOTTLE_BOMBER_DESC", "region": 2,
		"pattern": ["m..", "T..", "C.."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "manatee_broadside", "name": "ITEM_MANATEE_BROADSIDE", "icon": "manatee_broadside", "item": "manatee_broadside", "desc": "ITEM_MANATEE_BROADSIDE_DESC", "region": 2,
		"pattern": ["c..", "To.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "compass_hook", "name": "ITEM_COMPASS_HOOK", "icon": "compass_hook", "item": "compass_hook", "desc": "ITEM_COMPASS_HOOK_DESC", "region": 2,
		"pattern": ["kRq", "...", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "golden_sniper", "name": "ITEM_GOLDEN_SNIPER", "icon": "golden_sniper", "item": "golden_sniper", "desc": "ITEM_GOLDEN_SNIPER_DESC", "region": 2,
		"pattern": ["y..", "R..", "B.."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "blackhole_vacuum", "name": "ITEM_BLACKHOLE_VACUUM", "icon": "blackhole_vacuum", "item": "blackhole_vacuum", "desc": "ITEM_BLACKHOLE_VACUUM_DESC", "region": 3,
		"pattern": ["V..", "R..", "D.."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "jetpack_bowling", "name": "ITEM_JETPACK_BOWLING", "icon": "jetpack_bowling", "item": "jetpack_bowling", "desc": "ITEM_JETPACK_BOWLING_DESC", "region": 3,
		"pattern": ["JB.", ".T.", "..."], "mult": {}, "add": {}, "scale": 1.4},
	{"id": "plasma_satellite", "name": "ITEM_PLASMA_SATELLITE", "icon": "plasma_satellite", "item": "plasma_satellite", "desc": "ITEM_PLASMA_SATELLITE_DESC", "region": 3,
		"pattern": ["eg.", "lT.", "..."], "mult": {}, "add": {}, "scale": 1.4},
]


const STYLE := {
	"sticky_bomb": "melee", "duck_hat": "melee", "fishing_plunger": "melee", "flail_ball": "melee",
	"minty_whip": "melee", "frying_pan_slam": "melee", "super_flipper_kick": "melee", "umbrella_shield": "melee",
	"plunger_grapple": "melee", "compass_hook": "melee",
	"foam_ball": "shot", "strike_pins": "shot", "bowling_slingshot": "shot", "battery_railgun": "shot",
	"pencil_gatling": "shot", "shock_soda": "shot", "quack_cannon": "shot", "toast_homing": "shot",
	"banana_boomerang": "shot", "lucky_dice": "shot", "soap_skateboard": "shot", "auto_angler": "shot",
	"golden_sniper": "shot", "manatee_broadside": "shot", "bottle_bomber": "shot", "jetpack_bowling": "shot",
	"plasma_satellite": "shot",
	"bomb_duck": "placed", "loud_duck": "placed", "squeaky_minefield": "placed", "pencil_hedgehog": "placed",
	"time_bomb_clock": "placed", "tube_pinball": "placed", "lighthouse_turret": "placed",
	"tesla_orbit": "area", "sonic_megaphone": "area", "toilet_paper_tornado": "area", "spicy_ketchup": "area",
	"whirl_ball": "area", "blackhole_vacuum": "area",
}


static func revealed_material(r: Dictionary) -> String:
	var need := cost(r)
	for m in need:
		if not SUPPLIES.has(m):
			return m
	return need.keys()[0] if not need.is_empty() else ""


static func random_material(bag: Dictionary, open: Array = []) -> String:
	var recipes := recipes_in(open)
	var ids := materials_for(recipes)
	if randf() < 0.5:
		var want := []
		for r in recipes:
			var need := cost(r)
			var missing := []
			for m in need:
				if int(bag.get(m, 0)) < need[m]:
					missing.append(m)
			if missing.size() == 1 and not want.has(missing[0]):
				want.append(missing[0])
		if want.is_empty():
			for r in recipes:
				for m in cost(r):
					if int(bag.get(m, 0)) < cost(r)[m] and not want.has(m):
						want.append(m)
		if not want.is_empty():
			return want.pick_random()
	return ids.pick_random()


const BASE_MATERIALS := ["rubber_duck", "soda_can", "plunger", "bowling_ball", "tape", "rope", "battery", "rubber_band", "spring"]


static func material_region(m: String) -> int:
	return int(MATERIALS[m].get("region", 1))


static func materials_up_to(n: int) -> Array:
	return MATERIALS.keys().filter(func(m): return material_region(m) <= n)


static func materials_for_region(id: int) -> Array:
	return MATERIALS.keys().filter(func(m): return BASE_MATERIALS.has(m) or material_region(m) == id)


static func recipes_for_region(id: int) -> Array:
	var mats := materials_for_region(id)
	var out := []
	for r in RECIPES:
		if cost(r).keys().all(func(m): return mats.has(m)):
			out.append(r.id)
	return out


static func recipes_in(ids: Array) -> Array:
	if ids.is_empty():
		return RECIPES
	return RECIPES.filter(func(r): return ids.has(r.id))


static func materials_for(recipes: Array) -> Array:
	var out := []
	for m in MATERIALS:
		for r in recipes:
			if cost(r).has(m):
				out.append(m)
				break
	return out


static func get_recipe(id: String) -> Dictionary:
	for r in RECIPES:
		if r.id == id:
			return r
	return {}


static func pattern_cells(r: Dictionary) -> Array:
	var cells := []
	for row: String in r.pattern:
		for ch in row:
			cells.append(KEYS.get(ch, ""))
	return cells


static func normalize(cells: Array) -> String:
	var used_r := []
	var used_c := []
	for y in 3:
		for x in 3:
			if cells[y * 3 + x] != "":
				if not used_r.has(y): used_r.append(y)
				if not used_c.has(x): used_c.append(x)
	if used_r.is_empty():
		return ""
	var out := ""
	for y in range(used_r.min(), used_r.max() + 1):
		for x in range(used_c.min(), used_c.max() + 1):
			var c: String = cells[y * 3 + x]
			out += (c if c != "" else ".") + ","
		out += "/"
	return out


static func variants(cells: Array) -> Array:
	var out := []
	var cur := cells.duplicate()
	for k in 4:
		out.append(cur)
		var mir := []
		for y in 3:
			for x in 3:
				mir.append(cur[y * 3 + (2 - x)])
		out.append(mir)
		var rot := []
		for y in 3:
			for x in 3:
				rot.append(cur[(2 - x) * 3 + y])
		cur = rot
	return out


static func find_match(cells: Array) -> Dictionary:
	var key := normalize(cells)
	if key == "":
		return {}
	for r in RECIPES:
		for v in variants(pattern_cells(r)):
			if normalize(v) == key:
				return r
	return {}


static func cost(r: Dictionary) -> Dictionary:
	var need := {}
	for m in pattern_cells(r):
		if m != "":
			need[m] = need.get(m, 0) + 1
	return need


static func partners(id: String) -> Array:
	var out := []
	for r in RECIPES:
		var need := cost(r)
		if need.has(id):
			for m in need:
				if m != id and not out.has(m):
					out.append(m)
	return out
