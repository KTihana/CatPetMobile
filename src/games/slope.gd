extends Game
## Sled down a snowy hill. Tilt or drag to steer, ramps to fly, stars to grab.
var c: Cat3D
var sled: Node3D
var x := 0.0
var vx := 0.0
var y := 0.0
var vy := 0.0
var d := 0.0
var sp := 8.0
var things := []
var next_z := -18.0
var hold := false
var want := 0.0
var safe_t := 0.0
var ground: Array[Node3D] = []
var sky: MeshInstance3D
const WID := 3.4
func build() -> void:
	gid = "slope"
	tune = "slope"
	how = "Tilt or drag to steer. Hit ramps, miss trees!"
	how_icon = "ic_tilt"
	per_coin = 55
	sky = sky_quad(90, 60, -44, 12, true)
	var m: ShaderMaterial = sky.material_override
	m.set_shader_parameter("kind", 3)
	m.set_shader_parameter("day", 1.0)
	m.set_shader_parameter("dusk", 0.0)
	m.set_shader_parameter("horizon", 0.30)
	var flatm := StandardMaterial3D.new()
	flatm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flatm.albedo_color = Color("f4f6ff")
	for i in 9:
		var g := Node3D.new()
		var b := Data.quad(60, 8.05, flatm)
		b.rotation.x = -PI / 2
		g.add_child(b)
		for k in 3:
			var s := Data.solid("box", "sky", Vector3(randf_range(0.5, 1.4), 0.02, 0.12))
			s.position = Vector3(randf_range(-6, 6), 0.0, randf_range(-3.5, 3.5))
			g.add_child(s)
		for s in [-1, 1]:
			for k in 2:
				var t := Data.prop("tree1" if randf() < 0.3 else "pl_xmas", randf_range(2.0, 3.0))
				t.position = Vector3(s * randf_range(WID + 1.4, 8), 0, k * 4 - 2)
				g.add_child(t)
		g.position.z = -i * 8.0
		add_child(g)
		ground.append(g)
	sled = Data.prop("bed_sleigh", 1.35)
	sled.rotation.y = PI / 2
	add_child(sled)
	c = my_cat(0.85)
	c.rotation.y = PI
	c.play("ride")
	step_cam(1)
func add_t(id: String, X: float, z: float, k: String, sc: float, r: float) -> void:
	var n := Data.prop(id, sc)
	n.position = Vector3(X, 0.5 if k == "star" else 0.0, z)
	add_child(n)
	things.append({"n": n, "x": X, "z": z, "k": k, "r": r})
func row(z: float) -> void:
	var h := clampf(d / 700, 0, 1)
	var gap := randf_range(-WID + 1, WID - 1)
	for i in 2 + int(h * 3.4):
		var X := randf_range(-WID, WID)
		if absf(X - gap) < 1.45: continue
		var t: Array = [["pl_xmas", 2.2, 0.5], ["snowcat", 1.7, 0.45], ["tree2", 1.6, 0.4], ["moonrock", 1.3, 0.45]].pick_random()
		add_t(t[0], X, z + randf_range(-1, 1), "rock", t[1], t[2])
	var q := randf()
	if q < 0.45:
		for i in 4: add_t("ic_star", clampf(gap + sin(i * 0.8) * 0.5, -WID, WID), z + 1.5 - i * 1.1, "star", 0.45, 0.6)
	elif q < 0.70:
		var n := Node3D.new()
		var b := Data.solid("box", "sky", Vector3(1.9, 0.12, 1.7))
		b.rotation.x = 0.38
		b.position.y = 0.28
		n.add_child(b)
		for s in [-1, 1]:
			var e := Data.solid("box", "red", Vector3(0.12, 0.2, 1.7))
			e.rotation.x = 0.38
			e.position = Vector3(s * 0.95, 0.32, 0)
			n.add_child(e)
		n.position = Vector3(gap, 0, z)
		add_child(n)
		things.append({"n": n, "x": gap, "z": z, "k": "ramp", "r": 0.95})
		for i in 3: add_t("ic_star", gap, z - 3.0 - i * 1.4, "star", 0.5, 0.7)
		for i in 3: things[-1 - i].n.position.y = 1.9
		for i in 3: things[-1 - i]["high"] = true
