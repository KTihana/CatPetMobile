extends Game
## Crashy Cats. One cat, a very tidy house. Leap between shelves, counters and tables and knock everything off.
const MOD := 2.0                                      # every shelf piece is this long
const FLOOR := -3.93
const LV := [-2.6, -0.45, 1.75]                       # tops: furniture, low shelf, high shelf
const THINGS := ["br_vase", "br_mug", "br_books", "br_lamp", "br_bowl", "br_pot", "br_teapot", "br_plates", "br_jar"]
const LOUD := {"br_vase": "glass", "br_mug": "crack", "br_books": "page", "br_lamp": "glass", "br_bowl": "splash", "br_pot": "crack", "br_teapot": "crack", "br_plates": "glass", "br_jar": "crack"}
const PTS := {"br_vase": 15, "br_mug": 10, "br_books": 10, "br_lamp": 20, "br_bowl": 25, "br_pot": 15, "br_teapot": 15, "br_plates": 20, "br_jar": 15}
const SHARD := {"br_vase": 0, "br_mug": 1, "br_pot": 2, "br_jar": 3, "br_teapot": 4, "br_lamp": 3, "br_bowl": 5, "br_plates": 5, "br_books": 1}
const ROOMS := [["wall_heart", "floor_wood"], ["wall_stripe", "floor_check"], ["wall_damask", "floor_carpet"], ["wall_lilac", "floor_tile"]]
const TOP := 1.55                                     # how big the things are next to the cat
const G := 21.0
var c: Cat3D
var p := Vector2(0, -2.6)
var v := Vector2.ZERO
var ground := true
var leaps := 0
var diving := false
var left := 40.0
var clock: Label
var mult: Label
var chain := 0.0                                      # seconds before the combo cools down
var plats := []                                       # {n, x, y, w}
var goods := []                                       # {n, id, x, y, z, st: 0 standing 1 tumbling, v, w}
var bits := []                                        # {n, v, w, t}
var rooms := []
var gen_x := -4.0
var room_x := -8.0
var room_n := 0
var from := Vector2.ZERO
var moved := false
var grin := 0.0
var sorry := 0.0
var cam_x := 0.0
var cam_y := 0.0
var last_mult := 1
var drop_y := -99.0
func build() -> void:
	gid = "crashy"
	tune = "heist" if ResourceLoader.exists("res://assets/music/heist.ogg") else "zoom"
	how = "Tap to leap, tap again in the air to leap higher. Swipe down to dive. Knock everything over!"
	per_coin = 400
	show_lives = false
	field()
	clock = clock_label()
	mult = UI.label("", 96, UI.PINK, 26)
	mult.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mult.offset_left = -330
	mult.offset_right = -30
	mult.offset_top = 170 + UI.safe().y
	mult.offset_bottom = 300 + UI.safe().y
	mult.pivot_offset = Vector2(150, 60)
	ui.add_child(mult)
	warm(["cr_shelf", "cr_counter", "cr_table", "cr_cucumber", "br_fish"] + THINGS + range(6).map(func(i): return "br_shard%d" % i), ROOMS)
	c = my_cat(0.95)
	c.free_phase = false
	c.rotation.y = PI / 2
	add_plat("cr_counter", -4, 0)
	add_plat("cr_counter", -2, 0)
	add_plat("cr_counter", 0, 0)
	add_good("br_vase", 1.2, LV[0])
	gen_x = 2.0
	world()
	view(1.0)
	c.position = Vector3(p.x, p.y, 0.05)
func view(k: float) -> void:
	cam_x = lerpf(cam_x, p.x + 0.85, k)
	cam_y = lerpf(cam_y, clampf(p.y - 1.4, 0.0, 2.6), k * 0.85)
	var d := half.y / tan(deg_to_rad(17)) * 0.93
	aim(Vector3(cam_x - 0.4, 1.5 + cam_y, d), Vector3(cam_x, -0.25 + cam_y, 0), 34)
