extends Node
## Everything that is saved, plus the rules: needs, growth, coins, weather, purchases.
signal coins_changed
signal weather_changed
signal purchased(id)
const VER := 4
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
var _wx_try := 0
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
		"bowl": "bowl_pink", "toy": "toy_wand", "food": "food_kibble", "best": {}, "plays": {}, "last": now(), "day": today(), "day_coins": 0, "part": 0, "hello": -1,
		"friends": {}, "plus": false, "packs": {}, "seen": {}, "hatched": 0, "id": randi() | 1, "studied": 0,
		"stamps": {"day": 0, "got": [], "full": 0}, "diary": [], "tip": {},
		"wx": {"kind": 6, "t": 18.0, "rise": 420, "set": 1140, "at": 0},
		"set": {"attention": 1, "quiet": false, "music": 0.6, "sound": 0.9, "haptics": true, "tilt": true, "cam": false, "retro": false, "bed": 1350, "wake": 450, "cold": 5.0, "city": "Zagreb", "study": 25, "rest": 5, "weather": true}}
	for i in STARTERS: s.inv[i] = 1
	s.merge(new_fields(), true)
## Everything version 4 added. Old saves get these on loading.
func new_fields() -> Dictionary:
	return {"rooms": {"den": {"open": false, "wall": "wall_brick", "floor": "floor_dark", "curtain": "", "lights": "", "things": []},
			"nook": {"open": false, "wall": "wall_brick", "floor": "floor_wood", "curtain": "", "lights": "", "things": []}},
		"where": "room",                 # which room is on screen: room, den, nook
		"force_rare": false,             # getrare: the next new cat is luna, cosmo or commet
		"stats": {},                     # note(): how often things happened, for badges
		"wishes": {"day": 0, "list": []}, "tricks": {}, "badges": [], "stickers": [], "prompts": {"day": 0, "list": []},
		"trophies": [], "gacha": {"pulls": 0, "got": {}}, "lamps_told": false}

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
	migrate()
	if int(s.get("gift", 0)) > now(): s.gift = now()      # the phone's clock was put back: nothing may wait for a day that is far away
	if int(s.wx.at) > now(): s.wx.at = 0
	var gap: int = now() - int(s.last)
	if gap > 0 and s.cats.size(): sim(mini(gap, 86400 * 3))
	s.last = now()             # that absence has been lived through
	s.last_sim = now()
	return true
## Things that left the game are paid back in coins, and nothing may point at them any more.
func migrate() -> void:
	var back := 0
	for id in s.inv.keys():
		if Data.items.has(id): continue
		back += int(Data.gone.get(id, 0)) * int(s.inv[id])
		s.inv.erase(id)
	s.coins = clampi(int(s.coins) + back, 0, 999999)
	for c in s.cats:
		for sl in c.wear.keys():
			if not Data.items.has(c.wear[sl]): c.wear.erase(sl)
	for k in ["bowl", "toy", "food"]:
		if not Data.items.has(s[k]): s[k] = {"bowl": "bowl_pink", "toy": "toy_wand", "food": "food_kibble"}[k]
	for k in ["wall", "floor", "curtain", "lights"]:
		if s.room[k] != "" and not Data.items.has(s.room[k]): s.room[k] = {"wall": "wall_stripe", "floor": "floor_wood"}.get(k, "")
	s.room.things = s.room.things.filter(func(t): return Data.items.has(t.id))
	for i in STARTERS: if have(i) == 0: s.inv[i] = 1
	for k in ["hunt", "fish"]: s.erase(k)
	s.set.erase("mic")
	for c in s.cats:                                   # version 3: friendship, favourites and the diary
		var old: bool = not c.has("bond")
		var base := {"bond": 0.0, "known": [], "seen_grown": int(c.get("grown", 0)), "pet_day": 0, "pet_got": 0.0, "tired": 0.0, "grump": false}
		for k in base: if not c.has(k): c[k] = base[k]
		if old: c.bond = clampf(float((now() - int(c.born)) / 86400) * 6.0, 0.0, 150.0)      # days already spent together count
		c.known = c.known.filter(func(k): return k in ["food", "toy", "spot"])
	if not s.get("diary") is Array: s.diary = []
	s.diary = s.diary.filter(func(e): return e is Dictionary and e.has("t") and e.has("text"))
	if not s.get("stamps") is Dictionary or not s.stamps.has("got"): s.stamps = {"day": 0, "got": [], "full": 0}
	var nf := new_fields()                              # version 4: more rooms, wishes, tricks, badges, gachapon
	for k in nf:
		if typeof(s.get(k)) != typeof(nf[k]) and not (s.get(k) is float and nf[k] is int): s[k] = nf[k]
		elif nf[k] is Dictionary: s[k].merge(nf[k])
	for k in ["den", "nook"]:
		if not s.rooms.get(k) is Dictionary: s.rooms[k] = nf.rooms[k]
		s.rooms[k].merge(nf.rooms[k])
		s.rooms[k].things = s.rooms[k].things.filter(func(t): return t is Dictionary and Data.items.has(t.get("id", "")))
		for f in ["wall", "floor"]: if not Data.items.has(s.rooms[k][f]): s.rooms[k][f] = nf.rooms[k][f]
		for f in ["curtain", "lights"]: if s.rooms[k][f] != "" and not Data.items.has(s.rooms[k][f]): s.rooms[k][f] = ""
	for r in all_rooms(): for t in r.things:            # a place that is not a number (saved as null) would stop the whole room from being built
		for f in ["x", "y", "z", "r"]:
			if not t.has(f) or ((t[f] is float or t[f] is int) and is_finite(t[f])): continue
			if f in ["x", "z"]: t[f] = 0.0
			else: t.erase(f)
	if not (s.where in ["room", "den", "nook"]) or (s.where != "room" and not s.rooms[s.where].open): s.where = "room"
	for c in s.cats: if not (c.get("at", "") in ["room", "den", "nook"]): c.at = "room"
	s.ver = VER
	s.refund = back + int(s.get("refund", 0))          # shown once at home
