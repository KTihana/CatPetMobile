extends Node
## Everything that is saved, plus the rules: needs, growth, coins, weather, purchases.
signal coins_changed
signal weather_changed
signal purchased(id)
const VER := 1
const NEEDS := ["food", "water", "sleep", "play", "love", "bath"]
const NEED_ICON := ["ic_food", "ic_water", "ic_sleep", "ic_play", "ic_love", "ic_bath"]
const PERS := ["Loving", "Playful", "Calm", "Curious", "Sassy"]
const PERS0 := [[75, 65, 35, 60, 25], [60, 20, 90, 30, 20], [55, 85, 35, 55, 30], [85, 45, 55, 75, 15], [45, 70, 20, 65, 90], [65, 35, 85, 55, 15], [50, 40, 75, 95, 30], [45, 98, 10, 70, 55]]
const STARTERS := ["wall_stripe", "floor_wood", "bed_basket", "bowl_pink", "toy_wand"]
## Weather comes from a service that is free for non-commercial use only. See PLAN.md before selling the app.
var weather_on: bool = ProjectSettings.get_setting("catpet/real_weather", true)
var s := {}
var folder := "user://"
var test_mode := false            # tests never touch the real save
var time_shift := 0.0
var _slot := 0
var _dirty := -1.0
var _since := 0.0
var _tick := 0.0
var _http: HTTPRequest
var wx_force := -1
var day_force := -1.0
var cities: Array

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	cities = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cities.json"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			folder = a.trim_prefix("--save=")
			test_mode = true
	if not load_game(): fresh()
	_http = HTTPRequest.new()
	_http.timeout = 12
	add_child(_http)
	_http.request_completed.connect(_weather_done)
	fetch_weather.call_deferred()

func now() -> int:
	return int(Time.get_unix_time_from_system() + time_shift) + int(Time.get_time_zone_from_system().bias) * 60
func today() -> int: return now() / 86400
func minute() -> int: return posmod(now(), 86400) / 60

func fresh() -> void:
	s = {"ver": VER, "seq": 0, "coins": 40, "cats": [], "active": 0, "inv": {"food_kibble": 6, "treat_fish": 3}, "room": {"wall": "wall_stripe", "floor": "floor_wood", "curtain": "", "lights": "", "things": [{"id": "bed_basket", "x": -1.05, "z": -0.55, "r": 0.0}]},
		"bowl": "bowl_pink", "toy": "toy_wand", "food": "food_kibble", "best": {}, "plays": {}, "last": now(), "day": today(), "day_coins": 0, "part": 0, "hello": -1, "hunt": -1,
		"friends": {}, "fish": {}, "plus": false, "packs": {}, "seen": {}, "hatched": 0, "id": randi() | 1, "studied": 0,
		"wx": {"kind": 6, "t": 18.0, "rise": 420, "set": 1140, "at": 0},
		"set": {"attention": 1, "quiet": false, "music": 0.6, "sound": 0.9, "haptics": true, "tilt": true, "mic": false, "cam": false, "retro": false, "bed": 1350, "wake": 450, "cold": 5.0, "city": "Zagreb", "study": 25, "rest": 5, "weather": true}}
	for i in STARTERS: s.inv[i] = 1

# --- saving: two alternating files, each with a checksum, so a crash mid-write can't lose the cat
func _path(k: int) -> String: return folder.path_join("catpet_%d.save" % k)
func _read(k: int) -> Variant:
	if not FileAccess.file_exists(_path(k)): return null
	var t := FileAccess.get_file_as_string(_path(k))
	var cut := t.find("\n")
	if cut < 10 or t.substr(cut + 1).sha256_text() != t.substr(0, cut): return null
	var v: Variant = JSON.parse_string(t.substr(cut + 1))
	return v if v is Dictionary and v.has("cats") else null
func load_game() -> bool:
	var best: Variant = null
	for k in 2:
		var v: Variant = _read(k)
		if v and (best == null or v.seq > best.seq):
			best = v
			_slot = k
	if best == null: return false
	fresh()
	var base := s
	for k in best:            # new fields keep their defaults
		if best[k] is Dictionary and base.get(k) is Dictionary and k in ["set", "wx", "room"]: base[k].merge(best[k], true)
		else: base[k] = best[k]
	for c in s.cats:
		c.kind = int(c.kind)
	var gap: int = now() - int(s.last)
	if gap > 0 and s.cats.size(): sim(mini(gap, 86400 * 3))
	return true
