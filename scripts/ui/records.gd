extends Node

signal submitted(record: Dictionary, rank: int)

const MAX_KEEP := 50
const MAX_SLOTS := 3
const NAME_MAX := 16
const DEFAULT_NAME := "매너티 %d"
const NAME_FONT := "res://assets/fonts/nowar_rounded_ui_400.ttf"

var _name_font: Font = null

var path := "user://records.json"
var active_slot := 0
var seaweed := 0
var manatee_name := ""
var story_seen := false
var pet_seaweed_ready := true
var recipes_bought: Array = []
var recipes_found: Array = []
var upgrades := {}
var codex_enemies := {}
var stats := {}
var achievements: Array = []
var owned_costumes: Array = []
var worn_costumes := {"head": "", "back": ""}
var story_stars := {}
var story_keys: Array = []
var story_regions_seen: Array = []
var comics_seen: Array = []
var hard_banner_seen := false
var endless_best := {}
var challenge := {}
var items_seen: Array = []
var daily := {}
var decor_owned: Array = []
var decor_placed := {}
var _slots: Array[Dictionary] = []
var _list: Array[Dictionary] = []
var _last: Dictionary = {}


func _ready() -> void:
	_load()


func _empty_slot() -> Dictionary:
	return {
		"exists": false,
		"name": "",
		"manatee_name": "",
		"seaweed": 0,
		"story_seen": false,
		"pet_seaweed_ready": true,
		"recipes_bought": [],
		"recipes_found": [],
		"upgrades": {},
		"codex_enemies": {},
		"stats": {},
		"achievements": [],
		"owned_costumes": [],
		"worn_costumes": {"head": "", "back": ""},
		"story_stars": {},
		"story_keys": [],
		"story_regions_seen": [],
		"comics_seen": [],
		"hard_banner_seen": false,
		"endless_best": {},
		"challenge": {},
		"items_seen": [],
		"daily": {},
		"decor_owned": [],
		"decor_placed": {},
		"records": [],
		"created_at": "",
		"updated_at": "",
	}


func get_slot_info(idx: int) -> Dictionary:
	if idx < 0 or idx >= _slots.size():
		return _empty_slot()
	var s: Dictionary = _slots[idx]
	var recs: Array = s.get("records", [])
	var best := 0.0
	for r in recs:
		best = maxf(best, float(r.get("time", 0.0)))
	return {
		"slot": idx,
		"exists": bool(s.get("exists", false)),
		"name": str(s.get("name", "")),
		"manatee_name": str(s.get("manatee_name", "")),
		"seaweed": int(s.get("seaweed", 0)),
		"story_seen": bool(s.get("story_seen", false)),
		"runs": recs.size(),
		"best_time": best,
		"updated_at": str(s.get("updated_at", "")),
		"crown": _crowned(s),
	}


static func _crowned(s: Dictionary) -> bool:
	var c = s.get("challenge", {})
	return c is Dictionary and bool((c.get(str(Challenge.LEVELS), {}) as Dictionary).get("cleared", false))


func has_any_save() -> bool:
	for i in MAX_SLOTS:
		if bool(_slots[i].get("exists", false)):
			return true
	return false


func save_count() -> int:
	var n := 0
	for i in MAX_SLOTS:
		if bool(_slots[i].get("exists", false)):
			n += 1
	return n


func first_free_slot() -> int:
	for i in MAX_SLOTS:
		if not bool(_slots[i].get("exists", false)):
			return i
	return -1


func select_slot(idx: int) -> void:
	active_slot = clampi(idx, 0, MAX_SLOTS - 1)
	_sync_from_active()
	_save()


func create_save() -> int:
	var idx := first_free_slot()
	if idx < 0:
		return -1
	start_new_game(idx)
	return idx


func start_new_game(idx: int) -> void:
	active_slot = clampi(idx, 0, MAX_SLOTS - 1)
	var now := Time.get_datetime_string_from_system(false, true)
	var s := _empty_slot()
	s["exists"] = true
	s["created_at"] = now
	s["updated_at"] = now
	_slots[active_slot] = s
	s["name"] = default_name()
	_last = {}
	_sync_from_active()
	_remove_slot_files(active_slot)
	_save()