func save_now() -> void:
	s.seq += 1
	s.last = now()
	var body := JSON.stringify(s)
	var k := 1 - _slot
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var f := FileAccess.open(_path(k), FileAccess.WRITE)
	if f:
		var ok := f.store_string(body.sha256_text() + "\n" + body)
		f.flush()
		ok = ok and f.get_error() == OK
		f.close()
		if ok: _slot = k       # a full phone must not cost the good copy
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
		if absi(now() - int(s.wx.at)) > 3600 and absi(now() - _wx_try) > 300: fetch_weather()
func _notification(w: int) -> void:
	if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] and s.has("cats"):
		if _dirty > 0 or _since > 0.5: save_now()      # leaving sends two of these at once: writing both files in one breath would leave no older copy to fall back on
	if w == NOTIFICATION_APPLICATION_RESUMED and s.has("cats"):
		s.last_sim = int(s.last)
		_tick = 99
		fetch_weather()

# --- cats
func cat() -> Dictionary: return s.cats[clampi(int(s.active), 0, s.cats.size() - 1)] if s.cats.size() else {}
func has_cat() -> bool: return s.cats.size() > 0
func max_cats() -> int: return 3
func stage_of(c: Dictionary) -> int:
	var d := (now() - int(c.born)) / 86400
	var st := 0 if d < 7 else 1 if d < 14 else 2
	if st > int(c.get("grown", 0)):       # grown is grown, whatever the clock does
		c.grown = st
		touch()
	return int(c.get("grown", 0))
func hatch(kind: int) -> Dictionary:
	var info: Dictionary = Data.cats[kind]
	var c := {"kind": kind, "name": info.name, "born": now(), "grown": 0, "need": [55.0, 60.0, 85.0, 60.0, 60.0, 90.0], "pers": PERS0[kind].map(func(v): return float(v)), "tired": 0.0, "grump": false, "wear": {}, "bond": 0.0, "known": [], "seen_grown": 0, "pet_day": 0, "pet_got": 0.0}
	if info.neck:
		c.wear.neck = info.neck
		s.inv[info.neck] = 1
	s.cats.append(c)
	s.active = s.cats.size() - 1
	s.hatched += 1
	if kind >= 5: s.force_rare = false                 # the promise of "getrare" is kept
	remember("star", "%s fell from the sky" % c.name, c)
	note("hatched", kind)
	save_now()
	return c
