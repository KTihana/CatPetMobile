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
	# purchases
	State.fresh()
	State.hatch(0)
	ok(State.max_cats() == 1, "free game: one cat")
	State.purchase("plus")
	ok(State.max_cats() == 3, "Plus: three cats")
	for t in Data.THEMES:
		State.purchase(t)
		ok(State.pack_items(t).size() >= 8 and State.pack_items(t).all(func(i): return State.have(i) > 0), "%s gives its %d things" % [Data.THEMES[t], State.pack_items(t).size()])
	State.load_game()
	ok(State.s.plus and State.s.packs.size() == 6, "purchases survive a restart")
	# postcards
	State.cat().wear = {"head": "crown", "back": "wings_bat"}
	State.cat().name = "Šapica <3"
	var code: String = State.postcard()
	var r: Dictionary = State.read_postcard("Look! " + code + " cute?")
	ok(r.get("name") == "Šapica <3" and r.wear.head == "crown" and r.kind == 0, "postcard there and back (%d letters)" % code.length())
	var fooled := 0
	for i in 4000:
		var b := code.to_utf8_buffer()
		for k in 1 + i % 3: b[4 + randi() % (b.size() - 4)] = [48, 65, 97, 45, 95, 122].pick_random()
		var t := b.get_string_from_utf8()
		if t != code and not State.read_postcard(t).is_empty(): fooled += 1
	ok(fooled == 0, "4,000 damaged postcards: %d accepted" % fooled)
	for v in [null, 5, [], [1, 2, 3, 4, 5, 6, 7], [1.0, 2.0, 99.0, -5.0, "x".repeat(900), ["crown", "crown", {}, [], null], 1e30, []], {"a": 1}]: State.clean_card(v)
	var odd: Dictionary = State.clean_card([1.0, 2.0, 99.0, -5.0, "\n\t", ["food_cake", "crown"], 5.0])
	ok(odd.kind == 7 and odd.wear.is_empty() and odd.name == "Cat", "strange postcard fields are cleaned")
	# weather reading
	State.read_weather({"current": {"temperature_2m": -3.4, "weather_code": 73}, "daily": {"sunrise": ["2026-12-21T07:36"], "sunset": ["2026-12-21T16:11"]}})
	ok(State.weather() == 3 and State.cold() and int(State.s.wx.rise) == 456, "weather reply understood: snow, cold, sunrise 7:36")
	# voice: does the pitch finder hear a sung note?
	var worst := 0.0
	for hz in [110.0, 165.0, 220.0, 330.0, 440.0, 620.0]:
		var x := PackedFloat32Array()
		for i in 512: x.append(sin(TAU * hz * i / 11025.0) + 0.4 * sin(TAU * hz * 2 * i / 11025.0) + randf_range(-0.05, 0.05))
		worst = maxf(worst, absf(Phone._find_pitch(x, 11025.0) / hz - 1))
	ok(worst < 0.05, "pitch finder within %.1f%% on six notes" % (worst * 100))
	# colour names
	var CV: Script = load("res://src/camview.gd")
	var cn := {"red": Color("c8282d"), "green": Color("3a8a45"), "blue": Color("2f62c4"), "yellow": Color("f2c928"), "orange": Color("f07f22"), "purple": Color("7b3fc0"), "white": Color("f4f4f0"), "pink": Color("ef7fb4")}
	var miss := []
	for k in cn: if CV.name_of(cn[k]) != k: miss.append([k, CV.name_of(cn[k])])
	ok(miss.is_empty(), "colour names right %s" % str(miss))
	# every item can be shown
	var lack := []
	for id in Data.items: if UI.icon(id) == null: lack.append(id)
	ok(lack.is_empty(), "every item has a picture %s" % str(lack))
	print("LOGIC: %d failed" % bad)
	get_tree().quit(1 if bad else 0)
