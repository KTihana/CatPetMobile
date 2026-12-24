extends Screen
## Home: a 3D room with your cat in it. Everything the cat needs is done with your hands.
var room: Room
var pets: Array[Pet] = []
var me: Pet
var slide := Vector3.ZERO
var mode := ""                      # "" food water play bath treat sing
var step := 0
var amt := 0.0
var hud: Control
var need_bars := []
var name_btn: Button
var tray: Control
var bar: ProgressBar
var tip: Label
var pan := 0.0
var pan_v := 0.0
var look := Vector2.ZERO
var tool: Node3D                    # what the finger is holding
var bowl: Node3D
var fill: Node3D
var item := ""
var hold := false
var finger := Vector2.ZERO
var finger_v := Vector2.ZERO
var gift: Node3D
var stroking := false
var stroke_n := 0.0
var stroke_t := 0.0
var purr_t := 0.0
var last_dir := 0.0
var turns := 0
var bubbles: Array[Node3D] = []
var tub: Node3D
var dizzy := 0.0
var shakes: Array[float] = []
var lights := true
var dark: ColorRect
var bolt := 0.0
var bolt_in := 6.0
var greet_at := 0.0
var taps := ""
var song := []
var hush_t := 0.0
var play_back := []
var line: MeshInstance3D
var toy_y := 0.0
var toy_vy := 0.0
var zoom := 0.0
var breath := 0.0

func setup() -> void:
	room = Room.new().build(State.s.room)
	add_child(room)
	Pet.wide = clampf(2.7 * size().x / size().y - 0.4, 0.7, 1.35)
	for i in State.s.cats.size():
		var p := Pet.make(State.s.cats[i], room, fx)
		add_child(p)
		pets.append(p)
		p.position = Vector3([0.0, -Pet.wide, Pet.wide][i % 3], 0, [0.85, 0.1, 0.1][i % 3])
	me = pets[clampi(int(State.s.active), 0, pets.size() - 1)]
	if State.asleep_hours(int(me.c.kind)) and not me.c.grump:
		me.go_sleep()
		if me.moving:
			me.position = me._to
	else: me.talk("hi")
	_hud()
	greet()
	Phone.shaken.connect(_shaken)
	Phone.clapped.connect(_clapped)
	Sfx.music("lofi" if State.daylight() < 0.3 else "")
	var w := State.weather()
	Sfx.rain(w == 2 or w == 5)
func leave() -> void:
	Phone.listen(false)
	Sfx.rain(false)
	Sfx.purr(false)

# --- controls on screen
func _hud() -> void:
	dark = ColorRect.new()
	dark.color = Color(0.07, 0.05, 0.2, 0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(dark)
	ui.add_child(dark)
	hud = UI.full(Control.new())
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	var sf := UI.safe()
	name_btn = UI.button(me.c.name, profile, UI.PAPER, 46, "cat_%d" % int(me.c.kind))
	name_btn.position = Vector2(24 + sf.x, 20 + sf.y)
	hud.add_child(name_btn)
	var care := []
	need_bars.clear()
	for k in [["ic_food", 0, food], ["ic_water", 1, water], ["ic_play", 3, play], ["ic_bath", 5, bath], ["ic_sleep", 2, sleep_now], ["ic_treat", -1, treat]]:
		var v: Control = UI.pic(k[0], k[2], UI.PAPER, 148, "", "×%d" % State.have("treat_fish") if k[1] < 0 else "")
		if k[1] >= 0:
			var b := ProgressBar.new()
			b.show_percentage = false
			b.custom_minimum_size = Vector2(136, 26)
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.add_theme_stylebox_override("background", UI.box(Color("5a4a78"), 13, 4, 0, 0, 0))
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(b)
			need_bars.append([k[1], b, -1])
		else:
			var g := Control.new()
			g.custom_minimum_size.y = 26
			v.add_child(g)
		care.append(v)
	var nav := []
	for k in [["ic_town", "Town", "town"], ["ic_game", "Games", "games"], ["ic_wear", "Dress up", "wear"], ["ic_room", "Decorate", "decorate"]]:
		nav.append(UI.pic(k[0], func(): Main.me.go(k[2]), UI.LILAC, 160, k[1]))
	nav.append(UI.pic("ic_mic", sing, UI.PINK, 160, "Talk"))
	nav.append(UI.pic("ic_more", more, UI.PINK, 160, "More"))
	bottom(UI.column([UI.row(care, 14), UI.row(nav, 10)], 14), 18).reparent(hud)
	tip = UI.label("", 50, Color.WHITE, 16)
	tip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tip.offset_top = 210 + sf.y
	tip.offset_bottom = 290 + sf.y
	ui.add_child(tip)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UI.box(Color("5a4a78"), 24, 6, 0, 0, 0))
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -300
	bar.offset_right = 300
	bar.offset_top = 300 + sf.y
	bar.offset_bottom = 352 + sf.y
	bar.max_value = 1
	bar.visible = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bar)

