extends Node
## Rules of the things to come back for: wishes, tricks, trophies, capsules, photo ideas, badges.  --headless --test=v3_rules
var bad := 0
func ok(c: bool, t: String) -> void:
	print(("  ok   " if c else "  FAIL ") + t)
	if not c: bad += 1
func coins() -> int: return int(State.s.coins)
func _ready() -> void:
	seed(21)
	await get_tree().process_frame
	if Main.me.scr == null and load("res://src/v3/brain.gd").me == null: Main.me.add_child(load("res://src/v3/brain.gd").new())
	var broken := []
	for f in ResourceLoader.list_directory("res://src/v3"):
		if f.ends_with(".gd") and not (load("res://src/v3/" + f) as GDScript).can_instantiate(): broken.append(f)
	ok(broken.is_empty() and load("res://src/screens/camera.gd").can_instantiate() and load("res://src/screens/home.gd").can_instantiate(), "every script loads %s" % [broken])
	wishes()
	tricks()
	trophies()
	gacha()
	prompts()
	await badges()
	saving()
	seasons()
	print("V3 RULES: %d failed" % bad)
	get_tree().quit(1 if bad else 0)
func world(n := 1) -> Dictionary:
	State.time_shift = 0
	State.fresh()
	for i in n:
		var c: Dictionary = State.hatch(i)
		c.born = State.now() - 86400 * 20 - i
	State.s.active = 0
	return State.cat()
func event_for(w: Dictionary) -> Array:
	match String(w.kind):
		"visit": return ["visit", int(w.id)]
		"game": return ["game", [w.id, 50]]
		"photo": return ["photo", {"cats": 0}]
		"trick": return ["trick", "spin"]
		"treat", "bathed": return [w.kind, null]
	return [w.kind, w.id]

func wishes() -> void:
	world(3)
	var seen := {}
	var sizes := {}
	var wrong := []
	for d in 400:
		State.time_shift = 86400.0 * d
		State.s.coins = [0, 40, 500][d % 3]
		if d == 200: Tricks.book(State.cat()).spin = 3.0
		for c in State.s.cats:
			var l := Wishes.today(c)
			sizes[l.size()] = 1
			if l.size() == 2 and l[0].kind == l[1].kind: wrong.append("twice the same")
			for w in l:
				seen[w.kind] = seen.get(w.kind, 0) + 1
				if w.kind == "played_toy" and State.have(w.id) == 0: wrong.append("no toy " + w.id)
				if w.kind == "fed" and State.have(w.id) == 0 and (int(Data.items[w.id].price) > coins() or Data.items[w.id].has("only")): wrong.append("cannot buy " + w.id)
				if w.kind == "trick" and Tricks.learned(c).is_empty(): wrong.append("knows no trick")
				if Wishes.text(w) == "" or UI.icon(Wishes.icon(w)) == null: wrong.append("no picture %s %s" % [w.kind, w.id])
	ok(sizes.keys().all(func(k): return k in [1, 2]) and sizes.size() == 2, "one or two wishes a day for each cat")
	ok(wrong.is_empty(), "400 days, 3 cats: only wishes that can come true %s" % str(wrong.slice(0, 5)))
	ok(["fed", "treat", "visit", "game", "bathed", "played_toy", "photo", "trick"].all(func(k): return seen.has(k)), "every kind of wish comes up %s" % str(seen))
	State.time_shift = 0
	var c := world(2)
	State.s.coins = 100
	var a := Wishes.today()
	ok(Wishes.today() == a and Wishes.today(State.s.cats[1]) != a, "the same wishes all day, each cat has its own")
	var c0 := coins()
	var b0 := float(c.bond)
	State.note("bathed_wrong")
	State.note("visit", 7)
	State.note("game", ["nothing", 5])
	State.note("fed", "food_nothing")
	ok(coins() == c0 and a.all(func(w): return not w.done), "other things that happen fulfil nothing")
	for k in 3: for w in a: State.note.callv(event_for(w))
	ok(coins() == c0 + a.size() * Wishes.COINS and a.all(func(w): return w.done), "each wish pays %d coins once, however often it happens" % Wishes.COINS)
	ok(float(c.bond) >= b0 + a.size() * Wishes.BOND and Wishes.today(State.s.cats[1]).all(func(w): return not w.done), "friendship grows, the other cat's wishes stay open")
	State.time_shift = 86400 * 3
	c0 = coins()
	b0 = float(c.bond)
	var n := Wishes.today()
	ok(n.size() > 0 and n.all(func(w): return not w.done) and coins() == c0 and float(c.bond) == b0, "days away: fresh wishes, nothing lost")
	ok(Wishes.game_of(["tower", 3]) == "tower" and Wishes.game_of({"name": "tower", "score": 3}) == "tower" and Wishes.game_of("tower") == "tower", "a game may be reported three ways")