func rename_slot(idx: int, new_name: String) -> String:
	if idx < 0 or idx >= MAX_SLOTS or not bool(_slots[idx].get("exists", false)):
		return ""
	var clean := sanitize_name(new_name)
	if clean.is_empty():
		return str(_slots[idx].get("name", ""))
	_slots[idx]["name"] = clean
	_save()
	return clean


func set_manatee_name(raw: String) -> String:
	var clean := sanitize_name(raw)
	if clean.is_empty():
		clean = str(_slots[active_slot].get("name", ""))
	if clean.is_empty():
		clean = default_name()
	manatee_name = clean
	_slots[active_slot]["manatee_name"] = clean
	_slots[active_slot]["name"] = clean
	_save()
	return clean


func delete_slot(idx: int) -> void:
	if idx < 0 or idx >= MAX_SLOTS:
		return
	_slots[idx] = _empty_slot()
	_remove_slot_files(idx)
	if idx == active_slot:
		_last = {}
		var other := -1
		for i in MAX_SLOTS:
			if bool(_slots[i].get("exists", false)):
				other = i
				break
		active_slot = maxi(other, 0)
		_sync_from_active()
	_save()


func sanitize_name(raw: String) -> String:
	var out := ""
	for i in raw.length():
		var code := raw.unicode_at(i)
		if code == 9 or code == 10 or code == 13:
			code = 32
		if code < 32 or (code >= 0x7F and code <= 0x9F) or code == 0x2060:
			continue
		if code != 32 and not is_name_char_supported(code):
			continue
		out += String.chr(code)
	out = out.strip_edges()
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.substr(0, NAME_MAX).strip_edges()


func is_name_char_supported(code: int) -> bool:
	if _name_font == null and ResourceLoader.exists(NAME_FONT):
		_name_font = load(NAME_FONT)
	if _name_font == null:
		return code >= 32
	return _name_font.has_char(code)


func default_name() -> String:
	var used := {}
	for s in _slots:
		if bool(s.get("exists", false)):
			used[str(s.get("name", ""))] = true
	var n := 1
	var fmt := tr("SAVE_DEFAULT_NAME").replace(Settings.NO_BREAK, "")
	while used.has(fmt % n):
		n += 1
	return fmt % n


func _remove_slot_files(idx: int) -> void:
	var cpath := "user://crafting_slot_%d.cfg" % idx
	if FileAccess.file_exists(cpath):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cpath))


func flag(key: String) -> bool:
	return bool(_slots[active_slot].get(key, false))


func set_flag(key: String, on := true) -> void:
	_slots[active_slot][key] = on
	_save()


func mark_story_seen() -> void:
	story_seen = true
	if active_slot >= 0 and active_slot < _slots.size():
		_slots[active_slot]["story_seen"] = true
		_slots[active_slot]["exists"] = true
		_save()


func submit(stats: Dictionary) -> int:
	var r := stats.duplicate(true)
	r["time"] = float(r.get("time", 0.0))
	r["kills"] = int(r.get("kills", 0))
	if not r.has("date"):
		r["date"] = Time.get_datetime_string_from_system(false, true)
	_list.append(r)
	_list.sort_custom(_better)
	if _list.size() > MAX_KEEP:
		_list.resize(MAX_KEEP)
	var rank := _list.find(r)
	_last = r
	pet_seaweed_ready = true
	_slots[active_slot]["exists"] = true
	_slots[active_slot]["updated_at"] = r["date"]
	_sync_to_active()
	_save()
	submitted.emit(r, rank)
	return rank


func get_top(n: int = 10) -> Array[Dictionary]:
	return _list.slice(0, n)


func get_last() -> Dictionary:
	return _last


func clear() -> void:
	_list.clear()
	_last = {}
	_sync_to_active()
	_save()


func get_seaweed() -> int:
	return seaweed


func is_pet_seaweed_ready() -> bool:
	return pet_seaweed_ready


