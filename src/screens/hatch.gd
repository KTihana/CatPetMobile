extends Screen
## Questions from the stars, a falling comet, and the cat inside it. arg "again": wave goodbye first. arg "more": another cat joins.
const QZ := [["It's raining! What now?", ["Snack time", "Warm nap", "Jump in puddles"], [0, 1, 2]], ["You find a box.", ["Peek inside", "Hide in it", "Knock it over"], [3, 3, 4]], ["Pick a midnight wish.", ["A big feast", "More pillows", "A tiny haunting"], [0, 1, 4]], ["A friend is sad.", ["Hug them", "Tell a joke", "Share your fish"], [3, 2, 0]], ["Best sound?", ["Purring", "Crinkly bags", "Spooky wind"], [1, 2, 4]], ["Choose a hat!", ["Chef hat", "Top hat", "Witch hat"], [0, 2, 4]], ["Sunday plans?", ["See everyone", "Do nothing", "Read a mystery"], [0, 1, 3]], ["What's in your bag?", ["Fish crackers", "A soft blanket", "A bouncy ball"], [0, 1, 2]]]
var step := 0
var t := 0.0
var q := 0
var pts := [0, 0, 0, 0, 0]
var order := range(8)
var kind := 0
var box: Control
var comet: Node3D
var trail := []
var cracks := 0
var glow := []
var c: Cat3D
var ground: Node3D
var ring: MeshInstance3D
var rays: Node3D
var stars_row: HBoxContainer
var hint: Label
var force := -1

func setup() -> void:
	show_coins = false
	aim(Vector3(0, 1.5, 8.2), Vector3(0, 1.75, 0), 40)
	var sk := sky_quad(16, 16, -6, 2.6, false)
	space(sk.material_override)
	(sk.material_override as ShaderMaterial).set_shader_parameter("zoom", 1.0)
	ground = Node3D.new()
	add_child(ground)
	for g in [["plum", Vector3(15, 3.2, 7), Vector3(0, -1.72, -1)], ["purple", Vector3(15, 3.2, 6.6), Vector3(0, -1.65, -1.2)]]:
		var m := Data.solid("ball", g[0], g[1])
		m.position = g[2]
		ground.add_child(m)
	for i in 9:
		var m := Data.solid("ball", "plum", Vector3(0.5, 0.06, 0.24) * randf_range(0.6, 1.3))
		m.position = Vector3(fmod(i * 1.37, 5.0) - 2.4, -0.12 - absf(fmod(i * 1.37, 5.0) - 2.4) * 0.03, 0.9 + (i % 3) * 0.35)
		ground.add_child(m)
	order.shuffle()
	hint = UI.label("", 54, Color.WHITE, 16)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -260
	hint.offset_bottom = -160
	ui.add_child(hint)
	Sfx.music("theme")
	if arg is String and arg == "again" and State.has_cat(): goodbye()
	else: intro()

func goodbye() -> void:
	step = 0
	c = Cat3D.from_state(State.cat())
	c.mood = "sad"
	add_child(c)
	var l := title("Bye-bye, %s!" % State.cat().name)
	c.meow("sad")
	await wait(2.2)
	c.mood = "happy"
	c.play("wave")
	await wait(2.4)
	c.play("walk")
	c.rotation.y = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(c, "rotation:y", PI * 0.86, 0.5)
	tw.tween_property(c, "position", Vector3(1.6, 1.4, -5), 4.2).set_delay(0.4)
	tw.tween_property(c, "scale", Vector3.ONE * 0.3, 4.2).set_delay(0.4)
	for i in 9:
		fx.burst(c.global_position, ["ic_star"], 2, 0.6, 0.4, 0.18)
		await wait(0.46)
	c.queue_free()
	c = null
	l.queue_free()
	State.s.cats.remove_at(int(State.s.active))
	State.s.active = 0
	State.save_now()
	intro()

