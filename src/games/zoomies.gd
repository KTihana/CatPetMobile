extends Game
## Midnight zoomies down a long hallway. Three lanes. Jump the low things, slide under the washing, go round the big ones, smash the rest.
const ROOMS := [["Living room", "wall_heart", "floor_wood", ["br_vase", "br_lamp", "br_books", "br_pot"]], ["Kitchen", "wall_stripe", "floor_check", ["br_teapot", "br_plates", "br_mug", "br_jar"]], ["Study", "wall_damask", "floor_dark", ["br_books", "br_lamp", "br_vase", "br_bowl"]], ["Laundry", "wall_lilac", "floor_tile", ["br_jar", "br_pot", "br_mug", "br_bowl"]], ["Attic", "wall_brick", "floor_concrete", ["br_vase", "br_books", "br_lamp", "br_teapot"]]]
const SND := {"br_vase": "glass", "br_mug": "crack", "br_books": "page", "br_lamp": "glass", "br_bowl": "splash", "br_pot": "crack", "br_teapot": "crack", "br_plates": "glass", "br_jar": "crack"}
const SHARD := {"br_vase": 0, "br_mug": 1, "br_pot": 2, "br_jar": 3, "br_teapot": 4, "br_lamp": 3, "br_bowl": 5, "br_plates": 5, "br_books": 1}
const LW := 1.3
const SEG := 12.0
const HIGH := 3.9                  # wall height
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
var slide := 0.0
var bits := []
var dust_t := 0.0
var end_: Node3D
func build() -> void:
	gid = "zoomies"
	tune = "zoom"
	how = "Swipe to change lane. Swipe up to jump, down to slide. Smash what breaks!"
	per_coin = 250
	lives = 3
	c = my_cat(0.88)
	c.free_phase = false
	c.rotation.y = PI
	c.play("run")
	warm(["zo_basket", "zo_vac", "zo_chair", "zo_boxes", "zo_rack", "zo_gate", "zo_door", "zo_window"] + SND.keys() + range(6).map(func(i): return "br_shard%d" % i), ROOMS)
	for i in 4: add_seg()
	kinds = range(8)
	kinds.erase(int(State.cat().kind))
	kinds.shuffle()
	cam_now(1.0)
	end_ = Data.tiled("wall_night", Rect2(-3, 0, 6, HIGH))
	end_.position.z = -45.0
	add_child(end_)
	State.light_mood(State.MOODS.afternoon)
	Sfx.music(tune)
func room_at(z: float) -> int: return int(-z / (SEG * 4)) % ROOMS.size()
func add_seg() -> void:
	var r := room_at(seg_z - 1)
	var R: Array = ROOMS[r]
	var g := Node3D.new()
	g.position.z = seg_z - SEG / 2
	var w := LW * 3 + 0.9
	var f := Data.tiled(R[2], Rect2(-w / 2, -SEG / 2, w, SEG))
	f.rotation.x = -PI / 2
	g.add_child(f)
	var top_ := Data.tiled("wall_paint", Rect2(-w / 2, -SEG / 2, w, SEG))
	top_.rotation.x = PI / 2
	top_.position.y = HIGH
	g.add_child(top_)
	for i in 3:
		var bm2 := Data.solid("box", "wood", Vector3(w, 0.22, 0.24))
		bm2.position = Vector3(0, HIGH - 0.1, -4.0 + i * 4.0)
		g.add_child(bm2)
	var door := room_at(seg_z + SEG - 1) != r or seg_z == 0
	for s in [-1, 1]:
		var q := Data.tiled(R[1], Rect2(-SEG / 2, 0, SEG, HIGH))
		q.position.x = s * w / 2
		q.rotation.y = -s * PI / 2
		g.add_child(q)
		var b := Data.solid("box", "cream", Vector3(0.09, 0.26, SEG))
		b.position = Vector3(s * (w / 2 - 0.03), 0.13, 0)
		b.material_override = plain_board()          # pieces meet end to end: an ink line round each would show as a tick on the wall
		g.add_child(b)
	# sunbeams fall across the hall from windows on the left
	for i in 2:
		var bm := Data.quad(1.3, 4.6, beam(), false)
		bm.position = Vector3(-0.72, 1.18, -2.6 + i * 5.6)
		bm.rotation = Vector3(0, 0.0, 0.92)
		g.add_child(bm)
		var pool := Data.quad(2.0, 1.5, pool_mat(), false)
		pool.rotation.x = -PI / 2
		pool.position = Vector3(0.75, 0.012, -2.6 + i * 5.6)
		g.add_child(pool)
		var win := Data.prop("zo_window")
		win.position = Vector3(-w / 2 + 0.03, 2.35, -2.6 + i * 5.6)
		win.rotation.y = PI / 2
		g.add_child(win)
	if door:
		var d := Data.prop("zo_door", (w + 0.1) / 4.6)
		d.position.z = SEG / 2
		g.add_child(d)
		var up_ := Data.tiled(R[1], Rect2(-w / 2, 3.0, w, HIGH - 3.0))
		up_.position.z = SEG / 2 + 0.02
		g.add_child(up_)
		var l := Label3D.new()
		l.text = R[0]
		l.font = UI.font
		l.font_size = 110
		l.outline_size = 0
		l.modulate = UI.INK
		l.pixel_size = 0.0022
		l.position = Vector3(0, 2.83 * (w + 0.1) / 4.6, SEG / 2 + 0.24)
		g.add_child(l)
	add_child(g)
	segs.append(g)
	seg_z -= SEG
