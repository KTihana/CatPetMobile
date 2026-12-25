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
	ok(State.s.diary.size() <= 80 and State.s.diary[-1].text == "Memory 299", "the diary keeps the newest %d" % State.s.diary.size())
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
	print("LOGIC: %d failed" % bad)
	get_tree().quit(1 if bad else 0)