func title(s: String, y := 0.10, sz := 92) -> Label:
	var l := UI.wrap(UI.label(s, sz, UI.GOLD, 26))
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.anchor_top = y
	l.anchor_bottom = y
	l.offset_left = 40
	l.offset_right = -40
	l.offset_bottom = 200
	ui.add_child(l)
	return l
func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func intro() -> void:
	step = 1
	t = 0
	var l := title("The stars have a few questions...", 0.34)
	l.modulate.a = 0
	create_tween().tween_property(l, "modulate:a", 1.0, 0.6)
	await wait(2.4)
	l.queue_free()
	ask()

func ask() -> void:
	step = 2
	if box: box.queue_free()
	var Q: Array = QZ[order[q]]
	stars_row = UI.row([], 18)
	for i in 4:
		var im := UI.image("ic_star", 74)
		im.modulate = Color.WHITE if i <= q else Color(1, 1, 1, 0.28)
		stars_row.add_child(im)
	var col := UI.column([stars_row, UI.panel(UI.wrap(UI.label(Q[0], 66), 780))], 44)
	for i in 3:
		var b := UI.button(Q[1][i], answer.bind(Q[2][i]), [UI.PINK, UI.LILAC, UI.MINT][i], 60)
		b.custom_minimum_size = Vector2(840, 170)
		col.add_child(b)
	box = UI.full(CenterContainer.new())
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)
	ui.add_child(box)
	box.modulate.a = 0
	create_tween().tween_property(box, "modulate:a", 1.0, 0.25)

func answer(k: int) -> void:
	if step != 2: return
	pts[k] += 2
	q += 1
	if q < 4: return ask()
	var b := 0
	for i in range(1, 5):
		if pts[i] > pts[b] or (pts[i] == pts[b] and randi() % 2): b = i
	kind = force if force >= 0 else State.hatch_kind(b)
	box.queue_free()
	box = null
	fall()

func fall() -> void:
	step = 3
	t = 0
	Sfx.music("")
	Sfx.play("whoosh")
	comet = Node3D.new()
	var m := Data.prop("comet", 1.15)
	m.position.y = -0.7
	comet.add_child(m)
	add_child(comet)
	for i in 26:
		var k := i / 26.0
		var s := Data.solid("ball", "yellow" if k < 0.3 else "gold" if k < 0.55 else "coral" if k < 0.8 else "purple", Vector3.ONE)
		add_child(s)
		trail.append(s)

func tick(dt: float) -> void:
	t += dt
	if step == 3 and comet:
		var o := t - dt
		if o < 3.0 and t >= 3.0: Sfx.play("whoosh", 0.7, 3)
		var k := clampf(t / 4.3, 0, 1)
		var e := k * k * k
		var from := Vector3(1.9, 5.2, -4)
		var to := Vector3(0, 0.75, 0.3)
		comet.position = from.lerp(to, e)
		comet.scale = Vector3.ONE * (0.12 + e * 0.88)
		comet.rotation = Vector3(t * 1.7, t * 2.3, 0) * (1 - e)
		for i in trail.size():
			var j := i / float(trail.size())
			trail[i].position = comet.position + (from - to).normalized() * j * (0.8 + e * 4.4) + Vector3(sin(t * 30 + i), cos(t * 27 + i), 0) * 0.03
			trail[i].scale = Vector3.ONE * maxf(0.02, (0.10 + e * 1.15) * (1 - j))
		if t >= 4.3:
			step = 4
			for s in trail: s.queue_free()
			trail.clear()
			Sfx.play("boom")
			Sfx.play("thunder")
			Sfx.buzz(500, 1.0)
			shake = 2.4
			fx.burst(to, ["ball:orange", "ball:gold", "ball:yellow", "ic_star"], 60, 5.0, 5, 0.3, 1.3)
			t = 0
			Main.me.fade.color = Color(1, 1, 1, 0.9)
			var tw := create_tween()
			tw.tween_property(Main.me.fade, "color:a", 0.0, 0.5)
			tw.tween_callback(func(): Main.me.fade.color = Color(UI.INK, 0))
			await wait(1.2)
			hint.text = "Something's inside! Tap or shake!"
			step = 5
	if comet: comet.position.x = lerpf(comet.position.x, 0, 1 - exp(-dt * 14)) if step >= 4 else comet.position.x
	if rays: rays.rotation.z += dt * 0.35
	if c and step >= 6: c.hop = maxf(0, sin(clampf(t / 0.7, 0, 1) * PI) * 1.1)