func world() -> void:
	while room_x < cam_x + 9:
		var R: Array = ROOMS[room_n % ROOMS.size()]
		var n := Node3D.new()
		var W := 12.0
		var w := Data.tiled(R[0], Rect2(room_x, FLOOR, W, 11.5)) if Data.has_tile(R[0]) else Data.quad(W, 11.5, Data.surface(R[0]))
		var hold := Node3D.new()
		hold.add_child(w)
		if not Data.has_tile(R[0]): w.position = Vector3(room_x + W / 2, FLOOR + 5.75, 0)
		hold.position.z = -0.62
		n.add_child(hold)
		var f := Data.tiled(R[1], Rect2(room_x, -0.62, W, 6.0)) if Data.has_tile(R[1]) else Data.quad(W, 6.0, Data.surface(R[1]))
		f.rotation.x = -PI / 2
		if not Data.has_tile(R[1]): f.position = Vector3(room_x + W / 2, FLOOR, 2.38)
		else: f.position = Vector3(0, FLOOR, 4.76)
		n.add_child(f)
		var b := Data.solid("box", "cream", Vector3(W, 0.3, 0.08))
		b.position = Vector3(room_x + W / 2, FLOOR + 0.15, -0.57)
		n.add_child(b)
		if room_n:
			var post := Data.solid("box", "wood", Vector3(0.36, 11.5, 0.22))
			post.position = Vector3(room_x, FLOOR + 5.75, -0.52)
			n.add_child(post)
		add_child(n)
		rooms.append([n, room_x + W])
		room_x += W
		room_n += 1
	while gen_x < cam_x + 7: chunk()
	for a in [rooms, plats]:
		while a.size() and (a[0][1] if a == rooms else a[0].x + a[0].w) < cam_x - 6:
			var q: Variant = a.pop_front()
			(q[0] if a == rooms else q.n).queue_free()
func add_plat(id: String, x: float, l: int) -> void:
	var n := Data.prop(id)
	n.position = Vector3(x, LV[l], 0)
	add_child(n)
	plats.append({"n": n, "x": x, "y": LV[l], "w": MOD, "l": l})
func add_good(id: String, x: float, y: float) -> void:
	var n := Node3D.new()
	var s: float = TOP * (1.2 if id == "br_mug" else 1.0)
	n.add_child(Data.prop(id, s))
	n.position = Vector3(x, y, randf_range(0.0, 0.10))
	n.rotation.y = randf_range(-0.35, 0.35) + (PI / 5 if id == "br_teapot" else 0.0)
	add_child(n)
	goods.append({"n": n, "id": id, "x": x, "y": y, "st": 0, "v": Vector3.ZERO, "w": Vector3.ZERO, "h": Data.bounds(id).size.y * s, "wob": 0.0})
## A stretch of house: furniture below with gaps, shelves above, never all of it empty.
func chunk() -> void:
	var hard := clampf(gen_x / 220.0, 0, 1)
	var len_ := randi_range(1, 3)
	var low := randf() < 0.80 - hard * 0.2
	var kind: String = ["cr_counter", "cr_table"].pick_random()
	for i in len_:
		var x := gen_x + i * MOD
		if low: add_plat(kind, x, 0)
		if randf() < 0.62 or not low: add_plat("cr_shelf", x, 1)
		if randf() < 0.42: add_plat("cr_shelf", x, 2)
	for q in plats:
		if q.x < gen_x or q.has("full"): continue
		q.full = true
		var slots := [0.45, 1.05, 1.6]
		for s in slots:
			if randf() < 0.60 + 0.1 * q.l: add_good(THINGS.pick_random(), q.x + s + randf_range(-0.1, 0.1), q.y)
		if randf() < 0.10 + hard * 0.18 and gen_x > 8:                  # cats do not like cucumbers
			while goods.size() and goods[-1].x > q.x + 0.75 and goods[-1].y == q.y: goods.pop_back().n.queue_free()
			add_good("cr_cucumber", q.x + 1.25, q.y)
	gen_x += len_ * MOD + randf_range(0.5, 1.1 + hard * 0.5)
func begin() -> void: v.x = 3.7
func leap() -> void:
	if ground or leaps < 2:
		v.y = 10.6 if leaps == 0 else 8.8
		if ground: leaps = 0
		leaps += 1
		ground = false
		diving = false
		c.squash = 1.2
		Sfx.play("jump", 1.0 + leaps * 0.1, -3)
		Sfx.buzz(10, 0.3)
		if leaps == 2: fx.burst(c.position + Vector3(0, 0.1, 0.2), ["puff"], 5, 1.0, 2, 0.12, 0.4)
func dive() -> void:
	if diving: return
	if ground:
		drop_y = p.y                                # slip through the shelf to the one below
		if p.y < LV[0] + 0.1: return
	ground = false
	diving = true
	leaps = 2
	v.y = -13.0
	Sfx.play("whoosh", 1.3, -4)
func down(_i: int, q: Vector2) -> void:
	from = q
	moved = false
func move(_i: int, q: Vector2, _r: Vector2) -> void:
	if not moved and q.y - from.y > 60:
		moved = true
		dive()
	elif not moved and from.y - q.y > 60:
		moved = true
		leap()
func up(_i: int, _q: Vector2) -> void: if not moved: leap()
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo or state != 1 or paused: return
	match e.keycode:
		KEY_SPACE, KEY_UP, KEY_W: leap()
		KEY_DOWN, KEY_S: dive()
