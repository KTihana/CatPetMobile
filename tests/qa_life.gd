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
	for p in P: motion(p)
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
				if not q.seat.is_empty() or not q._hop.is_empty() or p.a.air_k >= 0.0 or q.a.air_k >= 0.0: continue      # footprints on the floor, not leaps
				for d in p.discs(): for e in q.discs():
					var o: float = d[1] + e[1] - p._disc_at(d, p.position, p.rotation.y).distance_to(q._disc_at(e, q.position, q.rotation.y))
					if o > 0.05:
						if o > 0.12: M.deep = M.get("deep", 0) + 1
						if o > 0.15 and not M.has("deep_log"):
							M.deep_log = [M.frames, _log[p].duplicate(), _log[q].duplicate()]
							print("DEEP %.2f " % o, M.deep_log, " yaw %.2f>%.2f %.2f>%.2f pivots %s %s stuck %.1f %.1f moving %s %s to %s %s speed %.2f %.2f" % [p.rotation.y, p.turn_to, q.rotation.y, q.turn_to, p._pivot, q._pivot, p._stuck, q._stuck, p.moving, q.moving, p._to, q._to, p._speed, q._speed])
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
## Smooth bodies: no broken numbers, no wobbling between two headings, no joint that jumps.
var _mo := {}                     # pet -> {yaw, dir, flips: [times], P: joints, v: speeds}
var clock := 0.0
const NAMES := ["hips", "back", "ribs", "chest", "paw fl", "paw fr", "paw bl", "paw br", "head", "tail tip"]
## A bubble is whole on the screen, or its cat is not on it and there is no bubble at all.
var st_out := {}
func bubble_law(p: Pet) -> void:
	var cam := get_viewport().get_camera_3d()
	if not is_instance_valid(p.bub) or not cam or p.bub.is_queued_for_deletion(): return
	var view := get_viewport().get_visible_rect()
	M.bubbles = M.get("bubbles", 0) + 1
	st_out[p] = 0 if p.on_screen(cam) else st_out.get(p, 0) + 1
	if st_out[p] > 20 and p.bub.grow > 0.0: M.bub_off = M.get("bub_off", 0) + 1
	if p.bub.grow > 0.0 and not p.bub.out:
		for q in p.bub.outline(26.0 if p.bub.star else 17.0, 1.0): if not view.has_point(p.bub.position + q): M.bub_cut = M.get("bub_cut", 0) + 1; break
