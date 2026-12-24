extends Screen
const G := [["zoomies", "Zoomies", "Smash it all!", "vase", "MUSEUM"], ["tower", "Star Tower", "Climb and combo", "t_tower", ""], ["laser", "Laser Chase", "Tease your cat", "ic_star", ""], ["fish", "Fishing", "Catch a rare one", "fish_koi", ""], ["duel", "Paw Duel", "First to seven", "paw", ""], ["stack", "Sushi Stack", "Drop it just right", "food_sushi", ""], ["beat", "Beat Paws", "Feel the rhythm", "boombox", ""], ["copy", "Copy Cats", "Repeat the meows", "ic_note", ""], ["yarn", "Yarn Breaker", "Bounce the yarn", "toy_yarn", ""], ["pilot", "Star Pilot", "Zap space junk", "toy_ufo", ""], ["cafe", "Catch Cafe", "Catch the snacks", "food_cake", ""], ["cups", "Cup Shuffle", "Watch the treat", "ic_treat", ""], ["glide", "Moon Glide", "Flap through the night", "wings_bat", ""], ["whack", "Mouse Whack", "Bonk the mice", "toy_mouse", ""], ["slope", "Snow Slope", "Sled down the hill", "bed_sleigh", ""], ["maze", "Marble Maze", "Tilt the yarn home", "globe", ""], ["hop", "Street Hop", "Mind the traffic", "hydrant", ""], ["slice", "Snack Slice", "Never cut the soap", "food_salmon", ""], ["pairs", "Purrfect Pairs", "Find the match", "ic_love", ""], ["parade", "Toy Parade", "Collect the toys", "plush_bear", ""], ["bubble", "Bubble Bath", "Pop three alike", "tub", ""], ["gems", "Treat Match", "Line up three", "food_star", ""], ["merge", "Plush Drop", "Merge and shake", "plush_frog", ""], ["puck", "Puck Paws", "Air hockey to five", "treat_fish", ""], ["choir", "Meow Choir", "Sing to fly", "ic_mic", ""], ["heist", "Treat Heist", "Shake, then freeze", "ic_shake", ""], ["plates", "Plate Party", "Tilt and balance", "plates", ""], ["stars", "Star Signs", "Draw the stars", "telescope", ""], ["seek", "Lost and Found", "Look all around", "monocle", ""], ["golf", "Yarn Golf", "Nine little holes", "trophy", ""]]
func setup() -> void:
	var q := Data.quad(16, 16, Data.surface("wall_night"))
	q.position.z = -2
	add_child(q)
	header("Games")
	Sfx.music("theme")
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 24)
	for i in G.size():
		var k: Array = G[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(326, 392)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		UI.tint_button(b, [UI.PINK, UI.LILAC, UI.MINT, UI.SKY, UI.GOLD][(i * 2) % 5], 40)
		b.pressed.connect(func():
			Sfx.play("ok")
			if State.cat().grump: Main.me.toast("Too grumpy to play. Try a fish cracker", "ic_treat")
			else: Main.me.go("game:" + k[0], "games"))
		var v := UI.column([UI.image(k[3], 190), UI.label(k[1], 40), UI.wrap(UI.label(k[2], 27, Color(UI.INK, 0.8)), 280), UI.label("Best %d" % int(State.s.best.get(k[0], 0)) if State.s.best.get(k[0], 0) else "New!", 30, Color.WHITE, 12)], 0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(v)
		b.add_child(v)
		g.add_child(b)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_top = 170 + UI.safe().y
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.mouse_filter = Control.MOUSE_FILTER_PASS
	cc.add_child(g)
	sc.add_child(cc)
	ui.add_child(sc)
