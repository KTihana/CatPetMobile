extends Screen
## Colour Hunt: your cat asks for a colour, you find it with the camera.
const COL := {"red": Color("dd3f4c"), "orange": Color("f58f3c"), "yellow": Color("ffce54"), "green": Color("4fae5c"), "blue": Color("3f7be0"), "purple": Color("8f5fd0"), "pink": Color("f7a3c4"), "white": Color("ffffff")}
var view: CamView
var c: Cat3D
var want := ""
var got := 0.0
var found := 0
var line: Label
var bar: ProgressBar
var ring: Panel
var left := 60.0
var on := false
var t := 0.0
var bag := []
func setup() -> void:
	show_coins = false
	aim(Vector3.ZERO, Vector3(0, 0, -1), 50)
	header("Colour Hunt")
	if not State.s.set.cam and not State.test_mode:
		Main.me.ask("Use the camera?", "%s names a colour and you find it around you. Nothing is saved or sent." % State.cat().name, "Camera", func():
			State.s.set.cam = true
			State.touch()
			begin(), "Painted room")
		var d: Control = Main.me.dialogs.get_child(-1)
		d.set_meta("cancel", func():
			d.queue_free()
			begin())
	else: begin()
func begin() -> void:
	view = CamView.new()
	add_child(view)
	view.quad(40, cam)
	c = Cat3D.from_state(State.cat())
	c.position = Vector3(-0.75, -2.0, -4.6)
	c.rotation.y = 0.35
	add_child(c)
	line = UI.wrap(UI.label("", 60))
	line.custom_minimum_size.x = 800
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1
	bar.custom_minimum_size = Vector2(700, 40)
	bar.add_theme_stylebox_override("background", UI.box(Color("e4d8ef"), 18, 5, 0, 0, 0))
	var p := UI.panel(UI.column([line, bar], 12))
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	p.offset_left = -430
	p.offset_right = 430
	p.offset_top = 190 + UI.safe().y
	ui.add_child(p)
	ring = Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(ring)
	bottom(UI.row([UI.pic("ic_turn", view.rotate_view, UI.LILAC, 120)]), 40).set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 30)
	Sfx.music("copy")
	bag = COL.keys()
	bag.shuffle()
	next()
func leave() -> void:
	if view: view.stop()
func next() -> void:
	if bag.is_empty(): bag = COL.keys()
	want = bag.pop_back()
	got = 0
	left = 60
	on = true
	line.text = "Show me something %s!" % want
	line.add_theme_color_override("font_color", COL[want].darkened(0.25) if want != "white" else UI.INK)
	bar.add_theme_stylebox_override("fill", UI.box(COL[want], 18, 5, 0, 0, 0))
	c.meow("ask")
	c.play("sit")
	c.mood = "wide"
func drag(_i: int, _p: Vector2, rel: Vector2) -> void: if view: view.look(rel)
func tick(dt: float) -> void:
	if not on: return
	ring.size = size() * Vector2(0.3, 0.17)
	ring.position = size() / 2 - ring.size / 2
	var b := UI.box(Color(0, 0, 0, 0), 60, 10, 0, 0, 0)
	b.border_color = Color.WHITE.lerp(COL[want], got)
	ring.add_theme_stylebox_override("panel", b)
	left -= dt
	t -= dt
	if t <= 0:
		t = 0.15
		var k := view.colour()
		if k[0] == want and k[1] > 0.38:
			got = minf(1, got + 0.17)
			Sfx.play("move", 0.8 + got, -6)
			Sfx.buzz(15)
		else: got = maxf(0, got - 0.05)
	bar.value = lerpf(bar.value, got, 0.3)
	if got >= 1: win()
	elif left <= 0:
		on = false
		line.text = "Never mind! Another one..."
		c.mood = "sad"
		await get_tree().create_timer(1.6).timeout
		next()
func win() -> void:
	on = false
	found += 1
	c.play("happy")
	c.mood = "happy"
	c.meow("happy")
	Sfx.play("combo")
	Sfx.buzz(90)
	fx.burst(Vector3(0, 0, -4), ["ic_star", "ic_love"], 20, 2.2, 1.5, 0.25)
	line.text = "%s! Purrfect!" % want.capitalize()
	State.care(3, 8)
	State.pers(3, 0.6)
	if found == 3 and int(State.s.hunt) != State.today():
		State.s.hunt = State.today()
		var g: Array = load("res://src/screens/home.gd").roll_gift()
		Sfx.play("gift")
		Main.me.toast("Today's hunt gift: " + g[0], g[1], 3.2)
	else:
		var n := State.earn(2)
		if n: Main.me.toast("+%d" % n, "ic_coin", 1.2)
	await get_tree().create_timer(1.9).timeout
	next()
