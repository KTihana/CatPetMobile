extends Node
## Icy Tower by numbers: --headless -- --test=tower_rules
const DT := 1.0 / 120.0
var Sim: GDScript = load("res://src/games/tower.gd").Sim
var bad := 0
func ok(what: String, good: bool, got: Variant = "") -> void:
	print("%s  %s  %s" % ["ok    " if good else "FAILED", what, got])
	if not good: bad += 1
func new_sim() -> Object:
	var s: Object = Sim.new()
	s.plain = true
	return s
## Leap at this speed; which floor does the cat land on, and how high did it get?
func leap(vx: float) -> Array:
	var s := new_sim()
	s.v.x = vx
	s.step(DT, 0, true)
	var top := 0.0
	while not s.ground:
		s.step(DT, 0, false)
		top = maxf(top, s.p.y / Sim.GAP)
	return [s.floor_i, top]
func to(s: Object, floors: int) -> void: s.land(s.floor_i + floors)
func _ready() -> void:
	ok("a standing jump clears 1 floor", leap(0)[0] == 1, leap(0))
	var seen := {}
	var last := 0
	var steady := true
	for i in 46:
		var f: int = leap(i * 0.2)[0]
		seen[f] = true
		if f < last: steady = false
		last = f
	ok("speed takes it through 1, 2, 3, 4, 5", seen.keys() == [1, 2, 3, 4, 5] and steady, seen.keys())
	ok("full speed clears 5 and never 6", leap(9)[0] == 5 and leap(9)[1] < 6 and leap(50)[0] == 5, leap(9))
	var s := new_sim()
	s.v = Vector2(7, 9)
	s.ground = false
	s.coyote = -1
	while s.v.x > 0: s.step(DT, 0, false)
	ok("a wall in the air gives back all the speed", is_equal_approx(s.v.x, -7.0), s.v.x)
	s = new_sim()
	s.v.x = 5
	s.wall = 99
	for i in 60: s.step(DT, 0, false)
	var kept: float = s.v.x
	s = new_sim()
	s.v.x = 5
	s.wall = 99
	for i in 60: s.step(DT, -1, false)
	ok("ice: letting go for half a second keeps most speed", kept > 3.0 and kept < 5, kept)
	ok("turning round is sharp", s.v.x < -2.0, s.v.x)
	s = new_sim()
	to(s, 2)
	ok("2 floors starts a combo with 3 seconds", s.combo == 2 and is_equal_approx(s.timer, 3.0), [s.combo, s.timer])
	for i in 240: s.step(DT, 0, false)
	ok("the clock runs down", absf(s.timer - 1.0) < 0.02, s.timer)
	to(s, 5)
	ok("the next big leap refills it and adds up", s.combo == 7 and is_equal_approx(s.timer, 3.0), [s.combo, s.timer])
	to(s, 0)
	ok("landing on the same floor changes nothing", s.combo == 7)
	to(s, 1)
	ok("a 1-floor step ends it and pays floors squared", s.combo == 0 and s.bonus == 49, s.bonus)
	to(s, 3)
	to(s, -1)
	ok("falling back ends it", s.combo == 0 and s.bonus == 58, s.bonus)
	to(s, 4)
	for i in 361: s.step(DT, 0, false)
	ok("so does running out of time", s.combo == 0 and s.bonus == 74, s.bonus)
	ok("score is 10 a floor plus the bonuses", s.score() == s.best * 10 + 74, s.score())
	var w := []
	for q in Sim.WORDS: w.append(Sim.word_for(q[0]))
	ok("the callouts come in order", w == ["Good!", "Great!", "Super!", "Wow!", "Amazing!", "Cat-tastic!"] and Sim.word_for(3) == "", w)
	print("tower rules: ", "all fine" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(bad)