func save_now() -> void:
	s.seq += 1
	s.last = now()
	var body := JSON.stringify(s)
	var k := 1 - _slot
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var f := FileAccess.open(_path(k), FileAccess.WRITE)
	if f:
		f.store_string(body.sha256_text() + "\n" + body)
		f.close()
		_slot = k
	_dirty = -1
	_since = 0
func touch() -> void:
	if _dirty < 0: _dirty = 2.0

func _process(dt: float) -> void:
	_since += dt
	if _dirty > 0:
		_dirty -= dt
		if _dirty <= 0: save_now()
	elif _since > 120: save_now()
	_tick += dt
	if _tick > 5:
		var gap := now() - int(s.last_sim) if s.has("last_sim") else 5
		s.last_sim = now()
		if s.cats.size() and gap > 0: sim(mini(gap, 86400 * 3))
		_tick = 0
		if now() - int(s.wx.at) > 3600: fetch_weather()
func _notification(w: int) -> void:
	if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] and s.has("cats"): save_now()
	if w == NOTIFICATION_APPLICATION_RESUMED and s.has("cats"):
		s.last_sim = int(s.last)
		_tick = 99
		fetch_weather()

# --- cats
func cat() -> Dictionary: return s.cats[clampi(int(s.active), 0, s.cats.size() - 1)] if s.cats.size() else {}
func has_cat() -> bool: return s.cats.size() > 0
func max_cats() -> int: return 3 if s.plus else 1
func stage_of(c: Dictionary) -> int:
	var d := (now() - int(c.born)) / 86400
	var st := 0 if d < 7 else 1 if d < 14 else 2
	if st > int(c.get("grown", 0)):       # grown is grown, whatever the clock does
		c.grown = st
		touch()
	return int(c.get("grown", 0))
func hatch(kind: int) -> Dictionary:
	var info: Dictionary = Data.cats[kind]
	var c := {"kind": kind, "name": info.name, "born": now(), "grown": 0, "need": [55.0, 60.0, 85.0, 60.0, 60.0, 90.0], "pers": PERS0[kind].map(func(v): return float(v)), "tired": 0.0, "grump": false, "wear": {}}
	if info.neck:
		c.wear.neck = info.neck
		s.inv[info.neck] = 1
	s.cats.append(c)
	s.active = s.cats.size() - 1
	s.hatched += 1
	save_now()
	return c
func hatch_kind(quiz: int) -> int: return randi_range(5, 7) if randi() % 20 == 0 else clampi(quiz, 0, 4)

func asleep_hours(kind := -1) -> bool:
	var m := minute()
	var a: int = int(s.set.bed)
	var b: int = int(s.set.wake)
	if kind == 4: a = (a + 60) % 1440        # Spooks is a night owl
	return (m >= a and m < b) if a < b else (m >= a or m < b)
func sim(sec: float) -> void:
	var h := sec / 3600.0
	const RATE := [7.5, 8.5, 5.0, 6.5, 6.0, 1.1]
	for c in s.cats:
		var k: float = [0.35, 1.0, 2.0][int(s.set.attention)] * (1.15 if stage_of(c) == 0 else 1.0)
		var night := asleep_hours(c.kind)
		for i in 6:
			var r: float = RATE[i] * k
			if night: r = -14.0 if i == 2 else r * 0.25
			c.need[i] = clampf(c.need[i] - r * h, 0, 100)
		c.tired = clampf(c.tired - h * 12, 0, 100)
		var low := 0
		for i in 6:
			if i != 2 and c.need[i] < 8: low += 1
		if low >= 3 and not c.grump:
			c.grump = true
			pers(4, 2, c)
		for i in 5: c.pers[i] += (50 - c.pers[i]) * sec / 86400.0 * 0.01
func care(i: int, a: float, c := {}) -> void:
	if c.is_empty(): c = cat()
	c.need[i] = clampf(c.need[i] + a, 0, 100)
	if i == 4: pers(0, a * 0.03, c)
	if i == 3: pers(1, a * 0.03, c)
	touch()