func profile() -> void:
	var c := me.c
	var col := Main.me.sheet(c.name)
	var days := (State.now() - int(c.born)) / 86400
	col.add_child(UI.wrap(UI.label("%s %s, day %d. %s nature." % ["A" if me.stage() < 2 else "An", Data.STAGES[me.stage()], days + 1, State.nature(c)], 42), 800))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 14)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in 5:
		g.add_child(UI.label(State.PERS[i], 40))
		var b := ProgressBar.new()
		b.show_percentage = false
		b.custom_minimum_size = Vector2(440, 40)
		b.add_theme_stylebox_override("background", UI.box(Color("e4d8ef"), 18, 5, 0, 0, 0))
		b.add_theme_stylebox_override("fill", UI.box([UI.ROSE, UI.GOLD, UI.SKY, UI.MINT, UI.LILAC][i], 18, 5, 0, 0, 0))
		b.value = c.pers[i]
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.add_child(b)
	col.add_child(g)
	if State.s.cats.size() > 1:
		var r := []
		for i in State.s.cats.size(): r.append(UI.pic("cat_%d" % int(State.s.cats[i].kind), func():
			Main.me.close_sheet()
			choose(pets[i]), UI.PINK if pets[i] == me else UI.PAPER, 170))
		col.add_child(UI.row(r))
	if State.s.cats.size() < State.max_cats(): col.add_child(UI.button("Call another comet", func(): Main.me.go("hatch", "more"), UI.GOLD, 46, "ic_star"))
	elif not State.s.plus: col.add_child(UI.button("Room for more cats", func(): Main.me.go("store"), UI.GOLD, 46, "ic_star"))
	col.add_child(UI.button("Close", Main.me.close_sheet, UI.LILAC))

func choose(p: Pet) -> void:
	me = p
	State.s.active = pets.find(p)
	State.touch()
	name_btn.text = p.c.name
	name_btn.icon = UI.icon("cat_%d" % int(p.c.kind))
	p.talk("chirp")
	p.do("happy", "happy", 2)

func more() -> void:
	var col := Main.me.sheet("")
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 26)
	for k in [["ic_photo", "Camera", "camera"], ["fish_koi", "Colour Hunt", "hunt"], ["ic_study", "Study", "study"], ["ic_friends", "Friends", "friends"], ["ic_star", "Plus & packs", "store"], ["ic_set", "Settings", "settings"]]:
		var v := UI.pic(k[0], func():
			Main.me.close_sheet()
			Main.me.go(k[2]), UI.LILAC, 210)
		v.add_child(UI.label(k[1], 36))
		g.add_child(v)
	col.add_child(g)

func back() -> void:
	if mode != "": stop_mode()
	else: Main.me.ask("Leave Cat Pet?", "%s will be fine until you're back." % me.c.name, "Leave", func():
		State.save_now()
		get_tree().quit(), "Stay")

# --- small daily things
func greet() -> void:
	greet_at = time + 30
	if State.asleep_hours(): return
	if int(State.s.hello) != State.today():
		State.s.hello = State.today()
		State.add_coins(25)
		Main.me.toast("Hello! +25", "ic_coin")
	var last := int(State.s.get("gift", State.now() - 6 * 3600))
	State.s.gift = last
	if State.now() - last > 7 * 3600 and not gift and not me.c.grump and randi() % 2: put_gift()
func put_gift() -> void:
	gift = Data.prop("gift", 1.4)
	gift.position = Vector3(0.85, 0, 1.45)
	gift.add_child(Data.blob_shadow(0.2))
	add_child(gift)
static func roll_gift() -> Array:            # [text, icon]
	var r := randi() % 100
	if r >= 62:
		var lim := 70 if r < 94 else 260
		var pool := []
		for id in Data.items:
			var it: Dictionary = Data.items[id]
			if it.cat == "fish" or it.price <= 0 or it.price > lim or (r >= 94 and it.price < 110) or State.have(id) >= (90 if it.cat == "food" else 1): continue
			if r < 94 and not (it.cat in ["trinket", "plant", "food", "neck"]): continue
			pool.append(id)
		if pool.size():
			var id: String = pool.pick_random()
			State.give(id)
			return [Data.item_name(id) + "!", id]
	var n := randi_range(6, 18)
	State.add_coins(n)
	return ["%d coins!" % n, "ic_coin"]
func open_gift() -> void:
	var g := roll_gift()
	State.s.gift = State.now()
	Main.me.toast(g[0], g[1], 2.6)
	Sfx.play("gift")
	Sfx.buzz(80)
	fx.burst(gift.global_position + Vector3.UP * 0.3, ["ball:yellow", "ball:pink", "ball:sky", "ball:mint", "ic_star"], 26, 2.4, 3, 0.16)
	gift.queue_free()
	gift = null
	me.do("happy", "happy", 3)

