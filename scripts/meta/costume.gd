class_name Costume
extends Resource

enum Slot { HEAD, BACK }
enum Source { SHOP, CODEX, ACHIEVEMENT, REGION_STARS }

@export var id := ""
@export var display_name := ""
@export var icon := ""
@export var slot: Slot = Slot.HEAD
@export_file("*.glb", "*.tscn") var model := ""
@export var offset := Vector3.ZERO
@export var rotation_deg := Vector3.ZERO
@export var scale := Vector3.ONE
@export var vertex_colours := false
@export var sway := false

@export_group("Get")
@export var source: Source = Source.SHOP
@export var price := 0
@export var endless_time := 0
@export var codex_kinds := 0
@export var region := 0
@export var stars := 0

@export_group("Effect")
@export var look_effect: StringName = &""
@export var stat: StringName = &""
@export var dash_fx: StringName = &""
@export var stat_value := 0.0
