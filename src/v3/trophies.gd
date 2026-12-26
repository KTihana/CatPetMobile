class_name Trophies
## A cup for a good round, a framed medal for a great one. Each comes once.
const MARKS := {"crashy": [3000, 8000], "tower": [500, 3000], "zoomies": [2000, 8000], "duel": [14, 17]}
const SAY := {"duel": ["Win a duel", "Win by four or more"]}
static func ids(game: String) -> Array: return ["trophy_" + game, "medal_" + game]
static func has(id: String) -> bool: return id in State.s.trophies
## Call when a round ends. Gives back what was just won: [], [cup], [cup, medal] or [medal].
static func check(game: String, score: int) -> Array:
	var o := []
	if not MARKS.has(game): return o
	for i in 2:
		var id: String = ids(game)[i]
		if score < int(MARKS[game][i]): break
		if has(id): continue
		State.s.trophies.append(id)
		if State.have(id) == 0: State.give(id)
		o.append(id)
	for id in o: State.note("trophy", id)
	return o
## The next thing to aim for in a game, or "" when both are home.
static func goal(game: String) -> String:
	if not MARKS.has(game): return ""
	for i in 2:
		if has(ids(game)[i]): continue
		var what: String = ["Cup", "Medal"][i]
		return "%s: %s" % [what, SAY[game][i].to_lower()] if SAY.has(game) else "%s at %d" % [what, MARKS[game][i]]
	return ""
