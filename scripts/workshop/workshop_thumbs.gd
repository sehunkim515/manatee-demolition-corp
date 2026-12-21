class_name WorkshopThumbs
extends Node

const P := preload("res://scripts/ui/ui_palette.gd")

var ws: Workshop


static func attach(w: Workshop) -> WorkshopThumbs:
	var m := WorkshopThumbs.new()
	m.name = "Thumbs"
	m.ws = w
	w.add_child(m)
	return m


const THUMB_PX := 160
static var _thumbs := {}
var _thumb_wait := {}


func _thumb_into(slot: Control, key: String, scene: PackedScene, mat: Material = null,
		view := Vector3(1.0, 0.6, 0.35), yaw := 0.0) -> void:
	if _thumbs.has(key):
		ws._codex_ui._put_art(slot, _thumbs[key])
	elif _thumb_wait.has(key):
		_thumb_wait[key].append(slot)
	elif scene:
		_thumb_wait[key] = [slot]
		_render_thumb(key, scene, mat, view, yaw)


func _costume_thumb(slot: Control, c: Costume) -> void:
	if c.model == "" or not ResourceLoader.exists(c.model):
		return
	_thumb_into(slot, "costume:" + c.id, load(c.model) as PackedScene, ws._vc_mat("base") if c.vertex_colours else null)


func _enemy_thumb_mat(t: EnemyType) -> Material:
	if t.wiggle_amp <= 0.0 and not t.vertex_colors:
		return null
	return ws._vc_mat("base")


func _render_thumb(key: String, scene: PackedScene, mat: Material, view := Vector3(1.0, 0.6, 0.35),
		yaw := 0.0) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(THUMB_PX, THUMB_PX)
	ws.add_child(vp)
	_thumb_stage(vp, scene, mat, view, yaw, key.begins_with("enemy:" + Elite.PREFIX))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var tex := ImageTexture.create_from_image(vp.get_texture().get_image())
	vp.queue_free()
	_thumbs[key] = tex
	for s in _thumb_wait.get(key, []):
		ws._codex_ui._put_art(s, tex)
	_thumb_wait.erase(key)


static func _skinned_box(mi: MeshInstance3D) -> AABB:
	var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	if sk == null:
		return mi.global_transform * mi.get_aabb()
	var mats: Array[Transform3D] = []
	for i in mi.skin.get_bind_count():
		var bone := mi.skin.get_bind_bone(i)
		if bone < 0:
			bone = sk.find_bone(mi.skin.get_bind_name(i))
		var pose := sk.get_bone_global_pose(bone) if bone >= 0 else Transform3D()
		mats.append(sk.global_transform * pose * mi.skin.get_bind_pose(i))
	var out := AABB()
	var first := true
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones = arr[Mesh.ARRAY_BONES]
		var weights = arr[Mesh.ARRAY_WEIGHTS]
		if bones == null or weights == null or bones.size() == 0 or verts.is_empty():
			continue
		var per: int = bones.size() / verts.size()
		for vi in verts.size():
			var q := Vector3.ZERO
			for k in per:
				var w: float = weights[vi * per + k]
				if w > 0.0:
					q += (mats[bones[vi * per + k]] * verts[vi]) * w
			if first:
				out = AABB(q, Vector3.ZERO)
				first = false
			else:
				out = out.expand(q)
	return out if not first else mi.global_transform * mi.get_aabb()


func _thumb_stage(vp: SubViewport, scene: PackedScene, mat: Material, view: Vector3, yaw: float,
		elite := false) -> Node3D:
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, 35, 0)
	vp.add_child(light)
	var model := scene.instantiate() as Node3D
	model.rotation.y = deg_to_rad(yaw)
	vp.add_child(model)
	var anim := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation("Swim"):
		anim.play("Swim")
		anim.seek(0.3, true)
		anim.pause()
	var corners: Array[Vector3] = []
	var pad := 1.1
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if mat:
			mi.material_override = mat
	if elite:
		Elite.paint(model)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = _skinned_box(mi) if mi.skin != null and mi.mesh != null else mi.global_transform * mi.get_aabb()
		for i in 8:
			corners.append(b.get_endpoint(i))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	if not corners.is_empty():
		var box := AABB(corners[0], Vector3.ZERO)
		for p in corners:
			box = box.expand(p)
		var c := box.get_center()
		var r := maxf(box.size.length(), 0.01)
		cam.look_at_from_position(c + view.normalized() * r * 2.0, c, Vector3.UP)
		var right := cam.global_basis.x
		var up := cam.global_basis.y
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p in corners:
			var q := Vector2((p - c).dot(right), (p - c).dot(up))
			lo = lo.min(q)
			hi = hi.max(q)
		var mid := (lo + hi) * 0.5
		cam.global_position += right * mid.x + up * mid.y
		cam.size = maxf(hi.x - lo.x, hi.y - lo.y) * pad
		cam.near = 0.01
		cam.far = r * 4.0
	cam.current = true
	return model