func claim_pet_seaweed(min_amt: int = 1, max_amt: int = 4) -> int:
	if not pet_seaweed_ready:
		return 0
	pet_seaweed_ready = false
	var gain := randi_range(maxi(min_amt, 1), maxi(max_amt, min_amt))
	add_seaweed(gain)
	return gain


func add_seaweed(amount: int) -> int:
	if amount > 0:
		seaweed += amount
		stats["seaweed_earned"] = int(stats.get("seaweed_earned", 0)) + amount
		_slots[active_slot]["exists"] = true
		_sync_to_active()
		_save()
	return seaweed


func spend_seaweed(amount: int) -> bool:
	if amount <= 0 or seaweed < amount:
		return false
	seaweed -= amount
	_sync_to_active()
	_save()
	return true


const OLD_JUNK_LINES := ["headbutt", "tail", "slap"]
const OLD_JUNK_PRICES := [100, 200, 500, 560, 840]


const OLD_BACKDROPS := {"bg_coral": "bd_clear", "bg_kelp": "bd_kelp", "bg_night": "bd_storm", "bg_wreck": ""}
const OLD_BACKDROP_REFUND := {"bg_wreck": 50}


static func _merge_old_backdrops(owned: Array, placed: Dictionary) -> int:
	var back := 0
	for old: String in OLD_BACKDROPS:
		if owned.has(old):
			owned.erase(old)
			var to: String = OLD_BACKDROPS[old]
			if to != "" and not owned.has(to):
				owned.append(to)
			back += int(OLD_BACKDROP_REFUND.get(old, 0))
	var bg := str(placed.get("bg", ""))
	if OLD_BACKDROPS.has(bg):
		if str(OLD_BACKDROPS[bg]) == "":
			placed.erase("bg")
		else:
			placed["bg"] = OLD_BACKDROPS[bg]
	return back


static func _merge_old_junk_upgrades(ups: Dictionary) -> int:
	if ups.has("hammer") or not OLD_JUNK_LINES.any(func(k): return ups.has(k)):
		return 0
	var levels: Array = OLD_JUNK_LINES.map(func(k): return clampi(int(ups.get(k, 0)), 0, OLD_JUNK_PRICES.size()))
	var best: int = levels.max()
	var spent := 0
	for lv in levels:
		for i in lv:
			spent += int(OLD_JUNK_PRICES[i])
	var kept := 0
	for i in best:
		kept += int(OLD_JUNK_PRICES[i])
	for k in OLD_JUNK_LINES:
		ups.erase(k)
	if best > 0:
		ups["hammer"] = best
	return spent - kept


func buy_upgrade(id: String, price: int) -> bool:
	if not spend_seaweed(price):
		return false
	upgrades[id] = int(upgrades.get(id, 0)) + 1
	_save()
	Audio.play_sfx("ui_buy")
	return true


func add_kills(counts: Dictionary) -> void:
	if counts.is_empty():
		return
	for id in counts:
		codex_enemies[str(id)] = int(codex_enemies.get(str(id), 0)) + int(counts[id])
	_slots[active_slot]["exists"] = true
	_save()


func kills_of(id: String) -> int:
	return int(codex_enemies.get(id, 0))


func add_stats(run: Dictionary) -> void:
	if run.is_empty():
		return
	for k in run:
		var key := str(k)
		if key.begins_with("best_"):
			stats[key] = maxi(int(stats.get(key, 0)), int(run[k]))
		else:
			stats[key] = int(stats.get(key, 0)) + int(run[k])
	_slots[active_slot]["exists"] = true
	_save()


func add_stat(key: String, amount: int = 1) -> void:
	add_stats({key: amount})


func stat(key: String) -> int:
	return int(stats.get(key, 0))


func complete_achievement(id: String) -> void:
	if achievements.has(id):
		return
	achievements.append(id)
	_slots[active_slot]["exists"] = true
	_save()


func give_costume(id: String) -> void:
	if owned_costumes.has(id):
		return
	owned_costumes.append(id)
	_save()


