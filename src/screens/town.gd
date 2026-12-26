extends Screen
## A walk down the street. Tap or drag to walk, tap a door to go in, tap a neighbour to say hello.
const BL := [["h_home", "Home", "home", null], ["h_furn", "Furniture", "shop", 0], ["h_bout", "Clothing", "shop", 1], ["h_snack", "Snacks & Toys", "shop", 2], ["h_zoom", "Zoomies", "game:zoomies", null], ["h_tower", "Icy Tower", "game:tower", null], ["h_crash", "Crashy Cats", "game:crashy", null], ["h_duel", "Paw Duel", "game:duel", null]]
const GAP := 4.35
const SC := 1.2
const HZ := -1.7                      # middle of the houses
const DOOR := 0.72 * SC
const LANE := 1.35                    # where you walk
const HI := ["ic_love", "ic_star", "ic_treat", "ic_play", "ic_love+ic_star", "ic_sleep"]      # neighbours say it in pictures
const GA := 100                       # the capsule machine: a stop of its own
const GX := 2 * GAP - 1.16
const GZ := -0.42
static var last_x := 0.0
var c: Cat3D
var x := 0.0
var z := LANE
var goal := 0.0
var cx := 0.0
var enter := -1
var near := -1
var sky: MeshInstance3D
var folk: Array = []                  # neighbours: {c, x, z, a, b, goal, wait, nap, wave}
var moved := 0.0
var go_b: Button
var night := false
var box: Node3D                       # the capsule machine
var words: Array = []                 # [bubble, cat]
func bx(i: int) -> float: return i * GAP
func dx(i: int) -> float: return GX if i == GA else bx(i) + DOOR
func right() -> float: return bx(BL.size() - 1) + 2.4
func setup() -> void:
	x = clampf(last_x, -1.0, right())
	goal = x
	cx = x
	night = State.daylight() < 0.4
	sky = sky_quad(30, 18, -13, 7.4)
	(sky.material_override as ShaderMaterial).set_shader_parameter("horizon", 0.34)
	State.set_tint(State.tint())
	State.light_mood(State.hour_mood())
	_ground()
	_houses()
	_street()
	_gachapon()
	_folk()
	c = Cat3D.from_state(State.cat())
	c.free_phase = false
	c.position = Vector3(x, 0, LANE)
	add_child(c)
	Sfx.music("town")
	var w := State.weather()
	Sfx.rain(w == 2 or w == 5)
	header("Town" if w == 6 else "%d°" % int(round(State.s.wx.t)))
	go_b = UI.button("Go in", func(): _enter(near), UI.GOLD, 46)
	bottom(go_b, 40)
	_near()
func leave() -> void:
	last_x = x
	Sfx.rain(false)

# ------------------------------------------------------------------ building the street
func put(id: String, p: Vector3, sc := 1.0, ry := 0.0) -> Node3D:
	if not Data.has_mesh(id): return null
	var n := Data.prop(id, sc)
	n.position = p
	n.rotation.y = ry
	add_child(n)
	return n
func _flat(tile: String, z0: float, z1: float, y: float) -> void:
	# in stretches, so the far ends are not drawn when they are out of sight
	for i in 6:
		var w := 9.0
		var m := Data.tiled(tile, Rect2(-w / 2, 0, w, z1 - z0))
		m.rotation.x = -PI / 2
		m.position = Vector3(-9.0 + i * w, y, z1)
		add_child(m)
func _ground() -> void:
	var lawn := "street_snow" if State.weather() == 3 else "street_grass"
	_flat(lawn, -9.0, -0.45, -0.02)
	_flat("street_cobble", -0.50, 2.75, 0.0)
	_flat(lawn, 2.75, 9.0, 0.02)
	for k in [-0.50, 2.75]:                    # kerbs
		for i in 48:
			var s := Data.solid("box", "cream", Vector3(0.86, 0.09, 0.16))
			s.position = Vector3(-10 + i * 0.9, 0.025, k)
			add_child(s)
