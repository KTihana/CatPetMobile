extends Game
## Fishing off the pier: swing or swipe to cast, wait for the tug, then keep the fish in the green.
const INFO := {"fish_boot": ["a boot", 0, 0.5], "fish_minnow": ["common", 1, 0.5], "fish_gold": ["common", 1, 0.6], "fish_trout": ["common", 1, 0.7], "fish_clown": ["uncommon", 2, 0.8], "fish_puff": ["uncommon", 2, 0.75], "fish_eel": ["uncommon", 2, 0.95], "fish_koi": ["rare", 3, 1.0], "fish_moon": ["very rare", 4, 1.15], "fish_star": ["star fish", 5, 1.35]}
const ODDS := [["fish_boot", 5], ["fish_minnow", 24], ["fish_gold", 19], ["fish_trout", 17], ["fish_clown", 11], ["fish_puff", 9], ["fish_eel", 7], ["fish_koi", 5], ["fish_moon", 2.2], ["fish_star", 0.8]]
var c: Cat3D
var ph := "idle"                  # idle cast wait bite reel show
var t := 0.0
var bob: Node3D
var line: MeshInstance3D
var land_p := Vector3.ZERO
var tip := Vector3(1.05, 1.55, 2.6)
var power := 0.6
var start_p := Vector2.ZERO
var holding := false
var msg: Label
var meter: Control
var zone: ColorRect
var fishm: TextureRect
var prog: ColorRect
var zy := 0.3
var zv := 0.0
var fy := 0.4
var fv := 0.0
var ft := 0.0
var got := 0.35
var cur := ""
var nib := 0.0
var show_n: Node3D
var card: Control
var sky: MeshInstance3D
var caught := 0
var waves: Array[Node3D] = []
var fake := 0.0
func build() -> void:
	gid = "fish"
	tune = "fish"
	how = "Swipe up to cast, or swing your phone! Tap when it tugs."
	how_icon = "ic_shake"
	show_lives = false
	aim(Vector3(0, 3.0, 8.4), Vector3(0, 1.35, 0), 44)
	sky = sky_quad(46, 40, -22, 8)
	(sky.material_override as ShaderMaterial).set_shader_parameter("horizon", 0.42)
	var flatm := StandardMaterial3D.new()
	flatm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flatm.albedo_color = Data.col("blue", 1).lerp(Data.col("navy", 1), 0.0 if State.daylight() > 0.4 else 0.55)
	var sea := Data.quad(60, 34, flatm)
	sea.rotation.x = -PI / 2
	sea.position = Vector3(0, -0.3, -5)
	add_child(sea)
	for i in 22:
		var w := Data.solid("box", "sky", Vector3(randf_range(0.5, 1.3), 0.005, 0.05))
		w.position = Vector3(randf_range(-7, 7), -0.29, randf_range(-16, 1.2))
		add_child(w)
		waves.append(w)
	for i in 9:
		var p := Data.solid("box", "wood" if i % 2 else "tan", Vector3(4.4, 0.16, 0.42))
		p.position = Vector3(0, 0, 1.6 + i * 0.44)
		add_child(p)
	for s in [-1, 1]:
		var p := Data.solid("cyl", "dkwood", Vector3(0.24, 1.5, 0.24))
		p.position = Vector3(s * 2.0, 0.1, 1.55)
		add_child(p)
	c = my_cat(1.0)
	c.position = Vector3(0.1, 0.08, 2.7)
	c.rotation.y = PI - 0.45
	var rod := Data.solid("cyl", "brown", Vector3(0.045, 1.7, 0.045))
	var dir := (tip + Vector3(0, 0, -0.35) - Vector3(0.62, 0.85, 2.35)).normalized()
	var hold := Node3D.new()
	hold.add_child(rod)
	hold.quaternion = Quaternion(Vector3.UP, dir)
	hold.position = Vector3(0.62, 0.85, 2.35)
	add_child(hold)
	tip = hold.position + dir * 0.85
	bob = Node3D.new()
	var b1 := Data.solid("ball", "red", Vector3.ONE * 0.24)
	var b2 := Data.solid("ball", "white", Vector3(0.25, 0.12, 0.25))
	b2.position.y = -0.05
	bob.add_child(b1)
	bob.add_child(b2)
	add_child(bob)
	bob.visible = false
	line = MeshInstance3D.new()
	line.mesh = ImmediateMesh.new()
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color.WHITE
	line.material_override = lm
	add_child(line)
	msg = UI.label("", 62, Color.WHITE, 20)
	msg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	msg.offset_top = -330
	msg.offset_bottom = -230
	ui.add_child(msg)
	Phone.swung.connect(func(s): if ph == "idle" and state == 1 and not paused: cast(s))
	var bk := UI.button("Fish book", book, UI.LILAC, 40, "fish_koi")
	bottom(bk, 60)
	_meter()
	State.set_tint(State.tint().lerp(Color.WHITE, 0.3))
