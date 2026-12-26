extends Screen
## The capsule machine outside Clothing. Coins drop, you turn the crank with your finger, a capsule rolls out, you open it.
## The rules (price, odds, doubles) live in src/v3/gacha.gd. The prize is yours the moment the coins are paid.
const TALL := 2.3                          # the machine is scaled to this height
const TURN := TAU * 1.15                   # how far the crank goes for one capsule
const REST := Vector3(-0.10, 0.0, 1.75)    # where the capsule comes to lie
const CR := 0.21                           # radius of a capsule
const TINTS := [Color("8cccf8"), Color("8cccf8"), Color("f79ac4"), Color("ffce54")]
const WORDS := ["", "Common", "Special", "Rare"]
var phase := "ready"                       # ready coins crank roll tap open show
var box: Node3D                            # the machine; it shakes
var crank: Node3D
var slot := Vector3(0.30, 0.86, 0.50)      # places on the machine, in its own metres
var chute := Vector3(0.0, 0.24, 0.55)
var hub := Vector3(0.0, 0.62, 0.52)
var balls: Array = []                      # capsules behind the glass: {n, at, y, v}
var caps: Node3D
var top_: Node3D
var low: Node3D
var vel := Vector3.ZERO
var prize: Node3D
var stand: Node3D
var rays: MeshInstance3D
var got := {}
var turned := 0.0
var notch := 0.0
var last_a := INF
var twist := 0.0
var jolt := 0.0
var t0 := 0.0
var panel: Control
var c: Cat3D
var at := Vector3(0, 1.35, 0)
var eye := Vector3(0, 1.9, 8.2)
var at_to := at
var eye_to := eye
var sheet_open := false

func setup() -> void:
	State.set_tint(State.tint())
	State.light_mood(State.hour_mood())
	_street()
	_machine()
	c = Cat3D.from_state(State.cat())
	c.position = Vector3(-0.90, 0, 0.50)
	c.rotation.y = 0.75
	add_child(c)
	c.play("sit", 0)
	header("Gachapon")
	Sfx.music("town")
	view("ready")
	at = at_to
	eye = eye_to + Vector3(0, 0.2, 1.2)
	_panel()
func back() -> void:
	if phase == "show": again()
	else: Main.me.go("town")

# ------------------------------------------------------------------ the place
func put(id: String, p: Vector3, sc := 1.0, ry := 0.0) -> Node3D:
	if not Data.has_mesh(id): return null
	var n := Data.prop(id, sc)
	n.position = p
	n.rotation.y = ry
	add_child(n)
	return n
func _street() -> void:
	var sky := sky_quad(20, 14, -9, 5.4)
	(sky.material_override as ShaderMaterial).set_shader_parameter("horizon", 0.34)
	var f := Data.tiled("street_cobble", Rect2(-5, 0, 10, 7))
	f.rotation.x = -PI / 2
	f.position = Vector3(0, 0, 6.0)
	add_child(f)
	put("h_bout", Vector3(0.70, 0, -2.0), 1.3)
	put("board_bout", Vector3(0.70, 0, -2.0), 1.3)
	put("st_tree", Vector3(-2.3, 0, -3.2), 1.6)
	put("st_lamp", Vector3(-1.75, 0, -0.75), 1.35)
	put("st_bush", Vector3(-1.75, 0, -0.35), 0.8)
	put("st_bush2", Vector3(1.75, 0, -0.45), 0.8, 0.4)
	if State.daylight() < 0.4:
		_glow(Vector3(0.1, 0.02, 0.9), Vector2(5.2, 3.6), 0.34, false)
		_glow(Vector3(-1.75, 2.8, -0.6), Vector2(1.9, 1.9), 0.30, true)
func _glow(p: Vector3, s: Vector2, a: float, up: bool) -> void:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, shadows_disabled, depth_draw_never;\nuniform float a = 0.3;\nvoid fragment(){float d=length(UV-0.5)*2.0;float k=(1.0-step(1.0,d))*0.34+(1.0-step(0.7,d))*0.33+(1.0-step(0.4,d))*0.33;ALBEDO=vec3(1.0,0.74,0.36)*k*a;}"
	m.set_shader_parameter("a", a)
	var q := Data.quad(s.x, s.y, m, false)
	q.position = p
	if not up: q.rotation.x = -PI / 2
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)

