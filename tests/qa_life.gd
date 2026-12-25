extends Node
## Life at home, measured and photographed:  --test=qa_life --only=long,scenes (headless) or --only=bath,feed,toys,gift,bowls,styles,furniture,pet
var h: Screen
var bad := 0
var tiles := []
func _ready() -> void:
	seed(int(arg("seed", "5")))
	Main.me.fade.color.a = 0
	for k in arg("only", "long").split(","): await call(k)
	print("LIFE: %d failed" % bad)
	get_tree().quit(1 if bad else 0)
func arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.trim_prefix("--%s=" % n)
	return d
func ok(c: bool, t: String) -> void:
	print(("  ok   " if c else "  FAIL ") + t)
	if not c: bad += 1
const FULL := [["bed_basket", -1.05, -0.75], ["cattree", 1.75, -0.85], ["pl_monstera", -2.0, -1.05], ["dresser_pink", 0.55, -1.15], ["rug_round", 0.0, 0.7], ["plush_frog", 0.3, 0.1]]
func world(kinds := [0, 4, 1], ages := [30, 9, 2], wears := [], things := FULL) -> void:
	State.fresh()
	State.day_force = 1.0
	State.s.set.bed = (State.minute() + 600) % 1440
	State.s.set.wake = (State.minute() + 640) % 1440
	State.s.set.weather = false
	State.s.room.things = things.filter(func(t): return Data.items.has(t[0])).map(func(t): return {"id": t[0], "x": t[1], "z": t[2], "r": 0.0})
	for i in kinds.size():
		var c: Dictionary = State.hatch(kinds[i])
		c.born = State.now() - 86400 * int(ages[i % ages.size()])
		State.stage_of(c)
		c.seen_grown = c.grown
		c.need = [80.0, 80.0, 90.0, 80.0, 80.0, 80.0]
		c.wear = wears[i] if i < wears.size() else {}
	State.s.active = 0
	State.s.hello = State.today()
	State.s.gift = State.now()
	for id in Data.items: if Data.items[id].cat in ["food", "toy", "bowl"]: State.s.inv[id] = 9
	if h:
		h.leave()
		h.queue_free()
		await get_tree().process_frame
	h = Main.make("home")
	Main.me.scr = h
	Main.me.add_child(h)
	h.setup()
	await wait(0.3)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(w := 540) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(w, int(float(im.get_height()) * w / im.get_width()), Image.INTERPOLATE_LANCZOS)
	tiles.append(im)
func save(cols: int, n: String) -> void:
	if tiles.is_empty(): return
	var a: int = tiles[0].get_width()
	var b: int = tiles[0].get_height()
	var im := Image.create(a * cols, b * ceili(float(tiles.size()) / cols), false, tiles[0].get_format())
	for i in tiles.size(): im.blit_rect(tiles[i], Rect2i(0, 0, a, b), Vector2i((i % cols) * a, (i / cols) * b))
	im.save_png("res://evidence/%s.png" % n)
	tiles.clear()