func tricks() -> void:
	var c := world()
	var order := []
	for t in Tricks.LIST:
		c.bond = float(State.BOND[int(t[2]) - 1]) - (0.5 if int(t[2]) > 1 else 0.0)
		if int(t[2]) > 1 and Tricks.open(c, t[0]): order.append("too early " + t[0])
		c.bond = float(State.BOND[int(t[2]) - 1])
		if not Tricks.open(c, t[0]): order.append("still shut " + t[0])
	ok(order.is_empty(), "tricks open with friendship 1, 2, 3, 5 and 7 %s" % str(order))
	c.bond = 0.0
	ok(not Tricks.practise(c, "playdead", true) and Tricks.part(c, "playdead") == 0.0, "a closed trick cannot be practised")
	ok(not Tricks.practise(c, "sitpretty", true) and not Tricks.practise(c, "sitpretty", true) and Tricks.practise(c, "sitpretty", true) and Tricks.knows(c, "sitpretty"), "three goes with a treat and it knows it")
	var b0 := float(c.bond)
	ok(not Tricks.practise(c, "sitpretty", true) and float(c.bond) == b0, "learning pays once")
	c.bond = 12.0
	var goes := 0
	while not Tricks.knows(c, "spin") and goes < 20:
		Tricks.practise(c, "spin", false)
		goes += 1
	ok(goes == 6, "without treats it takes %d" % goes)
	b0 = float(c.bond)
	for i in 200: Tricks.did(c, "spin")
	ok(float(c.bond) - b0 < 100.0 and c.pet_got <= 8.0, "showing off all day is worth no more than a day's petting")
	ok(Tricks.known_to_all() == 2, "two tricks known")

func trophies() -> void:
	world()
	for g in Trophies.MARKS:
		var m: Array = Trophies.MARKS[g]
		var ids := Trophies.ids(g)
		ok(m[0] < m[1] and Data.items.has(ids[0]) and Data.items.has(ids[1]), "%s: cup at %d, medal at %d" % [g, m[0], m[1]])
		ok(Trophies.check(g, m[0] - 1) == [] and Trophies.check(g, m[0]) == [ids[0]] and Trophies.check(g, m[0]) == [] and State.have(ids[0]) == 1, "  the cup comes once")
		ok(Trophies.check(g, m[1]) == [ids[1]] and Trophies.check(g, 999999) == [] and State.have(ids[1]) == 1 and Trophies.goal(g) == "", "  then the medal, once")
	world()
	ok(Trophies.check("tower", 99999) == ["trophy_tower", "medal_tower"] and Trophies.check("nothing", 99) == [], "a great first round wins both")