# ------------------------------------------------------------------ the machine
static func half(top: bool) -> Node3D:
	var id := "capsule_top" if top else "capsule_bottom"
	var h := Node3D.new()
	if Data.has_model(id):
		var n := Data.prop(id)
		var b := Data.bounds(id)
		n.scale = Vector3.ONE * (2.0 * CR / b.size.x)
		n.position = Vector3(-b.get_center().x, -(b.position.y if top else b.end.y), -b.get_center().z) * n.scale.x
		h.add_child(n)
	else:                                      # stand-in until the model is there
		var n := Data.solid("ball", "white" if top else "pink", Vector3.ONE * CR * 1.96)
		n.position.y = CR * (0.06 if top else -0.06)
		h.add_child(n)
	return h
static func tint(n: Node3D, col: Color) -> void:
	for q in n.get_children():
		if q is MeshInstance3D and q.material_override is ShaderMaterial and q.material_override.shader.resource_path.get_file() in ["painted.gdshader", "blister.gdshader"]:
			q.material_override = q.material_override.duplicate()
			q.material_override.set_shader_parameter("tint", col)
## The machine as one node with its feet on 0; town uses it too. meta "crank" is the part that turns.
static func machine() -> Node3D:
	var m := Node3D.new()
	if Data.has_model("gachapon"):
		var n := Data.prop("gachapon")
		var b := Data.bounds("gachapon")
		var s := TALL / b.size.y
		n.scale = Vector3.ONE * s
		n.position = Vector3(0, -b.position.y * s, 0)
		m.add_child(n)
		if Data.has_model("gacha_crank"):
			var k := Data.prop("gacha_crank")
			k.scale = n.scale
			k.position = Vector3(0, 0.64, 0.475) * s                # HUB in tools/blender/props_prizes.py
			m.add_child(k)
			m.set_meta("crank", k)
	else:
		for q in [["box", "red", Vector3(1.05, 0.98, 0.90), Vector3(0, 0.55, 0)], ["box", "dkwood", Vector3(1.12, 0.12, 0.98), Vector3(0, 0.06, 0)], ["box", "cream", Vector3(1.14, 0.10, 0.98), Vector3(0, 1.06, 0)], ["ball", "sky", Vector3(1.10, 1.06, 0.96), Vector3(0, 1.56, -0.04)], ["cyl", "red", Vector3(0.80, 0.14, 0.72), Vector3(0, 2.10, -0.04)], ["cone", "red", Vector3(0.22, 0.24, 0.12), Vector3(-0.28, 2.24, 0)], ["cone", "red", Vector3(0.22, 0.24, 0.12), Vector3(0.28, 2.24, 0)], ["box", "ink", Vector3(0.40, 0.28, 0.06), Vector3(0, 0.26, 0.45)], ["box", "gold", Vector3(0.12, 0.18, 0.05), Vector3(0.30, 0.86, 0.46)]]:
			var n := Data.solid(q[0], q[1], q[2])
			n.position = q[3]
			m.add_child(n)
		var k := Node3D.new()
		for q in [["cyl", "gold", Vector3(0.36, 0.06, 0.36), PI / 2], ["box", "gold", Vector3(0.52, 0.10, 0.08), 0.0]]:
			var n := Data.solid(q[0], q[1], q[2])
			n.rotation.x = q[3]
			n.position.z = 0.02 if q[0] == "cyl" else 0.07
			k.add_child(n)
		k.position = Vector3(0, 0.62, 0.47)
		m.add_child(k)
		m.set_meta("crank", k)
	return m
func _machine() -> void:
	box = machine()
	box.position = Vector3(0.36, 0, 0)
	add_child(box)
	crank = box.get_meta("crank", null)
	if crank: hub = crank.position + Vector3(0, 0, 0.05)
	if Data.has_model("gachapon"):             # measured on the model: coin slot and flap
		var s := TALL / Data.bounds("gachapon").size.y
		slot = Vector3(0.29, 0.455, 0.50) * s
		chute = Vector3(0.0, 0.27, 0.56) * s