## One frame's laws: nobody inside anybody or anything, paws on the floor, no sideways skating, no teleports.
var M := {}
var _last := {}
var _prev := {}
var _log := {}
func laws() -> void:
	var P: Array = h.pets
	for p in P:                      # what each cat did last, for the report
		var e := "%s%s%s" % ["hop " if p._hop.size() else "", "seat " if p.seat.size() else "", "go" if p.moving else p.a.anim]
		var L: Array = _log.get_or_add(p, [])
		if L.is_empty() or L[-1][0] != e: L.append([e, M.get("frames", 0), p.position.snappedf(0.01)])
		if L.size() > 6: L.pop_front()
	var dt := minf(get_process_delta_time(), 0.05)
	M.frames = M.get("frames", 0) + 1
	for i in P.size():
		var p: Pet = P[i]
		var free: bool = p.seat.is_empty() and p._hop.is_empty()
		if free:
			for j in range(i + 1, P.size()):
				var q: Pet = P[j]
				if not q.seat.is_empty() or not q._hop.is_empty(): continue
				for d in p.discs(): for e in q.discs():
					var o: float = d[1] + e[1] - p._disc_at(d, p.position, p.rotation.y).distance_to(q._disc_at(e, q.position, q.rotation.y))
					if o > 0.05:
						if o > 0.12: M.deep = M.get("deep", 0) + 1
						if o > 0.3 and not M.has("deep_log"):
							M.deep_log = [M.frames, _log[p].duplicate(), _log[q].duplicate()]
							print("DEEP %.2f " % o, M.deep_log)
						M.cats = M.get("cats", 0) + 1
						if o > M.get("cats_max", 0.0): M.cats_who = "%s/%s %s/%s pivots %s %s moving %s %s was %s %s" % [p.a.anim, q.a.anim, p.game, h.mode, p._pivot, q._pivot, p.moving, q.moving, _prev.get(p), _prev.get(q)]
						M.cats_max = maxf(M.get("cats_max", 0.0), o)
			var g := p.gap(Vector2(p.position.x, p.position.z))
			M.gap_min = minf(M.get("gap_min", 9.0), g)
			if g < 0.20 and not (h.mode == "bath" and is_instance_valid(h.act) and is_instance_valid(h.act.tub) and h.act.tub.position.y > 0.9):
				M.inside = M.get("inside", 0) + 1
				M.inside_who = "%s %s step %s me %s" % [p.a.anim, h.mode, h.act.step if is_instance_valid(h.act) else -1, p == h.me]
			if p.moving:
				M["moving"] = M.get("moving", 0) + 1
				if p._speed < 0.05 and absf(angle_difference(p.rotation.y, p.turn_to)) < 0.1: M["waiting"] = M.get("waiting", 0) + 1
			if p._pivot != "": M["pivot"] = M.get("pivot", 0) + 1
			if _last.has(p):
				var v: Vector3 = (p.position - _last[p][0]) * Vector3(1, 0, 1)
				if v.length() > 0.25:
					M.jumps = M.get("jumps", 0) + 1
					M.jump_who = "%s %.2f %s" % [p.a.anim, v.length(), h.mode]
				var side := absf(v.dot(Vector3(cos(p.rotation.y), 0, -sin(p.rotation.y))))
				if p.moving and v.length() > 0.004:
					M.steps = M.get("steps", 0) + 1
					if side > v.length() * 0.45: M.crab = M.get("crab", 0) + 1
				M.walked = M.get("walked", 0.0) + v.length()
			_last[p] = [p.position]
			_prev[p] = "%s %s" % [p.a.anim, p.position]
		else:
			_last.erase(p)
			M.hops = M.get("hops", 0) + (1 if p._hop.has("t") and p._hop.t < 0.02 else 0)
		if p.a.pose and p.a.anim != "roll" and p.a.air_k < 0:
			for w in p.a.pose.paw: if w.z < 0.0: M.paws = M.get("paws", 0) + 1
		if p.position.y < -0.005: M.under = M.get("under", 0) + 1
		var k: String = "seat:" + p.a.anim if not p.seat.is_empty() else p.a.anim
		M.seen = M.get("seen", {})
		M.seen[k] = M.seen.get(k, 0) + 1
		if p.game != "": M.games = M.get("games", {}); if p.game != "": M.games[p.game] = M.games.get(p.game, 0) + 1
func report(n: String) -> void:
	print("  ", n, " ", M)
	# the measuring circles are 15 % wider than the cats: up to 12 cm is a brush of fur
	ok(M.get("deep", 0) <= M.frames * 0.002 and M.get("cats", 0) <= M.frames * 0.02, "%s: cats overlap in %d (brush in %d) of %d frames, deepest %.2f m %s" % [n, M.get("deep", 0), M.get("cats", 0), M.frames, M.get("cats_max", 0.0), M.get("cats_who", "")])
	ok(M.get("inside", 0) == 0, "%s: inside furniture in %d frames (closest %.2f m) %s" % [n, M.get("inside", 0), M.get("gap_min", 9.0), M.get("inside_who", "")])
	ok(M.get("crab", 0) <= M.get("steps", 0) * 0.01, "%s: sideways steps %d of %d" % [n, M.get("crab", 0), M.get("steps", 0)])
	ok(M.get("jumps", 0) == 0, "%s: teleports %d %s" % [n, M.get("jumps", 0), M.get("jump_who", "")])
	ok(M.get("paws", 0) == 0 and M.get("under", 0) == 0, "%s: paws under the floor %d" % [n, M.get("paws", 0)])
	M = {}
	_last = {}
