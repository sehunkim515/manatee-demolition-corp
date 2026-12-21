class_name WorkshopLayout
extends RefCounted

const P := "res://assets/models/misc/workshop/props/"
const W := "res://assets/models/misc/workshop/"
const SV := "res://assets/models/items/survival/"
const MSV := "res://assets/models/misc/survival/"
const SF := "res://assets/models/misc/seafloor/"
const EN := "res://assets/models/enemies/"
const SCENE := "workshop_c.tscn"

const FURNITURE := [
	{"tier": 2, "model": W + "tools/saw01.glb", "pos": Vector3(-1.05, 0.86, -0.85), "rot": Vector3(90, 75, 0), "scale": 1.0},
	{"tier": 2, "model": W + "tools/wrench01.glb", "pos": Vector3(-0.45, 0.86, -0.75), "rot": Vector3(90, 20, 0), "scale": 2.5},
	{"tier": 2, "model": W + "tools/screwdriver01.glb", "pos": Vector3(-0.55, 0.86, -1.3), "rot": Vector3(90, -40, 0), "scale": 2.5},
	{"tier": 2, "model": W + "mabaci/shelf.glb", "pos": Vector3(-3.55, 1.55, -2.75), "rot": Vector3(0, 8, 0), "scale": 1.0},
	{"tier": 2, "model": SV + "bottle.glb", "pos": Vector3(-3.85, 1.9, -2.7), "rot": Vector3(0, 0, 0), "scale": 2.0},
	{"tier": 2, "model": SV + "box.glb", "pos": Vector3(-3.3, 1.9, -2.7), "rot": Vector3(0, 30, 0), "scale": 1.4},
	{"tier": 3, "model": MSV + "workbench.glb", "pos": Vector3(1.15, 0.0, -1.95), "rot": Vector3(0, -12, 0), "scale": 2.6},
	{"tier": 3, "model": SV + "metal-panel-screws.glb", "pos": Vector3(-1.9, 0.95, -2.55), "rot": Vector3(0, 8, 0), "scale": 2.6},
	{"tier": 3, "model": SV + "tool-axe.glb", "pos": Vector3(-2.35, 1.3, -2.45), "rot": Vector3(0, 8, 0), "scale": 2.6},
	{"tier": 3, "model": SV + "tool-hammer.glb", "pos": Vector3(-1.9, 1.3, -2.45), "rot": Vector3(0, 8, 0), "scale": 2.6},
	{"tier": 3, "model": SV + "tool-shovel.glb", "pos": Vector3(-1.45, 1.2, -2.45), "rot": Vector3(0, 8, 0), "scale": 2.6},
	{"tier": 3, "model": SV + "barrel.glb", "pos": Vector3(5.65, 0.0, -0.45), "rot": Vector3(0, 10, 0), "scale": 2.6},
	{"tier": 3, "model": SV + "box-large.glb", "pos": Vector3(6.15, 0.0, -0.90), "rot": Vector3(0, -25, 0), "scale": 2.4},
]

const WARDROBE := {
	"model": P + "wardrobe_c.glb",
	"pos": Vector3(-4.70, 0.0, 2.30),
	"rot": Vector3(0, 36, 0),
	"scale": 1.0,
	"vertex_colours": true,
}

const HAMMOCK := {
	"model": P + "hammock_c.glb",
	"pos": Vector3(2.10, 0.0, 2.60),
	"yaw": -8.0,
	"vertex_colours": true,
}
const SLEEPER_LIFT := 1.30
const SLEEPER_SCALE := 0.78
const SLEEPER_ROLL := 180.0
const SPIN_LIFT := 0.24

const DECOR_SPOTS := [
	{"pos": Vector3(-1.35, 0.0, 3.05), "yaw": 15.0},
	{"pos": Vector3(0.0, 0.0, -9.0)},
	{"top": Vector3(-1.55, 2.55, -0.75), "length": 0.45, "yaw": 12.0},
]