func gacha() -> void:
	world()
	State.s.coins = Gacha.PRICE - 1
	ok(Gacha.pull() == {} and coins() == Gacha.PRICE - 1 and int(State.s.gacha.pulls) == 0, "too few coins: nothing happens")
	ok(Gacha.odds().reduce(func(a, o): return a + o.chance, 0) == 100, "the odds add up to 100")
	var pool := Gacha.pool()
	print("       in the machine now: %d things" % pool.size())
	if pool.is_empty(): return ok(false, "the machine is empty")
	ok(pool.all(func(i): return i.begins_with("st_") or (Data.items[i].only == "gacha" and int(Data.items[i].price) == 0)), "only capsule things in the machine")
	ok(Data.items.values().filter(func(i): return i.get("only", "") == "gacha").all(func(i): return int(i.get("rarity", 0)) in [1, 2, 3]), "each has a rarity")
	var real := Data.pending.duplicate()                       # the odds are for the finished game: every model there
	Data.pending = Data.pending.filter(func(i): return Data.items[i].get("only", "") != "gacha")
	var n := {1: 0, 2: 0, 3: 0}
	var dry := 0
	var worst := 0
	var money := 0
	var early := {}
	var N := 30000
	for k in N:
		State.s.coins = 1000
		var had := Gacha.collection().filter(func(q): return q.have).size() if k < 400 else -1
		var r := Gacha.pull()
		n[r.rarity] += 1
		dry = 0 if r.rarity == 3 else dry + 1
		worst = maxi(worst, dry)
		if coins() != 1000 - Gacha.PRICE + int(r.back) or (r.new and r.back != 0): money += 1
		if k < 400 and Gacha.collection().filter(func(q): return q.have).size() != had + int(r.new): early[r.id] = 1
	ok(worst == Gacha.PITY - 1, "a rare one at the latest with capsule %d (longest wait %d)" % [Gacha.PITY, worst + 1])
	var p3: float = n[3] * 100.0 / N
	ok(absf(n[2] * 100.0 / N - 24) < 1.5 and p3 >= Gacha.ODDS[3] and p3 < 11, "in %d capsules: %.1f%% common, %.1f%% special, %.1f%% rare (rare is helped by the sure one)" % [N, n[1] * 100.0 / N, n[2] * 100.0 / N, p3])
	ok(money == 0 and early.is_empty() and Gacha.BACK.max() < Gacha.PRICE, "price and coins back are always right, doubles never pay more than they cost")
	ok(Gacha.collection().all(func(q): return q.have), "everything can be found")
	ok(Data.items.keys().filter(func(i): return Data.items[i].get("only", "") == "gacha").all(func(i): return State.have(i) == 1), "doubles do not pile up")
	var tot := 0
	for t in 40:
		world()
		State.s.coins = 999999
		while Gacha.collection().any(func(q): return not q.have): Gacha.pull()
		tot += int(State.s.gacha.pulls)
	print("       the whole collection takes about %d capsules" % (tot / 40))
	Data.pending = real

func prompts() -> void:
	var c := world(2)
	c.wear = {}
	ok("two" in Prompts.possible() and not "three" in Prompts.possible() and not "goth_grunge" in Prompts.possible(), "only photo ideas you can do")
	for id in ["horns", "shades_oval", "cardi_goth"]: State.give(id)
	ok(["goth_grunge", "hat", "face", "full"].all(func(k): return k in Prompts.possible()), "new clothes bring new ideas")
	var g := {"kind": 0, "wear": {"head": "horns", "face": "shades_oval", "body": "cardi_goth"}}
	var i := Prompts.look([[g, false]])
	ok(Prompts.fits("goth_grunge", i) and Prompts.fits("hat", i) and Prompts.fits("face", i) and Prompts.fits("full", i) and not Prompts.fits("bare", i) and not Prompts.fits("nap", i) and not Prompts.fits("two", i) and not Prompts.fits("y2k", i), "it sees a goth cat in hat and glasses, awake and alone")
	i = Prompts.look([[{"kind": 1, "wear": {}}, true], [g, false]])
	ok(Prompts.fits("nap", i) and Prompts.fits("two", i) and Prompts.fits("bare", i) and not Prompts.fits("three", i), "it sees two cats, one of them asleep")
	State.s.prompts = {"day": State.today(), "list": [{"id": "nap", "done": false}, {"id": "two", "done": false}]}
	var c0 := coins()
	State.note("photo", Prompts.look([]))
	State.note("photo", Prompts.look([[g, false]]))
	ok(coins() == c0, "an empty or wrong picture pays nothing")
	State.s.wishes = {"day": State.today(), "list": []}
	for k in 3: State.note("photo", Prompts.look([[{"kind": 1, "wear": {}}, true], [g, false]]))
	ok(coins() == c0 + 2 * Prompts.COINS and State.s.stats.prompt == 2, "both ideas answered: %d coins each, once" % Prompts.COINS)
	State.time_shift = 86400
	var l := Prompts.today()
	ok(l.size() == 2 and l[0].id != l[1].id and l.all(func(p): return not p.done), "two fresh ideas the next day")
	ok(Prompts.ALL.keys().all(func(k): return UI.icon(Prompts.ICON[k]) != null), "each idea has a picture")