func buy_costume(id: String, price: int) -> bool:
	if owned_costumes.has(id) or not spend_seaweed(price):
		return false
	owned_costumes.append(id)
	_save()
	Audio.play_sfx("ui_buy")
	return true


func buy_decor(id: String, price: int) -> bool:
	if decor_owned.has(id) or not spend_seaweed(price):
		return false
	decor_owned.append(id)
	_save()
	return true


func place_decor(spot_key: String, id: String) -> void:
	decor_placed[spot_key] = id
	_slots[active_slot]["exists"] = true
	_save()


func wear_costume(slot_key: String, id: String) -> void:
	worn_costumes[slot_key] = id
	_save()


func stage_stars(stage_id: String) -> int:
	return int(story_stars.get(stage_id, 0))


func set_stage_stars(stage_id: String, n: int) -> void:
	if n <= stage_stars(stage_id):
		return
	story_stars[stage_id] = clampi(n, 0, 3)
	_slots[active_slot]["exists"] = true
	_save()


func has_key(id: String) -> bool:
	return story_keys.has(id)


func give_key(id: String) -> void:
	if id == "" or story_keys.has(id):
		return
	story_keys.append(id)
	_save()


func mark_hard_banner_seen() -> void:
	if hard_banner_seen:
		return
	hard_banner_seen = true
	_sync_to_active()
	_save()


func region_seen(region_id: int) -> bool:
	return story_regions_seen.has(region_id)


func mark_region_seen(region_id: int) -> void:
	if story_regions_seen.has(region_id):
		return
	story_regions_seen.append(region_id)
	_save()


func comic_seen(page: String) -> bool:
	return comics_seen.has(page)


func mark_comic_seen(page: String) -> void:
	if page == "" or comics_seen.has(page):
		return
	comics_seen.append(page)
	_save()


func give_recipe(id: String) -> void:
	find_recipe(id)


func find_recipe(id: String) -> bool:
	if id == "" or recipes_found.has(id):
		return false
	recipes_found.append(id)
	_save()
	return true


func submit_endless(run: Dictionary) -> bool:
	var t := float(run.get("time", 0.0))
	var bt := float(endless_best.get("time", -1.0))
	if t < bt or (is_equal_approx(t, bt) and int(run.get("score", 0)) <= int(endless_best.get("score", 0))):
		return false
	endless_best = {"time": t, "score": int(run.get("score", 0)), "kills": int(run.get("kills", 0))}
	_slots[active_slot]["exists"] = true
	_save()
	return true


func submit_challenge(level: int, t: float, cleared: bool) -> bool:
	var key := str(level)
	var cur: Dictionary = challenge.get(key, {})
	var first := cleared and not bool(cur.get("cleared", false))
	challenge[key] = {"time": maxf(float(cur.get("time", 0.0)), t), "cleared": cleared or bool(cur.get("cleared", false))}
	_slots[active_slot]["exists"] = true
	_save()
	return first


func give_decor(id: String) -> void:
	if decor_owned.has(id):
		return
	decor_owned.append(id)
	_save()


func add_items_seen(list: Array) -> void:
	var n := items_seen.size()
	for id in list:
		if not items_seen.has(str(id)):
			items_seen.append(str(id))
	if items_seen.size() != n:
		_slots[active_slot]["exists"] = true
		_save()


func has_seen(id: String) -> bool:
	return items_seen.has(id)


const DAILY_KEEP := 60


func daily_best(date: int) -> int:
	return int(daily.get("best", {}).get(str(date), -1))


func daily_streak(today: int) -> int:
	var last := int(daily.get("last", 0))
	if last == today or last == Daily.prev_date(today):
		return int(daily.get("streak", 0))
	return 0


func daily_cleared(date: int) -> bool:
	return daily.get("cleared", []).has(str(date))


