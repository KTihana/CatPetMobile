extends Game
## Run through the house in three lanes. Smash what breaks, dodge or jump what doesn't.
const ROOMS := [["Living room", "wall_heart", "floor_wood", ["vase", "flowerpot", "frame", "lamp", "boombox", "telly"]], ["Kitchen", "wall_ging", "floor_tile", ["teapot", "plates", "toaster", "mixer", "microwave", "gas"]], ["Bathroom", "wall_leaf", "floor_check", ["duck", "soap", "tprolls", "mirror"]], ["Office", "wall_grid", "floor_carpet", ["computer", "printer", "cooler", "papers"]], ["Street", "wall_brick", "floor_stone", ["hydrant", "bin", "crate", "fireworks"]], ["Museum", "wall_lilac", "floor_dark", ["amphora", "bust", "dino", "frame"]], ["Launch pad", "wall_paint", "floor_stone", ["barrel", "modelrocket", "console", "crate"]], ["Space", "wall_night", "floor_space", ["satellite", "planet", "moonrock", "starcore"]]]
const BOOM := ["gas", "fireworks", "barrel", "microwave", "starcore"]
const MAT := {"vase": "glass", "flowerpot": "crack", "frame": "glass", "lamp": "glass", "telly": "glass", "teapot": "crack", "plates": "crack", "mirror": "glass", "amphora": "crack", "bust": "crack", "crate": "wood", "dino": "wood", "duck": "pop", "soap": "splash", "cooler": "splash", "hydrant": "splash", "tprolls": "soft", "papers": "page"}
const LW := 1.15
const SEG := 13.0
var c: Cat3D
var lane := 0
var x := 0.0
var y := 0.0
var vy := 0.0
var sp := 7.0
var dist := 0.0
var things := []           # {n, z, lane, w, k: smash|low|tall|coin, hp}
var segs := []
var next_z := -16.0
var seg_z := 0.0
var room := -1
var pals := []
var safe_t := 0.0
var swiped := false
var acc := Vector2.ZERO
var last_free := 0
var kinds := []
func build() -> void:
	gid = "zoomies"
	tune = "zoom"
	how = "Swipe to switch lane, swipe up to jump. Smash everything except steel!"
	per_coin = 55
	lives = 3
	c = my_cat()
	c.free_phase = false
	c.rotation.y = PI
	c.play("run")
	for i in 4: add_seg()
	kinds = range(8)
	kinds.erase(int(State.cat().kind))
	kinds.shuffle()
	cam_now(1.0)
	State.set_tint(Color.WHITE)
	Sfx.music(tune)
func room_at(z: float) -> int: return int(-z / (SEG * 4)) % ROOMS.size()
func add_seg() -> void:
	var r := room_at(seg_z - 1)
	var R: Array = ROOMS[r]
	var g := Node3D.new()
	g.position.z = seg_z - SEG / 2
	var w := LW * 3 + 1.3
	var f := Data.quad(w, SEG, Data.surface(R[2]))
	f.rotation.x = -PI / 2
	g.add_child(f)
	for s in [-1, 1]:
		var q := Data.quad(SEG, 5.2, Data.surface(R[1], 0.95 if s < 0 else 0.88))
		q.position = Vector3(s * w / 2, 2.6, 0)
		q.rotation.y = -s * PI / 2
		g.add_child(q)
		var b := Data.solid("box", "white", Vector3(0.08, 0.22, SEG))
		b.position = Vector3(s * (w / 2 - 0.03), 0.11, 0)
		g.add_child(b)
	if room_at(seg_z + SEG - 1) != r or seg_z == 0:
		for s in [-1, 1]:
			var d := Data.solid("box", "wood", Vector3(0.34, 5.2, 0.4))
			d.position = Vector3(s * (w / 2 - 0.15), 2.6, SEG / 2)
			g.add_child(d)
		var t := Data.solid("box", "wood", Vector3(w, 0.5, 0.45))
		t.position = Vector3(0, 4.6, SEG / 2)
		g.add_child(t)
		var l := Label3D.new()
		l.text = R[0]
		l.font = UI.font
		l.font_size = 100
		l.outline_size = 26
		l.outline_modulate = UI.INK
		l.pixel_size = 0.004
		l.position = Vector3(0, 4.62, SEG / 2 + 0.3)
		g.add_child(l)
	add_child(g)
	segs.append(g)
	seg_z -= SEG