var _board: Material
func plain_board() -> Material:
	if not _board:
		_board = Data.prop_mat.duplicate()
		_board.next_pass = null
	return _board
var _beam: ShaderMaterial
var _pool: ShaderMaterial
func beam() -> ShaderMaterial:
	if not _beam:
		_beam = ShaderMaterial.new()
		_beam.shader = Shader.new()
		_beam.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;\nvoid fragment() { float e = step(0.06, UV.x) * step(UV.x, 0.94) * step(0.02, abs(UV.x - 0.5)); vec2 g = UV * vec2(7.0, 20.0) + vec2(sin(TIME * 0.4 + UV.y * 5.0) * 0.4, TIME * -0.3); vec2 i = floor(g); float h = fract(sin(dot(i, vec2(12.9898, 78.233))) * 43758.5453); float d = (1.0 - smoothstep(0.05, 0.09, length(fract(g) - 0.5))) * step(0.8, h); float f = 0.26 * (1.0 - UV.y * 0.75); ALBEDO = vec3(1.0, 0.74, 0.42) * (floor(f * 24.0) / 24.0 * e + d * 0.5); }"
	return _beam
func pool_mat() -> ShaderMaterial:
	if not _pool:
		_pool = ShaderMaterial.new()
		_pool.shader = Shader.new()
		_pool.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, shadows_disabled;\nvoid fragment() { vec2 u = UV - 0.5; u.x += u.y * 0.35; float bars = step(0.025, abs(u.x)) * step(0.03, abs(u.y)); float e = step(max(abs(u.x) * 1.25, abs(u.y) * 1.1), 0.40); ALBEDO = vec3(1.0, 0.72, 0.36) * 0.30 * e * bars; }"
	return _pool
func put(id: String, z: float, ln: int, k: String, sc := 1.55, w := 1) -> void:
	var n := Data.prop(id, sc)
	n.position = Vector3(ln * LW + (LW / 2 if w == 2 else 0.0), 0, z)
	n.add_child(Data.blob_shadow(0.32 * w))
	n.get_child(0).position.y = 0.01
	add_child(n)
	things.append({"n": n, "z": z, "lane": ln, "w": w, "k": k, "id": id})
