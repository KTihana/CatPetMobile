extends Node
## Rules without pictures. --headless --test=logic
var bad := 0
func ok(c: bool, t: String) -> void:
	print(("  ok   " if c else "  FAIL ") + t)
	if not c: bad += 1
func _ready() -> void:
	seed(7)
	# hatching: rare cats 1 in 20
	var n := {}
	for i in 200000:
		var k: int = State.hatch_kind(i % 5)
		n[k] = n.get(k, 0) + 1
	var rare: int = n.get(5, 0) + n.get(6, 0) + n.get(7, 0)
	ok(absf(rare / 200000.0 - 0.05) < 0.003, "rare cats %.2f%% (want 5%%), all 8 kinds seen: %d" % [rare / 2000.0, n.size()])
	# every quiz answer can lead to every common cat
	var H: Script = load("res://src/screens/hatch.gd")
	var seen := {}
	for q in H.QZ: for v in q[2]: seen[v] = true
	ok(seen.size() == 5, "quiz can reach all 5 common cats")
	# saving
	State.fresh()
	State.hatch(6)
	State.s.coins = 777
	State.save_now()
	State.s.coins = 888
	State.save_now()
	ok(State.load_game() and int(State.s.coins) == 888, "save and load")
	var p: String = State._path(State._slot)
	var whole := FileAccess.get_file_as_string(p)
	var lost := 0
	for i in 60:                     # power cut at 60 different points of a write
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(whole.left(int(whole.length() * i / 60.0)))
		f.close()
		if not State.load_game() or not (int(State.s.coins) in [777, 888]) or State.s.cats.size() != 1: lost += 1
	ok(lost == 0, "power cut during a save: %d of 60 lost the cat" % lost)
	for k in 2:
		var f := FileAccess.open(State._path(k), FileAccess.WRITE)
		f.store_string("rubbish")
		f.close()
	ok(not State.load_game(), "two ruined files start fresh instead of crashing")
	# 60 days: an owner who looks in twice a day keeps a happy cat; an absent one never loses it
	State.fresh()
	var c: Dictionary = State.hatch(0)
	var grumpy := 0
	for d in 60:
		for h in 24:
			State.time_shift += 3600
			State.sim(3600)
			if h in [8, 19]:
				for i in 6: State.care(i, 60, c)
				if c.grump: State.treat(c)
		if c.grump: grumpy += 1
	ok(grumpy == 0 and State.stage_of(c) == 2, "60 days with two visits a day: grumpy on %d, fully grown" % grumpy)
	for h in 24 * 30: State.sim(3600)
	ok(c.grump and State.s.cats.size() == 1, "30 days ignored: grumpy, still here")
	State.treat(c)
	ok(not c.grump, "one cracker forgives everything")
	ok(c.pers.all(func(v): return v >= 0 and v <= 100), "personality stays in range")
	State.time_shift = 0
	# coins
	State.s.day = -1
	State.s.coins = 0
	var light := 0
	for i in 5: light += State.earn(9)
	State.s.day = -1
	State.s.coins = 0
	var heavy := 0
	for i in 60: heavy += State.earn(9)
	ok(light == 45 and heavy > 100 and heavy < 170, "a light day earns %d, a marathon %d (plus 25 hello and study)" % [light, heavy])
	var total := 0
	for id in Data.items: total += int(Data.items[id].price) if not (Data.items[id].cat in ["food", "fish"]) else 0
	print("       everything costs %d coins, about %d light days" % [total, total / 70])
	# a save from before the overhaul
	State.fresh()
	State.hatch(0)
	State.s.coins = 100
	State.s.inv.merge({"shellpack": 1, "pl_cactus": 2, "crown": 1, "never_was": 3})
	State.cat().wear = {"head": "crown", "back": "shellpack"}
	State.s.toy = "toy_ufo"
	State.s.room.floor = "floor_space"
	State.s.room.things.append({"id": "cauldron", "x": 0, "z": 0, "r": 0})
	State.s.set.mic = true
	State.s.ver = 1
	State.save_now()
	ok(State.load_game() and int(State.s.coins) == 100 + 220 + 70, "old save: removed things paid back (%d coins)" % int(State.s.coins))
	ok(State.cat().wear == {"head": "crown"} and State.s.toy == "toy_wand" and State.s.room.floor == "floor_wood" and State.s.room.things.size() == 1 and State.have("crown") == 1, "old save: kept things stay, nothing points at removed ones")
	State.save_now()
	ok(State.load_game() and int(State.s.coins) == 390, "paid back only once")
	ok(State.max_cats() == 3, "room for three cats")
	var c0 := int(State.s.coins)
	ok(State.redeem(" meowMoney ") == 10000 and State.redeem("MEOWMONEY") == 10000 and State.redeem("meow") == 0 and int(State.s.coins) == c0 + 20000, "MEOWMONEY gives 10,000 every time, other codes nothing")
	# a version 2 save knows nothing of friendship, stamps or the diary
	State.fresh()
	State.hatch(1)
	State.cat().born = State.now() - 86400 * 10
	State.cat().name = "Old Friend"
	for k in ["bond", "known", "seen_grown", "pet_day", "pet_got"]: State.cat().erase(k)
	for k in ["stamps", "diary", "tip"]: State.s.erase(k)
	State.s.ver = 2
	State.save_now()
	ok(State.load_game() and State.cat().name == "Old Friend" and is_equal_approx(State.cat().bond, 60.0) and State.bond_level(State.cat()) == 4 and State.s.diary is Array and State.stamps().is_empty() and State.s.has("tip"), "version 2 save: ten days together already count as friendship %d" % State.bond_level(State.cat()))
	State.save_now()
	ok(State.load_game() and is_equal_approx(State.cat().bond, 60.0), "and count only once")
	# friendship only grows
	State.fresh()
	var f0: Dictionary = State.hatch(0)
	var lv := [State.bond_level(f0)]
	var fell := 0
	var hear := func(_c: Dictionary, l: int) -> void: lv.append(l)
	State.bond_up.connect(hear)
	for i in 900:
		var was := float(f0.bond)
		State.care(i % 6, [30.0, -30.0][i % 2], f0)
		State.bond(f0, 1.0)
		if f0.bond < was: fell += 1
	State.bond_up.disconnect(hear)
	ok(lv == range(1, 11) and fell == 0 and State.bond_part(f0) == 1.0, "friendship climbs 1 to 10, each level told once, never falls")
	var b0 := float(f0.bond)
	for i in 100: State.pet_bond(f0, 1.0)
	ok(is_equal_approx(f0.bond, b0 + 8.0), "petting counts up to 8 a day")
	ok(not State.discover(f0, "food", "food_nothing") and State.discover(f0, "food", State.fav(f0, "food")) and not State.discover(f0, "food", State.fav(f0, "food")), "a favourite is found once")
	var nofav := []
	for k in 8:
		if not Data.items.has(State.FAVS[k][0]) or not Data.items.has(State.FAVS[k][1]): nofav.append(k)
	ok(nofav.is_empty(), "all 8 cats have favourites that exist %s" % str(nofav))
	# the card of the day
	State.s.stamps = {"day": 0, "got": [], "full": 0}
	var k0 := int(State.s.coins)
	for i in 3: for w in ["feed", "play", "cuddle", "nonsense"]: State.stamp(w)
	ok(int(State.s.coins) == k0 + 40 and State.s.stamps.full == 1, "three stamps pay 5, 5 and 30, once a day")
	State.time_shift += 86400 * 5
	ok(State.stamps().is_empty() and int(State.s.coins) == k0 + 40, "five days away: a fresh card, nothing lost")
	State.time_shift = 0
	for i in 300: State.remember("star", "Memory %d" % i)
	ok(State.s.diary.size() == State.DIARY_MAX and State.s.diary[-1].text == "Memory 299", "the diary keeps the newest %d" % State.s.diary.size())
	var kept: Array = State.s.diary.duplicate()
	for m in State.s.diary: m.pic = "none.jpg"
	State.s.diary[5].erase("pic")
	State.remember("star", "New note")
	ok(State.s.diary.size() == State.DIARY_MAX and State.s.diary[0] == kept[0] and State.s.diary[-1].text == "New note", "notes make room before pictures do")
	State.remember("star", "Another")
	ok(State.s.diary[-1].text == "Another" and State.s.diary[0] == kept[0], "a full diary still takes a new note")
	State.s.diary = kept
	# clothes make the cat
	var by := {}
	for id in Data.items:
		var it: Dictionary = Data.items[id]
		if it.get("theme", "") in State.STYLES and it.cat in Data.SLOTS: by.get_or_add(it.theme, {}).get_or_add(it.cat, id)
	var names := []
	var dull := []
	for th in State.STYLES:
		var wr: Dictionary = by.get(th, {})
		var pe: Dictionary = State.persona({"wear": wr, "kind": 0})
		if pe.main != th: dull.append(th)
		names.append(pe.name)
	ok(dull.is_empty() and State.persona({"wear": {}, "kind": 0}).main == "", "each style gives its own manner: %s %s" % [names, dull])
	var mixed := {}
	for a in State.STYLES: for b in State.STYLES:
		if a == b: continue
		var wr := {}
		var sl: Array = by.get(a, {}).keys()
		for i in sl.size(): wr[sl[i]] = by[a][sl[i]] if i % 2 == 0 or not by.get(b, {}).has(sl[i]) else by[b][sl[i]]
		var pe: Dictionary = State.persona({"wear": wr, "kind": 0})
		if pe.second != "": mixed[pe.name] = 1
	ok(mixed.size() >= 3, "mixed outfits blend: %s" % str(mixed.keys()))
	# postcards
	State.cat().wear = {"head": "crown", "back": "wings_bat"}
	State.cat().name = "Šapica <3"
	var code: String = State.postcard()
	var r: Dictionary = State.read_postcard("Look! " + code + " cute?")
	ok(r.get("name") == "Šapica <3" and r.wear.head == "crown" and r.kind == 0, "postcard there and back (%d letters)" % code.length())
	var fooled := 0
	var same := r.duplicate(true)
	same.erase("born")
	for i in 4000:
		var b := code.to_utf8_buffer()
		for k in 1 + i % 3: b[4 + randi() % (b.size() - 4)] = [48, 65, 97, 45, 95, 122].pick_random()
		var t := b.get_string_from_utf8()
		var got: Dictionary = State.read_postcard(t) if t != code else {}
		got.erase("born")
		if not got.is_empty() and got != same: fooled += 1        # the last letter has spare bits: same card, no harm
	ok(fooled == 0, "4,000 damaged postcards: %d accepted" % fooled)
	for v in [null, 5, [], [1, 2, 3, 4, 5, 6, 7], [1.0, 2.0, 99.0, -5.0, "x".repeat(900), ["crown", "crown", {}, [], null], 1e30, []], {"a": 1}]: State.clean_card(v)
	var odd: Dictionary = State.clean_card([1.0, 2.0, 99.0, -5.0, "\n\t", ["food_cake", "crown"], 5.0])
	ok(odd.kind == 7 and odd.wear.is_empty() and odd.name == "Cat", "strange postcard fields are cleaned")
	# weather reading
	State.read_weather({"current": {"temperature_2m": -3.4, "weather_code": 73}, "daily": {"sunrise": ["2026-12-21T07:36"], "sunset": ["2026-12-21T16:11"]}})
	ok(State.weather() == 3 and State.cold() and int(State.s.wx.rise) == 456, "weather reply understood: snow, cold, sunrise 7:36")
	# every item can be shown
	var lack := []
	for id in Data.items: if UI.icon(id) == null: lack.append(id)
	ok(lack.is_empty(), "every item has a picture %s" % str(lack))
	v3()
	print("LOGIC: %d failed" % bad)
	get_tree().quit(1 if bad else 0)