# --- care
func start(m: String, t: String) -> bool:
	if mode != "" or not is_instance_valid(me): return false
	if me.c.grump and m != "treat":
		me.say("ic_angry")
		me.talk("angry")
		Main.me.toast("Grumpy! Try a fish cracker", "ic_treat")
		return false
	if not lights: sleep_now()
	mode = m
	step = 0
	amt = 0
	me.auto = false
	me.stop()
	me.leave_bed()
	me.hush()
	me.do("sit")
	var old := me.position                       # the cat you care for comes to the middle, the others make room
	me.position = Vector3(0.05, 0, 0.8)
	me.turn_to = 0.0
	slide = old - me.position
	for i in pets.size():
		var q := pets[i]
		if q == me: continue
		q.auto = false
		q.walk_to(Vector3(1.5 if (i % 2 == 0) else -1.5, 0, -0.9), Callable(), true)
	tip.text = t
	hud.visible = false
	Main.me.scr.show_coins = false
	pan_v = 0
	var x := UI.button("", stop_mode, UI.LILAC, 60, "ic_left")
	x.name = "leave"
	x.position = Vector2(24 + UI.safe().x, 20 + UI.safe().y)
	ui.add_child(x)
	return true
func stop_mode() -> void:
	mode = ""
	Phone.listen(false)
	for n in [tool, bowl, tub, line, tray]:
		if is_instance_valid(n): n.queue_free()
	for b in bubbles:
		if is_instance_valid(b): b.queue_free()
	bubbles.clear()
	tool = null; bowl = null; tub = null; line = null; tray = null; fill = null
	hold = false
	tip.text = ""
	bar.visible = false
	hud.visible = true
	show_coins = true
	if ui.has_node("leave"): ui.get_node("leave").queue_free()
	for q in pets:
		q.auto = true
		q.think_t = 1.0 + randf() * 3.0
	me.think_t = 3
	me.a.look_at_point = Vector3.INF
	me.a.set_dirt(0)
	me.a.position = Vector3.ZERO
	Sfx.purr(false)
	State.touch()
func finish(ic := "ic_love") -> void:
	step = 9
	bar.visible = false
	tip.text = ""
	for n in [tool, line]:
		if is_instance_valid(n): n.queue_free()
	tool = null; line = null
	me.do("happy", "happy")
	me.a.mouth_curve = 1
	me.talk("happy")
	Sfx.play("combo")
	Sfx.buzz(60)
	fx.burst(me.top() - Vector3(0, 0.3, -0.2), [ic], 9, 1.3, 0.2, 0.26, 1.2)
	await get_tree().create_timer(1.8).timeout
	if mode != "" and step == 9: stop_mode()

func show_bar(c: Color) -> void:
	bar.add_theme_stylebox_override("fill", UI.box(c, 24, 6, 0, 0, 0))
	bar.value = 0
	bar.visible = true

func shelf(ids: Array, cb: Callable) -> void:
	var r := []
	for id in ids:
		var n := State.have(id)
		var v := UI.pic(id, func():
			tray.queue_free()
			tray = null
			cb.call(id), UI.PAPER, 190, "", "×%d" % n if n > 1 else "")
		v.add_child(UI.label(Data.item_name(id), 28, Color.WHITE, 10))
		r.append(v)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(minf(1000, r.size() * 210), 270)
	sc.add_child(UI.row(r, 18))
	tray = bottom(sc, 60)
	UI.pop(tray)

func food() -> void:
	if not start("food", "What's for dinner?"): return
	var ids := ["food_kibble"]
	for cat in ["food", "fish"]:
		for id in Data.by_cat[cat]:
			if State.have(id) and not (id in ["treat_fish", "fish_boot", "food_kibble"]): ids.append(id)
	shelf(ids, func(id): pour(id))
func water() -> void:
	if start("water", ""): pour("water")
func pour(id: String) -> void:
	item = id
	step = 1
	tip.text = "Hold over the bowl to pour" if id in ["water", "food_kibble"] else "Drag it to the bowl"
	bowl = Data.prop("bowl_water" if id == "water" else State.s.bowl, 1.7)
	bowl.position = Vector3(0.45, 0, 1.25)
	add_child(bowl)
	fill = Node3D.new()
	var f := Data.solid("cyl", "sky" if id == "water" else "brown", Vector3(0.26, 0.05, 0.26))
	fill.add_child(f)
	fill.position = Vector3(0, 0.035, 0)
	fill.visible = false
	bowl.add_child(fill)
	tool = Data.prop("jug" if id == "water" else "bag" if id == "food_kibble" else id, 1.7)
	tool.position = Vector3(0.7, 1.5, 1.4)
	add_child(tool)
	me.walk_to(Vector3(-0.55, 0, 1.0), func(): me.turn_to = 0.7)
	show_bar(UI.SKY if id == "water" else UI.GOLD)

