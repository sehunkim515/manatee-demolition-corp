class_name UiIcon

const PATH := "res://assets/ui/icons/%s.png"
const FILL := 0.85
const PAD := 0.02

static var _cache := {}


static func exists(name: String) -> bool:
	return name != "" and ResourceLoader.exists(PATH % name)


static func tex(name: String) -> Texture2D:
	if not exists(name):
		return null
	if not _cache.has(name):
		_cache[name] = crop(load(PATH % name))
	return _cache[name]


static func crop(t: Texture2D) -> Texture2D:
	if t == null:
		return null
	var img := t.get_image()
	if img == null or img.is_empty():
		return t
	if img.is_compressed():
		img = img.duplicate()
		if img.decompress() != OK:
			return t
	var used := img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return t
	var side := int(maxf(used.size.x, used.size.y) * (1.0 + PAD * 2.0))
	if side >= maxi(img.get_width(), img.get_height()):
		return t
	var out := Image.create(side, side, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	out.blit_rect(img, used, Vector2i((side - used.size.x) / 2, (side - used.size.y) / 2))
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)


static func fit_slot(slot: PanelContainer, fill := FILL) -> void:
	var apply := func() -> void:
		var sb := slot.get_theme_stylebox("panel")
		if sb == null:
			return
		sb = sb.duplicate()
		var m := minf(slot.custom_minimum_size.x, slot.custom_minimum_size.y)
		if m <= 0.0:
			m = minf(slot.size.x, slot.size.y)
		var pad := maxf(m * (1.0 - fill) * 0.5, 2.0)
		sb.content_margin_left = pad
		sb.content_margin_right = pad
		sb.content_margin_top = pad
		sb.content_margin_bottom = pad
		slot.add_theme_stylebox_override("panel", sb)
	if slot.is_inside_tree():
		apply.call()
	else:
		slot.ready.connect(apply, CONNECT_ONE_SHOT)


static func rect(name: String, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