func times() -> int: return mini(1 + combo / 4, 8)
func play(dt: float) -> void:
	left -= dt
	clock.text = "%d" % maxi(0, ceili(left))
	clock.modulate = UI.ROSE if left < 8 else Color.WHITE
	if left <= 0:
		c.play("happy")
		c.rotation.y = 0.3
		c.mood = "ecstatic"
		c.meow("happy")
		over("What a mess!")
		return
	sorry -= dt
	var want := minf(3.9 + p.x * 0.008, 6.0) * (0.35 if sorry > 0 else 1.0)
	v.x = move_toward(v.x, want, dt * 9)
	var oy := p.y
	if not ground: v.y -= G * dt
	p += v * dt
	if p.y > 4.7:
		p.y = 4.7
		v.y = minf(v.y, 0.0)
	if ground:
		if not under(p.x, p.y) and p.y > FLOOR + 0.01:
			ground = false
			leaps = maxi(leaps, 0)
	elif v.y <= 0:
		for q in plats:
			if q.y < drop_y - 0.01 or drop_y < -90:
				if oy >= q.y - 0.001 and p.y <= q.y and p.x > q.x - 0.12 and p.x < q.x + q.w + 0.12:
					landed(q.y)
					break
		if not ground and p.y <= FLOOR: landed(FLOOR)
	chain -= dt
	if combo and chain <= 0:
		no_combo()
		mult.text = ""
		last_mult = 1
	grin -= dt
	c.position = Vector3(p.x, p.y, 0.12)
	c.rotation.y = lerp_angle(c.rotation.y, PI / 2 - 0.42, 1 - exp(-dt * 10))
	if ground:
		c.play("run", 0.08)
		c.step(v.x * dt * 0.75)
		c.rotation.x = 0
	elif diving: c.play("pounce", 0.06)
	else: c.jump_pose(clampf(2.5 - v.y * 0.22, 0, 5))
	c.mood = "shocked_comic" if sorry > 0 else "smug_mischief" if grin > 0 else "focused_hunt"
	for g in goods:
		if g.st == 0: touch(g)
	view(1 - exp(-dt * 9))
	world()
func under(x: float, y: float) -> bool:
	for q in plats: if absf(q.y - y) < 0.01 and x > q.x - 0.12 and x < q.x + q.w + 0.12: return true
	return false
func landed(y: float) -> void:
	p.y = y
	v.y = 0
	ground = true
	leaps = 0
	drop_y = -99.0
	c.squash = 0.65 if diving else 0.8
	Sfx.play("land", 1, -6)
	if diving:                                      # a belly flop shakes the whole shelf
		diving = false
		shake = maxf(shake, 0.7)
		Sfx.play("wood", 0.8, -2)
		Sfx.buzz(60, 0.8)
		fx.burst(Vector3(p.x, p.y + 0.1, 0.4), ["puff"], 10, 2.2, 3, 0.14, 0.5)
		for g in goods:
			if g.st == 0 and absf(g.y - y) < 0.05 and absf(g.x - p.x) < 1.35 and g.id != "cr_cucumber": knock(g, Vector2(signf(g.x - p.x) * 1.4 + v.x * 0.5, 3.4))
func touch(g: Dictionary) -> void:
	var dx: float = g.x - p.x
	if absf(dx) > 0.46 or p.y > g.y + g.h + 0.05 or p.y + 0.85 < g.y: return
	if g.id == "cr_cucumber":
		g.st = 1
		g.v = Vector3(2, 4, 2)
		g.w = Vector3(3, 2, 8)
		left -= 3
		sorry = 0.9
		no_combo()
		mult.text = ""
		v = Vector2(-1.5, 8.5)
		ground = false
		leaps = 1
		shake = 0.8
		c.meow("angry")
		c.emote("!")
		Sfx.buzz(140, 1)
		fx.word(c.position + Vector3(0, 1.4, 0.5), "Cucumber!", UI.ROSE, 120, 1.0)
		return
	knock(g, Vector2(v.x * randf_range(0.7, 1.05), randf_range(2.2, 4.2) + maxf(0, v.y * 0.25)))
func knock(g: Dictionary, k: Vector2) -> void:
	g.st = 1
	g.v = Vector3(k.x * 1.05 + 0.9, k.y, randf_range(1.5, 2.7))
	g.w = Vector3(randf_range(1, 5), randf_range(-3, 3), -randf_range(4, 9))
	combo += 1
	best_combo = maxi(best_combo, combo)
	chain = 2.2
	grin = 1.0
	left = minf(left + 0.22, 60)
	var m := times()
	com.text = "%d crashes!" % combo if combo > 1 else ""
	if m != last_mult:
		last_mult = m
		mult.text = "x%d" % m
		UI.pop(mult)
		Sfx.play("combo", 0.9 + m * 0.05)
		if m == 3: c.meow("chirp")
	Sfx.play("clank", randf_range(0.9, 1.2), -8)
	Sfx.buzz(18, 0.4)
	shake = maxf(shake, 0.14 + m * 0.03)