func press(_i: int, p: Vector2) -> void:
	if step == 5: crack()
	elif step == 7 and t > 1.8: finish()
func _ready() -> void: Phone.shaken.connect(func(_s): if step == 5: crack())
func crack() -> void:
	cracks += 1
	Sfx.play("crack", 0.9 + cracks * 0.08)
	Sfx.buzz(60, 0.8)
	shake = 0.8
	comet.position.x = [-0.12, 0.12].pick_random()
	fx.burst(Vector3(0, 0.9, 1.0), ["box:navy", "box:plum", "ic_star"], 8, 2.6, 6, 0.16)
	for i in 4:                  # light leaks out through new cracks
		var a := cracks * 2.4 + i * 0.2
		var g := Data.solid("box", "glow", Vector3(0.05, 0.26, 0.04))
		g.position = Vector3(cos(a), sin(a), 0) * (0.12 + i * 0.15) + Vector3(0, 0.02, 0.62 - i * 0.045)
		g.rotation.z = a - PI / 2 + randf_range(-0.6, 0.6)
		comet.add_child(g)
	if cracks >= 5: born()

func born() -> void:
	step = 6
	t = 0
	hint.text = ""
	comet.queue_free()
	comet = null
	Sfx.play("boom")
	Sfx.play("gift")
	Sfx.buzz(300, 1.0)
	shake = 1.5
	fx.burst(Vector3(0, 0.9, 0.5), ["ball:yellow", "ball:pink", "ball:sky", "ball:mint", "ic_star", "ic_love"], 70, 4.0, 3.2, 0.24, 1.4)
	rays = Node3D.new()
	rays.position = Vector3(0, 0.9, -3.4)
	for i in 10:
		var r := Data.solid("cone", "yellow" if i % 2 else "pink", Vector3(1.7, 9, 0.02))
		r.rotation.z = i * TAU / 10 + PI
		r.position = Vector3(-sin(i * TAU / 10 + PI), cos(i * TAU / 10 + PI), 0) * 4.5 * -1
		rays.add_child(r)
	for r in rays.get_children():
		r.position = r.transform.basis.y.normalized() * -4.5
	add_child(rays)
	var d := State.hatch(kind)
	c = Cat3D.make(kind, 0, d.wear)
	c.scale = Vector3.ONE * 1.5
	c.mood = "wide"
	c.position.z = 0.4
	add_child(c)
	aim(Vector3(0, 1.1, 8.2), Vector3(0, 0.75, 0), 40)
	c.play("pounce", 0)
	Sfx.music("theme")
	await wait(0.7)
	c.meow("hi")
	c.mood = "happy"
	c.play("happy")
	c.squash = 0.7
	Sfx.play("land")
	step = 7
	title(d.name + "!", 0.08, 150)
	if kind >= 5: title("A rare star cat", 0.19, 64)
	var e := LineEdit.new()
	e.text = d.name
	e.max_length = 12
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", 60)
	e.custom_minimum_size = Vector2(560, 130)
	e.text_changed.connect(func(s): d.name = s.strip_edges() if s.strip_edges() != "" else Data.cats[kind].name)
	var col := UI.column([UI.label("Name your cat", 44, Color.WHITE, 14), e, UI.button("Take me home", finish, UI.MINT, 62)], 20)
	bottom(col, 110)
	UI.pop(col)
func finish() -> void:
	State.save_now()
	Main.me.go("home")
func back() -> void:
	if State.has_cat() and step <= 2: Main.me.go("home")