# --- version 3 of the game: cheats, a fresh start, old saves, more rooms, special things
func v3() -> void:
	# cheat codes
	State.fresh()
	State.hatch(0)
	var c0 := int(State.s.coins)
	var each := ["motherlode", " MotherLode ", "MOTHERLODE"].map(func(k): return int(State.cheat(k).get("coins", 0)))
	ok(each == [5000, 5000, 5000] and int(State.s.coins) == c0 + 15000, "motherlode gives 5,000 every time, in any letters")
	ok(State.cheat("").is_empty() and State.cheat("mother lode").is_empty() and not State.s.force_rare and int(State.s.coins) == c0 + 15000, "unknown codes do nothing")
	ok(State.cheat(" GetRare").has("rare") and State.s.force_rare, "getrare arms the promise")
	ok(State.load_game() and State.s.force_rare, "the promise is saved at once")
	var kinds := {}
	for i in 600: kinds[State.hatch_kind(i % 5)] = 1
	var ks := kinds.keys()
	ks.sort()
	ok(ks == [5, 6, 7], "with it only luna, cosmo and commet come: %s" % str(ks))
	State.hatch(2)
	ok(State.s.force_rare, "a common cat hatched some other way does not use it up")
	State.hatch(State.hatch_kind(1))
	ok(int(State.cat().kind) >= 5 and not State.s.force_rare, "the rare cat came and the promise is used up")
	var common := 0
	for i in 400: if State.hatch_kind(1) == 1: common += 1
	ok(common > 340, "after that it is luck again")
	# starting over
	State.fresh()
	State.hatch(3)
	State.s.coins = 4321
	State.s.rooms.den.open = true
	State.s.where = "den"
	State.s.set.music = 0.15
	State.s.set.quiet = true
	State.s.set.haptics = false
	State.s.packs["y2k"] = true
	State.cheat("getrare")
	var im := Image.create(8, 8, false, Image.FORMAT_RGB8)
	State.remember("photo", "One", State.cat(), im)
	State.remember("photo", "Two", State.cat(), im)
	var dir: String = State.folder.path_join("diary")
	var mine := FileAccess.open(dir.path_join("holiday.jpg"), FileAccess.WRITE)      # a file the diary did not make
	mine.store_string("keep me")
	mine.close()
	var next_door := FileAccess.open(State.folder.path_join("other.txt"), FileAccess.WRITE)
	next_door.store_string("keep me")
	next_door.close()
	State.save_now()
	State.save_now()
	var id0 := int(State.s.id)
	State.reset()
	var left: Array = Array(DirAccess.get_files_at(dir))
	ok(not State.has_cat() and State.s.diary.is_empty() and int(State.s.coins) == 40 and not State.s.rooms.den.open and State.s.where == "room" and int(State.s.id) != id0, "start over: no cats, no rooms, 40 coins, an empty diary")
	ok(left == ["holiday.jpg"] and FileAccess.file_exists(State.folder.path_join("other.txt")), "the diary's pictures are gone, nothing else was touched: %s" % str(left))
	ok(is_equal_approx(State.s.set.music, 0.15) and State.s.set.quiet and not State.s.set.haptics, "sound and comfort settings stay")
	ok(State.s.packs.has("y2k") and State.pack_items("y2k").all(func(i): return State.have(i) > 0), "what was bought with money stays")
	ok(State.s.force_rare and State.hatch_kind(0) >= 5, "getrare works across a fresh start")
	var files := 0
	for k in 2: if FileAccess.file_exists(State._path(k)): files += 1
	ok(files == 1 and State.load_game() and not State.has_cat() and State.s.force_rare, "both old save files are gone; only the new game is there")
	DirAccess.remove_absolute(dir.path_join("holiday.jpg"))
	DirAccess.remove_absolute(State.folder.path_join("other.txt"))
	# a save written by the version 2 game itself (its own save_now, commit 53c157f)
	for k in 2: if FileAccess.file_exists(State._path(k)): DirAccess.remove_absolute(State._path(k))
	var f := FileAccess.open(State._path(0), FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string("res://tests/v2_save.txt"))
	f.close()
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/v2_save.txt").get_slice("\n", 1))
	ok(not raw.has("rooms") and not raw.has("stats") and State.load_game(), "a real version 2 save loads (it says version %d)" % int(raw.ver))
	var a: Dictionary = State.s.cats[0]
	ok(State.s.cats.size() == 2 and a.name == "Stardust" and a.wear.get("head") == "crown" and a.wear.get("back") == "wings_bat" and is_equal_approx(float(a.bond), float(raw.cats[0].bond)), "both cats, clothes and friendship are there")
	ok(int(State.s.coins) == int(raw.coins) and State.have("food_salmon") == 4 and State.s.room.things.size() == raw.room.things.size() and int(State.s.best.zoomies) == 4200 and is_equal_approx(State.s.set.music, 0.25), "coins, things, furniture, records and settings too")
	var lack: Array = State.new_fields().keys().filter(func(k): return not State.s.has(k))
	ok(lack.is_empty() and State.s.where == "room" and not State.s.rooms.den.open and not State.s.rooms.nook.open and State.s.cats.all(func(q): return q.at == "room") and int(State.s.ver) == State.VER, "and it has everything new %s" % str(lack))
	State.save_now()
	ok(State.load_game() and State.s.cats.size() == 2 and int(State.s.coins) == int(raw.coins), "saved and loaded again as version %d" % int(State.s.ver))
	# rooms
	ok(is_same(State.here(), State.s.room) and State.all_rooms().size() == 3, "home is the first room")
	State.s.rooms.den.open = true
	State.s.where = "den"
	State.s.rooms.den.things.append({"id": "bed_basket", "x": 0.0, "z": 0.0, "r": 0.0})
	State.save_now()
	ok(State.load_game() and State.s.where == "den" and is_same(State.here(), State.s.rooms.den) and State.here().things.size() == 1, "an open room is remembered with its furniture")
	ok(State.placed("bed_basket") == raw.room.things.size() + 1, "things standing in any room count")
	State.s.rooms.den.open = false
	State.s.rooms.nook.things = ["rubbish", {"id": "never_was"}]
	State.s.rooms.nook.wall = "never_was"
	State.save_now()
	ok(State.load_game() and State.s.where == "room" and State.s.rooms.nook.things.is_empty() and Data.items.has(State.s.rooms.nook.wall), "a closed or damaged room never traps anybody")
	# notes
	var heard := []
	var ear := func(w: String, i: Variant) -> void: heard.append([w, i])
	State.did.connect(ear)
	State.note("fed", "food_kibble")
	State.note("fed", "food_ramen")
	State.did.disconnect(ear)
	ok(int(State.s.stats.fed) == 2 and heard == [["fed", "food_kibble"], ["fed", "food_ramen"]], "note() counts and tells whoever listens")
	# presents
	var home: Script = load("res://src/screens/home.gd")
	var special: Array = Data.items.keys().filter(func(i): return Data.items[i].get("only", "") != "")
	var wrong := {}
	for better in [false, true]:
		for i in 6000:
			if i % 200 == 0: State.s.inv = {}
			var g: Array = home.roll_gift(better)
			if g[2] in special: wrong[g[2]] = 1
	ok(wrong.is_empty() and special.size() > 0, "12,000 presents, none with one of the %d special things %s" % [special.size(), str(wrong.keys())])
	for i in ["food_cocoa", "food_ramen"]: ok(Data.items[i].get("only", "") == "rain" and Data.items[i].cat == "food" and int(Data.items[i].price) > 0, "%s is sold on rainy days" % Data.item_name(i))
	# a star cat's words
	var W: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/words.json"))
	var need := ["\u2c13\u2c0b\u2c01\u2c00", "\u2c0f\u2c00\u2c1d\u2c0d\u2c00", "\u2c10\u2c05\u2c01\u2c11", "\u2c14\u2c02\u2c05\u2c0f\u2c0b\u2c13"]
	var gl: Array = W.map(func(w): return w[2])
	ok(need.all(func(w): return w in gl) and range(W.size()).all(func(i): return UI.icon("word_%d" % i) != null) and Bubble.word("hvala") >= 0 and Bubble.word("hello") == -1, "%d Glagolitic words, each with its picture, riba, macka, nebo and svemir among them" % W.size())