func submit_daily(date: int, score: int, cleared: bool) -> bool:
	var best: Dictionary = daily.get("best", {})
	var key := str(date)
	best[key] = maxi(int(best.get(key, -1)), score)
	var keys := best.keys()
	keys.sort()
	while keys.size() > DAILY_KEEP:
		best.erase(keys.pop_front())
	daily["best"] = best
	var last := int(daily.get("last", 0))
	if last != date:
		daily["streak"] = int(daily.get("streak", 0)) + 1 if last == Daily.prev_date(date) else 1
		daily["last"] = date
	var first := false
	var done: Array = daily.get("cleared", [])
	if cleared and not done.has(key):
		done.append(key)
		while done.size() > DAILY_KEEP:
			done.pop_front()
		first = true
	daily["cleared"] = done
	_slots[active_slot]["exists"] = true
	_save()
	return first


func _sync_from_active() -> void:
	var s: Dictionary = _slots[active_slot]
	seaweed = int(s.get("seaweed", 0))
	manatee_name = str(s.get("manatee_name", ""))
	recipes_bought = []
	for id in s.get("recipes_bought", []):
		recipes_bought.append(str(id))
	recipes_found = []
	for id in s.get("recipes_found", []) + recipes_bought:
		if not recipes_found.has(str(id)):
			recipes_found.append(str(id))
	upgrades = {}
	var ups = s.get("upgrades", {})
	if ups is Dictionary:
		for k in ups:
			upgrades[str(k)] = int(ups[k])
	seaweed += _merge_old_junk_upgrades(upgrades)
	codex_enemies = {}
	var ce = s.get("codex_enemies", {})
	if ce is Dictionary:
		for k in ce:
			codex_enemies[str(k)] = int(ce[k])
	stats = {}
	var st = s.get("stats", {})
	if st is Dictionary:
		for k in st:
			stats[str(k)] = int(st[k])
	achievements = []
	for id in s.get("achievements", []):
		achievements.append(str(id))
	owned_costumes = []
	for id in s.get("owned_costumes", []):
		owned_costumes.append(str(id))
	worn_costumes = {"head": "", "back": ""}
	var wc = s.get("worn_costumes", {})
	if wc is Dictionary:
		for k in wc:
			worn_costumes[str(k)] = str(wc[k])
	story_stars = {}
	var ss = s.get("story_stars", {})
	if ss is Dictionary:
		for k in ss:
			story_stars[str(k)] = int(ss[k])
	story_keys = []
	for id in s.get("story_keys", []):
		story_keys.append(str(id))
	story_regions_seen = []
	for id in s.get("story_regions_seen", []):
		story_regions_seen.append(int(id))
	comics_seen = []
	for p in s.get("comics_seen", []):
		comics_seen.append(str(p))
	hard_banner_seen = bool(s.get("hard_banner_seen", false))
	endless_best = {}
	var eb = s.get("endless_best", {})
	if eb is Dictionary and not eb.is_empty():
		endless_best = {"time": float(eb.get("time", 0.0)), "score": int(eb.get("score", 0)),
			"kills": int(eb.get("kills", 0))}
	challenge = {}
	var ch = s.get("challenge", {})
	if ch is Dictionary:
		for k in ch:
			if ch[k] is Dictionary:
				challenge[str(k)] = {"time": float(ch[k].get("time", 0.0)), "cleared": bool(ch[k].get("cleared", false))}
	items_seen = []
	for id in s.get("items_seen", []):
		items_seen.append(str(id))
	daily = {}
	var dl = s.get("daily", {})
	if dl is Dictionary:
		var best := {}
		var b = dl.get("best", {})
		if b is Dictionary:
			for k in b:
				best[str(k)] = int(b[k])
		var cl := []
		for d in dl.get("cleared", []):
			cl.append(str(d))
		daily = {"best": best, "cleared": cl, "last": int(dl.get("last", 0)), "streak": int(dl.get("streak", 0))}
	decor_owned = []
	for id in s.get("decor_owned", []):
		decor_owned.append(str(id))
	decor_placed = {}
	var dp = s.get("decor_placed", {})
	if dp is Dictionary:
		for k in dp:
			decor_placed[str(k)] = str(dp[k])
	seaweed += _merge_old_backdrops(decor_owned, decor_placed)
	story_seen = bool(s.get("story_seen", false))
	pet_seaweed_ready = bool(s.get("pet_seaweed_ready", true))
	_list.clear()
	for r in s.get("records", []):
		if r is Dictionary:
			r["time"] = float(r.get("time", 0.0))
			r["kills"] = int(r.get("kills", 0))
			_list.append(r)
	_list.sort_custom(_better)


