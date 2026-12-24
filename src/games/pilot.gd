extends Game
## Fly the saucer with one finger; it fires by itself. A full MEOW clears the sky: press the button or shout it.
var c: Cat3D
var ship: Node3D
var p := Vector2(0, -3)
var want := Vector2(0, -3)
var shots := []
var foes := []
var bolts := []
var t := 0.0
var ft := 0.6
var charge := 0.0
var meow_b: Button
var safe_t := 0.0
var wave_r := -1.0
var ring: MeshInstance3D
var sky: MeshInstance3D
var kills := 0
var loud := 0.0
const K := {"moonrock": [1, 1.15, 10, 1.5], "satellite": [2, 1.0, 20, 1.2], "modelrocket": [1, 1.0, 25, 3.2], "plush_alien": [3, 1.5, 40, 1.0], "starcore": [9, 1.7, 200, 0.55]}
func build() -> void:
	gid = "pilot"
	tune = "pilot"
	how = "Drag to fly. Fill the MEOW, then press it" + (" or shout it!" if State.s.set.mic else "!")
	how_icon = "ic_mic"
	per_coin = 65
	field()
	sky = sky_quad(half.x * 2 + 8, half.y * 2 + 8, -8, 0, false)
	space(sky.material_override)
	ship = Node3D.new()
	add_child(ship)
	ship.add_child(Data.prop("toy_ufo", 1.7))
	c = Cat3D.from_state(State.cat())
	c.scale = Vector3.ONE * 0.62
	c.position = Vector3(0, 0.42, 0)
	c.shadow.visible = false
	ship.add_child(c)
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	ring.mesh = tm
	ring.rotation.x = PI / 2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = UI.GOLD
	ring.material_override = m
	ring.visible = false
	add_child(ring)
	meow_b = UI.button("MEOW!", wave, UI.GOLD, 54)
	meow_b.disabled = true
	bottom(meow_b, 40).set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 30)
func begin() -> void: Phone.listen(true)
func move(_i: int, _p: Vector2, rel: Vector2) -> void:
	var k := half.y * 2 / size().y
	want = (want + Vector2(rel.x, -rel.y) * k * 1.35).clamp(Vector2(-half.x + 0.6, -half.y + 0.7), Vector2(half.x - 0.6, half.y - 3))
func foe(id: String, x: float) -> void:
	var n := Data.prop_tinted(id, K[id][1])
	n.position = Vector3(x, half.y + 1, 0)
	if id == "modelrocket": n.rotation.z = PI
	add_child(n)
	foes.append({"id": id, "n": n, "p": Vector2(x, half.y + 1), "hp": K[id][0] + int(t / 50.0) * (0 if K[id][0] == 1 else 1), "x0": x, "a": randf() * TAU, "ft": randf_range(1, 2.5), "fl": 0.0})