func _meter() -> void:
	meter = Control.new()
	meter.size = Vector2(150, 900)
	meter.position = Vector2(size().x - 200, 330 + UI.safe().y)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.box(Color("dff2ff"), 40, 8, 0, 0, 0))
	p.size = meter.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_child(p)
	zone = ColorRect.new()
	zone.color = UI.MINT
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_child(zone)
	fishm = UI.image("ic_food", 110)
	fishm.size = Vector2(110, 110)
	meter.add_child(fishm)
	prog = ColorRect.new()
	prog.color = UI.GOLD
	prog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_child(prog)
	meter.visible = false
	ui.add_child(meter)
func begin() -> void: idle_phase()
func idle_phase() -> void:
	ph = "idle"
	msg.text = "Swipe up to cast!"
	bob.visible = false
	c.play("sit")
	c.mood = "open"
	if show_n: show_n.queue_free()
	show_n = null
	if card: card.queue_free()
	card = null
func cast(p: float) -> void:
	power = clampf(p, 0.3, 1.0)
	ph = "cast"
	t = 0
	msg.text = ""
	Sfx.play("whoosh")
	Sfx.buzz(40)
	c.play("wave")
	land_p = Vector3(randf_range(-1.0, 0.7), -0.22, lerpf(-1.0, -6.5, power))
	bob.visible = true
func down(_i: int, p: Vector2) -> void:
	start_p = p
	holding = true
	match ph:
		"wait":
			msg.text = "Too soon!"
			Sfx.play("no")
			await get_tree().create_timer(0.7).timeout
			if ph == "wait": idle_phase()
		"bite": hook()
		"show": if t > 0.8: idle_phase()
func up(_i: int, p: Vector2) -> void:
	holding = false
	if ph == "idle" and start_p.y - p.y > 90: cast((start_p.y - p.y) / size().y * 2.2)
	elif ph == "idle" and start_p.distance_to(p) < 30 and time - ended > 0.2: cast(0.6)
func roll() -> String:
	var s := 0.0
	for o in ODDS: s += _w(o)
	var r := randf() * s
	for o in ODDS:
		r -= _w(o)
		if r <= 0: return o[0]
	return "fish_minnow"
func _w(o: Array) -> float: return o[1] * (1.0 + power * 0.8 if INFO[o[0]][1] >= 3 else 1.0)      # long casts reach rarer fish
func hook() -> void:
	ph = "reel"
	t = 0
	cur = roll()
	got = 0.35
	zy = 0.25
	zv = 0
	fy = 0.35
	msg.text = "Hold to lift!"
	meter.visible = true
	Sfx.play("reel")
	Sfx.buzz(120, 1)
	c.mood = "wide"
func play(dt: float) -> void:
	t += dt
	match ph:
		"cast":
			var k := clampf(t / 0.8, 0, 1)
			bob.position = tip.lerp(land_p, k) + Vector3(0, sin(k * PI) * 2.2, 0)
			if k >= 1:
				ph = "wait"
				t = randf_range(-6.5, -2.0)
				fake = randf_range(0.8, 2.0)
				msg.text = "Wait for it..."
				Sfx.play("splash", 1.2, -4)
				fx.burst(land_p, ["ball:sky", "ball:white"], 8, 1.6, 6, 0.14, 0.5)
				c.play("sit")
				c.look_at_point = land_p
		"wait":
			fake -= dt
			var dip := 0.0
			if fake < 0:
				dip = sin(clampf(-fake / 0.25, 0, 1) * PI) * 0.1
				if fake < -0.25:
					fake = randf_range(0.8, 2.2)
					Sfx.buzz(20, 0.25)
			bob.position = land_p + Vector3(0, sin(time * 2.4) * 0.035 - dip, 0)
			if t >= 0:
				ph = "bite"
				t = 0
				msg.text = "NOW!"
				UI.pop(msg)
				Sfx.play("bite")
				Sfx.buzz(260, 1)
				c.play("crouch")
				fx.burst(land_p, ["ball:sky", "ball:white"], 12, 2.2, 6, 0.18, 0.6)
		"bite":
			bob.position = land_p + Vector3(randf_range(-0.05, 0.05), -0.16, 0)
			if t > 0.95:
				msg.text = "It got away!"
				Sfx.play("no")
				ph = "gone"
				t = 0
		"gone": if t > 1.2: idle_phase()
		"reel": reel(dt)
	for w in waves: w.position.x += sin(time + w.position.z) * dt * 0.15
	_line()