## One comet in twenty brings a rare cat; after "getrare" the next one surely does, if possible one you do not have yet.
func hatch_kind(quiz: int) -> int:
	if not s.get("force_rare", false): return randi_range(5, 7) if randi() % 20 == 0 else clampi(quiz, 0, 4)
	var new_ := [5, 6, 7].filter(func(k): return not s.cats.any(func(c): return int(c.kind) == k))
	return (new_ if new_.size() else [5, 6, 7]).pick_random()

func asleep_hours(kind := -1) -> bool:
	var m := minute()
	var a: int = int(s.set.bed)
	var b: int = int(s.set.wake)
	if a == b: return false                  # no night at all
	if kind == 4 and posmod(b - a, 1440) > 60: a = (a + 60) % 1440        # Spooks is a night owl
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
	bond(c, clampf(a * 0.08, 0.0, 5.0) if i != 4 else 0.0)
	if a >= 1.0: stamp({0: "feed", 3: "play"}.get(i, ""))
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
## Cheat codes, big or small letters. {"coins": n}, {"rare": true}, or {} for a code nobody knows. They work as often as you like.
const CHEATS := {"MEOWMONEY": 10000, "MOTHERLODE": 5000}
func cheat(code: String) -> Dictionary:
	code = code.strip_edges().to_upper()
	if code == "GETRARE":
		s.force_rare = true
		save_now()
		return {"rare": true}
	if not CHEATS.has(code): return {}
	add_coins(CHEATS[code])
	return {"coins": CHEATS[code]}
func redeem(code: String) -> int: return int(cheat(code).get("coins", 0))
## A brand-new game. Cats, rooms, coins and the diary go, on disk too. What belongs to the person stays: the settings,
## anything bought with real money, and a promised rare cat.
func reset() -> void:
	var keep := {"set": s.set.duplicate(true), "plus": bool(s.get("plus", false)), "packs": s.get("packs", {}).duplicate(), "force_rare": bool(s.get("force_rare", false)), "wx": s.wx.duplicate()}
	var seq := int(s.seq)
	var dir := folder.path_join("diary")
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		var ours := RegEx.create_from_string("^m\\d+_\\d+\\.jpg$")          # only pictures the diary itself made
		for f in DirAccess.get_files_at(dir): if ours.search(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))
	fresh()
	s.merge(keep, true)
	for p in s.packs: for it in pack_items(p): s.inv[it] = 1
	s.last_sim = now()
	s.seq = seq
	var old := _slot
	save_now()                         # the new game first, then the old one goes: at no moment is there nothing on disk
	if _slot != old and FileAccess.file_exists(_path(old)): DirAccess.remove_absolute(ProjectSettings.globalize_path(_path(old)))
	coins_changed.emit()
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
	note("bought", id)
	return true
func placed(id: String) -> int:
	var n := 0
	for r in all_rooms():
		for t in r.things: if t.id == id: n += 1
	return n
## The room on screen, and every room there is. Same shape: wall floor curtain lights things.
func here() -> Dictionary: return s.room if s.where == "room" else s.rooms[s.where]
func all_rooms() -> Array: return [s.room, s.rooms.den, s.rooms.nook]
## Something happened. Wishes, badges, trophies and photo prompts listen to this one signal.
## what: fed(food) watered bathed slept petted played_toy(toy) treat trick(name) bought(item) placed(item) dressed(item) visit(shop 0..2)
##       game(name, score) photo({cats, wear, asleep}) gacha(item) hatched(kind) comforted chirped
signal did(what, info)
func note(what: String, info: Variant = null) -> void:
	s.stats[what] = int(s.stats.get(what, 0)) + 1
	did.emit(what, info)
	touch()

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
func tint() -> Color: return Color(0.90, 0.92, 1.0) if weather() in [1, 2, 5] else Color.WHITE
func set_tint(c: Color) -> void: RenderingServer.global_shader_parameter_set("scene_tint", Vector3(c.r, c.g, c.b))
## The light of the hour: warm where the sun lands, cool in the shade. [sun, shade, rim]
const MOODS := {"morning": [Vector3(1.07, 1.00, 0.90), Vector3(0.58, 0.61, 0.78), Vector3(1.0, 0.92, 0.74), Vector3(0.42, 0.34, 0.16)], "afternoon": [Vector3(1.08, 0.99, 0.84), Vector3(0.60, 0.52, 0.72), Vector3(1.0, 0.86, 0.58), Vector3(0.50, 0.36, 0.10)],
	"sunset": [Vector3(1.12, 0.80, 0.64), Vector3(0.50, 0.37, 0.62), Vector3(1.0, 0.62, 0.44), Vector3(0.75, 0.30, 0.12)], "night": [Vector3(0.50, 0.54, 0.92), Vector3(0.23, 0.22, 0.44), Vector3(0.55, 0.62, 1.0), Vector3(0.55, 0.75, 1.10)]}