func eat() -> void:
	step = 2
	bar.visible = false
	tip.text = ""
	if tool: tool.queue_free()
	tool = null
	var need := 1 if item == "water" else 0
	if item != "water" and (item != "food_kibble" or State.have(item) > 1): State.use(item)
	var d := bowl.position - Vector3(0.62, 0, 0.12)
	me.walk_to(d, func():
		me.turn_to = 1.35
		me.do("eat", "happy")
		for i in 6:
			await get_tree().create_timer(0.5).timeout
			if mode == "": return
			Sfx.play("bubble" if need else "crunch", 1.0, -3)
			Sfx.buzz(25, 0.4)
			fill.position.y -= 0.008
			if not need: fx.burst(bowl.global_position + Vector3(0, 0.25, 0.1), ["ball:brown"], 3, 0.8, 5, 0.05, 0.4)
		fill.visible = false
		for ch in bowl.get_children():
			if ch.has_meta("dish"): ch.visible = false
		if need: State.care(1, 60, me.c)
		else:
			var it: Dictionary = Data.items[item]
			var v := float(it.get("val", 30)) if it.cat == "food" else 30.0 + 8.0 * float(it.get("rar", 1))
			State.care(0, v, me.c)
			State.care(4, 6 if v > 50 else 2, me.c)
		finish())

func play() -> void:
	if not start("play", "Pick a toy"): return
	var ids: Array = Data.by_cat.toy.filter(func(i): return State.have(i))
	shelf(ids, func(id):
		item = id
		step = 1
		tip.text = "Drag it about, then flick it!"
		tool = Data.prop(id, 1.5)
		add_child(tool)
		tool.position = Vector3(0.6, 1.2, 1.0)
		toy_y = 0.9
		finger = cam.unproject_position(tool.position)
		show_bar(UI.MINT))

func bath() -> void:
	if not start("bath", "Scrub with your finger"): return
	step = 1
	tub = Data.prop("tub", 1.62)
	tub.position = Vector3(0, 0.1, 0.85)
	add_child(tub)
	me.position = Vector3(0, 0.12, 0.85)
	me.turn_to = 0.2
	me.a.mood = "sad"
	me.a.set_dirt(clampf(1.0 - float(me.c.need[5]) / 100.0 + 0.25, 0.25, 1.0))
	Sfx.play("splash")
	tool = Data.prop("sponge", 2.2)
	tool.position = Vector3(0.9, 1.2, 1.7)
	add_child(tool)
	show_bar(UI.PINK)
func add_bubble(p: Vector3) -> void:
	if bubbles.size() >= 34: return
	var b := Data.solid("ball", ["white", "white", "sky", "pink"].pick_random(), Vector3.ONE * randf_range(0.10, 0.26))
	b.position = p
	add_child(b)
	bubbles.append(b)

func treat() -> void:
	if mode != "": return
	if State.have("treat_fish") <= 0:
		if not me.c.grump: return Main.me.toast("No fish crackers left. The shop has some", "ic_treat")
		State.give("treat_fish")
		Main.me.toast("Found one in a drawer!", "ic_treat")
	var was: bool = me.c.grump
	if not start("treat", ""): return
	State.use("treat_fish")
	bowl = Data.prop("treat_fish", 1.8)
	bowl.position = Vector3(0.3, 3.2, 1.3)
	add_child(bowl)
	create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).tween_property(bowl, "position:y", 0.02, 0.7)
	me.a.mood = "wide"
	me.walk_to(bowl.position * Vector3(1, 0, 1) - Vector3(0.62, 0, 0.12), func():
		me.turn_to = 1.35
		me.do("eat", "happy")
		for i in 4:
			await get_tree().create_timer(0.42).timeout
			if mode == "": return
			Sfx.play("crunch")
			Sfx.buzz(25, 0.4)
			bowl.scale = Vector3.ONE * 1.8 * (1.0 - i * 0.2)
		bowl.visible = false
		State.treat(me.c)
		if was: Main.me.toast("All forgiven!", "ic_love")
		finish(), true)
	if name_btn: name_btn.queue_redraw()

func sleep_now() -> void:
	lights = not lights
	Sfx.play("click" if ResourceLoader.exists("res://assets/sfx/click.wav") else "move", 0.7)
	for p in pets:
		p.lights_off = not lights
		if not lights:
			p.stop()
			p.think_t = randf_range(0.3, 1.5)
		else: p.think_t = 1.0
	Main.me.toast("Lights off. Sweet dreams!" if not lights else "Lights on", "ic_sleep", 1.4)

