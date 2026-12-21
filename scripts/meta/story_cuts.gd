class_name StoryCuts

const PAGES: Array[String] = ["opening", "sea", "pirate", "space"]
const COUNT := 4
const OPENING := "opening"
const ON_START := {"1-1": "sea", "2-1": "pirate", "3-1": "space"}

const PAGE_SIZE := Vector2(1920, 1080)
const PAPER := Color8(250, 244, 228)
const OUTLINE := Color8(28, 28, 28)
const OUTLINE_W := 9.0
const POLYS := [
	[Vector2(26, 26), Vector2(1093.2, 26), Vector2(874.3, 1054), Vector2(26, 1054)],
	[Vector2(1115.7, 26), Vector2(1894, 26), Vector2(1894, 489.8), Vector2(1011.1, 517.4)],
	[Vector2(1006.3, 539.6), Vector2(1894, 511.8), Vector2(1894, 1054), Vector2(896.8, 1054)],
]
const STAMP_POS := {"opening": Vector2(400, 890), "sea": Vector2(620, 790), "pirate": Vector2(800, 250), "space": Vector2(560, 800)}
const STAMP := "res://assets/story/comic/stamp_approved.png"


static func panel_path(page: String, i: int) -> String:
	return "res://assets/story/comic/%s_%d.jpg" % [page, i]


static func unlock_stage(page: String) -> String:
	for k in ON_START:
		if ON_START[k] == page:
			return k
	return ""


static func before_start(rec: Node, stage_id: String, is_hard: bool) -> String:
	if is_hard or rec == null:
		return ""
	var page: String = ON_START.get(stage_id, "")
	if page == "" or rec.comic_seen(page):
		return ""
	return page


const FADE_IN := 0.3
const FADE_OUT := 0.25
const ZOOM_FROM := 1.035


static func pop_in(c: Control, from_scale := ZOOM_FROM, secs := FADE_IN) -> Tween:
	c.pivot_offset = (c.size if c.size != Vector2.ZERO else c.get_viewport_rect().size) * 0.5
	c.modulate.a = 0.0
	c.scale = Vector2.ONE * from_scale
	var tw := c.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, secs)
	tw.tween_property(c, "scale", Vector2.ONE, secs)
	return tw


static func fade_out(c: CanvasItem, secs := FADE_OUT) -> Tween:
	var tw := c.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(c, "modulate:a", 0.0, secs)
	return tw
