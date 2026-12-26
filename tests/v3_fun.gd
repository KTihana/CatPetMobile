extends Node
## Pictures of the things to come back for, taken on the real screens.
##   --resolution 540x960 -- --save=build/fun --test=v3_fun --only=card,tricks,...
var only := ""
func _ready() -> void:
	seed(5)
	await get_tree().process_frame
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.trim_prefix("--only=")
	for n in ["card", "tricks", "toys", "wand", "butterfly", "moth", "neighbour", "storm", "birds", "trophy", "camera", "scrap", "diary"]:
		if only != "" and not n in only.split(","): continue
		print("== " + n)
		await call("_" + n)
		clear()
		State.wx_force = 0
		State.day_force = 0.8
		State.time_shift = 0
	print("V3 FUN: done")
	get_tree().quit()
func clear() -> void:
	while Main.me.dialogs.get_child_count(): Main.me.close_sheet()
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func world(n := 1, where := "room") -> void:
	clear()
	State.fresh()
	for i in n:
		var c: Dictionary = State.hatch([1, 3, 5][i])
		c.born = State.now() - 86400 * 20 - i
		c.name = ["Miso", "Spooks", "Luna"][i]
		c.at = where
		c.seen_grown = 2
		for k in 6: c.need[k] = 85.0
	State.s.active = 0
	State.s.hello = State.today()
	State.s.gift = State.now()
	State.s.coins = 640
	for t in ["toy_yarn", "toy_ball", "toy_mouse", "toy_wand", "toy_cyber"]: State.give(t)
	State.give("treat_fish", 9)
	if where != "room":
		State.s.coins = 5000
		Room.unlock(where)
		State.s.where = where
func home() -> Screen:
	Main.me.go("home", null, true)
	await wait(1.0)
	for i in 30:
		if not Main.me.busy and Main.me.scr.name != "": break
		await get_tree().process_frame
	return Main.me.scr
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://evidence/qa_v3_fun_%s.png" % n)
	print("  saved ", n)
func sheet_of(names: Array, out: String) -> void:           # several moments side by side
	var L := names.map(func(n): return Image.load_from_file("res://evidence/qa_v3_fun_%s.png" % n))
	var w: int = L[0].get_width()
	var o := Image.create(w * L.size(), L[0].get_height(), false, Image.FORMAT_RGB8)
	for i in L.size():
		L[i].convert(Image.FORMAT_RGB8)
		o.blit_rect(L[i], Rect2i(Vector2i.ZERO, L[i].get_size()), Vector2i(w * i, 0))
	o.save_png("res://evidence/qa_v3_fun_%s.png" % out)
	for n in names: DirAccess.remove_absolute(ProjectSettings.globalize_path("res://evidence/qa_v3_fun_%s.png" % n))
func wishes(L: Array) -> void:
	Wishes.today()
	State.s.wishes.list = L.map(func(q): return {"cat": Wishes.key(State.cat()), "kind": q[0], "id": q[1], "done": false, "shown": false})

func _card() -> void:
	world(2)
	wishes([["fed", "food_sushi"], ["game", "tower"]])
	var h := await home()
	await wait(1.5)
	await shot("a")
	h.fun.wish_sheet()
	await wait(0.6)
	await shot("b")
	clear()
	State.note("fed", "food_sushi")
	await wait(1.75)
	await shot("c")
	sheet_of(["a", "b", "c"], "wishes")
func _tricks() -> void:
	world(1)
	State.cat().bond = 9999.0 if State.cat().has("bond") else 0.0
	State.cat().born -= 1
	var b := Tricks.book(State.cat())
	b.sitpretty = 3.0
	b.spin = 1.0
	var h := await home()
	h.fun.tricks()
	await wait(3.2)
	await shot("a")
	h.act.pick("spin")
	await wait(0.95)
	await shot("b")
	h.act.go()
	await wait(0.75)
	await shot("c")
	await wait(3.0)
	sheet_of(["a", "b", "c"], "tricks_learn")
	for q in [["sitpretty", 1.2], ["rollover", 0.95], ["playdead", 2.0]]:
		b[q[0]] = 3.0
		h.act.menu()
		await wait(0.3)
		h.act.pick(q[0])
		await wait(q[1] + 0.25)
		await shot(q[0])
		await wait(3.5)
	h.act.menu()
	await wait(0.3)
	h.act.pick("highfive")
	await wait(1.5)
	await shot("five1")
	h.finger = h.act.paw() + Vector2(20, -20)
	h.hold = true
	h.act.press()
	await wait(0.25)
	await shot("five2")
	h.hold = false
	sheet_of(["sitpretty", "rollover", "playdead", "five1", "five2"], "tricks_poses")
	h.stop_mode()