func play(dt: float) -> void:
	t += dt
	safe_t -= dt
	ft -= dt
	var h := clampf(t / 90.0, 0, 1)
	if ft <= 0:
		ft = lerpf(1.15, 0.42, h)
		var r := randf()
		var x := randf_range(-half.x + 0.7, half.x - 0.7)
		if t > 25 and randf() < 0.03: foe("starcore", x * 0.5)
		elif r < 0.45: foe("moonrock", x)
		elif r < 0.68: foe("satellite", x)
		elif r < 0.85 and t > 8: foe("modelrocket", clampf(p.x + randf_range(-0.6, 0.6), -half.x + 0.6, half.x - 0.6))
		elif t > 14: foe("plush_alien", x)
	var axis := Input.get_vector("ui_left", "ui_right", "ui_down", "ui_up")
	want = (want + axis * dt * 7).clamp(Vector2(-half.x + 0.6, -half.y + 0.7), Vector2(half.x - 0.6, half.y - 3))
	var o := p
	p = p.lerp(want, 1 - exp(-dt * 18))
	ship.position = Vector3(p.x, p.y + sin(time * 3) * 0.05, 0)
	ship.rotation.z = lerpf(ship.rotation.z, clampf((o.x - p.x) / dt * 0.06, -0.45, 0.45), 0.2)
	ship.visible = safe_t <= 0 or fmod(safe_t, 0.16) > 0.05
	if fmod(t, 0.17) < dt:
		for s in ([0.0] if score < 600 else [-0.28, 0.28] if score < 1800 else [-0.4, 0.0, 0.4]):
			var n := Data.solid("ball", "glow", Vector3(0.15, 0.42, 0.15))
			n.position = Vector3(p.x + s, p.y + 0.9, 0)
			add_child(n)
			shots.append(n)
		Sfx.play("key", 1.7, -16)
	for i in range(shots.size() - 1, -1, -1):
		shots[i].position.y += 13 * dt
		if shots[i].position.y > half.y + 0.5:
			shots[i].queue_free()
			shots.remove_at(i)
	if Phone.listening:
		loud = loud + dt if Phone.level > 0.5 else 0.0
		if loud > 0.12 and charge >= 1: wave()
	if wave_r >= 0:
		wave_r += dt * 14
		ring.scale = Vector3.ONE * maxf(wave_r, 0.1)
		ring.visible = wave_r < 13
		if wave_r > 13: wave_r = -1
		for i in range(bolts.size() - 1, -1, -1):
			if Vector2(bolts[i][0].position.x, bolts[i][0].position.y).distance_to(p) < wave_r:
				bolts[i][0].queue_free()
				bolts.remove_at(i)
	for i in range(foes.size() - 1, -1, -1):
		var f: Dictionary = foes[i]
		f.a += dt
		f.p.y -= K[f.id][3] * (1 + h * 0.7) * dt
		if f.id == "satellite": f.p.x = clampf(f.x0 + sin(f.a * 1.6) * 1.2, -half.x + 0.5, half.x - 0.5)
		f.fl = maxf(0, f.fl - dt * 8)
		(f.n.material_override as ShaderMaterial).set_shader_parameter("flash", f.fl)
		f.n.position = Vector3(f.p.x, f.p.y, 0)
		if f.id != "modelrocket": f.n.rotation.y = f.a
		if f.id in ["plush_alien", "starcore"]:
			f.ft -= dt
			if f.ft <= 0 and f.p.y > p.y + 1.5:
				f.ft = lerpf(2.6, 1.5, h)
				var b := Data.solid("ball", "rose", Vector3.ONE * 0.28)
				b.position = f.n.position + Vector3(0, 0.2, 0.2)
				add_child(b)
				bolts.append([b, (p - f.p).normalized() * 3.4])
		var mid: Vector2 = f.p + Vector2(0, 0.35 * K[f.id][1])
		var hit := 0
		for j in range(shots.size() - 1, -1, -1):
			if absf(shots[j].position.x - mid.x) < 0.52 and absf(shots[j].position.y - mid.y) < 0.55:
				shots[j].queue_free()
				shots.remove_at(j)
				hit += 1
		if wave_r >= 0 and not f.has("w") and mid.distance_to(p) < wave_r:
			f.w = 1
			hit += 5
		if hit:
			f.hp -= hit
			f.fl = 0.8
			if f.hp <= 0:
				hit_combo()
				kills += 1
				add(K[f.id][2] + mini(combo, 20))
				if wave_r < 0: charge = minf(1, charge + (0.07 if K[f.id][0] < 9 else 0.5))
				Sfx.play("pop" if K[f.id][0] < 3 else "boom", randf_range(0.8, 1.1), -6)
				Sfx.buzz(20)
				fx.burst(f.n.position + Vector3(0, 0.3, 0.3), ["ic_star", "ball:orange", "ball:yellow"], 7, 2.2, 0, 0.22, 0.6)
				f.n.queue_free()
				foes.remove_at(i)
				continue
		if safe_t <= 0 and mid.distance_to(p + Vector2(0, 0.35)) < 0.78: hurt()
		if f.p.y < -half.y - 1.2:
			f.n.queue_free()
			foes.remove_at(i)
	for i in range(bolts.size() - 1, -1, -1):
		var b: Array = bolts[i]
		b[0].position += Vector3(b[1].x, b[1].y, 0) * dt
		var q := Vector2(b[0].position.x, b[0].position.y)
		if safe_t <= 0 and q.distance_to(p + Vector2(0, 0.35)) < 0.5:
			hurt()
			b[0].queue_free()
			bolts.remove_at(i)
		elif absf(q.x) > half.x + 1 or absf(q.y) > half.y + 1:
			b[0].queue_free()
			bolts.remove_at(i)
	meow_b.disabled = charge < 1
	meow_b.text = "MEOW!" if charge >= 1 else "%d%%" % int(charge * 100)
func hurt() -> void:
	safe_t = 1.8
	c.meow("sad")
	lose_life(1)
	fx.burst(ship.position, ["ic_star", "ball:grey"], 12, 2.5, 1, 0.22)
func wave() -> void:
	if charge < 1 or state != 1: return
	charge = 0
	wave_r = 0
	ring.position = Vector3(p.x, p.y, 0.3)
	c.meow("angry", 0.8)
	Sfx.play("combo")
	Sfx.buzz(300, 1)
	shake = 1
	fx.word(ship.position + Vector3(0, 1.8, 0.5), "MEOW!", UI.GOLD, 170, 0.9, 0.8)
func idle(_dt: float) -> void: (sky.material_override as ShaderMaterial).set_shader_parameter("scroll", time * 0.12)
func bot(_dt: float) -> void:
	if charge >= 1: wave()
	var tx := 0.0
	var d := 1e9
	for f in foes:
		if f.p.y > p.y + 1.6 and f.p.y - p.y < d:
			d = f.p.y - p.y
			tx = f.p.x
	want.x = tx
	for f in foes:
		if f.p.y < p.y + 1.9 and f.p.y > p.y - 1.2 and absf(f.p.x - p.x) < 1.15: want.x = p.x + (1.6 if p.x > f.p.x else -1.6)
	for b in bolts:
		var q := Vector2(b[0].position.x, b[0].position.y)
		if q.distance_to(p) < 1.6: want.x = p.x + (1.3 if p.x > q.x else -1.3)
	want.x = clampf(want.x, -half.x + 0.6, half.x - 0.6)