# --- talking: the cat hears loudness and pitch, then meows the same rhythm and tune back
func sing() -> void:
	if not State.s.set.mic:
		Main.me.ask("Talk to %s?" % me.c.name, "Sing or chat and %s answers in the same rhythm. Clap to call. Your phone asks for the microphone first. Sound is used on the spot and never saved or sent." % me.c.name, "Turn it on", func():
			State.s.set.mic = true
			State.touch()
			sing())
		return
	if not start("sing", "Sing, chat or clap!"): return
	Phone.listen(true)
	me.walk_to(Vector3(0, 0, 1.3), func(): me.turn_to = 0)
	song = []
	play_back = []
	show_bar(UI.ROSE)
func _sing(dt: float) -> void:
	bar.value = lerpf(bar.value, Phone.level, 0.4)
	if play_back.size():
		play_back[0][0] -= dt
		if play_back[0][0] <= 0:
			var n: Array = play_back.pop_front()
			me.a.meow(["hi", "chirp"][0 if n[2] > 0.16 else 1], n[1])
			fx.rise(me.top() + Vector3(randf_range(-0.3, 0.3), 0, 0), "ic_note", 0.3)
			me.a.squash = 0.9
			if play_back.is_empty():
				me.a.mood = "happy"
				State.care(4, 5, me.c)
				State.care(3, 4, me.c)
				hush_t = -0.6
		return
	hush_t += dt
	if hush_t < 0: return
	if Phone.level > 0.14:
		if song.is_empty() or hush_t > 0.10 or (Phone.pitch > 0 and song[-1][1] > 0 and absf(log(Phone.pitch / song[-1][1])) > 0.14 and song[-1][2] > 0.14):
			if song.size() < 14: song.append([hush_t if song.size() else 0.0, Phone.pitch, 0.0])
			me.a.squash = 0.96
		if song.size():
			song[-1][2] += dt
			if Phone.pitch > 0: song[-1][1] = Phone.pitch
		me.a.mood = "wide"
		hush_t = 0
	elif song.size() and (hush_t > 0.75 or song.size() >= 14):
		var lo := 1e9
		for n in song:
			if n[1] > 0: lo = minf(lo, n[1])
		var prev := 0.0
		for n in song:                       # keep the tune's shape inside a cat's range
			play_back.append([n[0] + prev, clampf(0.85 * n[1] / lo, 0.7, 2.0) if n[1] > 0 else 1.0, n[2]])
			prev = n[2]
		play_back[0][0] = 0.15
		song = []
func _clapped() -> void:
	if mode == "sing" and play_back.is_empty():
		me.do("pounce", "wide")
		me.talk("ask")
		fx.word(me.top(), "!", UI.GOLD)
		song = []
		get_tree().create_timer(1.2).timeout.connect(func(): if mode == "sing": me.do("sit", "happy"))

# --- shaking the phone rattles the treat box; too much and the cat gets dizzy
func _shaken(s: float) -> void:
	if mode != "": return
	Sfx.play("rattle")
	Sfx.buzz(40)
	shakes.append(time)
	shakes = shakes.filter(func(t): return time - t < 6.0)
	shake = 0.5 * s
	if shakes.size() >= 4:
		shakes.clear()
		for p in pets:
			p.stop()
			p.leave_bed()
			p.do("tumble", "wide", 3.4)
			p.talk("sad")
		dizzy = 2.6
	elif dizzy <= 0:
		for i in pets.size():
			var p := pets[i]
			if p.c.grump or not p.auto: continue
			p.a.mood = "wide"
			p.talk("ask")
			p.walk_to(Vector3((i - (pets.size() - 1) / 2.0) * 0.8, 0, 1.6), func():
				p.turn_to = 0
				p.do("sit", "wide", 5)
				p.say("ic_treat"), true)

# --- fingers
func cat_at(p: Vector2) -> Pet:
	var best: Pet = null
	var bd := 1e9
	for q in pets:
		var h := cam.unproject_position(q.a.head_pos())
		var b := cam.unproject_position(q.a.global_position + Vector3(0, 0.3, 0))
		var r := size().y * 0.42 / tan(deg_to_rad(cam.fov / 2)) / cam.global_position.distance_to(q.a.head_pos())
		var d := minf(p.distance_to(h) - r, p.distance_to(b) - r * 1.1)
		if d < 0 and d < bd:
			bd = d
			best = q
	return best
func press(i: int, p: Vector2) -> void:
	if i > 0: return
	finger = p
	finger_v = Vector2.ZERO
	hold = true
	if mode != "": return
	if gift and p.distance_to(cam.unproject_position(gift.global_position + Vector3.UP * 0.25)) < 130: return open_gift()
	var c := cat_at(p)
	if c:
		if c != me and pets.size() > 1: choose(c)
		stroking = true
		stroke_n = 0
		me.a.look_at_point = Vector3.INF
	var side := "L" if p.x < size().x / 3 else "R" if p.x > size().x * 2 / 3 else "M"
	taps = (taps + side).right(9)             # the old goodbye code, now on the walls
	if taps == "LLRRLRLRM":
		taps = ""
		Sfx.play("gift")
		Main.me.ask("Call a new comet?", "%s will wave goodbye and walk to the stars. This can't be undone." % me.c.name, "Goodbye", func(): Main.me.go("hatch", "again"), "Stay", true)
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	if i > 0: return
	finger = p
	finger_v = finger_v.lerp(rel * 60.0, 0.4)
	if mode == "bath" and step == 1: _scrub(rel)
	if mode == "bath" and step == 3 and rel.length() > 4: _blow(rel.length() * 0.0011)
	if mode != "": return
	if stroking: _stroke(rel)
	else:
		pan -= rel.x * 0.0042
		pan_v = -rel.x * 0.0042 * 60
