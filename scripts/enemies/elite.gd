class_name Elite
extends RefCounted

const PREFIX := "elite_"
const SCALE := 1.3
const SPEED := 1.15
const HP := 20.0
const HP_PER_MIN := 6.0
const HP_X := 6.0
const RESIST := 0.5
const HUE := 0.33
const SAT := 1.15
const SAT_ADD := 0.05
const VAL := 0.88
const GREY := 0.12
const LOOK := {"hue": HUE, "sat": SAT, "sat_add": SAT_ADD, "val": VAL, "grey": GREY}
const FADED := {"hue": 0.0, "sat": 0.35, "sat_add": 0.0, "val": 0.65, "grey": 0.0}
const SLOTS := ["clownfish", "fish_brown", "mackerel", "fish_blue", "crab", "eel"]

const CREATURE := preload("res://shaders/creature.gdshader")
static var _mats := {}
static var _vc_mat: ShaderMaterial


static func id_of(base_id: String) -> String:
	return PREFIX + base_id


static func is_id(id: String) -> bool:
	return id.begins_with(PREFIX)


static func base_of(id: String) -> String:
	return id.trim_prefix(PREFIX)


static func eligible(t: EnemyType) -> bool:
	return t != null and not RunConfig.is_boss_kind(t) and not t.bursts_on_touch and t.death_blast <= 0.0 \
		and t.slows_on_touch <= 0.0


static func kinds(all := false) -> Array:
	var ids := {}
	for r in RunConfig.regions():
		for slot in SLOTS:
			var t = r.enemies.get(slot, null)
			var id: String = t.resource_path.get_file().get_basename() if t is EnemyType else slot
			ids[id] = true
	var out := []
	for e in RunConfig.enemy_types(all):
		if ids.has(e[0]) and eligible(e[1]):
			out.append(e)
	return out


static func entries(all := false) -> Array:
	return kinds(all).map(func(e): return [id_of(e[0]), e[1]])


static func display_name(base: EnemyType) -> String:
	return TranslationServer.translate("ENEMY_ELITE") % TranslationServer.translate(base.display_name)


static func make_type(t: EnemyType, time: float) -> EnemyType:
	var et := t.duplicate() as EnemyType
	et.model_scale *= SCALE
	et.radius *= SCALE
	et.speed *= SPEED
	et.hp = maxf(HP + HP_PER_MIN * time / 60.0, t.hp * HP_X)
	et.knockback_resist = maxf(t.knockback_resist, RESIST)
	et.pearls = 0
	et.group_min = 1
	et.group_max = 1
	return et


static func swap_color(c: Color, look: Dictionary = LOOK) -> Color:
	if c.s < float(look.grey):
		return Color.from_hsv(c.h, c.s, c.v * float(look.val), c.a)
	return Color.from_hsv(fposmod(c.h + float(look.hue), 1.0), minf(c.s * float(look.sat) + float(look.sat_add), 0.95),
		c.v * float(look.val), c.a)


static func paint(model: Node, look: Dictionary = LOOK) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var ov := mi.material_override
		if ov is BaseMaterial3D and (ov as BaseMaterial3D).vertex_color_use_as_albedo:
			mi.material_override = _vc()
			ov = mi.material_override
		if ov is ShaderMaterial and (ov as ShaderMaterial).shader == CREATURE:
			_instance_swap(mi, look)
			continue
		if ov:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m == null:
				continue
			if m.vertex_color_use_as_albedo:
				mi.set_surface_override_material(i, _vc())
				_instance_swap(mi, look)
			elif m.albedo_texture == null:
				mi.set_surface_override_material(i, _swapped(m, look))


static func _instance_swap(mi: GeometryInstance3D, look: Dictionary) -> void:
	mi.set_instance_shader_parameter("hue_shift", float(look.hue))
	mi.set_instance_shader_parameter("sat_mult", float(look.sat))
	mi.set_instance_shader_parameter("val_mult", float(look.val))
	mi.set_instance_shader_parameter("sat_add", float(look.sat_add))


static func _swapped(m: BaseMaterial3D, look: Dictionary) -> BaseMaterial3D:
	var key := [look.hash(), m]
	if not _mats.has(key):
		if ArtLook.enabled:
			ArtLook.material(m)
		var c := m.duplicate() as BaseMaterial3D
		c.albedo_color = swap_color(m.albedo_color, look)
		c.set_meta("art_look", true)
		_mats[key] = c
	return _mats[key]


static func _vc() -> ShaderMaterial:
	if _vc_mat == null:
		_vc_mat = ShaderMaterial.new()
		_vc_mat.shader = CREATURE
	return _vc_mat