func smash(g: Dictionary) -> void:
	var n: Node3D = g.n
	var at_ := n.position
	add(PTS[g.id] * times(), at_ + Vector3(0, 0.7, 0.3))
	Sfx.play(LOUD[g.id], randf_range(0.92, 1.1), -3)
	Sfx.buzz(30, 0.6)
	shake = maxf(shake, 0.4 + times() * 0.05)
	var cnt := 4 if g.id == "br_books" else 7
	for i in cnt:
		if bits.size() > 70: break
		var b := Data.prop("br_shard%d" % SHARD[g.id], randf_range(0.8, 1.7))
		b.position = at_ + Vector3(randf_range(-0.2, 0.2), randf_range(0.05, 0.4), 0)
		b.rotation = Vector3(randf(), randf(), randf()) * TAU
		add_child(b)
		bits.append({"n": b, "v": Vector3(randf_range(-2.4, 2.8), randf_range(2, 5), randf_range(-0.6, 1.8)), "w": Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), "t": randf_range(1.2, 1.9)})
	fx.burst(at_ + Vector3(0, 0.2, 0.2), ["puff", "ic_star"] if g.id != "br_bowl" else ["bubble", "puff"], 8, 2.8, 6, 0.15, 0.6)
	if g.id == "br_bowl":                          # the fish is fine and swims off through the air
		var f := Data.prop("br_fish", 1.7)
		f.position = at_ + Vector3(0, 0.4, 0.5)
		add_child(f)
		var tw := create_tween()
		tw.tween_property(f, "position", at_ + Vector3(-1.2, 5.5, 1.6), 1.7).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(f, "rotation:z", -0.9, 1.0)
		tw.tween_callback(f.queue_free)
		Sfx.play("pop", 1.3)
func idle(dt: float) -> void:
	for i in range(goods.size() - 1, -1, -1):
		var g: Dictionary = goods[i]
		if g.st == 0:
			if g.x < cam_x - 6:
				g.n.queue_free()
				goods.remove_at(i)
			continue
		g.v.y -= 15.0 * dt
		g.n.position += g.v * dt
		g.n.rotation += g.w * dt
		# falling things take others with them
		for o in goods:
			if o.st == 0 and o.id != "cr_cucumber" and absf(o.x - g.n.position.x) < 0.34 and g.n.position.y < o.y + o.h and g.n.position.y > o.y - 0.1 and g.n.position.z < 0.75: knock(o, Vector2(g.v.x * 0.7, 2.4))
		if g.n.position.y <= FLOOR + 0.12:
			g.n.position.y = FLOOR + 0.1
			if g.id != "cr_cucumber" and state == 1: smash(g)
			g.n.queue_free()
			goods.remove_at(i)
	for i in range(bits.size() - 1, -1, -1):
		var b: Dictionary = bits[i]
		b.t -= dt
		b.v.y -= 15.0 * dt
		b.n.position += b.v * dt
		b.n.rotation += b.w * dt
		if b.n.position.y < FLOOR + 0.05 and b.v.y < 0:
			b.n.position.y = FLOOR + 0.05
			b.v = Vector3(b.v.x * 0.5, -b.v.y * 0.35, b.v.z * 0.5)
			b.w *= 0.4
		if b.t < 0.25: b.n.scale *= 0.86
		if b.t <= 0:
			b.n.queue_free()
			bits.remove_at(i)
func bot(_dt: float) -> void:
	for g in goods:
		var dx: float = g.x - p.x
		if g.st == 0 and g.id == "cr_cucumber" and dx > 0 and dx < 1.0 and absf(g.y - p.y) < 0.3 and ground: return leap()
	if ground:
		var here := count(p.y)
		var best := -1
		for l in 3: if LV[l] > p.y + 0.3 and count(LV[l]) > here and best < 0: best = l
		if best >= 0 or not under(p.x + 0.5, p.y) and p.y > FLOOR + 0.1: leap()
	elif v.y < -1 and leaps < 2 and randf() < 0.3: leap()
func count(y: float) -> int: return goods.filter(func(g): return g.st == 0 and absf(g.y - y) < 0.05 and g.x > p.x + 0.8 and g.x < p.x + 5 and g.id != "cr_cucumber").size()