func release(i: int, p: Vector2) -> void:
	if i > 0: return
	hold = false
	if mode == "play" and step == 1 and finger_v.length() > 900:
		toy_vy = 5.5
		Sfx.play("swipe")
	if stroking and stroke_n < 40: poke()
	stroking = false

func poke() -> void:
	if me.a.anim == "sleep":
		me.a.mood = "sleepy"
		purr_t = 1.5
		fx.rise(me.top(), "ic_love")
		return
	if me.c.grump:
		me.say("ic_angry")
		me.talk("angry")
		Main.me.toast("Grumpy! Try a fish cracker", "ic_treat")
		return
	me.stop()
	me.turn_to = 0
	me.do("happy", "happy", 2.5)
	me.a.hop = 0
	me.a.squash = 0.86
	me.talk("chirp")
	Sfx.buzz(20)
	fx.rise(me.top(), "ic_love", 0.26)
	if float(me.c.need[4]) < 70: State.care(4, 2, me.c)
func _stroke(rel: Vector2) -> void:
	stroke_n += rel.length()
	stroke_t = 0.5
	if stroke_n < 60: return
	if me.c.grump:
		if stroke_n > 400:
			stroke_n = 0
			me.say("ic_angry")
			me.talk("angry")
		return
	purr_t = 1.4
	if me.a.anim != "sleep":
		if me.moving: me.stop()
		if me.a.anim != "happy": me.do("happy", "happy", 4)
		me.think_t = 3
		me.turn_to = 0.2 * signf(finger.x - size().x / 2)
	State.care(4, rel.length() * 0.012, me.c)
	turns += int(rel.length())
	if turns > 700:
		turns = 0
		fx.rise(cam.project_position(finger, 5.0), "ic_love", 0.24)
		if randi() % 4 == 0:
			me.talk("chirp")
			me.a.slow_blink()

func _scrub(rel: Vector2) -> void:
	var c := me.a.head_pos()
	var p := cam.unproject_position(c - Vector3(0, 0.3, 0))
	if finger.distance_to(p) > size().y * 0.17: return
	amt += rel.length() * 0.00022
	turns += int(rel.length())
	if turns > 90:
		turns = 0
		add_bubble(tool.position + Vector3(randf_range(-0.15, 0.15), randf_range(-0.12, 0.12), -0.12))
		if randi() % 3 == 0: Sfx.play("bubble", 1.0, -4)
		if randi() % 16 == 0: me.talk(["ask", "sad"].pick_random())
func _blow(k: float) -> void:
	amt += k
	breath = 0.25
	if randi() % 3 == 0: fx.burst(me.top() - Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 0.9), -0.4), ["ball:sky"], 2, 1.4, 2.0, 0.07, 0.5)

