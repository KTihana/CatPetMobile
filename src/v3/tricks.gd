class_name Tricks
## Five tricks, opened by friendship and learned in a few goes. Every cat learns for itself.
## id, name, friendship level, what your finger does, how to say it, the pose, seconds it lasts
const LIST := [
	["sitpretty", "Sit Pretty", 1, "up", "Swipe up", "sitpretty", 2.6],
	["spin", "Spin", 2, "circle", "Draw a circle", "twirl", 1.15],
	["highfive", "High-Five", 3, "tap", "Tap the paw", "highfive", 3.2],
	["rollover", "Roll Over", 5, "side", "Swipe sideways", "rollover", 1.7],
	["playdead", "Play Dead", 7, "down", "Swipe down", "playdead", 3.6]]
const GOES := 3.0
static func info(id: String) -> Array:
	for t in LIST: if t[0] == id: return t
	return []
static func book(c: Dictionary) -> Dictionary:
	var k := Wishes.key(c)
	if not State.s.tricks.get(k) is Dictionary: State.s.tricks[k] = {}
	return State.s.tricks[k]
static func open(c: Dictionary, id: String) -> bool: return State.bond_level(c) >= int(info(id)[2])
static func knows(c: Dictionary, id: String) -> bool: return float(book(c).get(id, 0.0)) >= GOES
static func part(c: Dictionary, id: String) -> float: return clampf(float(book(c).get(id, 0.0)) / GOES, 0.0, 1.0)
static func learned(c: Dictionary) -> Array: return LIST.map(func(t): return t[0]).filter(func(i): return knows(c, i))
## All tricks any of your cats can do.
static func known_to_all() -> int:
	var o := {}
	for k in State.s.tricks: for t in State.s.tricks[k]: if float(State.s.tricks[k][t]) >= GOES: o[t] = 1
	return o.size()
## One good go. A treat makes it stick twice as well. True when the cat has just learned it.
static func practise(c: Dictionary, id: String, treat: bool) -> bool:
	if info(id).is_empty() or not open(c, id) or knows(c, id): return false
	var b := book(c)
	b[id] = minf(GOES, float(b.get(id, 0.0)) + (1.0 if treat else 0.5))
	State.touch()
	if float(b[id]) < GOES: return false
	State.bond(c, 6)
	State.remember("star", "%s learned %s" % [c.name, info(id)[1]], c)
	return true
## It did a trick because you asked.
static func did(c: Dictionary, id: String) -> void:
	State.care(3, 5, c)
	State.pet_bond(c, 0.6)
	State.note("trick", id)