func reel(dt: float) -> void:
	var hard: float = INFO[cur][2]
	zv += (2.6 if holding else -2.3) * dt
	zv = clampf(zv, -1.3, 1.3)
	zy += zv * dt
	var zh := 0.30 - hard * 0.06
	if zy < 0: zy = 0; zv = -zv * 0.3
	if zy > 1 - zh: zy = 1 - zh; zv = -zv * 0.2
	ft -= dt
	if ft <= 0:
		ft = randf_range(0.5, 1.2) / hard
		fv = randf_range(-0.85, 0.85) * hard
	fy += fv * dt
	if fy < 0.06 or fy > 0.94:
		fy = clampf(fy, 0.06, 0.94)
		fv = -fv
	var inside := fy > zy and fy < zy + zh
	got += dt * (0.30 if inside else -0.19 - 0.05 * hard)
	if inside and fmod(time, 0.1) < dt:
		Sfx.play("reel", 0.9 + got * 0.5, -10)
		Sfx.buzz(10, 0.2)
	var H := 900.0 - 24
	zone.position = Vector2(12, 12 + H * (1 - zy - zh))
	zone.size = Vector2(126, H * zh)
	zone.color = UI.MINT if inside else Color("f0b8c8")
	fishm.position = Vector2(20, 12 + H * (1 - fy) - 55)
	prog.size = Vector2(26, H * clampf(got, 0, 1))
	prog.position = Vector2(-44, 12 + H - prog.size.y)
	bob.position = land_p.lerp(tip * Vector3(1, 0, 1) + Vector3(0, -0.2, -1.2), clampf(got, 0, 1)) + Vector3(randf_range(-0.08, 0.08), 0, 0)
	if got >= 1: win()
	elif got <= 0:
		meter.visible = false
		msg.text = "It slipped away!"
		Sfx.play("no")
		c.meow("sad")
		ph = "gone"
		t = 0
func win() -> void:
	ph = "show"
	t = 0
	meter.visible = false
	msg.text = ""
	bob.visible = false
	caught += 1
	var first: bool = not State.s.fish.has(cur)
	State.s.fish[cur] = int(State.s.fish.get(cur, 0)) + 1
	State.give(cur)
	var r: int = INFO[cur][1]
	var pts: int = [1, 5, 12, 30, 60, 120][r]
	add(pts)
	State.s.best.fish = maxi(int(State.s.best.get("fish", 0)), score)
	State.care(3, 5)
	Sfx.play("splash")
	Sfx.play("win" if r >= 3 else "gift")
	c.play("happy")
	c.mood = "happy"
	c.meow("happy")
	show_n = Data.prop(cur, 2.2 + r * 0.15)
	show_n.position = Vector3(0, 2.6, 2.2)
	add_child(show_n)
	fx.burst(show_n.position, ["ic_star", "ball:sky"], 10 + r * 6, 2.5, 3, 0.2)
	var col := UI.column([UI.label(Data.item_name(cur) if cur != "fish_boot" else "Well... it's a boot!", 60, UI.ROSE), UI.label("%s, worth %d" % [INFO[cur][0], int(Data.items[cur].price)], 38, UI.DIM)], 4)
	if first: col.add_child(UI.label("New in your fish book!", 40, UI.GOLD, 12))
	card = bottom(UI.panel(col), 240)
	UI.pop(card)
func _line() -> void:
	var m: ImmediateMesh = line.mesh
	m.clear_surfaces()
	if not bob.visible: return
	m.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 13:
		var k := i / 12.0
		m.surface_add_vertex(tip.lerp(bob.position, k) - Vector3(0, sin(k * PI) * (0.5 if ph == "wait" else 0.1), 0))
	m.surface_end()
func book() -> void:
	paused = true
	var col := Main.me.sheet("Fish book", func(): paused = false)
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 26)
	for id in INFO:
		var n := int(State.s.fish.get(id, 0))
		var im := UI.image(id, 170)
		if n == 0: im.modulate = Color(0.1, 0.05, 0.2, 0.35)
		g.add_child(UI.column([im, UI.label(Data.item_name(id) if n else "?", 30), UI.label("×%d" % n if n else INFO[id][0], 28, UI.DIM)], 0))
	col.add_child(g)
func quit() -> void:
	if state == 1 and caught:
		State.s.plays.fish = int(State.s.plays.get("fish", 0)) + 1
		State.touch()
	super()
func bot(_dt: float) -> void:
	match ph:
		"idle": cast(0.9)
		"bite": if t > 0.2: hook()
		"reel": holding = zy + 0.13 + zv * 0.25 < fy
		"show": if t > 1.5: idle_phase()
