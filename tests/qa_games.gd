extends "res://tests/qa_shots.gd"
## Pictures of the games and the opening:  --test=qa_games -- --only=qa_games,qa_hatch
func _ready() -> void:
	var only := "qa_games,qa_hatch"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.trim_prefix("--only=")
	State.fresh()
	State.hatch(0)
	State.cat().grown = 2
	for k in only.split(","): await call(k)
	get_tree().quit()
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func game(g: String, times: Array, arg: Variant = null) -> Array:
	seed(5)
	await Main.me.go("game:" + g, arg, true)
	Main.me.fade.color.a = 0
	var s: Game = Main.me.scr
	s.auto = true
	var o := []
	var t0 := s.time
	for t in times:
		while s.time - t0 < t and s.state != 2: await get_tree().process_frame
		o.append(await snap())
	return o
func qa_games() -> void:
	var t := []
	for g in [["zoomies", [3.4, 9.0]], ["tower", [4.0, 12.0]], ["duel", [2.6, 5.2]], ["crashy", [3.0, 9.0]]]: t += await game(g[0], g[1])
	save([t[0], t[2], t[4], t[6], t[1], t[3], t[5], t[7]], 4, "qa_games")
func one() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--game="):
		var g := a.trim_prefix("--game=")
		save(await game(g, [1.2, 2.5, 4.0, 6.0, 8.0, 11.0, 15.0, 20.0], "friends" if g == "duel" and "--two" in OS.get_cmdline_user_args() else null), 4, "g_" + g)
func qa_hatch() -> void:
	await Main.me.go("hatch", null, true)
	Main.me.fade.color.a = 0
	var h: Screen = Main.me.scr
	h.force = 0
	var t := []
	await wait(1.2)
	t.append(await snap())
	while h.step != 2: await get_tree().process_frame
	await wait(0.4)
	t.append(await snap())
	h.q = 3
	h.answer(0)
	while h.t < 2.3: await get_tree().process_frame
	t.append(await snap())
	while h.t < 3.25: await get_tree().process_frame
	t.append(await snap())
	while h.step != 4: await get_tree().process_frame
	await wait(0.22)
	t.append(await snap())
	while h.step != 5: await get_tree().process_frame
	await wait(0.6)
	t.append(await snap())
	for i in 2:
		h.crack()
		await wait(0.16)
		if i == 1: t.append(await snap())
		await wait(0.7)
		if i == 0: t.append(await snap())
	t.append(await snap())
	h.crack()
	await wait(0.2)
	t.append(await snap())
	while h.step != 7: await get_tree().process_frame
	await wait(0.1)
	t.append(await snap())
	await wait(1.2)
	t.append(await snap())
	save(t, 4, "qa_hatch")
func screens() -> void:
	var t := []
	await Main.me.go("splash", null, true)
	Main.me.fade.color.a = 0
	await wait(1.1)
	t.append(await snap())
	Main.me.scr.done = true
	await Main.me.go("games", null, true)
	await wait(0.5)
	t.append(await snap())
	var c := State.read_postcard(State.postcard())
	c.from = "77"
	c.kind = 4
	c.name = "Spooks"
	await Main.me.go("meet", c, true)
	await wait(5.0)
	t.append(await snap())
	save(t, 3, "g_screens")
## The question before a duel, from Play and from the town, and each answer.
func choose() -> void:
	var t := []
	for from in ["games", "town"]:
		await Main.me.go(from, null, true)
		Main.me.fade.color.a = 0
		await wait(0.8)
		if from == "town":
			for i in Main.me.scr.BL.size(): if Main.me.scr.BL[i][2] == "game:duel": Main.me.scr.go_in(i)
		else: load("res://src/games/duel.gd").choose("games")
		await wait(0.5)
		t.append(await snap())
		var bs: Array = Main.me.dialogs.get_child(-1).find_children("*", "Button", true, false).filter(func(b): return b.size.x > 600)
		print("choices from ", from, ": ", bs.size())
		bs[1].pressed.emit()
		await wait(1.5)
		print("two players: ", Main.me.name_now, " ", Main.me.scr.two, " dialogs ", Main.me.dialogs.get_child_count())
		t.append(await snap())
		Main.me.scr.quit()
		await wait(1.5)
		print("back at ", Main.me.name_now)
	save(t, 4, "g_choose")
## Every look of the tower:  --only=themes
func themes() -> void:
	var o := []
	for i in 5:
		await Main.me.go("game:tower", null, true)
		Main.me.fade.color.a = 0
		var s: Game = Main.me.scr
		s.auto = true
		await wait(0.6)
		var f := i * 25 + 6
		s.sim.floor_i = f
		s.sim.best = f
		s.sim.p = Vector2(s.sim.plat(f).x, f * s.sim.GAP)
		s.climb = 0.0
		s.cam_y = s.sim.p.y
		await wait(1.6)
		o.append(await snap())
	save(o, 5, "g_themes")
