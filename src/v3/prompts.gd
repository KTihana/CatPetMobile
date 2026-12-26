class_name Prompts
## Two photo ideas a day. The camera really looks: what the cats wear, whether they sleep, how many are in the picture.
const COINS := 25
const ALL := {
	"y2k": "Snap your cat in a Y2K outfit!", "goth_grunge": "Snap your cat all in goth!", "skater": "Snap your cat as a skater!", "cutesy": "Snap your cat dressed cute!",
	"nap": "Snap your cat napping!", "two": "Snap two cats together!", "three": "Get all three cats in one picture!", "hat": "Snap your cat in a hat!", "face": "Snap your cat in glasses!",
	"full": "Three things on one cat. Snap it!", "bare": "Just fur: snap your cat undressed!"}
const ICON := {"y2k": "shades", "goth_grunge": "horns", "skater": "cap", "cutesy": "bow_head", "nap": "ic_sleep", "two": "ic_friends", "three": "ic_friends", "hat": "beret", "face": "glasses", "full": "ic_wear", "bare": "ic_paw"}
static func possible() -> Array:
	var o := ["nap", "bare"]
	var slots := {}
	for id in State.s.inv:
		var it: Dictionary = Data.items.get(id, {})
		if State.have(id) <= 0 or not (it.get("cat", "") in Data.SLOTS): continue
		slots[it.cat] = 1
		if it.theme in State.STYLES and not it.theme in o: o.append(it.theme)
	if slots.has("head"): o.append("hat")
	if slots.has("face"): o.append("face")
	if slots.size() >= 3: o.append("full")
	if State.s.cats.size() >= 2: o.append("two")
	if State.s.cats.size() >= 3: o.append("three")
	return o
static func today() -> Array:
	if not State.has_cat(): return []
	var p: Dictionary = State.s.prompts
	if int(p.get("day", 0)) != State.today():
		var had: Array = p.list.map(func(x): return x.id)
		var pool := possible()
		pool.shuffle()
		pool.sort_custom(func(a, b): return int(a in had) < int(b in had))
		p.day = State.today()
		p.list = pool.slice(0, 2).map(func(i): return {"id": i, "done": false})
		State.touch()
	return p.list
## What a picture shows. who: [[cat dictionary, asleep], ...], only the cats really inside the frame.
static func look(who: Array) -> Dictionary:
	var o := {"cats": who.size(), "wear": [], "styles": [], "asleep": false, "slots": 0, "bare": false, "hat": false, "face": false}
	for q in who:
		var w: Dictionary = q[0].get("wear", {})
		var ids := w.values().filter(func(i): return Data.items.has(i))
		o.wear.append_array(ids)
		var m: String = State.persona({"wear": w}).main
		if m != "": o.styles.append(m)
		o.asleep = o.asleep or bool(q[1])
		o.slots = maxi(o.slots, ids.size())
		if ids.is_empty(): o.bare = true
		if w.has("head"): o.hat = true
		if w.has("face"): o.face = true
	return o
static func fits(id: String, i: Dictionary) -> bool:
	match id:
		"nap": return i.get("asleep", false)
		"two": return int(i.get("cats", 0)) >= 2
		"three": return int(i.get("cats", 0)) >= 3
		"hat": return i.get("hat", false)
		"face": return i.get("face", false)
		"full": return int(i.get("slots", 0)) >= 3
		"bare": return i.get("bare", false)
	return id in i.get("styles", [])
## A picture was taken. Gives back [[prompt, sticker], ...] for the ideas it answers.
static func hear(i: Variant) -> Array:
	var o := []
	if not i is Dictionary or int(i.get("cats", 0)) < 1: return o
	for p in today():
		if p.done or not fits(p.id, i): continue
		p.done = true
		State.add_coins(COINS)
		o.append([p.id, Stickers.surprise() if State.s.prompts.list.all(func(x): return x.done) else ""])
	for q in o: State.note("prompt", q[0])
	return o