# ------------------------------------------------------------------ words and buttons
func _panel() -> void:
	if panel: panel.queue_free()
	panel = null
	var col: Control
	match phase:
		"ready":
			var go := UI.button(str(Gacha.PRICE), pay, UI.GOLD, 58, "ic_coin")
			go.name = "pay"
			var see := UI.button("Collection", collection, UI.LILAC, 40)
			see.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			col = UI.column([UI.label("One capsule, one surprise", 38, UI.DIM), UI.row([see, go], 20)], 12)
		"crank": col = UI.row([UI.image("ic_turn", 72), UI.label("Turn the crank", 48)], 14)
		"tap": col = UI.row([UI.image("ic_paw", 72), UI.label("Tap or twist to open", 48)], 14)
		"show":
			var id: String = got.id
			var name_ := Data.item_name(id) if Data.items.has(id) else "Sticker: " + id.trim_prefix("st_").replace("_", " ").capitalize()
			var line := UI.row([_pill(WORDS[got.rarity], TINTS[got.rarity])], 10)
			if got.new: line.add_child(_pill("NEW", UI.MINT))
			else: line.add_child(_pill("Double: %d coins back" % int(got.get("back", 0)), UI.PAPER))
			var where := "Add it to a photo in your diary" if not Data.items.has(id) else "Place it in Decorate" if got.new else "You already have this one"
			var more := UI.button("Again  %d" % Gacha.PRICE, func():
				again()
				pay(), UI.GOLD, 44, "ic_coin")
			more.name = "more"
			col = UI.column([line, UI.wrap(UI.label(name_, 54), 820), UI.label(where, 34, UI.DIM), UI.row([UI.button("Collection", collection, UI.LILAC, 38), more], 18)], 10)
		_: return
	panel = bottom(UI.panel(col), 44)
	var p := panel.get_child(0) as Control
	_pop_soon.call_deferred(p.get_instance_id())
func _pill(t: String, col: Color) -> Control:
	var p := UI.panel(UI.label(t, 32))
	p.add_theme_stylebox_override("panel", UI.box(col, 20, 5, 0, 18, 4))
	return p
## Everything there is, dark while you do not have it, and the odds in plain sight.
func collection() -> void:
	var all := Gacha.collection()
	all.sort_custom(func(a, b): return a.rarity > b.rarity if a.rarity != b.rarity else false)
	var n: int = all.filter(func(q): return q.have).size()
	var s := Main.me.sheet("Collection  %d / %d" % [n, all.size()], Callable(), 980.0)
	var o := []
	for q in Gacha.odds(): o.append(_pill("%s %d%%" % [q.name, q.chance], TINTS[q.rarity]))
	s.add_child(UI.row(o, 12))
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	for q in all:
		var p := UI.panel(Control.new())
		var im := UI.image(q.id if UI.icon(q.id) else "ic_gift", 124)
		p.get_child(0).queue_free()
		p.remove_child(p.get_child(0))
		p.add_child(im)
		p.add_theme_stylebox_override("panel", UI.box(TINTS[q.rarity].lightened(0.45) if q.have else Color("d9cfe4"), 24, 5, 0, 18, 14))
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		if not q.have: im.self_modulate = Color(0.10, 0.06, 0.16, 0.80)      # a silhouette
		var k := 0
		if State.s.gacha.get("got") is Dictionary: k = int(State.s.gacha.got.get(q.id, 0))
		if q.have and k > 1:
			var l := UI.label("×%d" % k, 28, Color.WHITE, 10)
			l.size_flags_horizontal = Control.SIZE_SHRINK_END
			l.size_flags_vertical = Control.SIZE_SHRINK_END
			p.add_child(l)
		g.add_child(p)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(900, minf(size().y * 0.48, ceilf(all.size() / 5.0) * 168.0))
	sc.add_child(g)
	s.add_child(sc)
	s.add_child(UI.wrap(UI.label(Gacha.rules(), 30, UI.DIM), 880))
	s.add_child(UI.wrap(UI.label("A rare one within %d capsules, for sure" % Gacha.left() if Gacha.left() > 1 else "The next capsule is a rare one", 32, UI.ROSE), 880))
	var ok := UI.button("Close", func(): Main.me.close_sheet(), UI.MINT, 42)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.add_child(ok)

# ------------------------------------------------------------------ one capsule, step by step
func to(p: String) -> void:
	phase = p
	t0 = time
	view(p)
	_panel()
func view(p: String) -> void:
	match p:
		"ready", "coins":
			at_to = Vector3(0, 1.22, 0)
			eye_to = Vector3(0.05, 1.75, 7.3)
		"crank":
			at_to = box.position + hub + Vector3(-0.02, 0.10, 0)
			eye_to = box.position + hub + Vector3(0.15, 0.55, 4.3)
		"roll", "tap", "open":
			at_to = REST + Vector3(0.04, 0.46, 0)
			eye_to = REST + Vector3(0.0, 1.05, 3.0)
		"show":
			at_to = REST + Vector3(0, 0.50, 0)
			eye_to = REST + Vector3(0, 1.05, 3.6)