func _houses() -> void:
	var win: Dictionary = {}
	if FileAccess.file_exists("res://assets/models/town_windows.json"): win = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/town_windows.json"))
	var g := ShaderMaterial.new()
	g.shader = Shader.new()
	g.shader.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nvoid fragment(){float d=length((UV-vec2(0.5,0.35))*vec2(1.0,0.8));vec3 c=mix(vec3(1.0,0.90,0.55),vec3(1.0,0.72,0.34),step(0.26,d)*0.6+step(0.42,d)*0.4);float k=step(UV.x,0.16+0.03*sin(UV.y*9.0))+step(0.84-0.03*sin(UV.y*9.0),UV.x);ALBEDO=mix(c,vec3(0.86,0.42,0.30),k*0.75);}"
	for i in BL.size():
		put(BL[i][0], Vector3(bx(i), 0, HZ), SC)
		if i == 0: put("porch_home", Vector3(bx(i), 0, HZ), SC)
		put("board_" + String(BL[i][0]).trim_prefix("h_"), Vector3(bx(i), 0, HZ), SC)
		if night:
			for q in win.get(BL[i][0], []):
				var m := Data.quad(q[3] * 2 * SC, q[4] * 2 * SC, g, false)
				m.position = Vector3(bx(i) + q[0] * SC, q[1] * SC, HZ + q[2] * SC)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(m)
			_glow(Vector3(bx(i) - 0.5, 0.045, 0.15), Vector2(2.6, 1.3), 0.30)
static var _glow_sh: Shader
func _glow(p: Vector3, s: Vector2, a: float, up := false) -> void:
	var m := ShaderMaterial.new()
	if _glow_sh == null: _glow_sh = Shader.new()
	if _glow_sh.code == "": _glow_sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, shadows_disabled, depth_draw_never;\nuniform float a = 0.3;\nvoid fragment(){float d=length(UV-0.5)*2.0;float k=(1.0-step(1.0,d))*0.34+(1.0-step(0.7,d))*0.33+(1.0-step(0.4,d))*0.33;ALBEDO=vec3(1.0,0.74,0.36)*k*a;}"
	m.shader = _glow_sh
	m.set_shader_parameter("a", a)
	var q := Data.quad(s.x, s.y, m, false)
	q.position = p
	if not up: q.rotation.x = -PI / 2
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
func _street() -> void:
	var snow := State.weather() == 3
	for i in BL.size() + 1:
		var X := bx(i) - GAP / 2
		put("st_blossom" if i % 3 == 1 else "st_tree", Vector3(X + 0.1, 0, -3.7), 1.5, i * 0.9)
		if i % 2 == 0:
			put("st_lamp", Vector3(X, 0, -0.20), 1.25)
			if night:
				_glow(Vector3(X, 0.05, 0.35), Vector2(3.4, 2.2), 0.42)
				_glow(Vector3(X, 2.6, -0.12), Vector2(1.7, 1.7), 0.30, true)
			put("st_bush" if i % 4 == 0 else "st_bush2", Vector3(X + 0.02, 0, -0.95), 0.95)
		else: put("st_bench", Vector3(X, 0, -0.42), 1.25)
		put("st_fence", Vector3(X, 0, -2.3), 1.25)
	put("st_mail", Vector3(bx(0) - 1.62, 0, -0.15), 1.15, 0.25)
	for i in 14:                                # low things along the near edge of the street
		var X := -4.6 + i * 2.9
		put(["st_bush2", "st_bush"][i % 2], Vector3(X, 0, 3.55), 0.72, sin(i * 2.1) * 0.35)
	put("st_fountain", Vector3(right() + 1.9, 0, 0.9), 1.05)
	put("st_tree", Vector3(right() + 2.2, 0, -2.6), 1.6, 1.0)
	put("st_blossom", Vector3(right() + 4.0, 0, -1.6), 1.5, 2.0)
	put("st_blossom", Vector3(-3.6, 0, -1.7), 1.5)
	for k in 4: put("st_fence", Vector3(-2.75 - k * 1.55, 0, -0.75), 1.25)
	if snow and Data.has_mesh("snowcat"): for X in [bx(1) - 2.1, bx(5) - 2.1]: put("snowcat", Vector3(X, 0, 3.4), 1.0)
func _gachapon() -> void:
	box = load("res://src/screens/gacha.gd").machine()
	box.scale = Vector3.ONE * 0.74
	box.position = Vector3(GX, 0, GZ)
	add_child(box)
	if night: _glow(Vector3(GX, 0.052, GZ + 0.75), Vector2(2.0, 1.1), 0.36)