func put(id: String, z: float, ln: int, k: String, sc := 1.55, w := 1) -> void:
	var n := Data.prop(id, sc)
	n.position = Vector3(ln * LW + (LW / 2 if w == 2 else 0.0), 0, z)
	n.add_child(Data.blob_shadow(0.32 * w))
	n.get_child(0).position.y = 0.01
	add_child(n)
	things.append({"n": n, "z": z, "lane": ln, "w": w, "k": k, "id": id})
## Rows always leave a way through, and the way is never more than one lane from the last one unless there is time.
func row(z: float) -> void:
	var R: Array = ROOMS[room_at(z)]
	var hard := clampf(dist / 500.0, 0, 1)
	var free: int = clampi(last_free + randi_range(-1, 1), -1, 1)
	var blocked := []
	if randf() < 0.40 + hard * 0.35:
		var others := [-1, 0, 1].filter(func(l): return l != free)
		var o: int = others.pick_random()
		var kind := randf()
		if kind < 0.40:
			put("steel_low", z, o, "low")
			blocked.append(o)
		elif kind < 0.78 or free == 0:
			put("steel_tall", z, o, "tall")
			blocked.append(o)
		else:
			var l: int = -1 if free == 1 else 0
			put("steel_wide", z, l, "low", 1.5, 2)
			blocked.append_array([l, l + 1])
		if hard > 0.4 and blocked.size() == 1 and randf() < hard * 0.6:
			var p: int = others.filter(func(l): return l != o)[0]
			put("steel_tall", z, p, "tall")
			blocked.append(p)
	for l in [-1, 0, 1]:
		if l in blocked: continue
		var q := randf()
		if q < 0.52: put(R[3].pick_random(), z + randf_range(-0.3, 0.3), l, "smash")
		elif q < 0.68:
			for i in 3: coin(z + 0.9 - i * 0.9, l)
	last_free = free
func coin(z: float, l: int) -> void:
	var n := Data.prop("ic_star", 0.42)
	n.position = Vector3(l * LW, 0.6, z)
	add_child(n)
	things.append({"n": n, "z": z, "lane": l, "w": 1, "k": "coin", "id": ""})
func go(d: int) -> void:
	lane = clampi(lane + d, -1, 1)
	Sfx.play("swipe", 1.1, -6)
func jump() -> void:
	if y <= 0.02:
		vy = 7.2
		Sfx.play("jump")
func down(_i: int, _p: Vector2) -> void:
	acc = Vector2.ZERO
	swiped = false
func move(_i: int, _p: Vector2, rel: Vector2) -> void:
	acc += rel
	if swiped and acc.length() > 170:
		swiped = false
		acc = rel
	if swiped: return
	if absf(acc.x) > 70 and absf(acc.x) > absf(acc.y):
		go(int(signf(acc.x)))
		swiped = true
		acc = Vector2.ZERO
	elif acc.y < -70:
		jump()
		swiped = true
		acc = Vector2.ZERO
func up(_i: int, p: Vector2) -> void:
	if not swiped and acc.length() < 25:           # tapping works too
		if p.x < size().x * 0.33: go(-1)
		elif p.x > size().x * 0.67: go(1)
		else: jump()
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or state != 1 or e.echo: return
	match e.keycode:
		KEY_LEFT: go(-1)
		KEY_RIGHT: go(1)
		KEY_UP, KEY_SPACE: jump()
func cam_now(k: float) -> void:
	var p := Vector3(x * 0.55, 3.5, c.position.z + 4.6)
	aim(cam_base.origin.lerp(p, k) * Vector3(1, 1, 0) + Vector3(0, 0, p.z), Vector3(x * 0.6, 0.85, c.position.z - 3.6), 58)
