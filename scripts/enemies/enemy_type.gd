class_name EnemyType
extends Resource

enum Behavior {
	CHASE,
	CHARGE,
	GLIDE,
	BOSS,
	SUMMON,
	BITE,
	OCTOPUS,
}

@export var display_name := ""
@export var model: PackedScene
@export var region := 1
@export var boss_script: Script
@export var behavior: Behavior = Behavior.CHASE
@export var mid_boss := false
@export var drops_chest := false
@export var music := ""

@export_group("Stats")
@export var hp := 3.0
@export var speed := 2.5
@export var contact_damage := 10
@export var radius := 0.35
@export var swim_height := 1.0
@export_range(0.0, 1.0) var knockback_resist := 0.0
@export var anim_speed := 1.0
@export var model_yaw := 0.0
@export var model_scale := 1.0

@export_group("Wiggle (models without a Swim animation)")
@export var wiggle_amp := 0.0
@export var wiggle_freq := 2.5
@export var wiggle_speed := 6.0
@export var wiggle_start := 0.0
@export var wiggle_end := 1.0
@export var vertex_colors := false
@export var bob := 0.0

@export_group("On touch / on defeat (ordinary enemies: no pattern, just what happens on contact)")
@export var bursts_on_touch := false
@export var swells_when_hit := 0.0
@export var death_blast := 0.0
@export var death_blast_damage := 3.0
@export var slows_on_touch := 0.0
@export var comic_launch := false
@export var sink_on_death := false

@export_group("Drops")
@export var pearls := 1
@export var pearl_value := 1
@export var pop_size := 1.0

@export_group("Spawning")
@export var group_min := 1
@export var group_max := 1

@export_group("Charge / ram")
@export var charge_range := 7.0
@export var windup_time := 1.0
@export var dash_speed := 13.0
@export var dash_time := 0.7
@export var rest_time := 1.2
@export var ram_every := 6.0

@export_group("Summon (SUMMON)")
@export var summon_type: EnemyType
@export var summon_count := 8
@export var summon_ring := 7.0

@export_group("Bite (BITE)")
@export var bite_radius := 2.4

@export_group("Temporary boss patterns (scripts/enemies/temp_boss.gd)")
@export var boss_patterns: PackedStringArray = []
@export var pattern_damage := 18
@export var close_slam := false