var noon := true
func hour_mood() -> Array:
	var k := daylight()
	var d: Array = MOODS.morning if minute() < 720 and day_force < 0 else MOODS.afternoon
	var o := []
	for i in 4: o.append((MOODS.night[i] as Vector3).lerp(d[i], k).lerp(MOODS.sunset[i], dusk() * 0.9))
	return o
func light_mood(m: Array) -> void:
	for i in 4: RenderingServer.global_shader_parameter_set(["toon_light", "toon_shade", "toon_rim", "toon_beam"][i], m[i])
func city() -> Array:
	for c in cities:
		if c[0] == s.set.city: return c
	return cities[0]
func fetch_weather() -> void:
	if test_mode or not weather_on or not s.has("set") or not s.set.weather or _http == null: return
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED: return
	_wx_try = now()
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
	var a := t.rfind("CAT-")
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


# --- who a cat becomes in its clothes
const STYLES := ["y2k", "goth_grunge", "skater", "cutesy"]
const STYLE_NAME := {"y2k": "Y2K Star", "goth_grunge": "Goth", "skater": "Skater", "cutesy": "Sweetheart", "cutesy+goth_grunge": "Pastel Goth", "goth_grunge+y2k": "Cyber Goth", "goth_grunge+skater": "Grunge Skater", "cutesy+y2k": "Bubblegum Star", "skater+y2k": "Street Star", "cutesy+skater": "Candy Skater"}
const STYLE_WAY := {"": {"face": "neutral", "tempo": 1.0, "sit": "sit", "hello": "wave"}, "y2k": {"face": "cool_sassy", "tempo": 1.12, "sit": "headbob", "hello": "wave"}, "goth_grunge": {"face": "cool_sassy", "tempo": 0.80, "sit": "watch", "hello": "slow"},
	"skater": {"face": "smug_mischief", "tempo": 0.94, "sit": "loaf", "hello": "headbob"}, "cutesy": {"face": "purr_bliss", "tempo": 1.06, "sit": "happy", "hello": "tippytap"}}
## {main, second, name, mix {style: 0..1}, face, tempo, sit, hello}. main is "" for a cat without a style of its own.
func persona(c: Dictionary) -> Dictionary:
	var n := {}
	var all := 0.0
	for sl in c.get("wear", {}):
		var th: String = Data.items.get(c.wear[sl], {}).get("theme", "")
		if th in STYLES:
			var w := 2.0 if sl == "body" else 1.0
			n[th] = n.get(th, 0.0) + w
			all += w
	var ks: Array = n.keys()
	ks.sort_custom(func(a, b): return n[a] > n[b] if n[a] != n[b] else a < b)
	var main: String = ks[0] if ks.size() else ""
	var second: String = ks[1] if ks.size() > 1 and n[ks[1]] / all >= 0.25 else ""
	for k in n: n[k] = n[k] / all
	var nm: String = STYLE_NAME.get(main, "")
	if second != "":
		var pair := [main, second]
		pair.sort()
		nm = STYLE_NAME["+".join(pair)]
	var o := {"main": main, "second": second, "name": nm, "mix": n}
	o.merge(STYLE_WAY[main])
	if second != "": o.tempo = lerpf(o.tempo, STYLE_WAY[second].tempo, 0.4)
	return o

## How a cat holds still for a camera, by the way it is dressed: pose and face.
func photo_pose(c: Dictionary) -> Array:
	return {"y2k": ["wave", "cool_sassy"], "goth_grunge": ["sit", "cool_sassy"], "skater": ["headbob", "smug_mischief"], "cutesy": ["happy", "starry_awe"]}.get(persona(c).main, ["happy", "purr_bliss"])