var st_zzz := {}
func motion(p: Pet) -> void:
	var dt := minf(get_process_delta_time(), 0.05)
	if p == h.pets[0]: clock += dt
	if not (p.position.is_finite() and is_finite(p.rotation.y) and is_finite(p.turn_to) and p.a.skel.get_bone_global_pose(p.a.bone_at.keys().size() - 1).is_finite()): M.nan = M.get("nan", 0) + 1
	if p.lock != "" and p.bub != null and not p.bub.is_queued_for_deletion() and not p.bub.has_meta("scene"): M.locked_talk = M.get("locked_talk", 0) + 1
	if p.lock != "": poke_at(p)
	bubble_law(p)
	if p.a.emotes.has(5) and (p.moving or p.a.mood != "asleep"):      # a "zzz" over a cat that is up
		st_zzz[p] = st_zzz.get(p, 0) + 1
		if st_zzz[p] > 2: M.awake_zzz = M.get("awake_zzz", 0) + 1
	else: st_zzz[p] = 0
	if p.a.pose == null or dt <= 0.0: return
	var J: Array = p.a.pose.sp + p.a.pose.paw + [p.a.pose.head, p.a.pose.tail[6]]
	J = J.map(func(v): return v + Vector3(0, 0, p.a.hop))
	var fresh := not _mo.has(p)
	var st: Dictionary = _mo.get_or_add(p, {"yaw": p.rotation.y, "dir": 0, "flips": [], "J": J, "hr": p.a.pose.hr, "v": [], "w": 0.0, "anim": p.a.anim, "air": false})
	var w := angle_difference(st.yaw, p.rotation.y) / dt
	st.yaw = p.rotation.y
	if absf(w) > 0.35:
		var d := int(signf(w))
		if st.dir != 0 and d != st.dir: st.flips.append(clock)
		st.dir = d
	st.flips = st.flips.filter(func(c): return clock - c < 1.0)
	if st.flips.size() > M.get("flips", 0): M.flips_who = "%s moving %s pivot %s lock %s at %s" % [p.a.anim, p.moving, p._pivot, p.lock, p.position.snappedf(0.01)]
	M.flips = maxi(M.get("flips", 0), st.flips.size())
	var air: bool = not p._hop.is_empty() or p.a.air_k >= 0 or p.a.anim in ["pounce", "slap", "shake"]
	var fast: bool = p.a.anim in ["run", "walk"]
	if fast or p.a.anim == "bat": st.legs = clock              # legs in full swing may stop as quickly as they move
	if st.v.size() and not (air or st.air):
		for i in J.size():
			var v: Vector3 = (J[i] - st.J[i]) / dt
			var sp := v.length()
			if sp > M.get("joint", 0.0):
				M.joint = sp
				M.joint_who = "%s %s after %s%s" % [NAMES[i], p.a.anim, st.anim, " lock " + p.lock if p.lock != "" else ""]
			# a snap is one frame far from the one before it: the joint was still, and is suddenly elsewhere
			if (v - st.v[i]).length() * dt > (0.11 if fast or clock - st.get("legs", -9.0) < 0.4 else 0.08) * maxf(1.0, dt * 60.0):
				M.snaps = M.get("snaps", 0) + 1
				var k := "%s in %s after %s" % [NAMES[i], p.a.anim, st.anim]
				M.snap_who = M.get("snap_who", {})
				if arg("why", "") != "": print("SNAP ", k, " v ", v, " was ", st.v[i], " J ", J[i], " was ", st.J[i], " hips ", J[0], " was ", st.J[0], " blend ", p.a._blend, " hop ", p.a.hop, " mode ", h.mode)
				M.snap_who[k] = maxf(M.snap_who.get(k, 0.0), snappedf((v - st.v[i]).length() * dt, 0.001))
		var hw: float = (p.a.pose.hr - st.hr).length() / dt
		if hw > M.get("nod", 0.0):
			M.nod = hw
			M.nod_who = "%s after %s blend %.2f" % [p.a.anim, st.anim, p.a._blend]
		if (hw - st.w) * dt > 0.11 * maxf(1.0, dt * 60.0): M.twitch = M.get("twitch", 0) + 1; M.twitch_who = "%s after %s blend %.2f by %.2f" % [p.a.anim, st.anim, p.a._blend, (hw - st.w) * dt]
		st.w = hw
	if not fresh: st.v = range(J.size()).map(func(i): return (J[i] - st.J[i]) / dt)
	st.J = J
	st.hr = p.a.pose.hr
	if st.anim != p.a.anim and p.a._blend > 0.5: st.anim = p.a.anim
	st.air = air
## Everything idle tries to get at a cat a scene is holding, every single frame. Nothing may come of it.
func poke_at(p: Pet) -> void:
	M.held = M.get("held", 0) + 1
	var was := [p.a.anim, p._pivot, p.a.look_at_point, p.moving, p.bub, p.a.mood, p.turn_to, p.game]
	var tt := p.think_t
	p.think_t = 0.0
	p.think()
	p.say("ic_play")
	p.speak("nebo")
	p.gaze(Vector3(3, 3, 3))
	p.think_t = tt
	if was != [p.a.anim, p._pivot, p.a.look_at_point, p.moving, p.bub, p.a.mood, p.turn_to, p.game] or p.auto:
		M.broke = M.get("broke", 0) + 1
		M.broke_who = "%s lock %s auto %s" % [p.a.anim, p.lock, p.auto]