func tick(dt: float) -> void:
	for p in pets: p.tick(dt)
	slide *= exp(-dt * 9.0)
	if slide.length() > 0.01: me.a.position = me.global_transform.basis.inverse() * slide
	if mode == "":                                # nobody sits inside anybody else
		for i in pets.size(): for j in range(i + 1, pets.size()):
			var a := pets[i]
			var b := pets[j]
			if a.moving or b.moving or a.in_bed or b.in_bed: continue
			var d := b.position - a.position
			d.y = 0
			if d.length() < 1.05:
				var u := d.normalized() if d.length() > 0.01 else Vector3.RIGHT
				var o := a if b == me else b
				o.position += (u if o == b else -u) * dt * 0.7
				o.position.x = clampf(o.position.x, -Pet.wide, Pet.wide)
				o.position.z = clampf(o.position.z, -0.6, 1.5)
	pan = clampf(pan + pan_v * dt * (0.0 if hold else 1.0), -1.15, 1.15)
	pan_v *= exp(-dt * 5.0)
	if hold and not stroking: pan_v *= 0.9
	look = look.lerp(Phone.tilt, 1.0 - exp(-dt * 6.0))
	zoom = lerpf(zoom, 1.0 if mode != "" else 0.0, 1.0 - exp(-dt * 5.0))
	var wide := clampf(size().x / size().y / 0.5625, 0.8, 1.6)
	var focus := Vector3(0.0, 1.05, 0.9) if mode != "" else Vector3(0, 1.55, 0)
	var px := pan * (1 - zoom)
	aim(Vector3(px + look.x * 0.75, lerpf(2.35, 1.9, zoom) - look.y * 0.35, lerpf(8.1, 6.6, zoom)), Vector3(px + look.x * 0.1, lerpf(1.02, focus.y, zoom), 0), 42 if wide < 1.2 else 38)
	_light(dt)
	purr_t = maxf(0, purr_t - dt)
	Sfx.purr(purr_t > 0)
	if purr_t > 0 and me.a.anim == "happy": me.a.mood = "happy"
	if dizzy > 0:
		dizzy -= dt
		if int(time * 6) != int((time - dt) * 6): fx.rise(me.a.head_pos() + Vector3(cos(time * 9) * 0.5, 0.45, sin(time * 9) * 0.3), "ic_star", 0.2, 0.7)
	if mode == "" and time > greet_at: greet()
	if gift: gift.position.y = absf(sin(time * 3.0)) * 0.07
	if mode == "" and not stroking and hold: me.a.look_at_point = cam.project_position(finger, 4.5)
	elif mode == "": me.a.look_at_point = cam.global_position if me.a.anim == "sit" and fmod(time, 9.0) > 5.0 else Vector3.INF
	for b in need_bars:
		var v: float = me.c.need[b[0]]
		b[1].value = v
		var lv := 2 if v > 55 else 1 if v > 28 else 0
		if lv != b[2]:
			b[2] = lv
			b[1].add_theme_stylebox_override("fill", UI.box([Color("f0586a"), UI.GOLD, UI.MINT][lv], 13, 4, 0, 0, 0))
	match mode:
		"food", "water": _pour(dt)
		"play": _play(dt)
		"bath": _bath(dt)
		"sing": _sing(dt)
	if State.cold() and mode == "" and fmod(time, 7.0) < 2.0:
		me.shiver = 0.1
		if int(time * 3) != int((time - dt) * 3): fx.burst(me.a.head_pos() + Vector3(0, -0.1, 0.5), ["ball:white"], 1, 0.4, -0.5, 0.09, 0.9)

func _light(dt: float) -> void:
	State.set_tint(State.tint() * (Color(1, 1, 1) if lights else Color(0.55, 0.55, 0.75)))
	if State.weather() == 5:
		bolt_in -= dt
		if bolt_in <= 0:
			bolt_in = randf_range(8, 22)
			bolt = 1.0
			await get_tree().create_timer(0.8).timeout
			Sfx.play("thunder")
			if mode == "":
				for p in pets:
					if p.a.anim != "scared" and not p.c.grump:
						p.stop()
						p.leave_bed()
						p.do("scared", "wide", 6)
						p.shiver = 5
						p.talk("sad")
	bolt = maxf(0, bolt - dt * 3)
	room.sky.set_shader_parameter("bolt", bolt)

func _pour(dt: float) -> void:
	if step != 1 or tool == null: return
	var whole := not (item in ["water", "food_kibble"])
	var q := on_plane(finger if hold else cam.unproject_position(Vector3(0.95, 1.35, 1.4)), Plane(Vector3.BACK, 1.4))
	q.y = maxf(q.y, 0.1 if whole else 0.75)
	tool.position = tool.position.lerp(q, 1 - exp(-dt * 14))
	me.a.look_at_point = tool.position
	me.a.mood = "wide"
	var over := hold and absf(tool.position.x - bowl.position.x - (0.0 if whole else 0.15)) < 0.5
	if whole:
		if hold and tool.position.distance_to(bowl.position + Vector3(0, 0.1, 0.1)) < 0.45:
			tool.reparent(bowl)
			tool.set_meta("dish", 1)
			tool.position = Vector3(0, 0.09, 0)
			tool.scale = Vector3.ONE * 0.75
			tool = null
			Sfx.play("soft")
			eat()
		return
	tool.rotation.z = lerpf(tool.rotation.z, 1.9 if over else 0.25, 1 - exp(-dt * 9))
	if over and tool.rotation.z > 1.2:
		amt += dt * 0.62
		bar.value = amt
		fill.visible = true
		fill.position.y = 0.035 + amt * 0.055
		if fmod(time, 0.09) < dt:
			Sfx.play("pour", 1.0, -6)
			Sfx.buzz(15, 0.2)
			fx.burst(tool.position + Vector3(-0.42, 0.12, 0), ["ball:sky"] if item == "water" else ["ball:brown", "ball:choc"], 3, 0.25, 7, 0.09, 0.42)
		if amt >= 1: eat()

