class_name MapLayouts
extends RefCounted

const GAP_MIN := 5.0

const IDS := ["open"]

static var force := ""


static func has(id: String) -> bool:
	return IDS.has(id)


static func get_layout(_id: String) -> Dictionary:
	return {"name": "open", "start": Vector2.ZERO}


static func for_run(_st: Stage, _daily_seed: int) -> String:
	if force != "" and has(force):
		return force
	return "open"
