class_name Gacha
## The capsule machine: coins only, odds in the open, and no way to be unlucky for ever.
const PRICE := 25
const NAMES := ["", "Common", "Special", "Rare"]
const ODDS := [0, 70, 24, 6]              # per cent
const PITY := 20                          # a rare one comes at the latest with this capsule
const BACK := [0, 8, 12, 20]              # coins back for one you have already
const NEW_LIKES := 3                      # things you do not have yet come up this many times as often
const FINE := {"st_rainbow": 3, "st_crown": 3, "st_planet": 3, "st_cat_nap": 2, "st_butterfly": 2, "st_ghost": 2, "st_mushroom": 2, "st_tape_star": 2}      # the rare stickers
static func rarity(id: String) -> int: return int(FINE.get(id, 1)) if id.begins_with("st_") else int(Data.items.get(id, {}).get("rarity", 1))
static func owned(id: String) -> bool: return id in State.s.stickers if id.begins_with("st_") else State.have(id) > 0
## Everything in the machine: things whose model is finished, and all stickers.
static func pool() -> Array:
	var o := []
	for id in Data.items: if Data.items[id].get("only", "") == "gacha" and not id in Data.pending: o.append(id)
	return o + Stickers.all()
static func collection() -> Array: return pool().map(func(id): return {"id": id, "rarity": rarity(id), "have": owned(id)})
static func odds() -> Array: return [1, 2, 3].map(func(r): return {"rarity": r, "name": NAMES[r], "chance": ODDS[r]})
## Capsules until a rare one is certain.
static func left() -> int: return clampi(PITY - int(State.s.gacha.get("dry", 0)), 1, PITY)
static func rules() -> String: return "New things are %d times as likely. You get a rare one within %d capsules. Doubles give coins back." % [NEW_LIKES, PITY]
## One capsule. {} when there are too few coins, else {id, rarity, new, back}. Pays, gives and remembers by itself.
static func pull() -> Dictionary:
	Stickers.owned()
	if int(State.s.coins) < PRICE: return {}
	var by := {1: [], 2: [], 3: []}
	for id in pool(): by[clampi(rarity(id), 1, 3)].append(id)
	if by[1].is_empty() and by[2].is_empty() and by[3].is_empty(): return {}
	var g: Dictionary = State.s.gacha
	State.add_coins(-PRICE)
	g.pulls = int(g.get("pulls", 0)) + 1
	var x := randi() % 100
	var r := 1 if x < ODDS[1] else 2 if x < ODDS[1] + ODDS[2] else 3
	if int(g.get("dry", 0)) >= PITY - 1: r = 3
	for q in [r, r - 1, r - 2, r + 1, r + 2]:
		if by.has(q) and by[q].size():
			r = q
			break
	g.dry = 0 if r == 3 else int(g.get("dry", 0)) + 1
	var bag := []
	for id in by[r]: for i in (1 if owned(id) else NEW_LIKES): bag.append(id)
	var id: String = bag.pick_random()
	var is_new := not owned(id)
	if not g.get("got") is Dictionary: g.got = {}
	g.got[id] = int(g.got.get(id, 0)) + 1
	if not is_new: State.add_coins(BACK[r])
	elif id.begins_with("st_"): Stickers.give(id)
	else: State.give(id)
	State.note("gacha", id)
	return {"id": id, "rarity": r, "new": is_new, "back": 0 if is_new else BACK[r]}
