class_name ItemCatalog
extends RefCounted

const MAX_LEVEL := 5

const ITEMS := {
	"pistols": {
		"name": "ITEM_PISTOLS", "icon": "pipe_pistol", "kind": "hand",
		"desc": "ITEM_PISTOLS_DESC",
		"stats": {"fire_rate": [2.5, 3.0, 3.0, 3.5, 4.0], "damage": [1.0, 1.0, 1.5, 1.5, 2.0]},
		"labels": {"fire_rate": ["STAT_FIRE_RATE", "%.1f/s"], "damage": ["STAT_DAMAGE", "%.1f"]},
	},
	"rubber_duck": {
		"name": "ITEM_RUBBER_DUCK", "icon": "rubber_duck", "kind": "material",
		"script": "res://scripts/items/rubber_duck.gd",
		"desc": "ITEM_RUBBER_DUCK_DESC",
		"stats": {"hp": [30, 45, 45, 60, 80], "cooldown": [6.0, 6.0, 4.5, 4.5, 3.5],
			"pop_damage": [3.0, 3.0, 5.0, 5.0, 8.0], "pop_radius": [2.5, 2.5, 3.0, 3.0, 3.5]},
		"labels": {"hp": ["STAT_HP", "%d"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"],
			"pop_damage": ["STAT_POP_DAMAGE", "%.0f"], "pop_radius": ["STAT_POP_RADIUS", "%.1fm"]},
	},
	"soda_can": {
		"name": "ITEM_SODA_CAN", "icon": "soda_can", "kind": "material",
		"script": "res://scripts/items/soda_can.gd",
		"desc": "ITEM_SODA_CAN_DESC",
		"stats": {"cooldown": [3.0, 3.0, 2.6, 2.6, 2.2], "count": [1, 1, 2, 2, 3],
			"damage": [4.0, 6.0, 6.0, 8.0, 10.0], "radius": [2.0, 2.4, 2.4, 2.8, 3.0]},
		"labels": {"cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"],
			"damage": ["STAT_DAMAGE", "%.0f"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"horseshoe_magnet": {
		"name": "ITEM_HORSESHOE_MAGNET", "icon": "horseshoe_magnet", "kind": "charm",
		"script": "res://scripts/items/magnet.gd",
		"desc": "ITEM_HORSESHOE_MAGNET_DESC",
		"stats": {"pull": [1.5, 2.5, 3.5, 4.5, 6.0], "bits": [2, 3, 3, 4, 5],
			"bit_damage": [1.0, 1.0, 1.5, 1.5, 2.0]},
		"labels": {"pull": ["STAT_PULL", "+%.1fm"], "bits": ["STAT_SCRAP", "FMT_PCS"], "bit_damage": ["STAT_SCRAP_DAMAGE", "%.1f"]},
	},
	"seaweed_bundle": {
		"name": "ITEM_SEAWEED_BUNDLE", "icon": "seaweed_bundle", "kind": "charm",
		"script": "res://scripts/items/seaweed_bundle.gd",
		"desc": "ITEM_SEAWEED_BUNDLE_DESC",
		"stats": {"speed": [0.7, 1.3, 2.0, 2.5, 3.0], "heal": [3, 5, 8, 10, 12],
			"every": [10.0, 8.0, 6.0, 5.0, 4.0]},
		"labels": {"speed": ["STAT_SPEED", "+%.1fm/s"], "heal": ["STAT_HEAL", "+%d"], "every": ["STAT_EVERY", "FMT_SEC0"]},
	},
	"pretty_shell": {
		"name": "ITEM_PRETTY_SHELL", "icon": "pretty_shell", "kind": "charm",
		"script": "res://scripts/items/pretty_shell.gd",
		"desc": "ITEM_PRETTY_SHELL_DESC",
		"stats": {"hp": [10, 20, 30, 40, 50], "invuln": [0.12, 0.22, 0.32, 0.41, 0.5],
			"pulse": [3.2, 4.0, 5.0, 5.5, 6.0]},
		"labels": {"hp": ["STAT_MAX_HP", "+%d"], "invuln": ["STAT_INVULN", "FMT_PLUS_SEC2"], "pulse": ["STAT_WAVE_RADIUS", "%.1fm"]},
	},
	"snorkel_goggles": {
		"name": "ITEM_SNORKEL_GOGGLES", "icon": "snorkel_goggles", "kind": "charm",
		"script": "res://scripts/items/snorkel.gd",
		"desc": "ITEM_SNORKEL_GOGGLES_DESC",
		"stats": {"pull": [1.5, 2.5, 3.5, 4.5, 6.0]},
		"labels": {"pull": ["STAT_PULL", "+%.1fm"]},
	},
	"buff_fin_oil": {
		"name": "ITEM_BUFF_FIN_OIL", "icon": "buff_fin_oil", "kind": "charm", "no_model": true,
		"script": "res://scripts/items/buff_charm.gd", "desc": "ITEM_BUFF_FIN_OIL_DESC",
		"stats": {"speed": [0.3, 0.55, 0.8, 1.05, 1.3]},
		"labels": {"speed": ["STAT_SPEED", "+%.1fm/s"]},
	},
	"buff_blubber": {
		"name": "ITEM_BUFF_BLUBBER", "icon": "buff_blubber", "kind": "charm", "no_model": true,
		"script": "res://scripts/items/buff_charm.gd", "desc": "ITEM_BUFF_BLUBBER_DESC",
		"stats": {"taken": [0.95, 0.91, 0.87, 0.84, 0.8]},
		"labels": {"taken": ["STAT_DAMAGE", "x%.2f"]},
	},
	"buff_rubber_gloves": {
		"name": "ITEM_BUFF_RUBBER_GLOVES", "icon": "buff_rubber_gloves", "kind": "charm", "no_model": true,
		"script": "res://scripts/items/buff_charm.gd", "desc": "ITEM_BUFF_RUBBER_GLOVES_DESC",
		"stats": {"dash_cut": [0.3, 0.5, 0.7, 0.9, 1.1]},
		"labels": {"dash_cut": ["STAT_COOLDOWN", "-%.1fs"]},
	},
	"buff_conch_horn": {
		"name": "ITEM_BUFF_CONCH_HORN", "icon": "buff_conch_horn", "kind": "charm", "no_model": true,
		"script": "res://scripts/items/buff_charm.gd", "desc": "ITEM_BUFF_CONCH_HORN_DESC",
		"stats": {"radius": [3.0, 3.4, 3.8, 4.2, 4.6], "damage": [3.0, 5.0, 7.0, 9.0, 12.0]},
		"labels": {"radius": ["STAT_WAVE_RADIUS", "%.1fm"], "damage": ["STAT_DAMAGE", "%.0f"]},
	},
	"buff_air_bubble": {
		"name": "ITEM_BUFF_AIR_BUBBLE", "icon": "buff_air_bubble", "kind": "charm", "no_model": true,
		"script": "res://scripts/items/buff_charm.gd", "desc": "ITEM_BUFF_AIR_BUBBLE_DESC",
		"stats": {"every": [40.0, 34.0, 28.0, 23.0, 18.0]},
		"labels": {"every": ["STAT_EVERY", "FMT_SEC0"]},
	},
	"buff_hot_pepper": {
		"name": "ITEM_BUFF_HOT_PEPPER", "icon": "buff_hot_pepper", "kind": "charm", "no_model": true,
		"script": "res://scripts/items/buff_charm.gd", "desc": "ITEM_BUFF_HOT_PEPPER_DESC",
		"stats": {"damage": [1.06, 1.12, 1.17, 1.22, 1.27]},
		"labels": {"damage": ["STAT_DAMAGE", "x%.2f"]},
	},
	"buff_lucky_coin": {
		"name": "ITEM_BUFF_LUCKY_COIN", "icon": "buff_lucky_coin", "kind": "charm", "no_model": true,
		"script": "res://scripts/items/buff_charm.gd", "desc": "ITEM_BUFF_LUCKY_COIN_DESC",
		"stats": {"double": [0.1, 0.16, 0.22, 0.28, 0.35]},
		"labels": {"double": ["STAT_PULL", "%.2f"]},
	},
	"plunger": {
		"name": "ITEM_PLUNGER", "icon": "plunger", "kind": "material", "model": "weapons/plunger",
		"script": "res://scripts/items/plunger.gd",
		"desc": "ITEM_PLUNGER_DESC",
		"stats": {"cooldown": [1.6, 1.4, 1.2, 1.0, 0.9], "damage": [4.0, 6.0, 8.0, 10.0, 12.0],
			"reach": [3.2, 3.6, 4.0, 4.4, 4.8], "fling": [14.0, 16.0, 18.0, 18.0, 20.0]},
		"labels": {"cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "damage": ["STAT_DAMAGE", "%.0f"],
			"reach": ["STAT_REACH", "%.1fm"], "fling": ["STAT_FLING", "%.0f"]},
	},
	"bowling_ball": {
		"name": "ITEM_BOWLING_BALL", "icon": "bowling_ball", "kind": "material",
		"script": "res://scripts/items/bowling_ball.gd",
		"desc": "ITEM_BOWLING_BALL_DESC",
		"stats": {"cooldown": [3.5, 3.0, 2.6, 2.3, 2.0], "count": [1, 1, 2, 2, 3],
			"damage": [5.0, 7.0, 9.0, 11.0, 13.0], "speed": [9.0, 9.0, 10.0, 10.0, 11.0]},
		"labels": {"cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"],
			"damage": ["STAT_DAMAGE", "%.0f"], "speed": ["STAT_SPEED", "%.0fm/s"]},
	},
	"bomb_duck": {
		"name": "ITEM_BOMB_DUCK", "icon": "rubber_duck", "kind": "crafted", "base": "rubber_duck",
		"script": "res://scripts/items/rubber_duck.gd", "desc": "ITEM_BOMB_DUCK_DESC",
		"look": "can_on_back", "stats": {}, "labels": {},
	},
	"loud_duck": {
		"name": "ITEM_LOUD_DUCK", "icon": "rubber_duck", "kind": "crafted", "base": "rubber_duck",
		"script": "res://scripts/items/rubber_duck.gd", "desc": "ITEM_LOUD_DUCK_DESC",
		"look": "rope_ring", "stats": {}, "labels": {},
	},
	"pearl_net": {
		"name": "ITEM_PEARL_NET", "icon": "horseshoe_magnet", "kind": "crafted", "base": "horseshoe_magnet",
		"script": "res://scripts/items/magnet.gd", "desc": "ITEM_PEARL_NET_DESC",
		"look": "rope_ring", "stats": {}, "labels": {},
	},
	"sticky_bomb": {
		"name": "ITEM_STICKY_BOMB", "icon": "plunger", "kind": "crafted", "base": "plunger",
		"script": "res://scripts/items/plunger.gd", "desc": "ITEM_STICKY_BOMB_DESC",
		"look": "can_on_cup", "stats": {}, "labels": {},
	},
	"duck_hat": {
		"name": "ITEM_DUCK_HAT", "icon": "plunger", "kind": "crafted", "base": "plunger",
		"script": "res://scripts/items/plunger.gd", "desc": "ITEM_DUCK_HAT_DESC",
		"look": "duck_on_cup", "stats": {}, "labels": {},
	},
	"fishing_plunger": {
		"name": "ITEM_FISHING_PLUNGER", "icon": "plunger", "kind": "crafted", "base": "plunger",
		"script": "res://scripts/items/plunger.gd", "desc": "ITEM_FISHING_PLUNGER_DESC",
		"look": "rope_ring", "stats": {}, "labels": {},
	},
	"flail_ball": {
		"name": "ITEM_FLAIL_BALL", "icon": "bowling_flail", "kind": "crafted", "base": "bowling_ball",
		"model": "crafted/bowling_flail",
		"script": "res://scripts/items/bowling_ball.gd", "desc": "ITEM_FLAIL_BALL_DESC",
		"stats": {}, "labels": {},
	},
	"foam_ball": {
		"name": "ITEM_FOAM_BALL", "icon": "bowling_ball", "kind": "crafted", "base": "bowling_ball",
		"script": "res://scripts/items/bowling_ball.gd", "desc": "ITEM_FOAM_BALL_DESC",
		"look": "can_on_top", "stats": {}, "labels": {},
	},
	"whirl_ball": {
		"name": "ITEM_WHIRL_BALL", "icon": "bowling_ball", "kind": "crafted", "base": "bowling_ball",
		"script": "res://scripts/items/bowling_ball.gd", "desc": "ITEM_WHIRL_BALL_DESC",
		"look": "plungers_on_sides", "stats": {}, "labels": {},
	},
	"strike_pins": {
		"name": "ITEM_STRIKE_PINS", "icon": "soda_six_pack", "kind": "crafted", "base": "bowling_ball",
		"script": "res://scripts/items/bowling_ball.gd", "desc": "ITEM_STRIKE_PINS_DESC",
		"look": "pins_ring", "stats": {}, "labels": {},
	},
	"bowling_slingshot": {
		"name": "ITEM_BOWLING_SLINGSHOT", "icon": "bowling_slingshot", "kind": "crafted", "model": "crafted/bowling_slingshot", "region": 1,
		"script": "res://scripts/items/arch/lob.gd", "desc": "ITEM_BOWLING_SLINGSHOT_DESC",
		"arch": {"proj": "bowling_ball", "proj_size": 0.42, "range": 11.0, "height": 4.0, "flight": 0.75, "roll_len": 5.0, "roll_speed": 9.0, "roll_dmg": 0.3},
		"stats": {"damage": [8.0, 10.0, 12.0, 13.5, 14.5], "cooldown": [2.6, 2.39, 2.21, 2.03, 1.82], "count": [1, 1, 2, 2, 3], "radius": [2.4, 2.59, 2.78, 2.98, 3.17]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"tesla_orbit": {
		"name": "ITEM_TESLA_ORBIT", "icon": "tesla_orbit", "kind": "crafted", "model": "crafted/tesla_orbit", "region": 1,
		"script": "res://scripts/items/arch/orbit.gd", "desc": "ITEM_TESLA_ORBIT_DESC",
		"arch": {"loop": true, "style": "fence", "fence_w": 0.3, "proj": "battery", "proj_size": 0.45, "speed": 2.8, "element": "electric"},
		"stats": {"damage": [2.2, 2.85, 3.6, 4.5, 5.5], "cooldown": [0.5, 0.46, 0.42, 0.39, 0.35], "count": [4, 4, 5, 5, 6], "radius": [2.2, 2.38, 2.55, 2.73, 2.9]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"battery_railgun": {
		"name": "ITEM_BATTERY_RAILGUN", "icon": "battery_railgun", "kind": "crafted", "model": "crafted/battery_railgun", "region": 1,
		"script": "res://scripts/items/arch/beam.gd", "desc": "ITEM_BATTERY_RAILGUN_DESC",
		"arch": {"width": 0.55, "color": "#fff2a0cc"},
		"stats": {"damage": [9.0, 11.7, 14.85, 18.45, 22.5], "cooldown": [2.2, 2.02, 1.87, 1.72, 1.54], "range": [14.0, 14.7, 15.4, 16.1, 16.8]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "range": ["STAT_REACH", "%.1fm"]},
	},
	"pencil_gatling": {
		"name": "ITEM_PENCIL_GATLING", "icon": "pencil_gatling", "kind": "crafted", "model": "crafted/pencil_gatling", "region": 1,
		"script": "res://scripts/items/arch/shoot.gd", "desc": "ITEM_PENCIL_GATLING_DESC",
		"arch": {"proj": "pencil", "proj_size": 0.42, "range": 12.0, "spread": 0.18},
		"stats": {"damage": [4.0, 4.6, 5.3, 6.1, 7.0], "cooldown": [0.28, 0.26, 0.24, 0.22, 0.2], "count": [1, 1, 1, 2, 2], "speed": [20.0, 21.0, 22.0, 23.0, 24.0]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "speed": ["STAT_SPEED", "%.0fm/s"]},
	},
	"pencil_hedgehog": {
		"name": "ITEM_PENCIL_HEDGEHOG", "icon": "pencil_hedgehog", "kind": "crafted", "model": "crafted/pencil_hedgehog", "region": 1,
		"script": "res://scripts/items/arch/trap.gd", "desc": "ITEM_PENCIL_HEDGEHOG_DESC",
		"arch": {"model": "self", "model_size": 0.55, "trigger": "touch", "effect": "spikes", "proj": "pencil", "proj_size": 0.35, "scatter": 2.5},
		"stats": {"damage": [7.0, 7.6, 8.2, 8.8, 9.5], "cooldown": [3.6, 3.31, 3.06, 2.81, 2.52], "count": [1, 1, 2, 2, 3], "radius": [7.0, 7.56, 8.12, 8.68, 9.24]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"shock_soda": {
		"name": "ITEM_SHOCK_SODA", "icon": "shock_soda", "kind": "crafted", "model": "crafted/shock_soda", "region": 1,
		"script": "res://scripts/items/arch/lob.gd", "desc": "ITEM_SHOCK_SODA_DESC",
		"arch": {"proj": "soda_can", "proj_size": 0.55, "range": 10.0, "chain": 4, "burst": "foam"},
		"stats": {"damage": [6.0, 7.8, 9.9, 12.3, 15.0], "cooldown": [3.0, 2.76, 2.55, 2.34, 2.1], "count": [1, 1, 2, 2, 3], "radius": [2.4, 2.59, 2.78, 2.98, 3.17]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"quack_cannon": {
		"name": "ITEM_QUACK_CANNON", "icon": "quack_cannon", "kind": "crafted", "model": "crafted/quack_cannon", "region": 1,
		"script": "res://scripts/items/arch/lob.gd", "desc": "ITEM_QUACK_CANNON_DESC",
		"arch": {"proj": "rubber_duck", "proj_size": 0.5, "range": 11.0, "height": 1.6, "flight": 0.45, "burst": "squeak", "bounces": 2, "hop_len": 2.6, "hop_dmg": 0.5},
		"stats": {"damage": [5.8, 7.0, 8.2, 9.0, 9.5], "cooldown": [2.4, 2.21, 2.04, 1.87, 1.68], "count": [1, 1, 2, 2, 3], "radius": [2.8, 3.02, 3.25, 3.47, 3.7]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"squeaky_minefield": {
		"name": "ITEM_SQUEAKY_MINEFIELD", "icon": "squeaky_minefield", "kind": "crafted", "model": "crafted/squeaky_minefield", "region": 1,
		"script": "res://scripts/items/arch/trap.gd", "desc": "ITEM_SQUEAKY_MINEFIELD_DESC",
		"arch": {"model": "rubber_duck", "model_size": 0.45, "trigger": "touch", "burst": "squeak", "scatter": 4.5, "max_traps": 9},
		"stats": {"damage": [9.0, 11.7, 14.85, 18.45, 22.5], "cooldown": [5.0, 4.6, 4.25, 3.9, 3.5], "count": [3, 3, 4, 4, 5], "radius": [2.6, 2.81, 3.02, 3.22, 3.43]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"soap_skateboard": {
		"name": "ITEM_SOAP_SKATEBOARD", "icon": "soap_skateboard", "kind": "crafted", "model": "crafted/soap_skateboard", "region": 1,
		"script": "res://scripts/items/arch/thrown.gd", "desc": "ITEM_SOAP_SKATEBOARD_DESC",
		"arch": {"loop": true, "style": "bounce", "proj": "self", "proj_size": 0.6, "life": 5.0},
		"stats": {"damage": [10.6, 13.8, 17.5, 21.6, 26.3], "cooldown": [3.8, 3.5, 3.25, 3.0, 2.7], "speed": [11.0, 11.55, 12.1, 12.65, 13.2], "range": [10.0, 10.5, 11.0, 11.5, 12.0]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "speed": ["STAT_SPEED", "%.0fm/s"], "range": ["STAT_REACH", "%.1fm"]},
	},
	"toast_homing": {
		"name": "ITEM_TOAST_HOMING", "icon": "toast_homing", "kind": "crafted", "model": "crafted/toast_homing", "region": 1,
		"script": "res://scripts/items/arch/homing.gd", "desc": "ITEM_TOAST_HOMING_DESC",
		"arch": {"proj": "self", "proj_size": 0.42, "turn": 4.0},
		"stats": {"damage": [7.0, 9.1, 11.55, 14.35, 17.5], "cooldown": [2.8, 2.58, 2.38, 2.18, 1.96], "count": [2, 2, 3, 3, 4], "radius": [1.6, 1.73, 1.86, 1.98, 2.11], "speed": [9.0, 9.45, 9.9, 10.35, 10.8]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"], "speed": ["STAT_SPEED", "%.0fm/s"]},
	},
	"plunger_grapple": {
		"name": "ITEM_PLUNGER_GRAPPLE", "icon": "plunger_grapple", "kind": "crafted", "model": "crafted/plunger_grapple", "region": 1,
		"script": "res://scripts/items/arch/thrown.gd", "desc": "ITEM_PLUNGER_GRAPPLE_DESC",
		"arch": {"style": "fling", "proj": "weapons/plunger", "proj_size": 0.45, "throw": 26.0, "crash": 0.8, "big_hit": 0.7},
		"stats": {"damage": [12.0, 15.6, 19.8, 24.6, 30.0], "cooldown": [1.4, 1.3, 1.2, 1.1, 1.0], "speed": [16.0, 16.8, 17.6, 18.4, 19.2], "range": [9.0, 9.45, 9.9, 10.35, 10.8]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "speed": ["STAT_SPEED", "%.0fm/s"], "range": ["STAT_REACH", "%.1fm"]},
	},
	"sonic_megaphone": {
		"name": "ITEM_SONIC_MEGAPHONE", "icon": "sonic_megaphone", "kind": "crafted", "model": "crafted/sonic_megaphone", "region": 1,
		"script": "res://scripts/items/arch/aura.gd", "desc": "ITEM_SONIC_MEGAPHONE_DESC",
		"arch": {"style": "cone", "angle": 38.0, "push": 14.0, "color": "#ffffff88"},
		"stats": {"damage": [4.0, 5.2, 6.7, 8.3, 10.0], "cooldown": [1.4, 1.29, 1.19, 1.09, 0.98], "radius": [5.5, 5.94, 6.38, 6.82, 7.26]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"umbrella_shield": {
		"name": "ITEM_UMBRELLA_SHIELD", "icon": "umbrella_shield", "kind": "crafted", "model": "crafted/umbrella_shield", "region": 1,
		"script": "res://scripts/items/arch/shield.gd", "desc": "ITEM_UMBRELLA_SHIELD_DESC",
		"arch": {"model_size": 0.9, "arc": 55.0, "push": 18.0},
		"stats": {"damage": [3.0, 3.9, 4.95, 6.15, 7.5], "cooldown": [0.45, 0.41, 0.38, 0.35, 0.32], "radius": [1.9, 2.05, 2.2, 2.36, 2.51]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"banana_boomerang": {
		"name": "ITEM_BANANA_BOOMERANG", "icon": "banana_boomerang", "kind": "crafted", "model": "crafted/banana_boomerang", "region": 1,
		"script": "res://scripts/items/arch/thrown.gd", "desc": "ITEM_BANANA_BOOMERANG_DESC",
		"arch": {"style": "boomerang", "proj": "banana_peel", "proj_size": 0.6},
		"stats": {"damage": [5.0, 6.5, 8.25, 10.25, 12.5], "cooldown": [2.0, 1.84, 1.7, 1.56, 1.4], "speed": [12.0, 12.6, 13.2, 13.8, 14.4], "range": [8.0, 8.4, 8.8, 9.2, 9.6]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "speed": ["STAT_SPEED", "%.0fm/s"], "range": ["STAT_REACH", "%.1fm"]},
	},
	"toilet_paper_tornado": {
		"name": "ITEM_TOILET_PAPER_TORNADO", "icon": "toilet_paper_tornado", "kind": "crafted", "model": "crafted/toilet_paper_tornado", "region": 1,
		"script": "res://scripts/items/arch/aura.gd", "desc": "ITEM_TOILET_PAPER_TORNADO_DESC",
		"arch": {"loop": true, "style": "tornado", "model": "self", "model_size": 0.8, "color": "#ffffff55"},
		"stats": {"damage": [2.0, 2.6, 3.3, 4.1, 5.0], "cooldown": [0.5, 0.46, 0.42, 0.39, 0.35], "radius": [2.2, 2.38, 2.55, 2.73, 2.9]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"spicy_ketchup": {
		"name": "ITEM_SPICY_KETCHUP", "icon": "spicy_ketchup", "kind": "crafted", "model": "crafted/spicy_ketchup", "region": 1,
		"script": "res://scripts/items/arch/aura.gd", "desc": "ITEM_SPICY_KETCHUP_DESC",
		"arch": {"loop": true, "style": "cone", "angle": 24.0, "push": 2.0, "element": "fire", "fx": "ember", "color": "#ff5a2a77"},
		"stats": {"damage": [2.0, 2.6, 3.3, 4.1, 5.0], "cooldown": [0.3, 0.28, 0.26, 0.23, 0.21], "radius": [4.5, 4.86, 5.22, 5.58, 5.94]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"time_bomb_clock": {
		"name": "ITEM_TIME_BOMB_CLOCK", "icon": "time_bomb_clock", "kind": "crafted", "model": "crafted/time_bomb_clock", "region": 1,
		"script": "res://scripts/items/arch/trap.gd", "desc": "ITEM_TIME_BOMB_CLOCK_DESC",
		"arch": {"model": "alarm_clock", "model_size": 0.55, "trigger": "timer", "fuse": 3.0, "scatter": 2.0},
		"stats": {"damage": [22.0, 28.6, 36.3, 45.1, 55.0], "cooldown": [5.0, 4.6, 4.25, 3.9, 3.5], "count": [1, 1, 2, 2, 3], "radius": [4.0, 4.32, 4.64, 4.96, 5.28]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"minty_whip": {
		"name": "ITEM_MINTY_WHIP", "icon": "minty_whip", "kind": "crafted", "model": "crafted/minty_whip", "region": 1,
		"script": "res://scripts/items/arch/swing.gd", "desc": "ITEM_MINTY_WHIP_DESC",
		"arch": {"style": "whip", "element": "ice", "color": "#8fffd6cc", "push": 5.0},
		"stats": {"damage": [6.0, 7.8, 9.9, 12.3, 15.0], "cooldown": [1.3, 1.2, 1.1, 1.01, 0.91], "radius": [5.0, 5.4, 5.8, 6.2, 6.6]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"frying_pan_slam": {
		"name": "ITEM_FRYING_PAN_SLAM", "icon": "frying_pan_slam", "kind": "crafted", "model": "crafted/frying_pan_slam", "region": 1,
		"script": "res://scripts/items/arch/swing.gd", "desc": "ITEM_FRYING_PAN_SLAM_DESC",
		"arch": {"style": "slam", "angle": 50.0, "shock_r": 3.5, "color": "#fff3c088"},
		"stats": {"damage": [9.0, 11.7, 14.85, 18.45, 22.5], "cooldown": [2.0, 1.84, 1.7, 1.56, 1.4], "radius": [3.0, 3.24, 3.48, 3.72, 3.96]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"lucky_dice": {
		"name": "ITEM_LUCKY_DICE", "icon": "lucky_dice", "kind": "crafted", "model": "crafted/lucky_dice", "region": 1,
		"script": "res://scripts/items/arch/thrown.gd", "desc": "ITEM_LUCKY_DICE_DESC",
		"arch": {"style": "dice", "proj": "dice", "proj_size": 0.42, "range": 9.0, "roll_time": 0.6},
		"stats": {"damage": [1.8, 2.0, 2.15, 2.3, 2.4], "cooldown": [1.6, 1.5, 1.4, 1.3, 1.2], "count": [1, 1, 2, 2, 2], "radius": [2.6, 2.8, 3.0, 3.2, 3.4]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"tube_pinball": {
		"name": "ITEM_TUBE_PINBALL", "icon": "tube_pinball", "kind": "crafted", "model": "crafted/tube_pinball", "region": 1,
		"script": "res://scripts/items/arch/trap.gd", "desc": "ITEM_TUBE_PINBALL_DESC",
		"arch": {"trigger": "bumper", "model": "swim_tube", "model_size": 0.9, "scatter": 3.5, "max_traps": 4, "life": 8.0, "push": 22.0, "throw": 24.0, "crash": 0.7, "rehit": 0.5},
		"stats": {"damage": [2.6, 3.4, 4.3, 5.3, 6.5], "cooldown": [4.0, 3.7, 3.4, 3.1, 2.8], "count": [1, 1, 1, 2, 2], "radius": [1.3, 1.4, 1.5, 1.6, 1.7]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"auto_angler": {
		"name": "ITEM_AUTO_ANGLER", "icon": "auto_angler", "kind": "crafted", "model": "crafted/auto_angler", "region": 1,
		"script": "res://scripts/items/arch/thrown.gd", "desc": "ITEM_AUTO_ANGLER_DESC",
		"arch": {"style": "angler", "proj": "fishing_bobber", "proj_size": 0.5, "pull": 7.0, "grab_r": 3.0},
		"stats": {"damage": [11.2, 14.5, 17.5, 20.5, 24.0], "cooldown": [1.7, 1.56, 1.43, 1.31, 1.18], "speed": [14.0, 14.7, 15.4, 16.1, 16.8], "range": [11.0, 11.55, 12.1, 12.65, 13.2], "treasure": [75.0, 68.0, 60.0, 52.0, 45.0]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "speed": ["STAT_SPEED", "%.0fm/s"], "range": ["STAT_REACH", "%.1fm"], "treasure": ["STAT_EVERY", "FMT_SEC0"]},
	},
	"super_flipper_kick": {
		"name": "ITEM_SUPER_FLIPPER_KICK", "icon": "super_flipper_kick", "kind": "crafted", "model": "crafted/super_flipper_kick", "region": 1,
		"script": "res://scripts/items/arch/swing.gd", "desc": "ITEM_SUPER_FLIPPER_KICK_DESC",
		"arch": {"style": "kick", "angle": 45.0, "wave_len": 7.0, "color": "#fffbe088"},
		"stats": {"damage": [7.0, 9.1, 11.55, 14.35, 17.5], "cooldown": [1.8, 1.66, 1.53, 1.4, 1.26], "radius": [3.0, 3.24, 3.48, 3.72, 3.96]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"lighthouse_turret": {
		"name": "ITEM_LIGHTHOUSE_TURRET", "icon": "lighthouse_turret", "kind": "crafted", "model": "crafted/lighthouse_turret", "region": 2,
		"script": "res://scripts/items/arch/beam.gd", "desc": "ITEM_LIGHTHOUSE_TURRET_DESC",
		"arch": {"loop": true, "turret": true, "model": "mini_lighthouse", "model_size": 1.0, "width": 0.4, "color": "#fff2a0bb"},
		"stats": {"damage": [3.0, 3.9, 4.95, 6.15, 7.5], "cooldown": [9.0, 8.28, 7.65, 7.02, 6.3], "range": [9.0, 9.45, 9.9, 10.35, 10.8], "duration": [6.0, 6.3, 6.6, 6.9, 7.2]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "range": ["STAT_REACH", "%.1fm"], "duration": ["STAT_EVERY", "FMT_SEC1"]},
	},
	"bottle_bomber": {
		"name": "ITEM_BOTTLE_BOMBER", "icon": "bottle_bomber", "kind": "crafted", "model": "crafted/bottle_bomber", "region": 2,
		"script": "res://scripts/items/arch/lob.gd", "desc": "ITEM_BOTTLE_BOMBER_DESC",
		"arch": {"proj": "message_bottle", "proj_size": 0.5, "range": 12.0, "drop": true, "aim": "pack", "height": 9.0, "flight": 0.8},
		"stats": {"damage": [18.0, 22.0, 26.0, 31.0, 36.0], "cooldown": [2.8, 2.58, 2.38, 2.18, 1.96], "count": [1, 1, 1, 1, 1], "radius": [3.4, 3.7, 4.0, 4.3, 4.6]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"manatee_broadside": {
		"name": "ITEM_MANATEE_BROADSIDE", "icon": "manatee_broadside", "kind": "crafted", "model": "crafted/manatee_broadside", "region": 2,
		"script": "res://scripts/items/arch/shoot.gd", "desc": "ITEM_MANATEE_BROADSIDE_DESC",
		"arch": {"proj": "pirate_bomb", "proj_size": 0.32, "range": 11.0, "sides": true, "pierce": 1, "push": 6.0, "shake": 0.12},
		"stats": {"damage": [8.0, 9.5, 11.0, 13.0, 15.0], "cooldown": [2.0, 1.84, 1.7, 1.56, 1.4], "count": [2, 2, 3, 3, 4], "speed": [14.0, 14.7, 15.4, 16.1, 16.8]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "speed": ["STAT_SPEED", "%.0fm/s"]},
	},
	"compass_hook": {
		"name": "ITEM_COMPASS_HOOK", "icon": "compass_hook", "kind": "crafted", "model": "crafted/compass_hook", "region": 2,
		"script": "res://scripts/items/arch/swing.gd", "desc": "ITEM_COMPASS_HOOK_DESC",
		"arch": {"style": "swing", "angle": 40.0, "aim": "strongest", "color": "#e0c27a88", "push": 9.0},
		"stats": {"damage": [10.0, 13.0, 16.5, 20.5, 25.0], "cooldown": [1.6, 1.47, 1.36, 1.25, 1.12], "radius": [4.0, 4.32, 4.64, 4.96, 5.28]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"golden_sniper": {
		"name": "ITEM_GOLDEN_SNIPER", "icon": "golden_sniper", "kind": "crafted", "model": "crafted/golden_sniper", "region": 2,
		"script": "res://scripts/items/arch/shoot.gd", "desc": "ITEM_GOLDEN_SNIPER_DESC",
		"arch": {"proj": "pencil", "proj_size": 0.5, "range": 30.0, "pierce": 99, "aim": "strongest", "push": 8.0},
		"stats": {"damage": [25.0, 30.0, 35.0, 40.0, 45.0], "cooldown": [3.0, 2.76, 2.55, 2.34, 2.1], "count": [1, 1, 1, 1, 2], "speed": [40.0, 42.0, 44.0, 46.0, 48.0]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "speed": ["STAT_SPEED", "%.0fm/s"]},
	},
	"blackhole_vacuum": {
		"name": "ITEM_BLACKHOLE_VACUUM", "icon": "blackhole_vacuum", "kind": "crafted", "model": "crafted/blackhole_vacuum", "region": 3,
		"script": "res://scripts/items/arch/aura.gd", "desc": "ITEM_BLACKHOLE_VACUUM_DESC",
		"arch": {"loop": true, "style": "vacuum", "model": "blackhole_orb", "model_size": 0.6, "push": -5.0, "color": "#7a4dff55"},
		"stats": {"damage": [2.5, 3.25, 4.12, 5.12, 6.25], "cooldown": [0.4, 0.37, 0.34, 0.31, 0.28], "radius": [6.0, 6.48, 6.96, 7.44, 7.92]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "radius": ["STAT_RADIUS", "%.1fm"]},
	},
	"jetpack_bowling": {
		"name": "ITEM_JETPACK_BOWLING", "icon": "jetpack_bowling", "kind": "crafted", "model": "crafted/jetpack_bowling", "region": 3,
		"script": "res://scripts/items/arch/homing.gd", "desc": "ITEM_JETPACK_BOWLING_DESC",
		"arch": {"proj": "bowling_ball", "proj_size": 0.4, "turn": 3.0, "trail": true, "life": 4.0},
		"stats": {"damage": [14.0, 18.2, 23.1, 28.7, 35.0], "cooldown": [3.2, 2.94, 2.72, 2.5, 2.24], "count": [1, 1, 2, 2, 3], "radius": [3.0, 3.24, 3.48, 3.72, 3.96], "speed": [8.0, 8.4, 8.8, 9.2, 9.6]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "count": ["STAT_COUNT", "%d"], "radius": ["STAT_RADIUS", "%.1fm"], "speed": ["STAT_SPEED", "%.0fm/s"]},
	},
	"plasma_satellite": {
		"name": "ITEM_PLASMA_SATELLITE", "icon": "plasma_satellite", "kind": "crafted", "model": "crafted/plasma_satellite", "region": 3,
		"script": "res://scripts/items/arch/beam.gd", "desc": "ITEM_PLASMA_SATELLITE_DESC",
		"arch": {"orbit": true, "model": "self", "model_size": 0.5, "width": 0.35, "color": "#ff7af0cc"},
		"stats": {"damage": [6.3, 8.1, 10.3, 12.8, 15.6], "cooldown": [1.2, 1.1, 1.02, 0.94, 0.84], "range": [9.0, 9.45, 9.9, 10.35, 10.8]},
		"labels": {"damage": ["STAT_DAMAGE", "%.1f"], "cooldown": ["STAT_COOLDOWN", "FMT_SEC1"], "range": ["STAT_REACH", "%.1fm"]},
	},
}

const ROPE_COLOR := Color(0.72, 0.56, 0.33)
const TAPE_COLOR := Color(0.62, 0.64, 0.66)

const MODEL_GAME := "res://assets/models/items/%s.glb"
const MODEL_PREVIEW := "res://tools/blender/out/items/%s.glb"
const ICON_PATH := "res://assets/ui/icons/%s.png"
const STAND_IN := {
	"seaweed_bundle": {"path": "res://assets/models/items/seaweed.glb", "keep": false},
	"pretty_shell": {"path": "res://assets/models/misc/seafloor/clam_shell.glb", "keep": true},
}

static var _vc: StandardMaterial3D


static func stat(id: String, key: String, level: int) -> float:
	id = ITEMS[id].get("base", id)
	var arr: Array = ITEMS[id].stats[key]
	return float(arr[clampi(level, 1, MAX_LEVEL) - 1])


static func option(id: String, level: int) -> Dictionary:
	var d: Dictionary = ITEMS[id]
	var stats := []
	for key in d.stats:
		var lab: Array = d.labels[key]
		var now := stat(id, key, level)
		if level == 1:
			stats.append([lab[0], "", _fmt(lab[1], now)])
		else:
			var before := stat(id, key, level - 1)
			if not is_equal_approx(before, now):
				stats.append([lab[0], _fmt(lab[1], before), _fmt(lab[1], now)])
	var icon: String = d.icon if ResourceLoader.exists(ICON_PATH % d.icon) else "pipe_pistol"
	return {"id": id, "icon": icon, "name": d.name, "new": level == 1, "level": level,
		"desc": d.desc, "stats": stats}


static func _fmt(f: String, v: float) -> String:
	f = TranslationServer.translate(f)
	return f % (int(v) if f.contains("%d") else v)


static func model(id: String) -> Node3D:
	if ITEMS[id].get("no_model", false):
		return Node3D.new()
	var look: String = ITEMS[id].get("look", "")
	if ITEMS[id].has("model"):
		id = ITEMS[id].model
	else:
		id = ITEMS[id].get("base", id)
		id = ITEMS[id].get("model", id)
	var path := MODEL_GAME % id
	var keep := false
	if not ResourceLoader.exists(path):
		path = MODEL_PREVIEW % id
	if not ResourceLoader.exists(path) and STAND_IN.has(id):
		path = STAND_IN[id].path
		keep = STAND_IN[id].keep
	var n: Node3D
	if ResourceLoader.exists(path):
		n = (load(path) as PackedScene).instantiate() as Node3D
	else:
		push_warning("ItemCatalog: no model for '%s'" % id)
		n = Node3D.new()
	if not keep:
		_show_vertex_colours(n)
	if look != "":
		_add_look(n, look)
	return n


static func prop(name: String) -> Node3D:
	var path := MODEL_GAME % name
	if not ResourceLoader.exists(path):
		push_warning("ItemCatalog: no model '%s'" % name)
		return Node3D.new()
	var n := (load(path) as PackedScene).instantiate() as Node3D
	_show_vertex_colours(n)
	return n


static func _show_vertex_colours(n: Node3D) -> void:
	if _vc == null:
		_vc = StandardMaterial3D.new()
		_vc.vertex_color_use_as_albedo = true
		_vc.roughness = 0.8
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		if mesh and mesh.get_surface_count() > 0 and mesh is ArrayMesh 				and (mesh as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR:
			(mi as MeshInstance3D).material_override = _vc


static func _add_look(n: Node3D, look: String) -> void:
	var aabb := _bounds(n)
	match look:
		"can_on_back":
			var can := model("soda_can")
			can.scale = Vector3.ONE * 0.55
			can.rotation = Vector3(PI / 2, 0, 0)
			can.position = Vector3(0, aabb.end.y * 0.62, aabb.size.z * 0.12)
			n.add_child(can)
			n.add_child(_ring(aabb.size.x * 0.42, aabb.end.y * 0.6, TAPE_COLOR, 0.06))
		"rope_ring":
			n.add_child(_ring(maxf(aabb.size.x, aabb.size.z) * 0.5, aabb.size.y * 0.35, ROPE_COLOR, 0.07))
			n.add_child(_ring(maxf(aabb.size.x, aabb.size.z) * 0.46, aabb.size.y * 0.45, ROPE_COLOR, 0.07))
		"can_on_cup":
			var can := model("soda_can")
			can.scale = Vector3.ONE * 0.48
			can.position = Vector3(0, aabb.size.y * 0.32, -aabb.size.z * 0.52)
			can.rotation = Vector3(PI / 2, 0, 0)
			n.add_child(can)
		"duck_on_cup":
			var duck := model("rubber_duck")
			duck.scale = Vector3.ONE * 0.42
			duck.position = Vector3(0, aabb.size.y * 0.38, -aabb.size.z * 0.42)
			n.add_child(duck)
		"can_on_top":
			var can := model("soda_can")
			can.scale = Vector3.ONE * 0.55
			can.position = Vector3(0, aabb.end.y * 0.85, 0)
			n.add_child(can)
			n.add_child(_ring(aabb.size.x * 0.45, aabb.end.y * 0.72, TAPE_COLOR, 0.06))
		"plungers_on_sides":
			for s in [-1.0, 1.0]:
				var p := model("plunger")
				p.scale = Vector3.ONE * 0.65
				p.position = Vector3(s * aabb.size.x * 0.42, aabb.size.y * 0.5, 0)
				p.rotation = Vector3(0, s * PI / 2, 0)
				n.add_child(p)
		"pins_ring":
			for i in 3:
				var ang := i * TAU / 3.0
				var can := model("soda_can")
				can.scale = Vector3.ONE * 0.45
				can.position = Vector3(cos(ang) * 0.62, aabb.end.y * 0.75, sin(ang) * 0.62)
				n.add_child(can)


static func _ring(r: float, y: float, c: Color, thick: float) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r - thick
	t.outer_radius = r + thick
	t.rings = 16
	t.ring_segments = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	t.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.position.y = y
	return mi


static func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out