func _folk() -> void:
	var mine := int(State.cat().kind)
	var pool := range(Data.cats.size()).filter(func(k): return k != mine)
	seed(State.today() * 31 + 5)
	pool.shuffle()
	var gear := [{"neck": "bandana_green"}, {"head": "beanie"}, {"neck": "scarf"}, {"head": "beret"}, {}, {"neck": "bow_red"}, {}]
	var plan := [["walk", bx(0) - 0.4, bx(2), 0.30], ["nap", bx(1) - GAP / 2, 0, 0], ["walk", bx(3) - 0.6, bx(4) + 1.6, 0.30], ["nap", bx(5) - GAP / 2, 0, 0], ["walk", bx(5) + 0.4, right() - 0.4, 0.30], ["sit", bx(3) - GAP / 2, 0, 0]]
	for i in plan.size():
		var p: Array = plan[i]
		var g := {}
		for sl in gear[i]: if Data.has_model(gear[i][sl]) or Data.has_model(gear[i][sl] + "_adult_std"): g[sl] = gear[i][sl]
		var k := Cat3D.make(pool[i % pool.size()], 1 if i == 5 else 2, g)
		k.free_phase = p[0] != "walk"
		var f := {"c": k, "x": p[1], "z": p[3], "a": p[1], "b": p[2], "goal": p[1], "wait": randf() * 3.0, "nap": p[0], "wave": 0.0, "idle": "sit"}
		if p[0] == "walk":
			f.x = bx(int(round((p[1] + p[2]) * 0.5 / GAP))) - 0.9
			f.goal = f.x
			k.position = Vector3(f.x, 0, f.z)
			k.play("sit", 0)
		else:                                    # up on a bench
			f.z = -0.36
			k.position = Vector3(f.x, 0.42 * 1.25 + 0.01, f.z)
			k.scale = Vector3.ONE * 0.86
			f.idle = ("sleep" if i == 1 or night else "loaf") if p[0] == "nap" else "sit"
			k.rotation.y = 1.15 if f.idle in ["sleep", "loaf"] else 0.2
			k.play(f.idle, 0)
			if f.idle == "sleep": k.mood = "asleep"
		add_child(k)
		folk.append(f)
	randomize()

# ------------------------------------------------------------------ fingers
func press(_i: int, _p: Vector2) -> void: moved = 0
func drag(_i: int, _p: Vector2, rel: Vector2) -> void:
	moved += absf(rel.x)
	if moved > 12:
		goal = clampf(goal - rel.x * 0.012, -1.0, right())
		enter = -1
func release(_i: int, p: Vector2) -> void:
	if moved > 30: return
	for f in folk:
		var h: Vector3 = f.c.position + Vector3(0, 0.55, 0)
		if not cam.is_position_behind(h) and cam.unproject_position(h).distance_to(p) < 120: return hello(f)
	if not cam.is_position_behind(box.position) and Rect2(cam.unproject_position(box.position + Vector3(-0.5, 1.75, 0.4)), Vector2.ZERO).expand(cam.unproject_position(box.position + Vector3(0.5, 0, 0.4))).has_point(p): return _enter(GA)
	var q := on_plane(p, Plane(Vector3.BACK, HZ + 0.9 * SC))
	if q.y > 0.05 and q.y < 4.6:
		var i := clampi(int(round(q.x / GAP)), 0, BL.size() - 1)
		if absf(q.x - bx(i)) < 1.7: return _enter(i)
	enter = -1
	goal = clampf(on_plane(p, Plane(Vector3.BACK, LANE)).x, -1.0, right())
func hello(f: Dictionary) -> void:
	f.wave = 2.2
	f.c.play("wave")
	f.c.mood = "ecstatic"
	f.c.look_at_point = c.head_pos()
	f.c.meow("hi")
	Sfx.buzz(20)
	var b := Bubble.make("word_%d" % (randi() % 12) if f.c.kind >= 5 and randf() < 0.6 else HI.pick_random(), 2.0)
	ui.add_child(b)
	words.append([b, f.c])
	fx.burst(f.c.head_pos() + Vector3(0, 0.2, 0.3), ["ic_love"], 4, 1.0, 0.6, 0.16)
	c.look_at_point = f.c.head_pos()
func _enter(i: int) -> void:
	if i < 0: return
	var to: String = BL[i][2] if i != GA else "gacha"
	if to.begins_with("game:"):
		if not ResourceLoader.exists("res://src/games/%s.gd" % to.substr(5)):
			Main.me.toast("Opening soon", "ic_star")
			return
		if State.cat().grump:
			Main.me.toast("Too grumpy to play. Try a fish cracker", "ic_treat")
			return
	enter = i
	goal = dx(i)
func go_in(i: int) -> void:
	if i == GA:
		Main.me.go("gacha")
		return
	Sfx.play("bell")
	var b: Array = BL[i]
	if b[2] == "game:duel": return load("res://src/games/duel.gd").choose("town")
	Main.me.go(b[2], b[3] if b[2] == "shop" else "town" if String(b[2]).begins_with("game") else null)