func pay() -> void:
	if phase != "ready": return
	got = Gacha.pull()
	if got.is_empty():
		Sfx.play("no")
		Main.me.toast("You need %d more coins" % maxi(1, Gacha.PRICE - int(State.s.coins)), "ic_coin")
		return
	to("coins")
	for i in 5:                                # five little coins of five
		var n: Sprite3D = fx.sprite("ic_coin", 0.17)
		n.no_depth_test = false
		n.position = Vector3(-0.35 + i * 0.16, 0.35, 2.7)
		n.visible = false
		add_child(n)
		var goal := box.position + slot
		var from := n.position
		var tw := create_tween()
		tw.tween_interval(i * 0.13)
		tw.tween_callback(func(): n.visible = true)
		tw.tween_method(func(k: float):
			n.position = from.lerp(goal, k) + Vector3(0, sin(k * PI) * 0.75, 0.04)
			n.pixel_size = lerpf(0.20, 0.11, k) / 192.0, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func():
			n.queue_free()
			Sfx.play("coin", 0.9 + i * 0.06, -3)
			Sfx.buzz(14, 0.3)
			jolt = 0.25)
	await get_tree().create_timer(1.25).timeout
	if phase == "coins":
		turned = 0.0
		notch = 0.0
		last_a = INF
		to("crank")
func wind(a: float) -> void:
	if phase != "crank" or a <= 0.0: return
	turned += a
	if crank: crank.rotation.z -= a
	while turned >= notch:                     # every notch you hear and feel
		notch += 0.42
		jolt = 0.55
		Sfx.play("key", 0.72 + 0.25 * turned / TURN, -5)
		if int(notch / 0.42) % 3 == 1: Sfx.play("rattle", 0.9, -9)
		Sfx.buzz(18, 0.45)
	if turned >= TURN: _drop()
func _drop() -> void:
	Sfx.play("clank", 0.9)
	Sfx.buzz(60, 0.8)
	jolt = 1.0
	caps = Node3D.new()
	low = half(false)
	top_ = half(true)
	tint(top_, TINTS[got.rarity])
	caps.add_child(low)
	caps.add_child(top_)
	caps.position = box.position + chute
	add_child(caps)
	vel = Vector3((REST.x - caps.position.x) * 0.95, 1.0, (REST.z - caps.position.z) * 0.95)
	c.look_at_point = caps.position
	c.mood = "starry_awe"
	to("roll")
func _roll(dt: float) -> void:
	vel.y -= 8.5 * dt
	var was := caps.position
	caps.position += vel * dt
	if caps.position.y < CR and vel.y < 0:
		caps.position.y = CR
		if vel.y < -0.5:
			Sfx.play("land", 1.5, clampf(-14.0 - vel.y * 4.0, -14, -2))
			Sfx.buzz(20, 0.4)
		vel.y = -vel.y * 0.52 if vel.y < -0.5 else 0.0
	var go := caps.position - was
	if absf(go.z) + absf(go.x) > 0.0: caps.rotate(Vector3(go.z, 0, -go.x).normalized(), Vector2(go.x, go.z).length() / CR)
	if caps.position.z >= REST.z or time - t0 > 2.4:
		vel = Vector3.ZERO
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(caps, "position", REST + Vector3(0, CR, 0), 0.3)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(caps, "quaternion", Quaternion(Vector3.BACK, 0.22), 0.3)
		twist = 0.0
		to("tap")
