extends Node
## Script and drawing cost per frame. The phone target is 60 frames a second (16.6 ms).
func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	State.fresh()
	for k in [1, 5, 7]:
		State.hatch(k)
		State.cat().grown = 2
	var all := ["home", "den", "nook", "full", "town", "gacha", "decorate", "wear", "study"]
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): all = Array(a.trim_prefix("--only=").split(","))
	for w in ["den", "nook"]: Room.unlock(w)
	for g in load("res://src/screens/games.gd").G: all.append("game:" + g[0])
	for i in 3: all.append("shop:%d" % i)
	for n: String in all:
		if n.begins_with("shop:"): await Main.me.go("shop", int(n.get_slice(":", 1)), true)
		elif n in ["den", "nook", "full"]:
			State.s.where = "room" if n == "full" else n
			for c in State.s.cats: c.at = State.s.where
			await Main.me.go("home", null, true)
			if n == "full": crammed()
		else: await Main.me.go(n, null, true)
		if not n in ["den", "nook", "full"]: State.s.where = "room"
		if Main.me.scr is Game: Main.me.scr.auto = true
		await get_tree().create_timer(1.5).timeout

		var worst := 0.0
		var f := 0
		var t0 := Time.get_ticks_usec()
		var last := t0
		while Time.get_ticks_usec() - t0 < 3000000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
			f += 1
		print("%-14s %4d fps  slowest frame %.0f ms  draws %d  triangles %dk" % [n, f / 3, worst, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000], "  video %d MB" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576))
	print("memory %d MB, video %d MB" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
	get_tree().quit()
## Every shelf stocked and all eight lamps lit: the most a player can ask of a room.
func crammed() -> void:
	var rm: Room = Main.me.scr.room
	for q in [["case_glass", 1.75, -1.25], ["case_wood", -0.75, -1.25], ["shelf_wave", 0.7, -1.25], ["lamp_arch", -1.6, -0.6], ["lamp_cloud", 1.6, 0.3], ["lamp_mushroom", -1.5, 0.4],
			["lamp_tiffany", 1.2, 0.9], ["lamp_edison", -1.0, 0.9], ["lamp_neon", 0.4, -0.7], ["lamp_salt", 1.9, -0.3], ["lamp_star", -0.4, 1.1]]:
		put(rm, {"id": q[0], "x": q[1], "y": 0.0, "z": q[2], "r": 0.0})
	var ids: Array = Data.items.keys().filter(func(i): return Data.items[i].cat in ["trinket", "card"] and Data.finished(i))
	for k in 60:
		var at: Array = rm.free_level(ids[k % ids.size()], 0.0)
		if at.size(): put(rm, {"id": ids[k % ids.size()], "x": at[0], "y": at[1], "z": at[2], "r": 0.0})
	print("crammed room: %d things" % rm.data.things.size())
func put(rm: Room, d: Dictionary) -> void:
	rm.data.things.append(d)
	rm.add_thing(d)