const DEFAULT_BG := "bd_clear"
const BD := "res://assets/models/misc/backdrops/bd_"
const BACKDROPS := [
	{
		"id": "bd_clear", "name": "BG_CLEAR", "price": 0,
		"bg_color": Color(0.33, 0.72, 0.87), "fog_color": Color(0.40, 0.76, 0.89), "fog_density": 0.8, "fog_depth": Vector2(16, 75),
		"ambient": Color(0.66, 0.84, 0.93), "sun_color": Color(1.0, 0.98, 0.92), "sun_energy": 1.15,
		"sand": [Color(0.90, 0.82, 0.64), Color(0.81, 0.72, 0.55), Color(0.68, 0.60, 0.45)], "caustic": 0.7,
		"props": [
			{"model": BD + "clear_dune.glb", "pos": Vector3(-16, 0, -34), "rot": Vector3(0, 8, 0), "scale": 1.0, "vc": true},
			{"model": BD + "clear_dune.glb", "pos": Vector3(17, 0, -40), "rot": Vector3(0, -12, 0), "scale": 1.2, "vc": true},
		],
		"fx": {
			"rays": {"count": 5, "color": Color(1.0, 0.98, 0.88, 0.22), "x": Vector2(-22, 20), "z": Vector2(-30, -14), "top": 15.0, "length": 20.0},
			"surface": {"y": 12.5, "color": Color(0.80, 0.95, 1.0, 0.55), "swell": 0.5, "speed": 0.45},
		},
	},
	{
		"id": "bd_storm", "name": "BG_STORM", "price": 70,
		"bg_color": Color(0.10, 0.17, 0.32), "fog_color": Color(0.11, 0.19, 0.34), "fog_density": 0.8, "fog_depth": Vector2(14, 62),
		"ambient": Color(0.34, 0.44, 0.66), "sun_color": Color(0.58, 0.68, 0.95), "sun_energy": 0.5,
		"sand": [Color(0.46, 0.50, 0.56), Color(0.38, 0.42, 0.48), Color(0.29, 0.32, 0.38)], "caustic": 0.15,
		"props": [
			{"model": BD + "storm_basalt_a.glb", "pos": Vector3(-11.7, 0, -24.0), "rot": Vector3(0, 20, 0), "scale": 1.1, "vc": true},
			{"model": BD + "storm_basalt_b.glb", "pos": Vector3(-9.7, 0, -16.0), "rot": Vector3(0, 100, 0), "scale": 0.9, "vc": true},
			{"model": BD + "storm_basalt_a.glb", "pos": Vector3(-9.8, 0, -18.0), "rot": Vector3(0, -40, 0), "scale": 0.9, "vc": true},
			{"model": BD + "storm_basalt_b.glb", "pos": Vector3(-21.6, 0, -38.0), "rot": Vector3(0, 150, 0), "scale": 1.2, "vc": true},
			{"model": BD + "storm_basalt_a.glb", "pos": Vector3(-18.6, 0, -32.0), "rot": Vector3(0, 200, 0), "scale": 1.0, "vc": true},
			{"model": BD + "storm_basalt_b.glb", "pos": Vector3(-11.4, 0, -26.0), "rot": Vector3(0, 60, 0), "scale": 1.1, "vc": true},
			{"model": BD + "storm_basalt_b.glb", "pos": Vector3(8.7, 0, -20.0), "rot": Vector3(0, -10, 0), "scale": 1.0, "vc": true},
			{"model": BD + "storm_basalt_a.glb", "pos": Vector3(17.5, 0, -27.0), "rot": Vector3(0, 130, 0), "scale": 1.05, "vc": true},
			{"model": BD + "storm_basalt_b.glb", "pos": Vector3(7.9, 0, -15.0), "rot": Vector3(0, 220, 0), "scale": 0.85, "vc": true},
			{"model": BD + "storm_basalt_a.glb", "pos": Vector3(16.1, 0, -34.0), "rot": Vector3(0, 70, 0), "scale": 0.8, "vc": true},
			{"model": BD + "storm_basalt_a.glb", "pos": Vector3(13.1, 0, -18.0), "rot": Vector3(0, -80, 0), "scale": 0.9, "vc": true},
			{"model": BD + "storm_basalt_b.glb", "pos": Vector3(15.3, 0, -28.0), "rot": Vector3(0, 10, 0), "scale": 1.2, "vc": true},
			{"model": BD + "storm_ridge.glb", "pos": Vector3(0, 0, -46), "rot": Vector3.ZERO, "scale": 1.0, "vc": true},
		],
		"fx": {
			"surface": {"y": 12.0, "color": Color(0.22, 0.32, 0.52, 0.6), "swell": 1.4, "speed": 1.1},
			"lightning": {"min": 7.0, "max": 13.0},
		},
	},
	{
		"id": "bd_pond", "name": "BG_POND", "price": 70,
		"bg_color": Color(0.36, 0.68, 0.63), "fog_color": Color(0.50, 0.78, 0.72), "fog_density": 0.7, "fog_depth": Vector2(16, 70),
		"ambient": Color(0.72, 0.88, 0.82), "sun_color": Color(1.0, 0.97, 0.88), "sun_energy": 1.1,
		"sand": [Color(0.82, 0.84, 0.74), Color(0.73, 0.76, 0.66), Color(0.61, 0.65, 0.56)], "caustic": 0.5,
		"props": [
			{"model": BD + "pond_pillar_a.glb", "pos": Vector3(-15, 0, -28), "rot": Vector3(0, 10, 0), "scale": 1.0, "vc": true},
			{"model": BD + "pond_pillar_c.glb", "pos": Vector3(-23, 0, -20), "rot": Vector3(0, 60, 0), "scale": 1.0, "vc": true},
			{"model": BD + "pond_pillar_b.glb", "pos": Vector3(-6, 0, -40), "rot": Vector3(0, -30, 0), "scale": 1.1, "vc": true},
			{"model": BD + "pond_pillar_b.glb", "pos": Vector3(13, 0, -25), "rot": Vector3(0, 40, 0), "scale": 1.0, "vc": true},
			{"model": BD + "pond_pillar_a.glb", "pos": Vector3(23, 0, -37), "rot": Vector3(0, -50, 0), "scale": 0.9, "vc": true},
			{"model": BD + "pond_pillar_c.glb", "pos": Vector3(6, 0, -46), "rot": Vector3(0, 20, 0), "scale": 1.2, "vc": true},
			{"model": BD + "pond_lotus_a.glb", "pos": Vector3(-8.6, 0, -9), "rot": Vector3(0, 30, 0), "scale": 1.0, "vc": true, "sway": 3.0},
			{"model": BD + "pond_lotus_b.glb", "pos": Vector3(-6.6, 0, -11), "rot": Vector3(0, -20, 0), "scale": 1.0, "vc": true, "sway": 3.5},
			{"model": BD + "pond_lotus_a.glb", "pos": Vector3(8.2, 0, -10), "rot": Vector3(0, 160, 0), "scale": 0.9, "vc": true, "sway": 3.0},
			{"model": BD + "pond_lotus_b.glb", "pos": Vector3(10.5, 0, -12), "rot": Vector3(0, 80, 0), "scale": 1.1, "vc": true, "sway": 3.5},
		],
		"fx": {
			"mist": {"count": 6, "color": Color(1.0, 1.0, 0.96, 0.22), "y": Vector2(5, 16), "z": Vector2(-36, -18), "width": 26.0},
		},
	},
	{
		"id": "bd_temple", "name": "BG_TEMPLE", "price": 70,
		"bg_color": Color(0.84, 0.50, 0.40), "fog_color": Color(0.89, 0.60, 0.48), "fog_density": 0.6, "fog_depth": Vector2(16, 72),
		"ambient": Color(0.96, 0.76, 0.64), "sun_color": Color(1.0, 0.74, 0.50), "sun_energy": 1.1,
		"sand": [Color(0.93, 0.79, 0.69), Color(0.84, 0.69, 0.60), Color(0.71, 0.57, 0.50)], "caustic": 0.55,
		"props": [
			{"model": BD + "temple_steps.glb", "pos": Vector3(0, 0, -32), "rot": Vector3.ZERO, "scale": 1.0, "vc": true},
			{"model": BD + "temple_arch.glb", "pos": Vector3(0, 2.8, -32), "rot": Vector3.ZERO, "scale": 1.0, "vc": true},
			{"model": BD + "temple_column.glb", "pos": Vector3(-12, 0, -24), "rot": Vector3.ZERO, "scale": 1.0, "vc": true},
			{"model": BD + "temple_column_broken.glb", "pos": Vector3(-17, 0, -27), "rot": Vector3(0, 40, 0), "scale": 1.0, "vc": true},
			{"model": BD + "temple_column_broken.glb", "pos": Vector3(13, 0, -23), "rot": Vector3(0, -30, 0), "scale": 1.1, "vc": true},
			{"model": BD + "temple_column.glb", "pos": Vector3(18, 0, -28), "rot": Vector3.ZERO, "scale": 1.0, "vc": true},
			{"model": BD + "temple_column.glb", "pos": Vector3(-24, 0, -36), "rot": Vector3.ZERO, "scale": 1.1, "vc": true},
			{"model": BD + "temple_column_fallen.glb", "pos": Vector3(8, 0, -17), "rot": Vector3(0, -15, 0), "scale": 1.0, "vc": true},
		],
		"fx": {
			"rays": {"count": 4, "color": Color(1.0, 0.82, 0.55, 0.25), "x": Vector2(-20, 18), "z": Vector2(-30, -16), "top": 15.0, "length": 20.0},
			"fish": {"count": 10, "center": Vector3(6, 8, -26), "radius": 7.0, "color": Color(0.45, 0.25, 0.25)},
		},
	},
	{
		"id": "bd_ice", "name": "BG_ICE", "price": 70,
		"bg_color": Color(0.50, 0.76, 0.90), "fog_color": Color(0.60, 0.82, 0.92), "fog_density": 0.65, "fog_depth": Vector2(16, 72),
		"ambient": Color(0.80, 0.90, 0.98), "sun_color": Color(0.92, 0.97, 1.0), "sun_energy": 1.15,
		"sand": [Color(0.80, 0.87, 0.92), Color(0.70, 0.78, 0.85), Color(0.58, 0.67, 0.76)], "caustic": 0.5,
		"props": [
			{"model": BD + "ice_ice_ceiling.glb", "pos": Vector3(0, 9.5, -8), "rot": Vector3.ZERO, "scale": 1.0, "vc": true},
			{"model": BD + "ice_berg_root.glb", "pos": Vector3(-11, 9.5, -22), "rot": Vector3(0, 20, 0), "scale": 0.75, "vc": true},
			{"model": BD + "ice_berg_root.glb", "pos": Vector3(14, 9.5, -30), "rot": Vector3(0, -40, 0), "scale": 0.9, "vc": true},
			{"model": BD + "ice_ice_cliff.glb", "pos": Vector3(0, 0, -44), "rot": Vector3.ZERO, "scale": 1.0, "vc": true},
		],
		"fx": {
			"rays": {"count": 4, "color": Color(0.9, 1.0, 1.0, 0.2), "x": Vector2(-16, 16), "z": Vector2(-30, -18), "top": 10.0, "length": 12.0},
		},
	},
	{
		"id": "bd_kelp", "name": "BG_KELP_GIANT", "price": 35,
		"bg_color": Color(0.10, 0.36, 0.34), "fog_color": Color(0.16, 0.44, 0.40), "fog_density": 0.7, "fog_depth": Vector2(16, 70),
		"ambient": Color(0.54, 0.78, 0.66), "sun_color": Color(0.92, 1.0, 0.80), "sun_energy": 1.0,
		"sand": [Color(0.76, 0.72, 0.54), Color(0.66, 0.62, 0.46), Color(0.54, 0.50, 0.38)], "caustic": 0.6,
		"props": [
			{"model": BD + "kelp_kelp_b.glb", "pos": Vector3(-14.7, 0, -32.8), "rot": Vector3(0, 353, 0), "scale": 1.33, "vc": true, "sway": 2.5},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(-22.2, 0, -37.8), "rot": Vector3(0, 14, 0), "scale": 1.29, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(-7.7, 0, -19.0), "rot": Vector3(0, 26, 0), "scale": 1.31, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_b.glb", "pos": Vector3(-9.5, 0, -25.1), "rot": Vector3(0, 126, 0), "scale": 1.10, "vc": true, "sway": 2.5},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(-10.6, 0, -19.0), "rot": Vector3(0, 110, 0), "scale": 1.11, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(-22.8, 0, -36.3), "rot": Vector3(0, 199, 0), "scale": 1.01, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_b.glb", "pos": Vector3(-9.2, 0, -15.9), "rot": Vector3(0, 316, 0), "scale": 1.13, "vc": true, "sway": 2.5},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(-17.1, 0, -39.2), "rot": Vector3(0, 2, 0), "scale": 1.03, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(-25.2, 0, -39.5), "rot": Vector3(0, 85, 0), "scale": 1.07, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_b.glb", "pos": Vector3(-8.6, 0, -27.1), "rot": Vector3(0, 347, 0), "scale": 1.20, "vc": true, "sway": 2.5},
			{"model": BD + "kelp_kelp_b.glb", "pos": Vector3(23.3, 0, -39.1), "rot": Vector3(0, 100, 0), "scale": 1.34, "vc": true, "sway": 2.5},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(8.9, 0, -20.4), "rot": Vector3(0, 184, 0), "scale": 1.12, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(7.9, 0, -19.4), "rot": Vector3(0, 169, 0), "scale": 1.07, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_b.glb", "pos": Vector3(7.2, 0, -12.1), "rot": Vector3(0, 347, 0), "scale": 1.23, "vc": true, "sway": 2.5},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(9.3, 0, -21.9), "rot": Vector3(0, 156, 0), "scale": 1.14, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(15.1, 0, -25.5), "rot": Vector3(0, 90, 0), "scale": 0.97, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_b.glb", "pos": Vector3(7.3, 0, -12.6), "rot": Vector3(0, 183, 0), "scale": 1.29, "vc": true, "sway": 2.5},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(17.2, 0, -34.1), "rot": Vector3(0, 187, 0), "scale": 1.10, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_a.glb", "pos": Vector3(13.1, 0, -24.7), "rot": Vector3(0, 92, 0), "scale": 1.20, "vc": true, "sway": 2.0},
			{"model": BD + "kelp_kelp_b.glb", "pos": Vector3(8.3, 0, -15.3), "rot": Vector3(0, 125, 0), "scale": 1.32, "vc": true, "sway": 2.5},
		],
		"fx": {
			"rays": {"count": 5, "color": Color(0.95, 1.0, 0.78, 0.2), "x": Vector2(-20, 20), "z": Vector2(-30, -12), "top": 15.0, "length": 20.0},
			"surface": {"y": 13.0, "color": Color(0.62, 0.86, 0.72, 0.5), "swell": 0.5, "speed": 0.4},
		},
	},
]


static func backdrop(id: String) -> Dictionary:
	for e in BACKDROPS:
		if str(e.get("id", "")) == id:
			return e
	return BACKDROPS[0]

static func applies(scene: Node) -> bool:
	return scene.scene_file_path.ends_with(SCENE)