func long() -> void:
	Engine.time_scale = float(arg("speed", "3"))
	var secs := float(arg("secs", "240"))
	for r in int(arg("rounds", "2")):
		await world([[0, 4, 1], [2, 3, 6]][r % 2], [[30, 9, 2], [30, 30, 30]][r % 2], [], FULL)
		if r % 2 == 1: h._box()
		var t := 0.0
		while t < secs:
			await get_tree().process_frame
			t += get_process_delta_time()
			for p in h.pets: p.think_t = minf(p.think_t, 4.0)
			laws()
		report("living together %d" % r)
	Engine.time_scale = 1
## Every care scene from start to end with a finger that knows what to do, three cats in the room.
func scenes() -> void:
	Engine.time_scale = float(arg("speed", "2"))
	await world()
	for k in ["food", "water", "bath", "treat", "gift"] + Data.by_cat.toy:
		if arg("scene", "") != "" and not (k in arg("scene", "").split("+")): continue
		var t := await run(k, Callable())
		ok(t < 60.0 and h.mode == "", "%s finished after %.0f s" % [k, t])
		await wait(2.5)
	report("care scenes")
	Engine.time_scale = 1
func run(k: String, each: Callable) -> float:
	var t := 0.0
	while h.mode != "": h.stop_mode()
	_last = {}
	match k:
		"food":
			h.food()
			h.tray.queue_free()
			h.tray = null
			h.make_way(h.dish.position, 1.4)
			h.play_scene("feeding", {"id": arg("food", "food_salmon")})
		"water", "bath", "treat": h.call(k)
		"gift":
			h.put_gift()
			await wait(0.5)
			h.open_gift()
		_:
			h.play()
			h.tray.queue_free()
			h.tray = null
			h.play_scene("playing", {"id": k})
	var stage_ := -1
	while h.mode != "" and t < 60.0:
		await get_tree().process_frame
		if not is_instance_valid(h.act): break
		var dt := get_process_delta_time()
		t += dt
		laws()
		finger(k, t, dt)
		if each.is_valid(): await each.call(t)
	return t
func finger(k: String, t: float, dt: float) -> void:
	var a: Node3D = h.act
	var z: Vector2 = h.size()
	var was: Vector2 = h.finger
	match k:
		"food", "water":
			h.hold = a.step == 1 and (a.here or t > 6.0)
			h.finger = h.cam.unproject_position(a.mouth() + Vector3(0.1, 0.7, 0.15))
		"bath":
			h.hold = a.step in [1, 2, 4]
			var c: Vector2 = h.cam.unproject_position(h.me.a.head_pos() - Vector3(0, 0.2, 0))
			h.finger = c + Vector2(sin(t * 9) * z.x * 0.13, cos(t * 7) * z.y * 0.06)
			if a.step == 2: h.finger = h.cam.unproject_position(a.spot + Vector3(sin(t * 2) * 0.3, 1.9, 0.12))
			a.drag((h.finger - was).limit_length(60))
		"gift": if a.step == 5 and t > 8.5: a.collect()
		"treat": pass
		_:
			var beat := fmod(t, 2.4)
			var on := beat < 1.3
			if h.hold and not on and k == "toy_tunnel": h.release(0, h.finger)
			h.hold = on
			if on:
				var w: float = z.x * (0.30 if k != "toy_fish" else 0.12)
				h.finger = Vector2(z.x * 0.5 + sin(t * 2.6) * w, z.y * (0.56 + 0.12 * cos(t * 3.7)))
				if k == "toy_fish": h.finger = Vector2(z.x * 0.5 + sin(t * 22) * w, z.y * 0.55)
				h.finger_v = h.finger_v.lerp((h.finger - was) / maxf(dt, 0.001), 0.4)
