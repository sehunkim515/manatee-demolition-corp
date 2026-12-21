class_name Quality
extends RefCounted

enum Tier { LOW, MEDIUM, HIGH }
const NAMES := ["low", "medium", "high"]
const MAX_ENEMIES := [100, 130, 150]
const SETTINGS := "user://settings.cfg"


static func _settings_path() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var st: Node = tree.root.get_node_or_null("Settings") if tree else null
	return str(st.path) if st != null else SETTINGS


static func tier() -> Tier:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--quality="):
			var i := NAMES.find(a.get_slice("=", 1))
			if i >= 0:
				return i as Tier
	var cfg := ConfigFile.new()
	if cfg.load(_settings_path()) == OK:
		var i := NAMES.find(str(cfg.get_value("graphics", "quality", "")))
		if i >= 0:
			return i as Tier
	if OS.has_feature("mobile") or OS.has_feature("web"):
		return Tier.LOW
	return Tier.HIGH


static func apply(root: Node) -> Tier:
	var t := tier()
	var vp := root.get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if t == Tier.HIGH else Viewport.MSAA_DISABLED
	vp.scaling_3d_scale = 0.75 if t == Tier.LOW else 1.0
	for n in root.find_children("*", "DirectionalLight3D", true, false):
		if n.name == "RimLight":
			continue
		(n as DirectionalLight3D).shadow_enabled = t != Tier.LOW
	var we := root.find_children("*", "WorldEnvironment", true, false)
	if not we.is_empty():
		var w := we[0] as WorldEnvironment
		if not w.has_meta("quality_env"):
			w.set_meta("quality_env", w.environment)
		var env: Environment = w.get_meta("quality_env")
		if env and t == Tier.LOW:
			env = env.duplicate()
			env.glow_enabled = false
		w.environment = env
	if "max_enemies" in root:
		if not root.has_meta("quality_max"):
			root.set_meta("quality_max", root.max_enemies)
		root.max_enemies = mini(int(root.get_meta("quality_max")), MAX_ENEMIES[t])
	return t
