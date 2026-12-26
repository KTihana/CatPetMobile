extends Screen
## Study together: a focus timer with your cat at the desk. Runs on the real clock, so it survives a locked phone.
var room: Room
var c: Cat3D
var st := 0                 # 0 setup, 1 study, 2 break
var ends := 0.0
var total := 1.0
var act := 3.0
var doing := 0
var clock: Label
var bar: ProgressBar
var card: Control
var lofi := true
func setup() -> void:
	var r: Dictionary = State.here().duplicate(true)
	r.things = r.things.filter(func(t): return Room.hung(t.id) or t.z < -0.7)
	room = Room.new().build(r, State.s.where)
	add_child(room)
	aim(Vector3(0, 2.05, 6.6), Vector3(0, 1.0, 0), 42)
	c = Cat3D.from_state(State.cat())
	var w: Dictionary = State.cat().wear.duplicate()
	w.head = "headphones"
	c.dress(w)
	c.position = Vector3(0, 0.12, 0.5)
	add_child(c)
	c.play("desk", 0)
	var stool := Data.prop("pouf")
	stool.scale = Vector3(1.0, 2.0, 0.85)
	stool.position = Vector3(0, 0, 0.45)
	add_child(stool)
	for p in [["desk", 0, 0, 1.15, 1.35], ["laptop", 0.72, 0.45, 1.1, 1.5], ["notebook", -0.05, 0.45, 1.25, 1.5], ["bookpile", -0.95, 0.45, 1.1, 1.5], ["mug", -0.55, 0.45, 1.2, 1.5]]:
		var n := Data.prop(p[0], p[4])
		n.position = Vector3(p[1], p[2], p[3])
		n.rotation.y = {"laptop": 0.5, "bookpile": 0.35, "mug": -0.5}.get(p[0], 0.0)
		add_child(n)
	var w2 := State.weather()
	Sfx.rain(w2 == 2 or w2 == 5)
	menu()
func leave() -> void:
	Sfx.rain(false)
	DisplayServer.screen_set_keep_on(false)
func pick_row(name_: String, key: String, lo: int, hi: int) -> Control:
	var l := UI.label("%d min" % int(State.s.set[key]), 50)
	l.custom_minimum_size.x = 220
	var ch := func(d: int):
		State.s.set[key] = clampi(int(State.s.set[key]) + d, lo, hi)
		l.text = "%d min" % int(State.s.set[key])
		State.touch()
	var n := UI.label(name_, 46)
	n.custom_minimum_size.x = 180
	return UI.row([n, UI.button("–", ch.bind(-5), UI.LILAC, 54), l, UI.button("+", ch.bind(5), UI.LILAC, 54)], 20)
func menu() -> void:
	st = 0
	if card: card.queue_free()
	header("Study together")
	card = bottom(UI.panel(UI.column([pick_row("Study", "study", 5, 120), pick_row("Break", "rest", 5, 30), UI.button("Start", begin, UI.MINT, 62)], 22)), 60)
func begin() -> void:
	st = 1
	total = State.s.set.study * 60.0
	ends = State.now() + total
	show_coins = false
	for ch in ui.get_children(): ch.queue_free()
	clock = UI.label("", 150, Color.WHITE, 30)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(700, 46)
	bar.max_value = 1
	bar.add_theme_stylebox_override("background", UI.box(Color("5a4a78"), 22, 6, 0, 0, 0))
	bar.add_theme_stylebox_override("fill", UI.box(UI.ROSE, 22, 6, 0, 0, 0))
	var v := UI.column([clock, bar], 6)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	v.offset_left = -350
	v.offset_right = 350
	v.offset_top = 70 + UI.safe().y
	ui.add_child(v)
	bottom(UI.row([UI.button("Music", func():
		lofi = not lofi
		Sfx.music("lofi" if lofi else ""), UI.LILAC, 46, "ic_note"), UI.button("Stop", back, UI.PINK, 46)], 30), 60)
	Sfx.music("lofi" if lofi else "")
	DisplayServer.screen_set_keep_on(true)
	c.meow("chirp")
func back() -> void:
	if st == 1:
		Main.me.ask("Stop already?", "%s hoped you'd stay..." % State.cat().name, "Stop", func(): Main.me.go("home"), "Keep going")
		c.mood = "sad"
	else: Main.me.go("home")
func tick(dt: float) -> void:
	State.set_tint(State.tint().lerp(Color(1, 0.93, 0.84), 0.55))
	if st == 0: return
	var left := maxf(0, ends - State.now())
	clock.text = "%s%d:%02d" % ["Break " if st == 2 else "", int(left) / 60, int(left) % 60]
	bar.value = 1.0 - left / total
	act -= dt
	if act <= 0:
		act = randf_range(4, 9)
		doing = randi() % 6
		c.mood = "sleepy" if doing == 4 else "happy" if doing == 3 or st == 2 else "open"
		c.look_at_point = c.global_position + ([Vector3(0, 0.6, 1.2), Vector3(0.8, 0.8, 1.2), Vector3(0, 0.6, 1.2), Vector3(-0.6, 0.8, 1.2), Vector3(0, 0.5, 1), Vector3(0.5, 1.5, 6)][doing])
		if doing == 2: Sfx.play("page")
	if doing == 1 and st == 1 and fmod(time, 0.19) < dt and randi() % 3: Sfx.play("key", 1.0, -8)
	if doing == 4 and fmod(time, 1.6) < dt: fx.word(c.head_pos() + Vector3(0.3, 0.4, 0.2), "z", Color.WHITE, 70, 1.6, 0.3)
	if doing == 3 and fmod(time, 0.8) < dt: fx.burst(Vector3(-0.55, 0.75, 1.2), ["ball:white"], 1, 0.15, -0.4, 0.08, 0.9)
	if left <= 0:
		if st == 1:
			var m := int(State.s.set.study)
			State.add_coins(m)
			State.s.studied = int(State.s.studied) + m
			State.pers(2, 1.2)
			State.pers(3, 1.2)
			Main.me.toast("Well done! +%d" % m, "ic_coin", 4)
			Sfx.play("win")
			Sfx.buzz(400)
			c.meow("happy")
			c.mood = "happy"
			fx.burst(c.head_pos(), ["ic_love", "ic_star"], 14, 2, 1, 0.25)
			st = 2
			total = State.s.set.rest * 60.0
			ends = State.now() + total
			bar.add_theme_stylebox_override("fill", UI.box(UI.MINT, 22, 6, 0, 0, 0))
		else:
			st = 0
			Sfx.play("bell")
			Sfx.buzz(200)
			Main.me.go("study")