# ---- pictures
func bath() -> void:
	await world([0, 4, 1], [30, 30, 30])
	State.cat().need[5] = 20.0
	var at := {"in": false, "foam": false, "rinse": false, "shake": false, "end": false, "tub": false}
	await run("bath", func(t: float) -> void:
		var a: Node3D = h.act
		if a.step == 0 and is_instance_valid(a.tub) and a.tub.position.y < 0.01 and not at.tub and t > 1.5 and h.me._hop.has("t"): at.tub = true; await snap()
		elif a.step == 1 and a.amt > 0.08 and not at["in"]: at["in"] = true; await snap()
		elif a.step == 1 and a.amt > 0.85 and not at.foam: at.foam = true; await snap()
		elif a.step == 2 and a.amt > 0.4 and not at.rinse:
			at.rinse = true
			await snap()
			var v: Array = a.view
			a.view = [a.spot + Vector3(0, 2.9, 7.6), a.spot + Vector3(0, 0.75, 0), 50]
			h.set_process(false)
			h.aim(a.view[0], a.view[1], a.view[2])
			await get_tree().process_frame
			await snap()
			h.set_process(true)
			a.view = v
		elif a.step == 4 and a.shaking > 0 and a.shaking < 0.6 and not at.shake: at.shake = true; await snap()
		elif a.step == 9 and h.me.a.anim != "shake" and not at.end: at.end = true; await wait(0.8); await snap())
	save(4, "qa_life_bath")
## The brief's sheet: three cats at home while one bathes, one eats, one gets a present.
func wide(p: Vector3) -> void:
	h.set_process(false)
	h.aim(Vector3(p.x * 0.5, 2.7, p.z + 7.2), Vector3(p.x * 0.5, 0.75, p.z), 50)
	await get_tree().process_frame
	await snap()
	h.set_process(true)
func multi() -> void:
	var at := {}
	await world([0, 4, 1], [30, 30, 30])
	await run("bath", func(_t: float) -> void: if h.act.step == 2 and h.act.amt > 0.4 and not at.has(1): at[1] = 1; await wide(h.act.spot))
	await world([4, 0, 1], [30, 30, 30])
	await run("food", func(_t: float) -> void: if h.act.step == 2 and h.me.a.anim == "chew" and not at.has(2): at[2] = 1; await wait(0.8); await wide(h.act.bowl.position * Vector3(0.4, 0, 1)))
	await world([1, 0, 4], [30, 30, 30])
	await run("gift", func(_t: float) -> void: if h.act.step == 5 and not at.has(3): at[3] = 1; await wait(0.3); await wide(h.act.gift.position))
	save(3, "qa_multicat_bath")
## Growing up: leaving at once must not lose the party.
func grow() -> void:
	await world([0], [30])
	var c: Dictionary = State.cat()
	c.seen_grown = 1
	var k0 := int(State.s.coins)
	h._grown()
	await wait(0.2)
	ok(int(c.seen_grown) == 1, "growing up: not ticked off before the party")
	h.mode = "x"
	await wait(1.5)
	ok(int(c.seen_grown) == 1, "growing up: the party waits while you play")
	h.mode = ""
	await wait(8.0)
	ok(int(c.seen_grown) == 2 and int(State.s.coins) == k0 + 50 and State.s.diary.any(func(e): return e.k == "grow"), "growing up: party, coins and diary page")
	Main.me.close_sheet()
func feed() -> void:
	await world([1, 0, 4], [30, 30, 30])
	await wait(1.0)
	await snap()
	var at := {}
	await run("food", func(t: float) -> void:
		var a: Node3D = h.act
		if a.step == 1 and a.amt > 0.45 and not at.has(1): at[1] = 1; await snap()
		elif a.step == 2 and h.me.a.anim == "chew" and not at.has(2): at[2] = 1; await wait(0.9); await snap()
		elif h.me.a.anim == "lick" and not at.has(3): at[3] = 1; await wait(0.6); await snap()
		elif a.step == 9 and not at.has(4): at[4] = 1; await wait(0.7); await snap())
	save(5, "qa_life_feed")
