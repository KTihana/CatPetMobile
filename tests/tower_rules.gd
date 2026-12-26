extends Node
## Icy Tower by numbers and by simulated touches: --headless -- --test=tower_rules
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
	feel()
	await touches()
	print("tower rules: ", "all fine" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(bad)
## The kind things a good jump does.
func feel() -> void:
	var s := new_sim()
	s.plats[0] = Vector2(0, 2.0)
	s.made = 1
	s.v.x = 6
	while s.ground: s.step(DT, 1, false)
	for i in 9: s.step(DT, 1, false)
	s.step(DT, 1, true)
	var top := 0.0
	while s.v.y > 0:
		s.step(DT, 1, false)
		top = maxf(top, s.p.y / Sim.GAP)
	ok("a leap just after the edge still works, and is just as high", absf(top - s.leap - Sim.MARGIN / Sim.GAP) < 0.1 and s.leap > 3, [top, s.leap])
	s = new_sim()
	s.step(DT, 0, true)
	while s.v.y > -1.2: s.step(DT, 0, false)
	s.ask_jump()
	var again := false
	for i in 40:
		s.step(DT, 0, false)
		if s.v.y > 5: again = true
	ok("a leap asked for just before landing happens on landing", again)
	s = new_sim()
	s.v = Vector2(7, 9)
	s.ground = false
	s.coyote = -1
	while s.v.x > 0: s.step(DT, 1, false)
	for i in 20: s.step(DT, 1, false)
	ok("still holding towards the wall doesn't kill the bounce", s.v.x < -6.9, s.v.x)
	s = new_sim()
	s.v = Vector2(5, 14)
	s.ground = false
	s.coyote = -1
	for i in 40: s.step(DT, -1, false)
	ok("turning in the air is quick", s.v.x < 0, s.v.x)
	s = new_sim()
	for i in 240: s.step(DT, 1, false)
	var a: float = s.p.x
	for i in 60: s.step(DT, 1, false)
	ok("pressing against the wall on the ground is calm", s.p.x <= s.wall + 0.001, [a, s.p.x])

var g: Node
var z: Vector2
func finger(i: int, x: float, y: float, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = Vector2(x, y) * z
	e.pressed = on
	get_viewport().push_input(e, true)
	at_[i] = e.position
var at_ := {}
func slide(i: int, x: float, y: float) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = Vector2(x, y) * z
	e.relative = e.position - at_[i]
	at_[i] = e.position
	get_viewport().push_input(e, true)
func run(s: float) -> int:                       # how often the cat leapt meanwhile
	var n := 0
	for i in int(round(s * 60)):
		var was: float = g.sim.v.y
		g.tick(1.0 / 60)
		if g.sim.v.y > 5.0 and was < 1.0: n += 1
	return n
func calm() -> void:                             # back on the ground floor, standing
	for i in 4: finger(i, 0.5, 0.5, false)
	g.sim.floor_i = 0
	g.sim.p = Vector2.ZERO
	g.sim.v = Vector2.ZERO
	g.sim.ground = true
	g.sim.early = 0.0
	g.sim.best = 0
	g.cam_y = 0.0
	run(0.1)
func touches() -> void:
	State.fresh()
	State.hatch(0)
	await Main.me.go("game:tower", null, true)
	g = Main.me.scr
	g.set_process(false)
	g.sim.plain = true
	g.sim.plats.clear()
	g.sim.made = 0
	g.time = 1.0
	z = g.size()
	finger(0, 0.5, 0.5, true)
	finger(0, 0.5, 0.5, false)
	ok("a tap starts the game", g.state == 1)
	var good := true
	for x in [0.02, 0.2, 0.35, 0.49, 0.51, 0.65, 0.8, 0.98]:
		for y in [0.25, 0.5, 0.75, 0.98]:
			calm()
			finger(0, x, y, true)
			g.tick(1.0 / 60)
			if g.dir != (-1.0 if x < 0.5 else 1.0) or g.sim.v.x * g.dir <= 0: good = false
	ok("anywhere on the left half runs left, anywhere on the right half runs right, in the same frame", good)
	calm()
	finger(0, 0.3, 0.8, true)
	run(0.2)
	slide(0, 0.7, 0.8)
	g.tick(1.0 / 60)
	ok("sliding a thumb over the middle turns round at once", g.dir == 1.0)
	calm()
	finger(0, 0.2, 0.8, true)
	var n := run(0.3)
	ok("one thumb alone only runs", n == 0 and g.dir == -1.0)
	finger(1, 0.8, 0.8, true)
	n = run(0.1)
	finger(1, 0.8, 0.8, false)
	ok("a tap with the other thumb leaps and keeps running left", n == 1 and g.dir == -1.0 and not g.sim.ground, n)
	calm()
	finger(0, 0.2, 0.8, true)
	finger(1, 0.8, 0.8, true)
	finger(1, 0.8, 0.8, false)
	ok("even the quickest tap counts", run(0.1) == 1)
	calm()
	finger(0, 0.2, 0.8, true)
	run(0.2)
	finger(1, 0.8, 0.8, true)
	run(0.034)
	finger(0, 0.2, 0.8, false)
	n = run(0.2)
	ok("changing thumbs with a small overlap turns round without a leap", n == 0 and g.dir == 1.0, n)
	calm()
	finger(0, 0.8, 0.8, true)
	finger(1, 0.2, 0.8, true)
	n = run(2.2)
	ok("resting the other thumb keeps hopping", n >= 2 and g.dir == 1.0, n)
	finger(0, 0.8, 0.8, false)
	g.tick(1.0 / 60)
	ok("lifting the first thumb hands the running to the other", g.dir == -1.0)
	calm()
	finger(0, 0.8, 0.8, true)
	run(0.3)
	for i in 5:
		slide(0, 0.8, 0.8 - 0.021 * z.x / z.y * (i + 1))
		g.tick(1.0 / 60)
	ok("a flick upwards leaps, still running", g.sim.v.y > 0 and g.dir == 1.0)
	n = run(0.9)
	ok("one flick is one leap", n == 0, n)
	calm()
	finger(0, 0.8, 0.8, true)
	n = 0
	for r in 3:
		for i in 5:
			slide(0, 0.8, (at_[0].y - 0.021 * z.x) / z.y)
			n += run(1.0 / 60)
		for i in 5:
			slide(0, 0.8, (at_[0].y + 0.021 * z.x) / z.y)
			n += run(1.0 / 60)
		n += run(0.9)
	ok("flicking again and again works without lifting", n == 3, n)
	calm()
	finger(0, 0.8, 0.8, true)
	n = 0
	for i in 120:
		slide(0, 0.8, 0.8 - 0.0014 * z.x / z.y * i)
		n += run(1.0 / 60)
	ok("a slowly drifting thumb never leaps", n == 0, n)
	calm()
	for q in [[KEY_LEFT, -1.0], [KEY_RIGHT, 1.0]]:
		var e := InputEventKey.new()
		e.keycode = q[0]
		e.pressed = true
		get_viewport().push_input(e, true)
		g.tick(1.0 / 60)
		ok("arrow keys still run", g.dir == q[1])
		e = e.duplicate()
		e.pressed = false
		get_viewport().push_input(e, true)
	var sp := InputEventKey.new()
	sp.keycode = KEY_SPACE
	sp.pressed = true
	get_viewport().push_input(sp, true)
	ok("Space still leaps", run(0.1) == 1)