func pers(i: int, d: float, c := {}) -> void:
	if c.is_empty(): c = cat()
	c.pers[i] = clampf(c.pers[i] + d, 0, 100)
func treat(c := {}) -> void:
	if c.is_empty(): c = cat()
	c.grump = false
	for i in 6: c.need[i] = maxf(c.need[i], 30)
	care(4, 10, c)
func nature(c := {}) -> String:
	if c.is_empty(): c = cat()
	var b := 0
	for i in 5:
		if c.pers[i] > c.pers[b]: b = i
	return PERS[b]

# --- coins: a soft daily ceiling keeps games fun without breaking prices
func add_coins(n: int) -> void:
	s.coins = clampi(int(s.coins) + n, 0, 999999)
	coins_changed.emit()
	touch()
func earn(n: int) -> int:
	if int(s.day) != today():
		s.day = today()
		s.day_coins = 0
	var got := 0
	for i in n:
		var k: int = int(s.day_coins)
		s.part = int(s.part) + 1
		if s.part >= (1 if k < 60 else 3 if k < 100 else 8):
			s.part = 0
			s.day_coins = k + 1
			got += 1
	add_coins(got)
	return got
func have(id: String) -> int: return int(s.inv.get(id, 0))
func give(id: String, n := 1) -> void:
	s.inv[id] = have(id) + n
	touch()
func use(id: String) -> bool:
	if have(id) <= 0: return false
	s.inv[id] = have(id) - 1
	if s.inv[id] <= 0: s.inv.erase(id)
	touch()
	return true
func buy(id: String) -> bool:
	var p: int = int(Data.items[id].price)
	if int(s.coins) < p: return false
	add_coins(-p)
	give(id, 3 if Data.items[id].cat == "food" and p < 10 else 1)
	return true
func placed(id: String) -> int:
	var n := 0
	for t in s.room.things:
		if t.id == id: n += 1
	return n

# --- real money. Test purchases only, until the store accounts exist (PLAN.md).
const PRICES := {"plus": "€4.99", "pack": "€1.99"}
func store_ready() -> bool: return OS.is_debug_build() or OS.has_feature("windows") or OS.has_feature("editor")
func purchase(id: String) -> bool:
	if not store_ready(): return false
	grant(id)
	return true
func grant(id: String) -> void:
	if id == "plus": s.plus = true
	else:
		s.packs[id] = true
		for it in pack_items(id):
			if have(it) == 0: s.inv[it] = 1
	save_now()
	purchased.emit(id)
func pack_items(theme: String) -> Array:
	var o := []
	for id in Data.items:
		var it: Dictionary = Data.items[id]
		if it.theme == theme and int(it.price) > 0 and not (it.cat in ["food", "fish", "bowl", "toy"]): o.append(id)
	return o

# --- time and weather
func daylight() -> float:
	if day_force >= 0: return day_force
	var m := minute()
	return clampf(minf((m - (int(s.wx.rise) - 30)) / 60.0, (int(s.wx.set) + 30 - m) / 60.0), 0, 1)
func dusk() -> float:
	var d := daylight()
	return clampf(1.0 - absf(d - 0.5) * 2.2, 0, 1)
func weather() -> int:
	if wx_force >= 0: return wx_force
	if not weather_on or not s.set.weather or now() - int(s.wx.at) > 6 * 3600: return 6
	return int(s.wx.kind)
func cold() -> bool: return weather() != 6 and float(s.wx.t) < float(s.set.cold)
func tint() -> Color:
	var k := daylight()
	var c := Color(0.64, 0.60, 0.90).lerp(Color(1, 1, 1), k)
	if weather() in [1, 2, 5]: c = c.lerp(Color(0.80, 0.82, 0.95), 0.4 * k)
	if weather() < 2: c = c.lerp(Color(1.0, 0.82, 0.74), dusk() * 0.5)
	return c
func set_tint(c: Color) -> void:
	var l := c
	RenderingServer.global_shader_parameter_set("scene_tint", Vector3(l.r, l.g, l.b))
func city() -> Array:
	for c in cities:
		if c[0] == s.set.city: return c
	return cities[0]
