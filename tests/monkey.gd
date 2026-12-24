extends Node
## Random fingers all over the game, looking for errors.
func _ready() -> void:
	var secs := 120.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="): secs = a.trim_prefix("--secs=").to_float()
		if a.begins_with("--seed="): seed(a.trim_prefix("--seed=").to_int())
	State.fresh()
	State.hatch(randi() % 8)
	State.s.set.mic = true
	State.add_coins(5000)
	State.purchase("plus")
	State.hatch(3)
	State.purchase("comfy")
	Engine.time_scale = 2.0
	Main.me.go("home", null, true)
	var seen := {}
	var t := 0.0
	var sh := load("res://tests/shot.gd")
	var last := ""
	var stay := 0.0
	while t < secs:
		var z := get_viewport().get_visible_rect().size
		var p := Vector2(randf() * z.x, randf() * z.y)
		var r := randf()
		if r < 0.6:
			tch(p, true)
			await get_tree().process_frame
			tch(p, false)
		elif r < 0.85:
			tch(p, true)
			for i in 8:
				var e := InputEventMouseMotion.new()
				e.relative = Vector2(randf_range(-60, 60), randf_range(-60, 60))
				p += e.relative
				e.position = p
				e.global_position = p
				get_viewport().push_input(e, true)
				await get_tree().process_frame
			tch(p, false)
		elif r < 0.9:
			Phone.shaken.emit(0.7)
			Phone.swung.emit(0.7)
		elif r < 0.93: Phone.clapped.emit()
		elif r < 0.95: Main.me.back() if Main.me.name_now != "home" else null
		else: Phone.fake_voice = 300.0 if randf() < 0.5 else -1.0
		await get_tree().create_timer(0.05).timeout
		var d := get_process_delta_time()
		t += 0.1
		if Main.me.name_now != last:
			last = Main.me.name_now
			seen[last] = seen.get(last, 0) + 1
			stay = 0
		stay += 0.1
		if stay > 9:
			stay = 0
			for x in Main.me.dialogs.get_children(): x.queue_free()
			var all := ["home", "town", "games", "wear", "decorate", "study", "friends", "meet", "camera", "hunt", "store", "settings", "shop", "hatch"]
			for g in load("res://src/screens/games.gd").G: all.append("game:" + g[0])
			Main.me.go(all.pick_random(), null)
	print("monkey saw %d screens: %s" % [seen.size(), str(seen)])
	State.save_now()
	print("cats %d, coins %d, reload %s" % [State.s.cats.size(), int(State.s.coins), State.load_game()])
	get_tree().quit()
func tch(p: Vector2, on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = p
	e.global_position = p
	get_viewport().push_input(e, true)
