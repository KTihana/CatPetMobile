class_name Wishes
## Each day every cat wakes up with one or two small wishes. They come true by simply doing the thing.
## A wish: {cat, kind, id, done, shown}. Nothing is lost by missing one.
const COINS := 20
const BOND := 4.0
const GAMES := {"crashy": "Crashy Cats", "tower": "Icy Tower", "zoomies": "Zoomies", "duel": "Paw Duel"}
const SHOPS := ["Furniture", "Clothing"]
static func key(c: Dictionary) -> String: return "%d_%d" % [int(c.kind), int(c.born)]
## Every wish this player can really fulfil today: [[kind, id], ...]
static func possible(c: Dictionary) -> Array:
	var o := []
	for id in Data.by_cat.get("food", []):
		var it: Dictionary = Data.items[id]
		if id == "treat_fish" or id == "food_kibble": continue
		if State.have(id) > 0 or (not it.has("only") and int(it.price) <= int(State.s.coins)): o.append(["fed", id])
	if State.have("treat_fish") > 0 or int(State.s.coins) >= int(Data.items.treat_fish.price): o.append(["treat", "treat_fish"])
	for i in SHOPS.size(): o.append(["visit", str(i)])
	for g in GAMES: o.append(["game", g])
	o.append(["bathed", ""])
	for id in Data.by_cat.get("toy", []): if State.have(id) > 0: o.append(["played_toy", id])
	o.append(["photo", ""])
	if Tricks.learned(c).size(): o.append(["trick", ""])
	return o
static func _roll() -> void:
	var w: Dictionary = State.s.wishes
	var had := []
	if int(w.get("day", 0)) != State.today():
		had = w.list.map(func(x): return [x.cat, x.kind, x.id])
		w.day = State.today()
		w.list = []
		State.touch()
	for c in State.s.cats:
		var k := key(c)
		if w.list.any(func(x): return x.cat == k): continue
		var pool := possible(c)
		var other := pool.filter(func(q): return not [k, q[0], q[1]] in had)
		if other.size() > 2: pool = other
		var kinds := {}                                       # kinds first, so nine toys do not crowd out one bath
		for q in pool: kinds.get_or_add(q[0], []).append(q[1])
		var ks := kinds.keys()
		ks.shuffle()
		for i in mini(1 + randi() % 2, ks.size()): w.list.append({"cat": k, "kind": ks[i], "id": kinds[ks[i]].pick_random(), "done": false, "shown": false})
		State.touch()
## Today's wishes of one cat (the one you are with, if you do not say).
static func today(c := {}) -> Array:
	if not State.has_cat(): return []
	_roll()
	if c.is_empty(): c = State.cat()
	var k := key(c)
	return State.s.wishes.list.filter(func(w): return w.cat == k)
static func _same(w: Dictionary, what: String, info: Variant) -> bool:
	if w.kind != what: return false
	match what:
		"fed", "played_toy": return str(info) == w.id
		"visit": return (info is int or info is float) and int(info) == int(w.id)
		"game": return game_of(info) == w.id
	return true
## Whoever reports a game may say it as [name, score], {name, score} or just the name.
static func game_of(info: Variant) -> String:
	if info is Array and info.size(): return str(info[0])
	if info is Dictionary: return str(info.get("name", info.get("game", "")))
	return str(info)
static func score_of(info: Variant) -> int:
	if info is Array and info.size() > 1: return int(info[1])
	if info is Dictionary: return int(info.get("score", 0))
	return 0
## Something happened. Gives back the wishes that just came true; each pays once.
static func hear(what: String, info: Variant) -> Array:
	var o := []
	if not State.has_cat(): return o
	var k := key(State.cat())
	for w in State.s.wishes.list:
		if w.done or w.cat != k or not _same(w, what, info): continue
		w.done = true
		State.add_coins(COINS)
		State.bond(State.cat(), BOND)
		o.append(w)
	for w in o: State.note("wish", w.kind)
	return o
static func icon(w: Dictionary) -> String:
	match String(w.kind):
		"fed", "treat", "played_toy": return w.id
		"visit": return pick(["ic_furniture", "bed_donut"] if int(w.id) == 0 else ["ic_clothing", "ic_wear"])
		"game": return "card_" + String(w.id)
		"bathed": return "ic_bath"
		"photo": return "ic_photo"
	return pick(["ic_trick", "ic_star"])
static func pick(ids: Array) -> String:
	for i in ids: if UI.icon(i): return i
	return ids[-1]
static func text(w: Dictionary) -> String:
	match String(w.kind):
		"fed": return Data.item_name(w.id) + " for dinner"
		"treat": return "A fish cracker"
		"played_toy": return "Play with the " + Data.item_name(w.id).to_lower()
		"visit": return "Visit the %s shop" % SHOPS[int(w.id)]
		"game": return "A round of " + GAMES[w.id]
		"bathed": return "A warm bath"
		"photo": return "Pose for a photo"
	return "Show off a trick"