## Rows always leave a way through, and the way is never more than one lane from the last one.
func row(z: float) -> void:
	var R: Array = ROOMS[room_at(z)]
	var hard := clampf(dist / 500.0, 0, 1)
	var free: int = clampi(last_free + randi_range(-1, 1), -1, 1)
	var blocked := []
	if randf() < 0.50 + hard * 0.35:
		var others := [-1, 0, 1].filter(func(l): return l != free)
		var o: int = others.pick_random()
		var kind := randf()
		if kind < 0.28:
			put(["zo_basket", "zo_vac"].pick_random(), z, o, "low", 1.12)
			blocked.append(o)
		elif kind < 0.50:
			put("zo_rack", z, o, "high", 1.0)
			blocked.append(o)
		elif kind < 0.80 or free == 0:
			put(["zo_chair", "zo_boxes"].pick_random(), z, o, "tall", 1.12)
			blocked.append(o)
		else:
			var l: int = -1 if free == 1 else 0
			put("zo_gate", z, l, "low", 1.08, 2)
			blocked.append_array([l, l + 1])
		if hard > 0.3 and blocked.size() == 1 and randf() < hard * 0.7:
			var p: int = others.filter(func(l): return l != o)[0]
			var hi := randf() < 0.4
			put("zo_rack" if hi else ["zo_chair", "zo_boxes"].pick_random(), z, p, "high" if hi else "tall", 1.0 if hi else 1.12)
			blocked.append(p)
	for l in [-1, 0, 1]:
		if l in blocked: continue
		var q := randf()
		if q < 0.52: put(R[3].pick_random(), z + randf_range(-0.3, 0.3), l, "smash", 1.7)
		elif q < 0.68:
			for i in 3: coin(z + 0.9 - i * 0.9, l)
	last_free = free
func coin(z: float, l: int) -> void:
	var n := Data.prop("zo_coin", 0.75)
	n.position = Vector3(l * LW, 0.6, z)
	add_child(n)
	things.append({"n": n, "z": z, "lane": l, "w": 1, "k": "coin", "id": ""})
func go(d: int) -> void:
	lane = clampi(lane + d, -1, 1)
	Sfx.play("swipe", 1.1, -6)
func jump() -> void:
	if y <= 0.02:
		slide = 0.0
		vy = 7.2
		Sfx.play("jump")
func duck() -> void:
	if y > 0.02: vy = minf(vy, -9.0)                  # cuts a jump short
	slide = 0.62
	Sfx.play("whoosh", 1.4, -6)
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
	elif absf(acc.y) > 70:
		if acc.y < 0: jump()
		else: duck()
		swiped = true
		acc = Vector2.ZERO
func up(_i: int, p: Vector2) -> void:
	if not swiped and acc.length() < 25:           # tapping works too
		if p.x < size().x * 0.33: go(-1)
		elif p.x > size().x * 0.67: go(1)
		else: jump()
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or state != 1 or e.echo or paused: return
	match e.keycode:
		KEY_LEFT: go(-1)
		KEY_RIGHT: go(1)
		KEY_UP, KEY_SPACE: jump()
		KEY_DOWN: duck()
func cam_now(k: float) -> void:
	var a := size().x / size().y
	var w := maxf(1.0, 0.5625 / a)                  # narrow phones step back a little
	var o := cam_base.origin
	o.x = lerpf(o.x, x * 0.6, k)
	aim(Vector3(o.x, 2.55 + 0.25 * w, c.position.z + 4.5 * w), Vector3(lerpf(o.x, x, 0.4), 0.95, c.position.z - 3.0), 60)
func play(dt: float) -> void:
	sp = minf(7.0 + dist * 0.012, 16.5)
	dist += sp * dt
	safe_t -= dt
	var want := lane * LW
	x = move_toward(x, want, dt * (9.0 + sp * 0.3))
	vy -= 21 * dt
	y = maxf(0, y + vy * dt)
	if y <= 0:
		if vy < -3:
			Sfx.play("land", 1, -8)
			c.squash = 0.8
			fx.burst(Vector3(x, 0.08, -dist + 0.2), ["puff"], 7, 1.4, 2, 0.13, 0.4)
		vy = 0
	c.position = Vector3(x, y, -dist)
	c.rotation.y = PI - (want - x) * 0.6
	slide = maxf(0, slide - dt)
	dust_t -= dt
	if dust_t <= 0 and y <= 0.02:
		dust_t = 0.03 if slide > 0 else 0.10
		fx.burst(Vector3(x + randf_range(-0.2, 0.2), 0.07, -dist + 0.4), ["puff"], 1, 0.7, 0.4, 0.17 if slide > 0 else 0.11, 0.45)
	if state == 1 and safe_t <= 0: c.mood = "smug_mischief" if combo >= 5 else "focused_hunt"
	if y > 0.02: c.jump_pose(clampf(2.5 - vy * 0.32, 0, 5))
	elif slide > 0: c.play("crouch", 0.06)
	else:
		c.play("run", 0.08)
		c.step(sp * dt * 0.62)
	c.visible = safe_t <= 0 or fmod(safe_t, 0.16) > 0.05
	for i in pals.size():
		var p: Cat3D = pals[i]
		p.position = p.position.lerp(Vector3(clampf(x + (0.95 if i % 2 else -0.95), -1.9, 1.9), 0, -dist + 0.6), 1 - exp(-dt * 7))
		p.position.z = -dist + 0.55 + i * 0.25
		p.step(sp * dt * 0.62)
	cam_now(1 - exp(-dt * 8))
	end_.position.z = -dist - 45.0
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
				if y < 1.0:
					smash(t)
					things.remove_at(i)
			_:
				if (t.k == "low" and y > 0.42) or (t.k == "high" and (slide > 0 and y < 0.15)):
					t.done = true
					add(15, t.n.position + Vector3.UP * 1.4)
				elif safe_t <= 0:
					t.done = true
					bonk()