## v3 pictures: the tower's controls, and every moment of a Paw Duel.  --only=v3_tower,v3_duel,v3_two
func finger(i: int, x: float, y: float, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = Vector2(x, y) * Main.me.scr.size()
	e.pressed = on
	get_viewport().push_input(e, true)
func v3_tower() -> void:
	seed(5)
	var t := []
	await Main.me.go("game:tower", null, true)
	Main.me.fade.color.a = 0
	await wait(1.25)
	t.append(await snap())
	finger(0, 0.8, 0.8, true)
	await wait(0.35)
	t.append(await snap())
	finger(1, 0.2, 0.8, true)
	await wait(0.3)
	finger(1, 0.2, 0.8, false)
	t.append(await snap())
	finger(0, 0.8, 0.8, false)
	finger(0, 0.2, 0.8, true)
	await wait(0.25)
	t.append(await snap())
	save(t, 4, "qa_v3_games_tower")
func turn(d: Node, who: int) -> void:
	d.H.atk = who
	d.H.ph = d.H.AFTER
	d.H.t = 0.0
	d.H.last = "dodge"
	d.H.was = 1 - who
	await wait(1.9)
func v3_duel() -> void:
	seed(8)
	State.s.set.erase("duel_known")
	State.s.plays.duel = 1
	await Main.me.go("game:duel", {"solo": "games", "level": 1}, true)
	Main.me.fade.color.a = 0
	var d: Node = Main.me.scr
	d.ai = null
	var t := []
	await wait(1.5)
	t.append(await snap())
	await wait(0.7)
	t.append(await snap())
	save(t, 2, "qa_v3_games_howto")
	d.start()
	t = []
	await wait(1.0)
	d.H.pts = [2, 3]
	t.append(await snap())                       # attacker
	d.H.strike()
	await wait(0.09)
	t.append(await snap())                       # my flash
	while d.H.ph == d.H.WIND: await get_tree().process_frame
	await wait(0.42)
	t.append(await snap())                       # hit
	await turn(d, 1)
	t.append(await snap())                       # defender
	d.H.strike()
	await wait(0.09)
	t.append(await snap())                       # their flash
	await wait(0.2)
	d.H.pull()
	while d.H.ph == d.H.WIND: await get_tree().process_frame
	await wait(0.42)
	t.append(await snap())                       # miss
	await turn(d, 1)
	d.H.pull()
	await wait(0.42)
	t.append(await snap())                       # flinch
	await turn(d, 1)
	d.H.strike()
	while d.H.ph == d.H.WIND: await get_tree().process_frame
	await wait(0.45)
	t.append(await snap())                       # hit by them
	save(t, 4, "qa_v3_games_duel")
func v3_two() -> void:
	seed(8)
	State.s.set.duel_known = true
	var t := []
	await Main.me.go("game:duel", {"two": "games"}, true)
	Main.me.fade.color.a = 0
	var d: Node = Main.me.scr
	await wait(1.0)
	t.append(await snap())
	d.start()
	await wait(0.8)
	t.append(await snap())
	d.H.strike()
	while d.H.ph == d.H.WIND: await get_tree().process_frame
	await wait(0.16)
	t.append(await snap())
	await turn(d, 1)
	d.H.strike()
	while d.H.ph == d.H.WIND: await get_tree().process_frame
	await wait(0.16)
	t.append(await snap())
	save(t, 4, "qa_v3_games_two")
func levels() -> void:
	await Main.me.go("games", null, true)
	Main.me.fade.color.a = 0
	load("res://src/games/duel.gd").choose("games")
	await wait(0.7)
	save([await snap()], 1, "qa_v3_games_choose")
## A full reset, then the opening with a promised rare cat.
func v3_rare() -> void:
	State.reset()
	State.s.force_rare = true
	await Main.me.go("hatch", null, true)
	Main.me.fade.color.a = 0
	var h: Screen = Main.me.scr
	var t := []
	while h.step != 2: await get_tree().process_frame
	await wait(0.5)
	t.append(await snap())
	for i in 4: h.answer(0)
	while h.t < 3.2: await get_tree().process_frame
	t.append(await snap())
	while h.step != 5: await get_tree().process_frame
	for i in 3:
		await wait(0.5)
		h.crack()
		if i == 1:
			await wait(0.3)
			t.append(await snap())
	while h.step != 7: await get_tree().process_frame
	await wait(0.4)
	t.append(await snap())
	await wait(1.2)
	t[0] = t[3]
	t[3] = await snap()
	print("promised rare: kind ", h.kind, " cats ", State.s.cats.size(), " promise left ", State.s.force_rare)
	save(t, 4, "qa_v3_games_rare")
	h.finish()
	await wait(2.0)
	print("then at ", Main.me.name_now)
func v3_rest() -> void:
	var t := await game("zoomies", [2.5, 5.0, 9.0])
	t += await game("crashy", [2.0, 5.0, 9.0])
	save([t[0], t[1], t[2], t[3], t[4], t[5]], 3, "qa_v3_games_rest")