func _sync_to_active() -> void:
	var raw: Array = []
	for r in _list:
		raw.append(r)
	_slots[active_slot]["records"] = raw
	_slots[active_slot]["seaweed"] = seaweed
	_slots[active_slot]["manatee_name"] = manatee_name
	_slots[active_slot]["recipes_bought"] = recipes_bought.duplicate()
	_slots[active_slot]["recipes_found"] = recipes_found.duplicate()
	_slots[active_slot]["upgrades"] = upgrades.duplicate()
	_slots[active_slot]["codex_enemies"] = codex_enemies.duplicate()
	_slots[active_slot]["stats"] = stats.duplicate()
	_slots[active_slot]["achievements"] = achievements.duplicate()
	_slots[active_slot]["owned_costumes"] = owned_costumes.duplicate()
	_slots[active_slot]["worn_costumes"] = worn_costumes.duplicate()
	_slots[active_slot]["story_stars"] = story_stars.duplicate()
	_slots[active_slot]["story_keys"] = story_keys.duplicate()
	_slots[active_slot]["story_regions_seen"] = story_regions_seen.duplicate()
	_slots[active_slot]["comics_seen"] = comics_seen.duplicate()
	_slots[active_slot]["hard_banner_seen"] = hard_banner_seen
	_slots[active_slot]["endless_best"] = endless_best.duplicate()
	_slots[active_slot]["challenge"] = challenge.duplicate(true)
	_slots[active_slot]["items_seen"] = items_seen.duplicate()
	_slots[active_slot]["daily"] = daily.duplicate(true)
	_slots[active_slot]["decor_owned"] = decor_owned.duplicate()
	_slots[active_slot]["decor_placed"] = decor_placed.duplicate()
	_slots[active_slot]["story_seen"] = story_seen
	_slots[active_slot]["pet_seaweed_ready"] = pet_seaweed_ready


static func _better(a: Dictionary, b: Dictionary) -> bool:
	if not is_equal_approx(a["time"], b["time"]):
		return a["time"] > b["time"]
	return a["kills"] > b["kills"]


func _load() -> void:
	_slots.clear()
	for i in MAX_SLOTS:
		_slots.append(_empty_slot())
	if not FileAccess.file_exists(path):
		_sync_from_active()
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		push_warning("Records: %s unreadable, starting empty" % path)
		_sync_from_active()
		return
	if data.has("slots") and data["slots"] is Array:
		active_slot = clampi(int(data.get("active_slot", 0)), 0, MAX_SLOTS - 1)
		var arr: Array = data["slots"]
		for i in mini(arr.size(), MAX_SLOTS):
			if arr[i] is Dictionary:
				var s := _empty_slot()
				for k in arr[i]:
					s[k] = arr[i][k]
				_slots[i] = s
	elif data.get("records") is Array:
		var legacy_recs: Array = data["records"]
		var legacy_sw := int(data.get("seaweed", 0))
		if not legacy_recs.is_empty() or legacy_sw > 0:
			_slots[0]["exists"] = true
			_slots[0]["records"] = legacy_recs
			_slots[0]["seaweed"] = legacy_sw
	for s in _slots:
		if bool(s.get("exists", false)) and str(s.get("name", "")).strip_edges().is_empty():
			s["name"] = default_name()
	if not bool(_slots[active_slot].get("exists", false)):
		for i in MAX_SLOTS:
			if bool(_slots[i].get("exists", false)):
				active_slot = i
				break
	_sync_from_active()


func _save() -> void:
	_sync_to_active()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Records: cannot write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return
	f.store_string(JSON.stringify({
		"version": 2,
		"active_slot": active_slot,
		"slots": _slots,
		"seaweed": seaweed,
		"records": _list,
	}, "  "))