func _near() -> void:
	var n := clampi(int(round((x - DOOR * 0.5) / GAP)), 0, BL.size() - 1)
	if absf(x - bx(n)) > 1.9: n = -1
	if absf(x - GX) < 0.55: n = GA
	if n == near and go_b.has_meta("on"): return
	near = n
	go_b.set_meta("on", true)
	go_b.visible = n >= 0
	if n >= 0: go_b.text = "Gachapon" if n == GA else "Go in: " + BL[n][1]

# ------------------------------------------------------------------ time
func tick(dt: float) -> void:
	var d := goal - x
	var sp := 1.1 if absf(d) < 1.2 else 3.6
	var want := LANE
	if absf(d) > 0.03 and z > LANE - 0.05:
		var m := signf(d) * minf(absf(d), sp * dt)
		x += m
		c.play("run" if sp > 2 else "walk")
		c.step(absf(m))
		c.rotation.y = lerp_angle(c.rotation.y, signf(d) * PI / 2, 1 - exp(-dt * 10))
		c.look_at_point = Vector3.INF
	else:
		if enter >= 0: want = 0.42 if enter == 0 else 0.55 if enter == GA else -0.15               # up to the door, the porch or the machine
		if absf(z - want) > 0.03:
			var m := signf(want - z) * minf(absf(want - z), 1.7 * dt)
			z += m
			c.play("walk")
			c.step(absf(m))
			c.rotation.y = lerp_angle(c.rotation.y, PI if m < 0 else 0.0, 1 - exp(-dt * 10))
		elif enter >= 0 and not Main.me.busy:
			var e := enter
			enter = -1
			go_in(e)
		elif enter < 0:
			c.play("sit")
			c.rotation.y = lerp_angle(c.rotation.y, 0.25, 1 - exp(-dt * 6))
	c.position = Vector3(x, 0, z)
	for f in folk: _live(f, dt)
	for q in words.duplicate():
		if not is_instance_valid(q[0]): words.erase(q)
		else: q[0].aim_at(cam.unproject_position(q[1].head_pos() + Vector3(0, 0.55, 0)), size())
	_near()
	cx = lerpf(cx, x + Phone.tilt.x * 0.8, 1 - exp(-dt * 4))
	aim(Vector3(cx, 2.75, 10.2), Vector3(cx, 2.0, 0), 42)
	sky.position.x = cx
	(sky.material_override as ShaderMaterial).set_shader_parameter("scroll", cx * 0.03)
func _live(f: Dictionary, dt: float) -> void:
	var k: Cat3D = f.c
	k.visible = absf(f.x - cx) < 5.5
	if f.wave > 0:
		f.wave -= dt
		k.rotation.y = lerp_angle(k.rotation.y, 0.1, 1 - exp(-dt * 8))
		if f.wave <= 0:
			k.play(f.idle if f.nap != "walk" else "sit")
			k.mood = "asleep" if f.idle == "sleep" else "neutral"
			k.look_at_point = Vector3.INF
			f.wait = 1.5
		return
	if f.nap != "walk":
		k.rotation.y = lerp_angle(k.rotation.y, 1.15 if f.idle in ["sleep", "loaf"] else 0.2, 1 - exp(-dt * 5))
		return
	if enter >= 0 and absf(f.x - dx(enter)) < 1.5 and absf(f.goal - dx(enter)) < 1.5:      # make way at the door
		f.goal = dx(enter) + (1.7 if f.x > dx(enter) and dx(enter) + 1.7 < f.b or dx(enter) - 1.7 < f.a else -1.7)
		f.wait = 0
	f.wait -= dt
	if f.wait > 0: return
	var d: float = f.goal - f.x
	if absf(d) < 0.03:
		if k.anim == "walk":
			f.idle = ["sit", "groom", "sit", "stretch"].pick_random()
			k.play(f.idle)
			f.wait = randf_range(2.5, 6.0)
			k.look_at_point = c.head_pos() if absf(f.x - x) < 2.5 else Vector3.INF
		else: f.goal = clampf(bx(clampi(int(round(randf_range(f.a, f.b) / GAP)), 0, BL.size() - 1)) + randf_range(-1.0, 0.3), f.a, f.b)     # stop by a window, not in front of a bench
		return
	var m := signf(d) * minf(absf(d), 0.85 * dt)
	f.x += m
	k.look_at_point = Vector3.INF
	k.play("walk")
	k.step(absf(m))
	k.rotation.y = lerp_angle(k.rotation.y, signf(d) * PI / 2, 1 - exp(-dt * 7))
	k.position.x = f.x