func report(n: String) -> void:
	print("  ", n, " ", M)
	ok(M.get("nan", 0) == 0, "%s: broken numbers in %d frames" % [n, M.get("nan", 0)])
	ok(M.get("flips", 0) <= 4, "%s: heading turns back at most %d times a second %s" % [n, M.get("flips", 0), M.get("flips_who", "")])
	ok(M.get("snaps", 0) == 0, "%s: joints that jump %d %s (fastest %.1f m/s, %s)" % [n, M.get("snaps", 0), M.get("snap_who", ""), M.get("joint", 0.0), M.get("joint_who", "")])
	ok(M.get("twitch", 0) == 0, "%s: head twitches %d %s (fastest nod %.1f rad/s)" % [n, M.get("twitch", 0), M.get("twitch_who", ""), M.get("nod", 0.0)])
	ok(M.get("awake_zzz", 0) == 0, "%s: zzz over a cat that is up %d" % [n, M.get("awake_zzz", 0)])
	ok(M.get("bub_cut", 0) == 0 and M.get("bub_off", 0) == 0, "%s: bubbles in %d frames, cut off %d, without their cat %d" % [n, M.get("bubbles", 0), M.get("bub_cut", 0), M.get("bub_off", 0)])
	ok(M.get("locked_talk", 0) == 0, "%s: idle bubbles during a scene %d" % [n, M.get("locked_talk", 0)])
	ok(M.get("broke", 0) == 0, "%s: idle ideas, glances and bubbles that got through a scene's hold %d of %d frames %s" % [n, M.get("broke", 0), M.get("held", 0), M.get("broke_who", "")])
	# the measuring circles are 15 % wider than the cats: up to 12 cm is a brush of fur
	ok(M.get("deep", 0) <= M.frames * 0.002 and M.get("cats", 0) <= M.frames * 0.02, "%s: cats overlap in %d (brush in %d) of %d frames, deepest %.2f m %s" % [n, M.get("deep", 0), M.get("cats", 0), M.frames, M.get("cats_max", 0.0), M.get("cats_who", "")])
	ok(M.get("inside", 0) == 0, "%s: inside furniture in %d frames (closest %.2f m) %s" % [n, M.get("inside", 0), M.get("gap_min", 9.0), M.get("inside_who", "")])
	ok(M.get("crab", 0) <= M.get("steps", 0) * 0.01, "%s: sideways steps %d of %d" % [n, M.get("crab", 0), M.get("steps", 0)])
	ok(M.get("jumps", 0) == 0, "%s: teleports %d %s" % [n, M.get("jumps", 0), M.get("jump_who", "")])
	ok(M.get("paws", 0) == 0 and M.get("under", 0) == 0, "%s: paws under the floor %d" % [n, M.get("paws", 0)])
	M = {}
	_last = {}
	_mo = {}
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
	_mo = {}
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

# ------------------------------------------------------------------ pouring, measured
## Every drink into every bowl, the finger wandering all over: the stream must leave the very lip of the jug, and land in the bowl.
func pour() -> void:
	Engine.time_scale = float(arg("speed", "1"))
	for id in Data.by_cat.bowl if arg("scene", "") == "" else Array(arg("scene", "").split("+")):
		await world([randi() % 8], [30], [], [])
		State.s.bowl = id
		h.leave(); h.queue_free(); await get_tree().process_frame
		h = Main.make("home"); Main.me.scr = h; Main.me.add_child(h); h.setup()
		for drink in ["water", "food_milk", "food_cocoa"]:
			var R := {"frames": 0, "off": 0.0, "above": 0.0, "out": 0.0, "level": 0.0, "tilt": [9.0, 0.0], "high": [9.0, 0.0], "beside": 0, "dry": 0}
			var last := [-1.0]
			if drink == "water": h.water()
			else:
				h.food()
				h.tray.queue_free()
				h.tray = null
				h.play_scene("feeding", {"id": drink})
			var t := 0.0
			while h.mode != "" and t < 40.0 and is_instance_valid(h.act) and h.act.step == 1:
				await get_tree().process_frame
				if not is_instance_valid(h.act): break
				var a: Node3D = h.act
				t += minf(get_process_delta_time(), 0.05)
				h.hold = fmod(t, 3.1) < 2.6
				h.finger = h.cam.unproject_position(a.mouth() + Vector3(sin(t * 2.3) * 0.85, 0.75 + 0.65 * sin(t * 1.7), 0.15))
				_measure(a, R, last)
			ok(R.frames > 40 and R.off < 0.020 and R.above < 0.012 and R.out <= 0.0 and R.level < 0.012 and R.beside == 0, "%s into %s: %d frames, tilt %.0f to %.0f degrees, %.2f to %.2f m up; stream leaves at most %.1f mm from the lip, lands %.0f mm inside the rim or more, %.1f mm from the water's surface; outside the jug %d" % [drink, id, R.frames, rad_to_deg(R.tilt[0]), rad_to_deg(R.tilt[1]), R.high[0], R.high[1], R.off * 1000, -R.out * 1000, R.level * 1000, R.beside])
			while h.mode != "": h.stop_mode()
			await wait(0.2)
	Engine.time_scale = 1
