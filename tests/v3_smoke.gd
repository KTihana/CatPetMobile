extends Node
## Walks through the fun features without a window and without pictures: does everything start, run and end?  --headless --test=v3_smoke
var T
func _ready() -> void:
	seed(5)
	await get_tree().process_frame
	T = load("res://tests/v3_fun.gd")
	print("script ", T != null and T.can_instantiate())
	State.fresh()
	var c: Dictionary = State.hatch(1)
	c.born = State.now() - 86400 * 20
	c.bond = 99999
	c.seen_grown = 2
	for k in 6: c.need[k] = 85.0
	State.s.hello = State.today()
	State.s.gift = State.now()
	for t in ["toy_yarn", "toy_ball", "toy_mouse", "toy_wand", "toy_cyber"]: State.give(t)
	State.give("treat_fish", 9)
	State.day_force = 0.9
	State.wx_force = 0
	Main.me.go("home", null, true)
	await w(1.5)
	var h = Main.me.scr
	print("home ", h != null, " fun ", h.fun != null)
	h.fun.wish_sheet(); await w(0.2); Main.me.close_sheet()
	for i in [0, 1, 2]:
		load("res://src/v3/badge_view.gd").show(i, h)
		await w(0.2)
		Main.me.close_sheet()
	h.fun.toys.open(); await w(0.1); h.fun.toys.shut()
	for id in ["toy_ball", "toy_cyber", "toy_mouse", "toy_yarn"]:
		h.fun.toys.take_out(id)
		await w(0.3)
		var worst := 9.0
		var far := 0.0
		for k in 16:
			h.fun.toys.flick(Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)))
			for i in 24:
				await get_tree().process_frame
				var p: Vector3 = h.fun.toys.toy.position
				worst = minf(worst, Pet.raw_gap(Vector2(p.x, p.z)) - h.fun.toys.r)
				far = maxf(far, maxf(absf(p.x) - 2.5, p.z - 1.62))
		var bats: int = h.fun.toys.bats
		await w(4.0)
		print("  %s: gap to furniture %.3f, past the wall %.3f, slaps %d" % [id, worst, far, maxi(bats, h.fun.toys.bats)])
	h.fun.toys.take_out("toy_wand")
	h.press(0, h.size() * 0.4); await w(1.5); h.release(0, h.finger); await w(3.5)
	print("  lock after the wand '%s'" % h.me.lock)
	h.fun.toys.away(false)
	for e in ["butterfly", "moth", "neighbour", "storm"]:
		h.fun.events.start(e)
		var t := 0.0
		while h.fun.events.now == e and t < 90.0:
			await w(0.5); t += 0.5
			if e == "storm" and t > 4.0: h.fun.events.hug = 1.1
		print("  %s ended after %.0f s, lock '%s'" % [e, t, h.me.lock])
	h.fun.events.start("butterfly"); await w(4.0)
	h.fun.tricks(); await w(4.0)
	print("  trick scene over a butterfly: mode %s auto %s" % [h.mode, h.me.auto])
	for t in Tricks.LIST:
		var goes := 0
		while not Tricks.knows(h.me.c, t[0]) and goes < 6:
			if h.act.step == 0: h.act.pick(t[0])
			await w(0.6)
			if t[0] == "highfive":
				h.finger = h.act.paw(); h.act.press(); h.act.release()
			else: h.act.go()
			goes += 1
			await w(6.0 if t[0] == "playdead" else 4.4)
		print("  %s learned %s after %d goes, step %d" % [t[0], Tricks.knows(h.me.c, t[0]), goes, h.act.step])
		await w(3.0)
	h.stop_mode()
	await w(0.5)
	print("  after: lock '%s' auto %s" % [h.me.lock, h.me.auto])
	h.fun.perform(h.me, "rollover"); await w(4.0)
	print("  shown off, lock '%s'" % h.me.lock)
	for id in ["trophy_tower", "medal_tower"]:
		load("res://src/v3/moments.gd").trophy([id]); await w(0.4); Main.me.close_sheet()
	Main.me.go("camera", null, true); await w(1.0)
	Main.me.scr.next_pose()
	print("  camera sees ", Main.me.scr.seen().size())
	print("SMOKE: done")
	get_tree().quit()
func w(s: float) -> void: await get_tree().create_timer(s).timeout
