class_name Region
extends Resource

@export var id := 1
@export var display_name := "REGION_SEA"
@export var enemies: Dictionary = {}
@export var game: Dictionary = {}
@export var arena: Dictionary = {}
@export var floor: Dictionary = {}
@export var environment: Dictionary = {}
@export var playlist := "ocean"
@export var enemy_pool: Array[EnemyType] = []
@export var mid_bosses: Array[EnemyType] = []
@export var materials: Array[String] = []
@export var boss := "giant_octopus"
@export var key_item := ""
@export var stages: Array[Stage] = []
@export var hard: HardMode
@export var hazards: Array[HazardSpec] = []
@export var waves_elites_chains := false
@export var big_targets := false
@export var big_target_set := ""


func material_pool() -> Array:
	return Array(materials) if not materials.is_empty() else Recipes.materials_for_region(id)


func stage_index(stage_id: String) -> int:
	for i in stages.size():
		if stages[i].id == stage_id:
			return i
	return -1


func pool() -> Array:
	return _pick(enemy_pool, func(t: EnemyType) -> bool: return not RunConfig.is_boss_kind(t))


func bosses() -> Array:
	return _pick(mid_bosses, func(t: EnemyType) -> bool: return t.mid_boss)


func _pick(list: Array, fits: Callable) -> Array:
	var out := []
	for e in RunConfig.enemy_types(true):
		if list.is_empty() and fits.call(e[1]) and e[1].region == id:
			out.append(e)
		elif not list.is_empty():
			for t in list:
				if t and t.resource_path == e[1].resource_path:
					out.append(e)
	return out