func badges() -> void:
	var c := world()
	State.s.wishes = {"day": State.today(), "list": []}
	ok(Badges.check().is_empty() and Badges.list().size() == Badges.LIST.size(), "a new player has no badge yet")
	var c0 := coins()
	for k in ["rx7", "r34", "miata", "f40"]: State.give("car_" + k)
	ok(Badges.count("cars") == 4 and Badges.check().is_empty(), "four cars are not five")
	State.give("card_959")
	ok(Badges.check() == ["cars"] and State.have("plaque_cars") == 1 and Badges.check().is_empty() and State.have("plaque_cars") == 1, "five cars, open or packed: the plaque, once")
	State.bond(c, 500)
	await get_tree().process_frame
	await get_tree().process_frame
	ok(Badges.has("bff") and State.have("buddy_star") == 1, "friendship 10 brings the companion star by itself")
	Trophies.check("tower", 99999)
	await get_tree().process_frame
	await get_tree().process_frame
	ok(Badges.has("tower") and coins() == c0 + 80, "the medal brings Icy Tower Pro and its coins")
	for t in Tricks.LIST: Tricks.book(c)[t[0]] = 3.0
	for id in Data.items: if Data.items[id].cat in Data.SLOTS: State.s.inv[id] = 1
	for i in 25: State.s.room.things.append({"id": "bed_basket", "x": 0, "z": 0, "r": 0.0})
	for i in 25: State.s.gacha.got["t%d" % i] = 1
	for k in ["wish", "prompt", "comforted", "chirped"]: State.s.stats[k] = 50
	for g in Trophies.MARKS: Trophies.check(g, 999999)
	Badges.check()
	ok(Badges.LIST.all(func(b): return Badges.has(b[0])), "every badge can be earned")
	ok(State.s.badges.size() == Badges.LIST.size() and State.s.badge_new.size() == Badges.LIST.size(), "and none twice")
	for b in Badges.LIST: if b[5].has("item") and not Data.items.has(b[5].item): ok(false, "reward missing " + b[5].item)

func saving() -> void:
	var c := world(2)
	State.s.coins = 500
	var w := Wishes.today()
	State.note.callv(event_for(w[0]))
	Tricks.practise(c, "sitpretty", true)
	for i in 7: Gacha.pull()
	Trophies.check("tower", 600)
	Prompts.today()
	Badges.check()
	var before := JSON.stringify([State.s.wishes, State.s.tricks, State.s.gacha, State.s.trophies, State.s.prompts, State.s.badges, State.s.stickers, State.s.stats])
	State.save_now()
	ok(State.load_game() and JSON.parse_string(JSON.stringify([State.s.wishes, State.s.tricks, State.s.gacha, State.s.trophies, State.s.prompts, State.s.badges, State.s.stickers, State.s.stats])) == JSON.parse_string(before), "all of it is saved and comes back the same")
	var c0 := coins()
	w = Wishes.today()
	State.note.callv(event_for(w[0]))
	ok(w[0].done and coins() == c0 and Trophies.check("tower", 600) == [], "nothing pays again after loading")
	ok(Tricks.part(State.cat(), "sitpretty") > 0.3, "the trick is still half learned")
	var dry := int(State.s.gacha.dry)
	State.save_now()
	State.load_game()
	ok(int(State.s.gacha.dry) == dry, "the wait for a rare one is kept")
	State.s = {"ver": 2, "seq": 9, "coins": 40, "cats": [{"kind": 1, "name": "Old", "born": State.now() - 864000, "grown": 1, "need": [50, 50, 50, 50, 50, 50], "pers": [50, 50, 50, 50, 50], "wear": {}}], "active": 0, "inv": {"toy_wand": 1}, "last": State.now(), "bowl": "bowl_pink", "toy": "toy_wand", "food": "food_kibble"}
	State.save_now()
	ok(State.load_game() and Wishes.today().size() > 0 and Prompts.today().size() == 2 and Badges.list().size() > 0 and Tricks.learned(State.cat()).is_empty() and State.s.trophies.is_empty(), "a version 2 save gets it all, empty")

## Rain things: every wet day, and one day in four for people without real weather.
func seasons() -> void:
	var Shop = load("res://src/screens/shop.gd")
	world()
	State.wx_force = 2
	var wet: bool = Shop.on_sale("raincoat")
	State.wx_force = 0
	var dry: bool = Shop.on_sale("raincoat")
	State.wx_force = 6
	var n := 0
	for d in 40:
		State.time_shift = d * 86400
		n += int(Shop.on_sale("raincoat"))
	State.time_shift = 0
	State.wx_force = -1
	ok(wet and not dry and n == 10, "rain things: in rain, not in sunshine, and 10 days in 40 without real weather (%d)" % n)