func _toys() -> void:
	world(2)
	var h := await home()
	h.fun.toys.open()
	await wait(0.4)
	await shot("a")
	h.fun.toys.shut()
	h.fun.toys.take_out("toy_yarn")
	await wait(1.4)
	var t: Node3D = h.fun.toys
	t.flick(Vector3(1.6, 0, 0.9))
	var far := 0.0
	await wait(0.35)
	await shot("b")
	for n in ["c", "d"]:                                        # the very moment of a slap
		for i in 1500:
			await get_tree().process_frame
			if t.hunters.is_empty() and i % 60 == 59: t.flick(Vector3(1.4 if n == "c" else -1.6, 0, 0.5))
			if t.hunters.any(func(k): return k.p.a.anim == "slap" and k.p.a.phase > 0.36 and k.p.a.phase < 0.56) and not h.pets.any(func(q): return t.hides(q)): break
		await shot(n)
		await wait(0.6)
	sheet_of(["a", "b", "c", "d"], "floor_toys")
	var off := 0
	var who := {}
	var gone := 0                                               # normal play for 40 seconds: how often is the toy behind a cat?
	var all := 0
	var slaps := 0
	var back := 0
	var was: int = t.bats
	for i in 2400:
		await get_tree().process_frame
		if i % 240 == 0: t.flick(Vector3(randf_range(-3, 3), 0, randf_range(-1.5, 2)))
		var hid: bool = h.pets.any(func(q): return t.hides(q))
		all += 1
		gone += int(hid)
		if hid: who['chaser' if h.pets.any(func(q): return t.hides(q) and q.lock == 'toys') else 'walker' if h.pets.any(func(q): return t.hides(q) and q.moving) else 'sitter'] = who.get('chaser' if h.pets.any(func(q): return t.hides(q) and q.lock == 'toys') else 'walker' if h.pets.any(func(q): return t.hides(q) and q.moving) else 'sitter', 0) + 1
		var sx: float = h.cam.unproject_position(t.toy.global_position).x / h.size().x
		off += int(sx < 0.03 or sx > 0.97)
		if t.bats > was:
			slaps += 1
			back += int(t.hunters.any(func(k): return k.p.a.anim == "slap" and t.hides(k.p)))
		was = t.bats
	print("  yarn hidden by a cat in %d of %d frames; %d slaps, %d of them hidden; off screen %d %s" % [gone, all, slaps, back, off, who])
	for id in ["toy_ball", "toy_cyber", "toy_mouse"]:          # a hundred hard throws: nothing leaves the room or rests inside furniture
		t.take_out(id)
		await wait(0.2)
		var worst := 9.0
		for k in 25:
			t.flick(Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)))
			for i in 24:
				await get_tree().process_frame
				if not is_instance_valid(t.toy): break
				worst = minf(worst, Pet.raw_gap(Vector2(t.toy.position.x, t.toy.position.z)) - t.r)
				far = maxf(far, maxf(absf(t.toy.position.x) - 2.5, t.toy.position.z - 1.62))
		print("  %s deepest in furniture %.3f, furthest out %.3f" % [id, worst, far])
	t.away(false)
func _wand() -> void:
	world(1)
	var h := await home()
	h.fun.toys.take_out("toy_wand")
	var z: Vector2 = h.size()
	h.press(0, z * Vector2(0.5, 0.35))
	for i in 250:
		var p := z * Vector2(0.5 + 0.28 * sin(i * 0.13), 0.42 + 0.06 * sin(i * 0.31))
		h.drag(0, p, p - h.finger)
		await get_tree().process_frame
		if i == 165: await shot("a")
		if i == 225: await shot("b")
	h.release(0, h.finger)
	sheet_of(["a", "b"], "wand")
func visitor(n: String, times: Array) -> void:
	var h := await home()
	h.fun.events.start(n)
	var names := []
	var was := 0.0
	for i in times.size():
		await wait(times[i] - was)
		was = times[i]
		await shot("v%d" % i)
		names.append("v%d" % i)
	sheet_of(names, n)
func _butterfly() -> void:
	world(1)
	State.day_force = 0.9
	var h := await home()
	h.fun.events.start("butterfly")
	await wait(1.6)
	await shot("v0")
	await wait(3.6)
	await shot("v1")
	h.fun.events.misses = 9
	h.fun.events.part_t = 10.0
	for i in 200:
		await wait(0.05)
		if h.fun.events.part == 2 and h.fun.events.greeted: break
	await wait(0.5)
	await shot("v2")
	sheet_of(["v0", "v1", "v2"], "butterfly")
