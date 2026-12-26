extends Node
## Paw Duel by numbers, by simulated fingers, and over a bad network. --headless -- --test=duel_rules
const DT := 1.0 / 60.0
var Duel: GDScript = load("res://src/games/duel.gd")
var bad := 0
func ok(what: String, good: bool, got: Variant = "") -> void:
	print("%s  %s  %s" % ["ok    " if good else "FAILED", what, got])
	if not good: bad += 1
func hands() -> Object:
	var h: Object = Duel.Hands.new()
	h.ready()
	wait(h, 0.4)
	return h
func wait(h: Object, s: float) -> void: for i in int(round(s / DT)): h.step(DT)
## One strike; the defender taps this long after the flash (or not at all: -1).
func strike(h: Object, tap: float) -> void:
	h.press(h.atk)
	wait(h, 0.05)
	h.release(h.atk)
	var o: int = 1 - h.atk
	var t := 0.0
	while h.ph == h.WIND:
		if tap >= 0 and t >= tap:
			h.press(o)
			tap = -1.0
		h.step(DT)
		t += DT
func rest(h: Object) -> void: while h.ph == h.AFTER: h.step(DT)
func _ready() -> void:
	rules()
	spam()
	bots()
	await fingers_()
	await network()
	await far()
	print("duel rules: ", "all fine" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(bad)
func rules() -> void:
	var h := hands()
	strike(h, -1)
	ok("a clean hit is a point and the attacker stays", h.pts == [1, 0] and h.atk == 0 and h.last == "hit", h.pts)
	rest(h)
	wait(h, 0.4)
	strike(h, 0.35)
	ok("a tap after the flash dodges and swaps the roles", h.pts == [1, 0] and h.atk == 1 and h.last == "dodge")
	rest(h)
	wait(h, 0.4)
	h.press(0)
	ok("pulling back from nothing is a flinch: +1 for the attacker, who stays", h.pts == [1, 1] and h.atk == 1 and h.last == "flinch")
	rest(h)
	wait(h, 0.4)
	h.press(1)
	wait(h, 0.3)
	h.release(1)
	ok("hold and let go is a fake, not a strike", h.ph == h.READY and h.feint < 0.1)
	wait(h, 0.25)
	h.press(0)
	ok("falling for the fake is a flinch", h.last == "flinch" and h.pts == [1, 2])
	h = hands()
	strike(h, h.window() + 0.03)
	ok("a tap a blink too late still counts", h.last == "dodge")
	h = hands()
	strike(h, h.window() + 0.09)
	ok("later than that is a hit", h.last == "hit")
	wait(h, 0.2)
	h.press(1)
	ok("a tap while the paws settle does nothing", h.pts == [1, 0] and h.ph == h.AFTER)
	h = hands()
	wait(h, 6.2)
	ok("six seconds without a strike: the turn is lost, no points", h.last == "slow" and h.atk == 1 and h.pts == [0, 0])
	h = hands()
	var w0: float = h.window()
	for i in 6:
		strike(h, -1)
		rest(h)
		wait(h, 0.4)
	ok("the time to react shrinks slowly, never below 0.4 s", h.window() < w0 and h.window() > w0 - 0.09, [w0, h.window()])
	h.strikes = 999
	ok("... however long the match", h.window() >= 0.39, h.window())
	strike(h, -1)
	ok("seven points end it", h.ph == h.OVER and h.pts == [7, 0])
	h.press(0)
	h.release(0)
	h.pull()
	wait(h, 3.0)
	ok("and nothing moves after that", h.pts == [7, 0] and h.ph == h.OVER)
## A defender who only hammers the screen.
func spam() -> void:
	for hz in [3, 6, 10]:
		var won := 0
		for r in 40:
			seed(r)
			var h: Object = Duel.Hands.new()
			h.atk = 1
			h.ready()
			var m: Object = Duel.Mind.new(1, Duel.Mind.LEVELS[0])
			var t := 0.0
			while h.ph != h.OVER and t < 400:
				t += DT
				if int(t * hz) != int((t - DT) * hz): h.press(0)
				elif int(t * hz + 0.5) != int((t - DT) * hz + 0.5): h.release(0)
				m.step(h, DT)
				h.step(DT)
				while h.ev.size(): m.hear(h, h.ev.pop_front())
			if h.pts[0] >= 7: won += 1
		ok("hammering %d times a second loses, even to the sleepiest cat" % hz, won <= 6, "%d of 40 won" % won)
## A decent player against each rival.
func bots() -> void:
	var rates := []
	for run in [[0, 0.60, 0.15], [0, 0.45, 0.10], [1, 0.45, 0.10], [2, 0.45, 0.10]]:        # a small child against the sleepy cat, then a decent player against all three
		var lv: int = run[0]
		var won := 0
		var secs := 0.0
		var kinds := {}
		for r in 150:
			seed(1000 + r)
			var h: Object = Duel.Hands.new()
			h.ease = Duel.Mind.LEVELS[lv].ease
			h.ready()
			var a: Object = Duel.Mind.new(0, {"ease": 0, "mean": run[1], "sd": run[2], "jumpy": 0.24, "doze": 0.03, "wait": [0.5, 2.2], "fake": 0.35, "idle": 0.0})
			var b: Object = Duel.Mind.new(1, Duel.Mind.LEVELS[lv])
			var t := 0.0
			while h.ph != h.OVER and t < 900:
				t += DT
				a.step(h, DT)
				b.step(h, DT)
				h.step(DT)
				while h.ev.size():
					var e: Array = h.ev.pop_front()
					kinds[e[0]] = kinds.get(e[0], 0) + 1
					a.hear(h, e)
					b.hear(h, e)
			if h.pts[0] >= 7: won += 1
			secs += t / 150.0
		rates.append(won / 1.5)
		print("        %s: %d%% won, %d s a match, %s" % [Duel.NAMES[lv], won / 1.5, secs, kinds])
	ok("matches end both ways, and each rival is harder", rates[1] > rates[2] and rates[2] > rates[3] and rates[0] > 25 and rates[0] < 95 and rates[2] < 90 and rates[3] > 10, rates)
func touch(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = on
	get_viewport().push_input(e, true)
func frames(d: Node, s: float) -> void: for i in int(round(s / DT)): d.tick(DT)
## Real touches on the real screen, two people at one phone.
func fingers_() -> void:
	State.fresh()
	State.hatch(0)
	await Main.me.go("game:duel", {"two": "games"}, true)
	var d: Node = Main.me.scr
	d.set_process(false)
	d.time = 1.0
	var z: Vector2 = d.size()
	var near := Vector2(z.x * 0.8, z.y * 0.9)
	var top := Vector2(z.x * 0.2, z.y * 0.1)
	touch(0, near, true)
	touch(0, near, false)
	ok("a tap starts the match", d.state == 1 and d.H.pts == [0, 0])
	frames(d, 0.5)
	touch(0, near, true)
	frames(d, 0.06)
	touch(0, near, false)
	frames(d, 0.3)
	ok("the near player's tap strikes", d.H.ph == d.H.WIND)
	touch(1, top, true)
	frames(d, 0.5)
	touch(1, top, false)
	ok("the far player's tap dodges, and the roles swap", d.H.last == "dodge" and d.H.atk == 1)
	frames(d, 1.8)
	touch(1, top, true)
	frames(d, 0.4)
	touch(1, top, false)
	frames(d, 0.1)
	ok("the far player fakes", d.H.feint < 0.2 and d.H.ph == d.H.READY)
	touch(0, near, true)
	touch(0, near, false)
	frames(d, 0.05)
	ok("the near player falls for it", d.H.pts == [0, 1] and d.H.last == "flinch")
## Messages early, late, doubled and lost.
func msg(m: String, o := {}) -> Dictionary:
	var d := {"m": Duel.MSG[m], "mt": 0, "n": 0, "up": 1, "at": 0, "r": 0, "t": 0}
	d.merge(o, true)
	return d
func network() -> void:
	State.s.id = 5
	await Main.me.go("game:duel", {"net": "9"}, true)
	var d: Node = Main.me.scr
	d.set_process(false)
	ok("the lower number attacks first, on both phones", d.H.atk == 0)
	d.start()
	ok("nobody starts alone", d.state == 0)
	d.heard("9", msg("beat"))
	ok("both ready: it starts", d.state == 1)
	frames(d, 0.5)
	d.H.press(0)
	d.H.release(0)
	frames(d, 1.4)
	ok("the attacker's phone waits for the verdict", d.H.ph == d.H.WIND and d.H.pts == [0, 0])
	d.heard("9", msg("result", {"at": 0, "r": 0}))
	d.heard("9", msg("result", {"at": 0, "r": 0}))
	ok("a verdict counts once, however often it comes", d.H.pts == [1, 0] and d.H.turn == 1)
	frames(d, 1.6)
	d.H.press(0)
	d.H.release(0)
	frames(d, 0.2)
	d.heard("9", msg("result", {"at": 1, "r": 1}))
	ok("a dodge over there swaps the roles here", d.H.atk == 1 and d.H.turn == 2)
	d.heard("9", msg("strike", {"n": 1}))
	ok("an old strike is ignored", d.H.ph == d.H.AFTER)
	d.heard("9", msg("strike", {"n": 2}))
	d.heard("9", msg("strike", {"n": 2}))
	ok("a strike a moment early starts the flash", d.H.ph == d.H.WIND and d.H.t == 0.0)
	frames(d, 0.35)
	d.H.press(0)
	frames(d, 0.5)
	ok("we time our own dodge", d.H.last == "dodge" and d.H.atk == 0 and d.owed.size() == 1)
	d.heard("9", msg("beat", {"n": 2}))
	ok("the verdict is repeated until they have moved on", d.owed.size() == 1)
	d.heard("9", msg("beat", {"n": 3}))
	ok("and then no more", d.owed.is_empty())
	d.H.pts = [6, 3]
	frames(d, 1.6)
	d.H.press(0)
	d.H.release(0)
	frames(d, 0.1)
	d.heard("9", msg("result", {"at": 3, "r": 0}))
	ok("the last hit ends it", d.state == 2 and d.H.pts == [7, 3])
	d.heard("9", msg("beat", {"mt": 1, "n": 0}))
	ok("they may ask for a rematch first", d.you_ready == 1 and d.state == 2)
	d.again()
	ok("a rematch starts clean, the other one attacks first", d.state == 1 and d.H.pts == [0, 0] and d.H.atk == 1)
	d.heard("9", msg("result", {"mt": 0, "at": 0, "r": 0}))
	ok("an old verdict can't touch the new match", d.H.pts == [0, 0])
	var N: GDScript = load("res://src/net.gd")
	ok("rubbish is refused", N.clean_duel({"m": 99.0}).is_empty() and N.clean_duel({"m": "x"}).is_empty() and N.clean_duel({"r": -1.0}).is_empty() and N.clean_duel({"m": 1.0, "n": 3.0}).n == 3)
## Two phones with a slow, lossy line between them, played by cats: both must always agree.
func far() -> void:
	for lag in [0.02, 0.12]:
		var o: Array = [null, null]
		for i in 2:
			o[i] = Duel.new()
			o[i].arg = {"net": "x"}
			o[i].peer = "x"
			o[i].pal = {}
			o[i].H.atk = i
			o[i].H.slack = 0.8
			o[i].H.ready()
			o[i].H.ev.clear()
		var line := []                          # [time, to, message]
		var minds := [Duel.Mind.new(0, Duel.Mind.LEVELS[1]), Duel.Mind.new(0, Duel.Mind.LEVELS[1])]
		var t := 0.0
		var owed := [[], []]
		var resend := 0.0
		var most := 0.0
		var struck := [0.0, 0.0]
		seed(77)
		while t < 600 and not (o[0].H.ph == o[0].H.OVER and o[1].H.ph == o[1].H.OVER):
			t += DT
			resend -= DT
			for i in 2:
				var h: Object = o[i].H
				h.judge = h.atk == 1
				h.stretch = lag * 2
				minds[i].step(h, DT)
				h.step(DT)
				for e in h.ev:
					minds[i].hear(h, e)
					if e[0] in Duel.Hands.KINDS and e[1] == 1: owed[i].append({"at": h.turn - 1, "r": e[0]})
				h.ev.clear()
				if resend <= 0:
					if h.ph == h.WIND and h.atk == 0:
						if randf() > 0.25: line.append([t + lag * randf_range(0.8, 1.6), 1 - i, "strike", h.turn])
					for q in owed[i]: if randf() > 0.25: line.append([t + lag * randf_range(0.8, 1.6), 1 - i, "result", q])
					if randf() > 0.25: line.append([t + lag * randf_range(0.8, 1.6), 1 - i, "at", h.turn])
			if resend <= 0: resend = 0.1
			for q in line.duplicate():
				if q[0] > t: continue
				line.erase(q)
				var h: Object = o[q[1]].H
				match q[2]:
					"strike": if h.atk == 1 and q[3] == h.turn:
						if h.ph == h.AFTER: h.ready()
						h.strike()
					"result": if h.atk == 0 and q[3].at == h.turn: h.resolve(q[3].r)
					"at": owed[q[1]] = owed[q[1]].filter(func(x): return x.at >= q[3])
		var A: Object = o[0].H
		var B: Object = o[1].H
		ok("two phones %d ms apart, a quarter of all messages lost: same score on both" % int(lag * 1000), A.ph == A.OVER and A.pts == [B.pts[1], B.pts[0]], [A.pts, B.pts, "%d s" % t])
		for q in o: q.free()