func bowls() -> void:
	for id in Data.by_cat.bowl:
		await world([0], [30], [], [])
		State.s.bowl = id
		h.leave(); h.queue_free(); await get_tree().process_frame
		h = Main.make("home"); Main.me.scr = h; Main.me.add_child(h); h.setup()
		var at := {}
		await run("food", func(_t: float) -> void: if h.act.step == 1 and h.act.amt > 0.9 and not at.has(1): at[1] = 1; await snap(360))
	save(5, "qa_bowls")
func toys() -> void:
	for id in Data.by_cat.toy:
		if arg("scene", "") != "" and not (id in arg("scene", "").split("+")): continue
		await world([[0, 2, 4, 1, 6, 5, 7, 3, 4][Data.by_cat.toy.find(id)]], [30], [], [["rug_round", 0.0, 0.7]])
		var at := {}
		await run(id, func(t: float) -> void:
			if at.size() < 1 and t > 2.2 and (id in ["toy_tunnel", "toy_fish"] or t > 7.5 or cos(h.me.rotation.y) > 0.25 and absf(h.me.position.x) < 0.7) and (h.act.leap_t > 0.3 or h.me.a.anim in ["slap", "bat", "roll", "run"]) and (id != "toy_fish" or h.me.a.anim == "roll" and h.act.steer > 0.5) and (id != "toy_tunnel" or h.act.runs == 0 and h.act.inside and absf(h.me.position.x - h.act.toy.position.x) > 0.7): at[1] = 1; await snap(400))
	save(5, "qa_toys")
func gift() -> void:
	await world([0, 1, 4], [30, 30, 30])
	var at := {}
	await run("gift", func(t: float) -> void:
		if h.act.here and not at.has("t0"): at.t0 = t
		for q in [[0.3, 0], [1.5, 1], [2.3, 2], [3.6, 3]]: if at.has("t0") and t > at.t0 + q[0] and not at.has(q[1]): at[q[1]] = 1; await snap())
	save(4, "qa_reward")
func styles() -> void:
	var W := {}
	for st in State.STYLES:
		var w := {}
		for sl in Data.SLOTS:
			for id in Data.items: if Data.items[id].cat == sl and Data.items[id].theme == st and not w.has(sl): w[sl] = id
		W[st] = w
	await world([0, 4, 1], [30, 30, 30], [W.y2k, W.goth_grunge, W.cutesy])
	print([h.pets[0].way, h.pets[1].way, h.pets[2].way])
	await wait(1.5)
	h.pets[0].say("ic_food")
	h.pets[1].say("word_1", 6)
	h.pets[2].say("ic_love")
	await wait(0.6)
	await snap()
	h.profile()
	await wait(0.6)
	await snap()
	Main.me.close_sheet()
	h.stamp_card()
	await wait(0.6)
	await snap()
	Main.me.close_sheet()
	await h.photo()
	h.diary()
	await wait(0.6)
	await snap()
	Main.me.close_sheet()
	save(4, "qa_life_cards")
func furniture() -> void:
	for th in [["bed_basket"], ["bed_donut"], ["bed_canopy"], ["bed_goth"], ["bed_bubble"], ["bed_futon"], ["cattree"], ["box"]]:
		await world([[0, 1, 2, 4, 7, 6, 3, 5][tiles.size()]], [30], [], [[th[0], 0.0, -0.2]] if th[0] != "box" else [])
		if th[0] == "box": h._box()
		for p in h.pets: p.auto = true; p.think_t = 99
		if th[0].begins_with("bed"): h.me.go_sleep()
		else: h.me.climb_up(h.room.things[0] if th[0] == "cattree" else h.box, 0)
		for i in 60:
			await wait(0.1)
			if not h.me.seat.is_empty() and h.me._hop.is_empty() and not h.me.moving: break
		await wait(1.6)
		var q: Vector3 = h.me.position
		h.set_process(false)
		h.aim(q + Vector3(0.3, 1.9, 4.6), q + Vector3(0, 0.3, 0), 36)
		await get_tree().process_frame
		await snap(400)
		h.set_process(true)
	save(4, "qa_life_beds")