func down(_i: int, p: Vector2) -> void:
	hold = true
	want = (p.x / size().x - 0.5) * 2.4 * WID
func move(_i: int, p: Vector2, _r: Vector2) -> void: want = (p.x / size().x - 0.5) * 2.4 * WID
func up(_i: int, _p: Vector2) -> void: hold = false
func play(dt: float) -> void:
	sp = minf(8.0 + d * 0.011, 17)
	d += sp * dt
	score += int(d) - int(d - sp * dt)
	var ax := Phone.tilt.x * 7.0
	if hold: ax = clampf((want - x) * 3.4, -7, 7)
	vx = lerpf(vx, ax, 1 - exp(-dt * (5.5 if y <= 0 else 1.5)))
	x = clampf(x + vx * dt, -WID, WID)
	vy -= 15 * dt
	y = maxf(0, y + vy * dt)
	if y <= 0:
		if vy < -4:
			Sfx.play("land")
			Sfx.buzz(60)
			c.squash = 0.8
			fx.burst(Vector3(x, 0.1, -d), ["ball:white"], 12, 2.4, 5, 0.2, 0.6)
		vy = 0
		if fmod(time, 0.05) < dt: fx.burst(Vector3(x, 0.05, -d + 0.8), ["ball:white"], 1, 1.2, 4, 0.16, 0.4)
	safe_t -= dt
	while next_z > -d - 52:
		row(next_z)
		next_z -= clampf(sp * 0.72, 6, 11)
	for g in ground:
		if g.position.z > -d + 9: g.position.z -= 8.0 * ground.size()
	for i in range(things.size() - 1, -1, -1):
		var t: Dictionary = things[i]
		var dz: float = t.z + d
		if t.k == "star": t.n.rotation.y = time * 3
		if dz > 4:
			t.n.queue_free()
			things.remove_at(i)
			continue
		if absf(dz) > 0.6 or absf(t.x - x) > t.r + 0.35: continue
		match t.k:
			"star":
				if (y > 0.7) == t.has("high") or (t.has("high") and y > 0.5):
					hit_combo()
					add(10 + combo, t.n.position)
					Sfx.play("coin", 1.0 + minf(combo, 14) * 0.04, -5)
					t.n.queue_free()
					things.remove_at(i)
			"ramp":
				if y < 0.3 and vy <= 0:
					vy = 7.4
					Sfx.play("whoosh")
					c.meow("happy")
					add(20, t.n.position + Vector3.UP * 2, "Wheee!")
			"rock":
				if y < 0.8 and safe_t <= 0:
					safe_t = 1.5
					vx = -signf(t.x - x) * 5
					fx.burst(t.n.position + Vector3.UP, ["ball:white", "ic_star"], 16, 3, 5, 0.22)
					c.meow("sad")
					lose_life(1.2)
	step_cam(1 - exp(-dt * 7))
func step_cam(k: float) -> void:
	var tilt := clampf(-vx * 0.06, -0.4, 0.4)
	sled.position = Vector3(x, y, -d)
	sled.rotation = Vector3(0, PI / 2 + PI, 0)
	sled.basis = Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, clampf(vy * 0.05, -0.4, 0.4)) * Basis(Vector3.UP, -PI / 2 - vx * 0.03)
	c.position = Vector3(x, y + 0.42, -d - 0.05)
	c.visible = safe_t <= 0 or fmod(safe_t, 0.16) > 0.05
	c.rotation = Vector3(0, PI - vx * 0.05, tilt)
	aim(Vector3(lerpf(cam_base.origin.x, x * 0.6, k), 3.7 + y * 0.4, -d + 5.6), Vector3(x * 0.65, 1.0 + y * 0.4, -d - 4), 56)
	sky.position.z = -d - 60
	sky.position.x = x * 0.6
func bot(_dt: float) -> void:
	hold = true
	var best := -1e9
	for i in 15:
		var X := -WID + i * WID / 7.0
		var s := -absf(X - x) * 0.6 - absf(X) * 0.1
		for t in things:
			var dz: float = -(t.z + d)
			if dz < 0 or dz > sp * 0.9: continue
			var o := absf(t.x - X)
			if t.k == "rock" and o < t.r + 0.75: s -= 60.0 / (1 + dz * 0.15)
			elif t.k != "rock" and o < 0.5: s += 1.5
		if s > best:
			best = s
			want = X