func play(dt: float) -> void:
	sp = minf(7.0 + dist * 0.012, 14.5)
	dist += sp * dt
	safe_t -= dt
	var want := lane * LW
	x = move_toward(x, want, dt * (9.0 + sp * 0.3))
	vy -= 21 * dt
	y = maxf(0, y + vy * dt)
	if y <= 0:
		if vy < -3:
			Sfx.play("land", 1, -8)
			c.squash = 0.85
		vy = 0
	c.position = Vector3(x, y, -dist)
	c.rotation.y = PI - (want - x) * 0.6
	if y > 0.02: c.jump_pose(clampf(2.5 - vy * 0.32, 0, 5))
	else:
		c.play("run", 0.08)
		c.step(sp * dt * 0.62)
	c.visible = safe_t <= 0 or fmod(safe_t, 0.16) > 0.05
	for i in pals.size():
		var p: Cat3D = pals[i]
		p.position = p.position.lerp(Vector3(clampf(x + (0.62 if i % 2 else -0.62), -1.5, 1.5), 0, -dist + 0.95 + i * 0.55), 1 - exp(-dt * 7))
		p.position.z = -dist + 0.95 + i * 0.55
		p.step(sp * dt * 0.62)
	cam_now(1 - exp(-dt * 8))
	while seg_z > -dist - 46: add_seg()
	while segs.size() and segs[0].position.z - SEG / 2 > -dist + 7: segs.pop_front().queue_free()
	while next_z > -dist - 40:
		row(next_z)
		next_z -= clampf(sp * 0.66, 4.8, 9.0)
	var r := room_at(-dist)
	if r != room:
		room = r
		if dist > 5:
			Main.me.toast(ROOMS[r][0], "", 1.2)
			add(50)
	for i in range(things.size() - 1, -1, -1):
		var t: Dictionary = things[i]
		var dz: float = t.z + dist
		if t.k == "coin": t.n.rotation.y = time * 4
		if dz > 3:
			t.n.queue_free()
			things.remove_at(i)
			continue
		if absf(dz) > 0.55 or t.has("done"): continue
		var lo: float = t.lane * LW - 0.62
		var hi: float = (t.lane + t.w - 1) * LW + 0.62
		if x < lo or x > hi: continue
		match t.k:
			"coin":
				if y < 1.3:
					t.n.queue_free()
					things.remove_at(i)
					add(5)
					Sfx.play("coin", 1.2, -8)
			"smash":
				if y < 0.95:
					smash(t)
					things.remove_at(i)
			_:
				if t.k == "low" and y > 0.62:
					t.done = true
					add(15, t.n.position + Vector3.UP * 1.4)
				elif safe_t <= 0:
					t.done = true
					bonk()
func smash(t: Dictionary) -> void:
	hit_combo()
	var big: bool = t.id in BOOM
	var pts := (10 + mini(combo, 20)) * (1 + pals.size()) * (2 if big else 1)
	var p: Vector3 = t.n.position + Vector3(0, 0.7, 0)
	add(pts, p + Vector3(0, 0.6, 0))
	Sfx.play("boom" if big else MAT.get(t.id, "clank"), 1, -3)
	Sfx.buzz(70 if big else 25, 0.9 if big else 0.5)
	shake = maxf(shake, 0.9 if big else 0.22)
	fx.burst(p, ["box:orange", "ball:gold", "box:grey", "ic_star"] if big else ["box:%s" % ["cream", "sky", "pink", "gold", "grey", "teal"].pick_random(), "box:white", "ic_star"], 16 if big else 9, 4.0 if big else 3.0, 8, 0.2, 0.8)
	t.n.queue_free()
	if combo in [12, 30] and pals.size() < 2: join()
func join() -> void:
	var k: int = kinds.pop_back()
	var p := Cat3D.make(k, 2, {"neck": Data.cats[k].neck} if Data.cats[k].neck else {})
	p.free_phase = false
	p.rotation.y = PI
	p.scale = Vector3.ONE * 0.85
	add_child(p)
	p.position = Vector3(-2.2, 0, -dist + 3)
	p.play("run")
	p.meow("happy")
	pals.append(p)
	Main.me.toast("%s joins in! Double trouble" % Data.cats[k].name, "cat_%d" % k)
func bonk() -> void:
	safe_t = 1.4
	Sfx.play("steel")
	c.meow("sad")
	if pals.size():
		var p: Cat3D = pals.pop_back()
		p.play("tumble")
		create_tween().tween_property(p, "position", p.position + Vector3(2, 0, 6), 0.8)
		get_tree().create_timer(0.8).timeout.connect(p.queue_free)
		no_combo()
		shake = 1
		Sfx.buzz(150, 1)
	else: lose_life(1.2)
	if lives <= 0: c.play("tumble")
func bot(_dt: float) -> void:
	var need := {-1: 0.0, 0: 0.0, 1: 0.0}
	var low_here := false
	for t in things:
		var dz: float = -(t.z + dist)
		if dz < -0.3 or dz > sp * 0.62 or t.k == "coin": continue
		for k in t.w:
			var l: int = t.lane + k
			if t.k == "tall": need[l] -= 100
			elif t.k == "low":
				need[l] -= 1
				if l == lane and dz < sp * 0.21 + 0.2: low_here = true
			else: need[l] += 1
	if need[lane] <= -50 or need[lane] < need.values().max() - 0.5:
		var b := lane
		for l in [-1, 0, 1]:
			if absi(l - lane) == 1 and need[l] > need[b]: b = l
		if b == lane and need[lane] <= -50: b = 0
		if b != lane and absf(x - lane * LW) < 0.1: go(signi(b - lane))
	if low_here: jump()