func _measure(a: Node3D, R: Dictionary, _last_: Array) -> void:
	if a.stream == null or not a.stream.visible or not is_instance_valid(a.tool): return
	R.frames += 1
	R.tilt = [minf(R.tilt[0], a.tilt), maxf(R.tilt[1], a.tilt)]
	# the first ring of the stream as it is really drawn, against the mesh of the jug as it really stands
	var V: PackedVector3Array = (a.stream.skin.mesh as ImmediateMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if a.stream.skin.mesh.get_surface_count() else PackedVector3Array()
	if V.is_empty(): return
	var first := Vector3.ZERO
	for j in 9: first += a.stream.global_transform * V[j * 6]
	first /= 9.0
	var mi: MeshInstance3D = a.tool if a.tool is MeshInstance3D else a.tool.find_children("*", "MeshInstance3D", true, false)[0]
	var W: PackedVector3Array = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var near := 9.0
	var side: float = -a.side                                    # the way it leans
	var top := -9.0
	for w in W:
		var q: Vector3 = mi.global_transform * w
		near = minf(near, q.distance_to(first))
	R.off = maxf(R.off, near)
	R.beside += 1 if near > 0.025 else 0
	var c: Vector3 = a.mouth()
	R.high = [minf(R.high[0], first.y - c.y), maxf(R.high[1], first.y - c.y)]
	var end: Vector3 = a.stream.at(1.0)
	var rim: float = a.bowl.get_meta("mouth_r")
	R.out = maxf(R.get("out") if R.has("seen") else -9.0, Vector2(end.x - c.x, end.z - c.z).length() - rim * 0.60)      # the flat inner floor
	R.seen = true
	R.level = maxf(R.level, absf(end.y - c.y - a.level(a.amt)))
# ------------------------------------------------------------------ strips for the evidence folder
func cut(p: Vector3, half: float, w := 480) -> void:              # a piece of the real picture round a place in the room
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var c: Vector2 = h.cam.unproject_position(p)
	var r: float = absf(h.cam.unproject_position(p + h.cam.global_basis.y * half).y - c.y)
	var k: float = float(im.get_height()) / h.size().y
	im = im.get_region(Rect2i(Vector2i((c - Vector2(r, r)) * k), Vector2i(int(r * 2 * k), int(r * 2 * k))).intersection(Rect2i(0, 0, im.get_width(), im.get_height())))
	var sq := Image.create(maxi(im.get_width(), im.get_height()), maxi(im.get_width(), im.get_height()), false, im.get_format())
	sq.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i((sq.get_width() - im.get_width()) / 2, 0))
	sq.resize(w, w, Image.INTERPOLATE_LANCZOS)
	tiles.append(sq)
func strip_food() -> void:
	for q in [[0, "food_kibble"], [4, "food_ramen"], [1, "food_cocoa"]]:
		await world([q[0]], [30], [], [["rug_round", 0.0, 0.7]])
		var at := {}
		h.food(); h.tray.queue_free(); h.tray = null
		h.play_scene("feeding", {"id": q[1]})
		var t := 0.0
		while h.mode != "" and t < 40.0:
			await get_tree().process_frame
			if not is_instance_valid(h.act): break
			t += get_process_delta_time()
			finger("food", t, get_process_delta_time())
			var a: Node3D = h.act
			var mid: Vector3 = (a.mouth() + h.me.position) * 0.5 + Vector3(0, 0.55, 0)
			for m in [["go", t > 0.45], ["sit", a.here and a.amt < 0.2], ["pour", a.amt > 0.55 and a.step == 1], ["down", h.me.a.anim == "chew" and a.eaten < 0.0 and h.me.a._blend > 0.4], ["b1", a.eaten > 0.15], ["b2", a.eaten > 0.5], ["b3", a.eaten > 0.82], ["lick", h.me.a.anim == "lick" and h.me.a._blend > 0.9]]:
				if m[1] and not at.has(m[0]):
					at[m[0]] = 1
					await cut(mid, 0.95)
					break
		while tiles.size() % 8: tiles.append(tiles[-1])
	save(8, "qa_v3_care_feeding")