func _play(dt: float) -> void:
	if step != 1 or tool == null: return
	var q := on_plane(finger, Plane(Vector3.BACK, 1.0))
	q = Vector3(clampf(q.x, -1.4, 1.4), clampf(q.y, 0.05, 2.7), 1.0)
	if hold: toy_vy = 0
	else:
		toy_vy -= dt * 13
		q = tool.position + Vector3(0, toy_vy * dt, 0)
		var fl := 0.55 if item == "toy_wand" else 0.03
		if q.y < fl:
			q.y = fl
			toy_vy = -toy_vy * 0.4 if toy_vy < -1.5 else 0.0
		finger = cam.unproject_position(q)
	var v := (q - tool.position) / maxf(dt, 0.001)
	tool.position = tool.position.lerp(q, 1 - exp(-dt * 20))
	tool.rotation.z = lerpf(tool.rotation.z, clampf(-v.x * 0.08, -0.7, 0.7), 0.2)
	if item in ["toy_ball", "toy_yarn"]: tool.rotation.z = -tool.position.x * 4
	me.a.look_at_point = tool.position
	me.a.mood = "wide"
	var dx := tool.position.x - me.position.x
	var busy_now: bool = me.moving or (me.a.anim == "pounce" and not me.a.finished and me.a.phase > 0.02 and me.a.phase < 0.98)
	if not busy_now:
		if absf(dx) > 0.75:
			me.walk_to(Vector3(tool.position.x - signf(dx) * 0.45, 0, 0.8), Callable(), absf(dx) > 1.3)
		else:
			me.turn_to = signf(dx) * 0.9
			if toy_vy > 1.0 or finger_v.length() > 1500 or tool.position.y > 1.5:
				me.a.play("sit", 0)
				me.do("pounce", "wide")
				finger_v = Vector2.ZERO
				amt += 0.13
				Sfx.play("jump")
				Sfx.buzz(30)
				if randi() % 2: me.talk("chirp")
				fx.burst(tool.position, ["ic_star"], 3, 1.0, 1.5, 0.16)
			elif v.length() > 0.3 or tool.position.y < 1.0:
				me.do("bat", "wide")
				amt += dt * 0.07
	if me.a.anim == "pounce": me.a.hop = maxf(0, sin(me.a.phase * PI)) * clampf(tool.position.y - 0.5, 0.1, 0.9)
	else: me.a.hop = 0
	finger_v = finger_v.lerp(Vector2.ZERO, dt * 4)
	bar.value = amt
	if amt >= 1:
		me.a.hop = 0
		State.care(3, 55, me.c)
		State.care(2, -6, me.c)
		me.stop()
		finish("ic_star")

func _bath(dt: float) -> void:
	bar.value = amt
	for i in bubbles.size(): bubbles[i].position.y += sin(time * 2 + i) * dt * 0.03
	if tool:
		var q := on_plane(finger, Plane(Vector3.BACK, 1.55)) if hold else Vector3(1.0, 1.3, 1.6) if step == 1 else Vector3(0.1, 2.3, 1.2)
		if step == 2: q.y = maxf(q.y, 2.0)
		tool.position = tool.position.lerp(q, 1 - exp(-dt * 16))
	if step == 1 and amt >= 1:
		step = 2
		amt = 0
		tip.text = "Hold to rinse"
		tool.queue_free()
		tool = Data.prop("shower", 1.9)
		tool.position = Vector3(0, 3.4, 1.2)
		add_child(tool)
		show_bar(UI.SKY)
		me.a.set_dirt(0)
	elif step == 2:
		if hold and absf(tool.position.x) < 0.8:
			amt += dt * 0.5
			me.a.mood = "sleep"
			if fmod(time, 0.07) < dt:
				Sfx.play("pour", 1.2, -8)
				Sfx.buzz(12, 0.15)
				fx.burst(tool.position + Vector3(randf_range(-0.2, 0.2), 0, 0), ["ball:sky"], 3, 0.3, 9, 0.08, 0.6)
				if bubbles.size(): bubbles.pop_back().queue_free()
		else: me.a.mood = "sad"
		if amt >= 1:
			for b in bubbles: b.queue_free()
			bubbles.clear()
			tool.queue_free()
			tool = null
			step = 3
			amt = 0
			tip.text = "Blow it dry, or swipe!" if State.s.set.mic else "Swipe to dry!"
			if State.s.set.mic: Phone.listen(true)
			show_bar(UI.GOLD)
			me.a.mood = "sad"
			Sfx.play("splash")
	elif step == 3:
		me.shiver = 0.1 if breath <= 0 else 0.0
		breath -= dt
		if Phone.listening and Phone.level > 0.25: _blow(dt * 0.45 * Phone.level + dt * 0.15)
		if breath > 0:
			me.a.mood = "happy"
			me.a.squash = lerpf(me.a.squash, 1.05, 0.3)
		if int(time * 5) != int((time - dt) * 5): fx.burst(me.a.head_pos() - Vector3(randf_range(-0.4, 0.4), 0.2, -0.3), ["ball:sky"], 1, 0.2, 6, 0.07, 0.4)
		if amt >= 1:
			Phone.listen(false)
			State.care(5, 100, me.c)
			me.shiver = 0
			finish("ic_star")
