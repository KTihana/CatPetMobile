extends Screen
## A walk through town. Tap to walk, tap a door to go in.
const BL := [["t_home", "Home", "home", null], ["t_furn", "Furniture", "shop", 0], ["t_bout", "Boutique", "shop", 1], ["t_snack", "Snacks & toys", "shop", 2], ["t_alley", "Zoomies", "game:zoomies", null], ["t_tower", "Star Tower", "game:tower", null], ["t_park", "Laser park", "game:laser", null], ["t_pier", "Fishing pier", "game:fish", null]]
const GAP := 3.7
const SC := 1.65
static var last_x := 0.0
var c: Cat3D
var x := 0.0
var goal := 0.0
var cx := 0.0
var enter := -1
var sky: MeshInstance3D
var signs := []
var moved := 0.0
var bells := 0.0
func bx(i: int) -> float: return i * GAP
func setup() -> void:
	x = last_x
	goal = x
	cx = x
	var night := State.daylight() < 0.4 or State.weather() == 6
	var snow := State.weather() == 3
	sky = sky_quad(30, 18, -13, 7.4)
	(sky.material_override as ShaderMaterial).set_shader_parameter("horizon", 0.34)
	var L := GAP * 8 + 10
	for g in [["white" if snow else "lime", 5.0, -0.05, -2.7], ["cream" if snow else "tan", 3.0, 0.0, 1.3], ["white" if snow else "green", 6.0, -0.02, 5.8]]:
		var m := Data.solid("box", g[0], Vector3(L, 0.1, g[1]))
		m.position = Vector3(GAP * 3.5, g[2] - 0.05, g[3])
		add_child(m)
	for i in int(L / 0.7):
		var m := Data.solid("box", "peach", Vector3(0.5, 0.02, 0.30))
		m.position = Vector3(-7 + i * 0.7, 0.0, 0.35 + (i % 4) * 0.62)
		add_child(m)
	for i in BL.size():
		var b := Data.prop(BL[i][0], SC)
		b.position = Vector3(bx(i), 0, -1.6)
		add_child(b)
		var l := Label3D.new()
		l.text = BL[i][1]
		l.font = UI.font
		l.font_size = 90
		l.outline_size = 30
		l.outline_modulate = UI.INK
		l.pixel_size = 0.0034
		l.position = Vector3(bx(i), Data.bounds(BL[i][0]).end.y * SC + 0.32, -0.6)
		add_child(l)
		signs.append(l)
	for i in 9:
		var X := bx(i) - GAP / 2
		var p := Data.prop("lamp_post", 1.7)
		p.position = Vector3(X, 0, -0.5)
		add_child(p)
		if night:
			var q := Data.solid("ball", "glow", Vector3.ONE * 0.5)
			q.position = Vector3(X, 2.66, -0.5)
			add_child(q)
		var t := Data.prop(["tree1", "tree2"][i % 2], 1.7)
		t.position = Vector3(X + 0.2, 0, -3.4)
		add_child(t)
		var e := Data.prop(["mailbox", "bench", "bush", "bench", "fence", "bush", "bench", "bush", "fence"][i], 1.5)
		e.position = Vector3(X + 0.85, 0, -0.55)
		add_child(e)
		if snow and i % 3 == 1:
			var s := Data.prop("snowcat", 1.5)
			s.position = Vector3(X - 0.6, 0, 3.2)
			add_child(s)
	var sea := Data.solid("box", "blue", Vector3(16, 0.1, 40))
	sea.position = Vector3(bx(7) + 8.6, -0.12, 0)
	add_child(sea)
	c = Cat3D.from_state(State.cat())
	c.free_phase = false
	add_child(c)
	c.position = Vector3(x, 0, 1.2)
	Sfx.music("town")
	var w := State.weather()
	Sfx.rain(w == 2 or w == 5)
	if w != 6: header("%d°" % int(round(State.s.wx.t)))
	else: header("Town")
	State.set_tint(State.tint())
func leave() -> void:
	last_x = x
	Sfx.rain(false)
func press(_i: int, _p: Vector2) -> void: moved = 0
func drag(_i: int, _p: Vector2, rel: Vector2) -> void:
	moved += absf(rel.x)
	goal = clampf(goal - rel.x * 0.012, bx(0), bx(7))
	enter = -1
func release(_i: int, p: Vector2) -> void:
	if moved > 30: return
	var q := on_plane(p, Plane(Vector3.BACK, 0.0))
	goal = clampf(q.x, bx(0), bx(7))
	enter = -1
	if q.y > 0.35:
		var i := clampi(int(round(q.x / GAP)), 0, 7)
		if absf(q.x - bx(i)) < 1.75:
			goal = bx(i)
			enter = i
func go_in(i: int) -> void:
	Sfx.play("bell")
	var b: Array = BL[i]
	if String(b[2]).begins_with("game:") and State.cat().grump:
		Main.me.toast("Too grumpy to play. Try a fish cracker", "ic_treat")
		enter = -1
		return
	Main.me.go(b[2], b[3] if b[2] == "shop" else "town" if String(b[2]).begins_with("game") else null)
func tick(dt: float) -> void:
	var d := goal - x
	var sp := 1.0 if absf(d) < 1.2 else 3.4
	if absf(d) > 0.03:
		var m := signf(d) * minf(absf(d), sp * dt)
		x += m
		c.play("run" if sp > 2 else "walk")
		c.step(absf(m))
		c.rotation.y = lerp_angle(c.rotation.y, signf(d) * PI / 2, 1 - exp(-dt * 10))
	else:
		c.play("sit")
		c.rotation.y = lerp_angle(c.rotation.y, 0.25, 1 - exp(-dt * 6))
		if enter >= 0 and not Main.me.busy:
			var e := enter
			enter = -1
			go_in(e)
	c.position.x = x
	cx = lerpf(cx, x + Phone.tilt.x * 0.8, 1 - exp(-dt * 4))
	aim(Vector3(cx, 2.7, 10.2), Vector3(cx, 2.05, 0), 42)
	sky.position.x = cx
	(sky.material_override as ShaderMaterial).set_shader_parameter("scroll", cx * 0.03)
	for i in signs.size(): signs[i].scale = Vector3.ONE * (1.0 + (0.12 + 0.04 * sin(time * 4)) * clampf(1.4 - absf(x - bx(i)), 0, 1))
