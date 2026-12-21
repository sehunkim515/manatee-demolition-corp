class_name Stage
extends Resource

enum Mission {
	NONE,
	KEEP_HP,
	FAST_MID_BOSS,
	HIGH_SCORE,
	CRAFTS,
	NO_CRAFT,
	BREAK_JUNK,
	FIND_RECIPES,
	BOSS_NO_RESCUE,
	BREAK_DROPPED,
	MULTI_KILL,
	WEAPON_LEVEL,
	BREAK_METAL,
	HOLD_HP,
	UNLOCK_HARD,
}

const MULTI_KILL_WINDOW := 0.5
const HOLD_HP_SHARE := 0.5

const MISSION_ICONS := {
	Mission.NONE: "",
	Mission.KEEP_HP: "mission_keep_hp",
	Mission.FAST_MID_BOSS: "mission_fast_boss",
	Mission.HIGH_SCORE: "mission_high_score",
	Mission.CRAFTS: "mission_crafts",
	Mission.NO_CRAFT: "mission_no_craft",
	Mission.BREAK_JUNK: "bowling_ball",
	Mission.FIND_RECIPES: "magnifying_glass",
	Mission.BOSS_NO_RESCUE: "swim_tube",
	Mission.BREAK_DROPPED: "mat_scrap",
	Mission.MULTI_KILL: "mission_high_score",
	Mission.WEAPON_LEVEL: "star_on",
	Mission.BREAK_METAL: "mat_can",
	Mission.HOLD_HP: "mission_keep_hp",
	Mission.UNLOCK_HARD: "icon_lock",
}

@export var id := "1-1"
@export var length := 300.0
@export var timeline: Dictionary = {}
@export var start_weapons: PackedStringArray = []
@export var recipes: PackedStringArray = []
@export var intro_card := ""
@export var intro_icon := ""
@export var boss_stage := false
@export var boss_at := 300.0
@export var boss_hp := 2.0
@export var score_a := 3000
@export var score_b := 3900
@export var mission: Mission = Mission.KEEP_HP
@export var mission_value := 50.0
@export var rewards: Dictionary = {}


func mission_icon() -> String:
	return MISSION_ICONS.get(mission, "")


func mission_number() -> String:
	match mission:
		Mission.KEEP_HP, Mission.CRAFTS, Mission.BREAK_JUNK, Mission.FIND_RECIPES, Mission.MULTI_KILL, 				Mission.BREAK_METAL:
			return "%d" % int(mission_value)
		Mission.WEAPON_LEVEL:
			return "Lv%d" % int(mission_value)
		Mission.FAST_MID_BOSS:
			return "%ds" % int(mission_value)
		Mission.HIGH_SCORE:
			return "%d" % score_b
	return ""