func smash(t: Dictionary) -> void:
	hit_combo()
	var p: Vector3 = t.n.position + Vector3(0, 0.45, 0)
	add((10 + mini(combo, 20)) * (1 + pals.size()), p + Vector3(0, 0.8, 0))
	Sfx.play(SND.get(t.id, "clank"), randf_range(0.93, 1.1), -3)
	Sfx.buzz(25, 0.5)
	shake = maxf(shake, 0.28)
	fx.burst(p, ["puff", "ic_star"], 6, 3.0, 7, 0.16, 0.6)
	for i in 7:
		if bits.size() > 50: break
		var b := Data.prop("br_shard%d" % SHARD[t.id], randf_range(0.8, 1.6))
		b.position = p + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.3), 0)
		add_child(b)
		bits.append([b, Vector3(randf_range(-3, 3), randf_range(2.5, 5.5), -sp * randf_range(0.7, 1.25)), Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), randf_range(0.8, 1.3)])
	t.n.queue_free()
	if combo in [12, 30] and pals.size() < 2: join()
func idle(dt: float) -> void:
	for i in range(bits.size() - 1, -1, -1):
		var b: Array = bits[i]
		b[3] -= dt
		b[1].y -= 16.0 * dt
		b[0].position += b[1] * dt
		b[0].rotation += b[2] * dt
		if b[0].position.y < 0.05 and b[1].y < 0:
			b[0].position.y = 0.05
			b[1] *= Vector3(0.6, -0.4, 0.6)
		if b[3] <= 0:
			b[0].queue_free()
			bits.remove_at(i)
func join() -> void:
	var k: int = kinds.pop_back()
	var p := Cat3D.make(k, 2, {"neck": Data.cats[k].neck} if Data.cats[k].neck else {})
	p.free_phase = false
	p.rotation.y = PI
	p.scale = Vector3.ONE * 0.7
	add_child(p)
	p.position = Vector3(-2.2, 0, -dist + 3)
	p.play("run")
	p.meow("happy")
	pals.append(p)
	Main.me.toast("%s joins in! Double trouble!" % Data.cats[k].name, "cat_%d" % k)
func bonk() -> void:
	safe_t = 1.4
	Sfx.play("wood")
	c.meow("sad")
	c.mood = "dizzy_woozy"
	c.emote("?")
	fx.burst(c.position + Vector3(0, 0.6, -0.4), ["ic_star"], 9, 2.4, 4, 0.24)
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
	var high_here := false
	for t in things:
		var dz: float = -(t.z + dist)
		if dz < -0.3 or dz > sp * 0.62 or t.k == "coin": continue
		for k in t.w:
			var l: int = t.lane + k
			if t.k == "tall": need[l] -= 100
			elif t.k == "low":
				need[l] -= 1
				if l == lane and dz < sp * 0.21 + 0.2: low_here = true
			elif t.k == "high":
				need[l] -= 1
				if l == lane and dz < sp * 0.2 + 0.2: high_here = true
			else: need[l] += 1
	if need[lane] <= -50 or need[lane] < need.values().max() - 0.5:
		var b := lane
		for l in [-1, 0, 1]:
			if absi(l - lane) == 1 and need[l] > need[b]: b = l
		if b == lane and need[lane] <= -50: b = 0
		if b != lane and absf(x - lane * LW) < 0.1: go(signi(b - lane))
	if low_here: jump()
	elif high_here and slide <= 0.1: duck()