func _moth() -> void:
	world(1)
	State.day_force = 0.0
	await visitor("moth", [2.0, 5.0, 7.0])
func _neighbour() -> void:
	world(1)
	State.day_force = 0.9
	await visitor("neighbour", [1.3, 4.6, 8.2])
func _storm() -> void:
	world(1)
	State.wx_force = 5
	var h := await home()
	h.fun.events.start("storm")
	await wait(2.6)
	await shot("v0")
	h.fun.events.hug = 0.8
	await wait(0.8)
	await shot("v1")
	h.fun.events.hug = 1.1
	await wait(0.9)
	await shot("v2")
	sheet_of(["v0", "v1", "v2"], "storm")
func _birds() -> void:
	world(1, "nook")
	State.day_force = 0.9
	var h := await home()
	var f: Node3D = h.fun.events.feeder()
	print("  feeder ", f)
	if f == null: return
	h.fun.events.land("bird_robin", f)
	await wait(0.9)
	await shot("v0")
	await wait(3.6)
	await shot("v1")
	sheet_of(["v0", "v1"], "birds")
func _trophy() -> void:
	world(1)
	await home()
	load("res://src/v3/moments.gd").trophy(["trophy_tower", "medal_tower"])
	await wait(1.4)
	await shot("a")
	clear()
	load("res://src/v3/moments.gd").trophy(["medal_tower"])
	await wait(1.4)
	await shot("b")
	clear()
	load("res://src/v3/moments.gd").badge("bff")
	await wait(1.4)
	await shot("c")
	sheet_of(["a", "b", "c"], "awards")
func _camera() -> void:
	world(2)
	State.cat().wear = {"head": "beret", "neck": "bow_red"}
	State.s.prompts = {"day": State.today(), "list": [{"id": "two", "done": false}, {"id": "nap", "done": false}]}
	Main.me.go("camera", null, true)
	await wait(1.2)
	var c := Main.me.scr
	await shot("a")
	c.join(State.s.cats[1])
	await wait(0.8)
	await shot("b")
	c.snap()
	await wait(2.4)
	await shot("c")
	sheet_of(["a", "b", "c"], "camera")
func _scrap() -> void:
	world(2)
	State.s.frames = ["ribbon", "ice", "stars", "film"]
	for i in Stickers.all(): Stickers.give(i)
	var h := await home()
	await wait(0.5)
	var im: Image = await h.picture()
	var S = load("res://src/v3/scrapbook.gd")
	var e: Control = S.decorate(im, "Miso, 26 Dec", State.cat())
	await wait(0.3)
	var L := Stickers.all()
	var at := [Vector2(150, 160), Vector2(720, 190), Vector2(140, 800), Vector2(700, 790), Vector2(430, 110)]
	for i in mini(5, L.size()):
		e._add(L[i])
		e.paper.stickers[-1].p = at[i]
		e.paper.stickers[-1].s = [1.2, 1.0, 1.35, 1.1, 0.8][i]
	e._again()
	await wait(0.3)
	await shot("a")
	e.tab = 1
	e.paper.frame = "night"
	e._tray()
	e._again()
	await wait(0.3)
	await shot("b")
	sheet_of(["a", "b"], "scrapbook")
	var fr := []                                               # every frame, developed
	for f in e.Print.FRAMES:
		e.paper.frame = f
		fr.append(await e.paper.develop(360))
	var o := Image.create(360 * 5, fr[0].get_height() * 2, false, Image.FORMAT_RGB8)
	for i in fr.size(): o.blit_rect(fr[i], Rect2i(Vector2i.ZERO, fr[i].get_size()), Vector2i(360 * (i % 5), fr[0].get_height() * (i / 5)))
	o.save_png("res://evidence/qa_v3_fun_frames.png")
	e.paper.frame = "blush"
	await e._save()
	await wait(0.3)
	print("  diary has ", State.s.diary.size(), " framed ", State.s.diary[-1].has("frame"))
func _diary() -> void:
	world(2)
	State.s.badges = ["fashion", "bff", "tower"]
	State.s.stats.wish = 7
	var h := await home()
	var im: Image = await h.picture()
	for i in 4: State.remember("photo", "Miso at home", State.cat(), im)
	h.diary()
	await wait(0.6)
	await shot("a")
	clear()
	load("res://src/v3/badge_view.gd").show(1, h)
	await wait(0.6)
	await shot("b")
	clear()
	load("res://src/v3/badge_view.gd").show(2, h)
	await wait(0.6)
	await shot("c")
	sheet_of(["a", "b", "c"], "diary")