# --- friendship: ten levels, only ever up
const BOND := [0, 12, 30, 55, 90, 135, 190, 260, 345, 450]
const PERKS := ["", "Blinks slowly back at you", "Follows your finger", "Brings morning gifts", "Rolls over for you", "Kneads your lap", "Comes when you tap the floor", "Dances hello", "Brings better gifts", "Best friends forever"]
signal bond_up(c, level)
func bond_level(c: Dictionary) -> int:
	var l := 1
	for i in BOND.size(): if float(c.get("bond", 0)) >= BOND[i]: l = i + 1
	return l
func bond_part(c: Dictionary) -> float:
	var l := bond_level(c)
	return 1.0 if l >= 10 else (float(c.bond) - BOND[l - 1]) / (BOND[l] - BOND[l - 1])
func bond(c: Dictionary, n: float) -> void:
	if n <= 0: return
	var was := bond_level(c)
	c.bond = float(c.get("bond", 0)) + n
	if bond_level(c) > was:
		remember("love", "%s and you: friendship %d" % [c.name, bond_level(c)], c)
		bond_up.emit(c, bond_level(c))
	touch()
## Petting counts towards friendship a little every day, so nobody needs to rub a screen for hours.
func pet_bond(c: Dictionary, n: float) -> void:
	if int(c.get("pet_day", 0)) != today():
		c.pet_day = today()
		c.pet_got = 0.0
	n = minf(n, 8.0 - float(c.pet_got))
	if n > 0:
		c.pet_got = float(c.pet_got) + n
		bond(c, n)
## Every kind of cat has a favourite dinner, toy and petting spot. You find out by trying.
const FAVS := [["food_salmon", "toy_wand", "chin"], ["food_cake", "toy_mouse", "head"], ["food_kibble", "toy_ball", "back"], ["food_milk", "toy_yarn", "chin"], ["food_tuna", "toy_bat", "head"], ["food_sushi", "toy_laser", "back"], ["food_milk", "toy_cyber", "head"], ["food_tuna", "toy_tunnel", "chin"]]
func fav(c: Dictionary, what: String) -> String: return FAVS[int(c.kind)][["food", "toy", "spot"].find(what)]
## True the first time a favourite is found.
func discover(c: Dictionary, what: String, id: String) -> bool:
	if fav(c, what) != id or what in c.known: return false
	c.known.append(what)
	bond(c, 8)
	remember("star", "%s loves %s" % [c.name, Data.item_name(id).to_lower() if what != "spot" else {"chin": "chin scratches", "head": "head rubs", "back": "back strokes"}[id]], c)
	touch()
	return true

# --- three little stamps a day. Missing a day costs nothing and is never mentioned.
signal stamped(what, all_done)
const STAMPS := ["feed", "play", "cuddle"]
func stamps() -> Array:
	if int(s.stamps.day) != today():
		s.stamps.day = today()
		s.stamps.got = []
	return s.stamps.got
func stamp(what: String) -> void:
	if not (what in STAMPS) or what in stamps(): return
	s.stamps.got.append(what)
	var done: bool = s.stamps.got.size() >= STAMPS.size()
	add_coins(30 if done else 5)
	if done: s.stamps.full = int(s.stamps.get("full", 0)) + 1
	stamped.emit(what, done)

# --- the diary: small moments, some with a picture
const DIARY_MAX := 240
func remember(k: String, text: String, c := {}, pic: Image = null) -> void:
	if not s.has("diary"): return
	var e := {"t": now(), "k": k, "text": text, "cat": int(c.get("kind", -1)) if c else -1}
	if pic:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder.path_join("diary")))
		var n := "m%d_%d.jpg" % [now(), randi() % 1000]
		if pic.save_jpg(folder.path_join("diary").path_join(n), 0.88) == OK: e.pic = n
	s.diary.append(e)
	while s.diary.size() > DIARY_MAX:
		var plain: Array = s.diary.slice(0, -1).filter(func(m): return m.get("pic", "") == "")      # pictures go last
		forget(plain[0] if plain.size() else s.diary[0])
	touch()
func forget(e: Dictionary) -> void:
	if e.get("pic", "") != "": DirAccess.remove_absolute(memory_path(e))
	s.diary.erase(e)
	touch()
func memory_path(e: Dictionary) -> String: return folder.path_join("diary").path_join(String(e.pic).get_file())