func strip_water() -> void:
	for q in [[2, "water", "bowl_pink"], [6, "food_milk", "bowl_moon"], [5, "food_cocoa", "bowl_wood"]]:
		await world([q[0]], [30], [], [["rug_round", 0.0, 0.7]])
		State.s.bowl = q[2]
		h.leave(); h.queue_free(); await get_tree().process_frame
		h = Main.make("home"); Main.me.scr = h; Main.me.add_child(h); h.setup()
		if q[1] == "water": h.water()
		else:
			h.food(); h.tray.queue_free(); h.tray = null
			h.play_scene("feeding", {"id": q[1]})
		var t := 0.0
		var n := 0
		while h.mode != "" and t < 30.0 and n < 6:
			await get_tree().process_frame
			t += get_process_delta_time()
			var a: Node3D = h.act
			h.hold = a.here or t > 4.0
			h.finger = h.cam.unproject_position(a.mouth() + Vector3(sin(t * 2.0) * 0.4, 0.70 + 0.2 * sin(t * 3.0), 0.15))
			if a.amt > [0.0, 0.12, 0.35, 0.6, 0.82, 0.97][n] and a.stream.visible:
				n += 1
				await cut(a.mouth() + Vector3(0, 0.45, 0), 0.62)
		while tiles.size() % 6: tiles.append(tiles[-1])
		while h.mode != "": h.stop_mode()
	save(6, "qa_v3_care_water")
func talk() -> void:
	await world([5, 6, 7], [30, 30, 30])
	await wait(1.0)
	var L := [["word_0", "word_2", "word_6"], ["ic_food", "ic_play+ic_love", "food_salmon+ic_love"], ["ic_water", "ic_sleep", "ic_angry"], ["ic_bath", "ic_treat", "ic_love+ic_star"]]
	for l in L:
		for i in 3:
			h.pets[i].auto = false
			h.pets[i].say(l[i], 5, true)
		if l != L[-1]:                          # one cat at the very edge of the picture, at the end one outside it
			var cam := get_viewport().get_camera_3d()
			var q: Pet = h.pets[1]
			for k in 200:
				var at := cam.unproject_position(q.a.head_pos()).x
				if absf(at - 90.0) < 8.0: break
				q.position.x += clampf((90.0 - at) * 0.002, -0.05, 0.05)
				await get_tree().process_frame
		else: h.pets[1].position.x -= 1.2
		await wait(0.9)
		for p in h.pets: bubble_law(p)
		await snap(540)
	ok(M.get("bub_cut", 0) == 0, "no bubble is cut off")
	ok(h.pets[1].bub == null or h.pets[1].bub.grow <= 0.0, "no bubble for a cat off the screen")
	save(4, "qa_v3_care_bubbles")
func settings_() -> void:
	await world([0, 5], [30, 30])
	State.s.coins = 120
	h.leave(); h.queue_free(); h = null
	Main.me.scr = null
	Main.me.go("settings", null, true)
	await wait(0.8)
	var S: Screen = Main.me.scr
	var sc: ScrollContainer = S.ui.find_children("*", "ScrollContainer", true, false)[0]
	sc.scroll_vertical = 9999
	S.code_box.text = "MotherLode"
	await wait(0.3)
	await snap(500)
	S.cheat()
	await wait(0.35)
	await snap(500)
	await wait(2.6)
	S.code_box.text = "getrare"
	S.cheat()
	await wait(0.45)
	await snap(500)
	save(3, "qa_v3_care_cheats")
	await wait(3.5)
	S.reset()
	await wait(0.6)
	await snap(500)
	Main.me.close_sheet()
	S._sure()
	await wait(0.6)
	await snap(500)
	var b: Array = Main.me.dialogs.find_children("*", "Button", true, false).filter(func(q): return "Reset Everything" in q.text)
	ok(b.size() == 1, "the second step has the brief's button")
	b[0].pressed.emit()
	await wait(2.2)
	await snap(500)
	ok(not State.has_cat() and Main.me.name_now == "hatch" and State.s.force_rare, "after it: no cats, the comet's opening, the promise kept")
	save(3, "qa_v3_care_reset")
## A tap on the arcade cabinet opens the mini games, also while the cat is busy walking or in a bad mood.
func arcade() -> void:
	for grump in [false, true]:
		await world([0], [30], [], [["polybius", 0.9, -0.9]])
		h.me.c.grump = grump
		if h.room.things.is_empty(): return ok(false, "the cabinet stands in the room")
		var n: Node3D = h.room.things[0]
		if not grump: h.me.walk_to(Vector3(-1, 0, 0.8))
		await wait(0.5)
		Main.me.name_now = "home"
		h._tap(h.cam.unproject_position(n.to_global(Data.bounds("polybius").get_center())))
		await wait(1.2)
		ok(Main.me.name_now == "games", "tap on the arcade cabinet opens the mini games (grumpy: %s)" % grump)
		h = null
		if is_instance_valid(Main.me.scr):
			Main.me.scr.leave()
			Main.me.scr.queue_free()
			Main.me.scr = null