func fetch_weather() -> void:
	if test_mode or not weather_on or not s.has("set") or not s.set.weather or _http == null: return
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED: return
	var c := city()
	_http.request("https://api.open-meteo.com/v1/forecast?latitude=%.2f&longitude=%.2f&current=temperature_2m,weather_code&daily=sunrise,sunset&timezone=auto&forecast_days=1" % [c[1], c[2]])
func _weather_done(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if code != 200: return
	var j: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (j is Dictionary and j.has("current")): return
	read_weather(j)
	weather_changed.emit()
	touch()
func read_weather(j: Dictionary) -> void:
	var w := int(j.current.weather_code)
	var k := 0
	if w in [2, 3]: k = 1
	elif w in [45, 48]: k = 4
	elif w >= 95: k = 5
	elif (w >= 71 and w <= 77) or w in [85, 86]: k = 3
	elif w >= 51: k = 2
	var hm := func(t: String) -> int: return int(t.substr(11, 2)) * 60 + int(t.substr(14, 2))
	s.wx = {"kind": k, "t": float(j.current.temperature_2m), "rise": hm.call(j.daily.sunrise[0]), "set": hm.call(j.daily.sunset[0]), "at": now()}

# --- postcards: a cat as a short code anyone can send in any chat
func postcard(c := {}) -> String:
	if c.is_empty(): c = cat()
	var w := []
	for sl in Data.SLOTS: w.append(c.wear.get(sl, ""))
	var z: String = String(c.name).substr(0, 12)
	var raw := JSON.stringify([1, int(s.id), c.kind, stage_of(c), z, w, int(s.best.get("zoomies", 0)), c.pers.map(func(v): return int(v))]).to_utf8_buffer()
	return "CAT-" + Marshalls.raw_to_base64(_crc(raw) + raw.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").replace("=", "")
func _crc(b: PackedByteArray) -> PackedByteArray:
	var h := 5381
	for x in b: h = (h * 33 + x) & 0xFFFFFFFF
	var o := PackedByteArray([0, 0, 0, 0, 0, 0])
	o.encode_u32(0, h)
	o.encode_u16(4, b.size())
	return o
func read_postcard(t: String) -> Dictionary:
	var a := t.find("CAT-")
	if a < 0: return {}
	var e := a + 4
	while e < t.length() and (t[e] == "-" or t[e] == "_" or t[e].is_valid_identifier() or t[e].is_valid_int()): e += 1
	var b := t.substr(a + 4, e - a - 4).replace("-", "+").replace("_", "/")
	if b.length() < 20 or b.length() > 1200: return {}
	while b.length() % 4: b += "="
	var r := Marshalls.base64_to_raw(b)
	if r.size() < 12: return {}
	var n := r.decode_u16(4)
	if n > 2000: return {}
	var raw := r.slice(6).decompress(n, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != n or _crc(raw).slice(0, 4) != r.slice(0, 4): return {}
	return clean_card(JSON.parse_string(raw.get_string_from_utf8()))
## Codes come from other people, so check every field.
func clean_card(v: Variant) -> Dictionary:
	if not (v is Array and v.size() >= 7 and v[5] is Array): return {}
	for i in [0, 1, 2, 3, 6]:
		if not (v[i] is float or v[i] is int): return {}
	var w := {}
	for i in mini(5, v[5].size()):
		var id := str(v[5][i])
		if Data.items.has(id) and Data.items[id].cat == Data.SLOTS[i]: w[Data.SLOTS[i]] = id
	var nm := ""
	for ch in str(v[4]).substr(0, 12):
		if ch.unicode_at(0) >= 32: nm += ch
	return {"from": str(int(v[1])), "kind": clampi(int(v[2]), 0, 7), "grown": clampi(int(v[3]), 0, 2), "name": nm if nm.strip_edges() != "" else "Cat", "wear": w, "zoom": clampi(int(v[6]), 0, 9999999), "born": now()}
func befriend(c: Dictionary, pts := 5) -> void:
	var f: Dictionary = s.friends.get(c.from, {"love": 0, "visits": 0})
	f.love = mini(100, int(f.love) + pts)
	f.visits = int(f.visits) + 1
	f.card = c
	f.last = now()
	s.friends[c.from] = f
	touch()
func friend_word(f: Dictionary) -> String:
	return ["Just met", "Sniffing", "Friends", "Good friends", "Best friends"][clampi(int(f.love) / 20, 0, 4)]