func open() -> void:
	if phase != "tap": return
	to("open")
	Sfx.play("rattle", 1.2, -4)
	var tw := create_tween()
	for i in 6: tw.tween_property(caps, "rotation:z", 0.22 + (0.24 if i % 2 else -0.24), 0.055)
	await tw.finished
	Sfx.play("pop")
	Sfx.play("win" if got.rarity == 3 else "gift", 1.0, -3)
	Sfx.buzz(80, 0.9)
	var a := create_tween().set_parallel()       # both halves fly apart
	a.tween_property(top_, "position", Vector3(0.75, 1.9, -0.6), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	a.tween_property(top_, "rotation", Vector3(-2.0, 1.0, -3.0), 0.55)
	a.tween_property(top_, "scale", Vector3.ONE * 0.01, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	a.tween_property(low, "position", Vector3(-0.8, 0.3, -0.5), 0.5)
	a.tween_property(low, "scale", Vector3.ONE * 0.01, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_reveal()
	fx.burst(REST + Vector3(0, 0.55, 0.3), ["ic_star", "ic_love"] if got.rarity > 1 else ["ic_star"], 8 + 6 * int(got.rarity), 2.2, 1.6, 0.18, 1.1)
	c.mood = "ecstatic"
	c.play("happy")
	c.meow("happy")
	c.look_at_point = REST + Vector3(0, 0.6, 0)
	to("show")
func _reveal() -> void:
	stand = Node3D.new()
	stand.position = REST
	add_child(stand)
	var y := 0.0
	if Data.has_model("show_cake"):
		stand.add_child(Data.prop("show_cake", 1.25))
		y = 0.202 * 1.25
	var id: String = got.id
	prize = Node3D.new()
	prize.position.y = y
	stand.add_child(prize)
	if Data.items.has(id) and Data.has_mesh(id):
		var n := Data.prop(id)
		var b := Data.bounds(id)
		var s := minf(0.62 / maxf(b.size.x, b.size.z), 0.68 / b.size.y)
		n.scale = Vector3.ONE * s
		n.position = Vector3(-b.get_center().x, -b.position.y, -b.get_center().z) * s
		prize.add_child(n)
	else:
		var n := fx.sprite(id if UI.icon(id) else "ic_gift", 0.62)
		if n.texture: n.pixel_size = 0.62 / n.texture.get_height()
		n.no_depth_test = false
		n.position.y = 0.33
		prize.add_child(n)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;\nuniform vec3 c : source_color;\nuniform float k = 0.0;\nvoid fragment(){vec2 p=(UV-0.5)*2.0;float d=length(p);float a=atan(p.y,p.x);float r=smoothstep(-0.10,0.10,sin(a*11.0+TIME*0.7));float w=1.0-smoothstep(0.2*k,1.0*k,d);ALBEDO=c*(r*0.46+0.16)*w*0.70*(1.0-smoothstep(0.02,0.25,p.y));}"
	m.set_shader_parameter("c", TINTS[got.rarity].lerp(Color.WHITE, 0.25))
	rays = Data.quad(4.4, 4.4, m, false)
	rays.position = REST + Vector3(0, y + 0.34, -0.55)
	rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rays)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_method(func(v: float): m.set_shader_parameter("k", maxf(v, 0.01)), 0.0, 1.0, 0.5)
	stand.scale = Vector3.ONE * 0.2
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(stand, "scale", Vector3.ONE, 0.45)
func again() -> void:
	for n in [caps, stand, rays]: if is_instance_valid(n): n.queue_free()
	caps = null
	stand = null
	rays = null
	prize = null
	c.mood = "neutral"
	c.play("sit")
	c.look_at_point = Vector3.INF
	to("ready")

# ------------------------------------------------------------------ fingers and time
func angle(p: Vector2) -> float: return (p - cam.unproject_position(box.position + hub)).angle()
func press(_i: int, p: Vector2) -> void:
	last_a = angle(p)
	twist = 0.0
func drag(_i: int, p: Vector2, rel: Vector2) -> void:
	if phase == "crank":
		var a := angle(p)
		if last_a != INF: wind(clampf(angle_difference(last_a, a), 0.0, 0.8))
		last_a = a
	elif phase == "tap":
		twist += absf(rel.x)
		if caps: caps.rotation.y += rel.x * 0.02
		if twist > 150: open()
	elif phase == "show" and prize: prize.rotation.y += rel.x * 0.01
func release(_i: int, p: Vector2) -> void:
	var on := cam.unproject_position(box.position + Vector3(0, 1.1, 0.4)).distance_to(p)
	if phase == "ready" and on < size().x * 0.36: pay()
	elif phase == "crank" and cam.unproject_position(box.position + hub).distance_to(p) < 260:
		var tw := create_tween()                    # a tap gives it a push, for hands that cannot draw circles
		if turned < 0.1 or last_a != INF: tw.tween_method(func(_v: float): wind(0.10), 0.0, 1.0, 0.25)
	elif phase == "tap": open()
	last_a = INF
func tick(dt: float) -> void:
	var k := 1.0 - exp(-dt * 4.2)
	at = at.lerp(at_to, k)
	eye = eye.lerp(eye_to, k)
	aim(eye + Vector3(Phone.tilt.x * 0.08, 0, 0), at, 38)
	jolt = maxf(0, jolt - dt * 2.6)
	box.rotation.z = sin(time * 52.0) * 0.012 * jolt
	box.position.y = absf(sin(time * 31.0)) * 0.014 * jolt
	if phase == "crank" and turned == 0.0 and crank: crank.rotation.z = sin(time * 3.2) * 0.10      # it wants to be turned
	if phase == "roll": _roll(dt)
	if phase == "tap" and caps and fingers.is_empty(): caps.position.y = REST.y + CR + absf(sin((time - t0) * 5.0)) * 0.05 * (1.0 if fmod(time - t0, 1.6) < 0.63 else 0.0)
	if prize and fingers.is_empty(): prize.rotation.y += dt * 0.9
func _pop_soon(id: int) -> void:
	var n := instance_from_id(id) as Control
	if n: UI.pop(n)
