extends Game
## Lead the toy parade: swipe to turn, collect toys, don't bump into your own line.
const W := 9
const H := 13
const TOY := ["plush_bear", "plush_bun", "plush_frog", "plush_bat", "plush_alien", "duck", "toy_mouse", "jack"]
var c: Cat3D
var hist := []                  # cells, newest first
var dir := Vector2i(0, -1)
var want := []
var line := []                  # nodes behind the cat
var toy: Node3D
var toy_c := Vector2i(4, 3)
var toy_id := ""
var gift: Node3D
var gift_c := Vector2i(-1, -1)
var gift_t := 0.0
var k := 0.0
var from := Vector2.ZERO
var rocks := []
func build() -> void:
	gid = "parade"
	tune = "shop"
	how = "Swipe to turn. Collect the toys and don't bump into your parade!"
	per_coin = 13
	show_lives = false
	var f := Data.quad(24, 26, flat(Data.col("green", 1)))
	f.rotation.x = -PI / 2
	f.position.y = -0.03
	add_child(f)
	for x in W: for y in H:
		if (x + y) % 2: continue
		var q := Data.quad(1, 1, flat(Data.col("green", 0)))
		q.rotation.x = -PI / 2
		q.position = pos(Vector2i(x, y))
		add_child(q)
	for x in range(-1, W + 1): for y in [-1, H]: edge(x, y)
	for y in H: for x in [-1, W]: edge(x, y)
	var z := maxf(1.0, 0.5625 / (size().x / size().y))
	aim(Vector3(0, 17.2 * z, 9.4 * z), Vector3(0, 0, -0.3), 42)
	c = my_cat(0.72)
	c.free_phase = false
	for i in 4: hist.append(Vector2i(4, 9 + i))
	put()
func pos(p: Vector2i) -> Vector3: return Vector3(p.x - (W - 1) / 2.0, 0, p.y - (H - 1) / 2.0)
func edge(x: int, y: int) -> void:
	var b := fit("bush" if (x + y) % 3 else "pl_tulip", 0.95)
	b.position = pos(Vector2i(x, y)) + Vector3(0, 0.4, 0)
	add_child(b)
func taken(p: Vector2i) -> bool: return p in hist.slice(0, line.size() + 2) or p in rocks or p == toy_c or p == gift_c
func free_cell() -> Vector2i:
	for i in 300:
		var p := Vector2i(randi() % W, randi() % H)
		if not taken(p) and absi(p.x - hist[0].x) + absi(p.y - hist[0].y) > 2: return p
	return Vector2i(0, 0)
func put() -> void:
	toy_c = free_cell()
	toy_id = TOY.pick_random()
	toy = fit(toy_id, 0.85)
	toy.position = pos(toy_c) + Vector3(0, 0.42, 0)
	add_child(toy)
func turn(d: Vector2i) -> void:
	var l: Vector2i = want[-1] if want else dir
	if d != l and d != -l and want.size() < 2:
		want.append(d)
		Sfx.play("move", 1.2, -10)
func down(_i: int, p: Vector2) -> void: from = p
func move(_i: int, p: Vector2, _r: Vector2) -> void:
	var d := p - from
	if d.length() < 55: return
	from = p
	turn(Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y))))
func _unhandled_key_input(e: InputEvent) -> void:
	if state == 1 and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT, KEY_A: turn(Vector2i(-1, 0))
			KEY_RIGHT, KEY_D: turn(Vector2i(1, 0))
			KEY_UP, KEY_W: turn(Vector2i(0, -1))
			KEY_DOWN, KEY_S: turn(Vector2i(0, 1))
func speed() -> float: return minf(4.0 + line.size() * 0.09, 7.5)
func play(dt: float) -> void:
	k += dt * speed()
	if k >= 1:
		k -= 1
		if want: dir = want.pop_front()
		var n: Vector2i = hist[0] + dir
		if n.x < 0 or n.y < 0 or n.x >= W or n.y >= H or n in hist.slice(0, line.size() + 1) or n in rocks: return crash()
		hist.push_front(n)
		if hist.size() > line.size() + 4: hist.pop_back()
		if n == toy_c:
			hit_combo()
			add(10 + mini(line.size(), 20))
			Sfx.play("pop", 1 + minf(line.size(), 20) * 0.02)
			Sfx.buzz(30)
			c.mood = "happy"
			fx.burst(pos(n) + Vector3(0, 0.8, 0), ["ic_star", "ic_love"], 7, 2, 2, 0.28)
			hist.append(hist[-1])
			line.append(toy)
			if line.size() % 8 == 0:
				add(50, pos(n) + Vector3(0, 1.6, 0), "Parade of %d! +50" % line.size())
				Sfx.play("combo")
				var r := free_cell()
				rocks.append(r)
				var s := fit("moonrock", 0.95)
				s.position = pos(r) + Vector3(0, 0.4, 0)
				add_child(s)
			put()
			if gift == null and randf() < 0.3:
				gift_c = free_cell()
				gift = fit("gift", 0.8)
				gift.position = pos(gift_c) + Vector3(0, 0.4, 0)
				add_child(gift)
				gift_t = 6
		if n == gift_c:
			add(40, pos(n) + Vector3(0, 1.4, 0))
			Sfx.play("gift")
			gift_t = 0
	if gift:
		gift_t -= dt
		gift.scale = Vector3.ONE * (1 + 0.1 * sin(time * 9))
		if gift_t <= 0:
			gift.queue_free()
			gift = null
			gift_c = Vector2i(-1, -1)
	c.play("run")
	c.step(dt * speed())
func crash() -> void:
	Sfx.play("hit")
	Sfx.buzz(200, 1)
	shake = 1
	c.play("tumble")
	c.meow("sad")
	for n in line: fx.burst(n.position, ["ic_star"], 2, 2, 3, 0.2)
	over("What a parade!")
func idle(_dt: float) -> void:
	if state != 2:
		var nd := dir if not want else dir
		c.position = pos(hist[1]).lerp(pos(hist[0]), k)
		c.rotation.y = lerp_angle(c.rotation.y, atan2(nd.x, nd.y), 0.25)
	for i in line.size():
		var j := mini(i + 1, hist.size() - 2)
		var n: Node3D = line[i]
		n.position = pos(hist[j + 1]).lerp(pos(hist[j]), k) + Vector3(0, 0.36 + absf(sin(time * 9 + i)) * 0.16, 0)
		var d: Vector2i = hist[j] - hist[j + 1]
		if d != Vector2i.ZERO: n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.y), 0.2)
	if toy: toy.rotation.y = sin(time * 2) * 0.5
func bot(_dt: float) -> void:
	if want: return
	var bestd := dir
	var bs := -1e9
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if d == -dir: continue
		var n: Vector2i = hist[0] + d
		var block := hist.slice(0, line.size() + 1)
		if n.x < 0 or n.y < 0 or n.x >= W or n.y >= H or n in block or n in rocks: continue
		var seen := {n: true}                    # how much room is left that way?
		var q := [n]
		while q and seen.size() < line.size() + 8:
			var a: Vector2i = q.pop_back()
			for e in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var m: Vector2i = a + e
				if m.x >= 0 and m.y >= 0 and m.x < W and m.y < H and not seen.has(m) and not m in block and not m in rocks:
					seen[m] = true
					q.append(m)
		var s: float = minf(seen.size(), line.size() + 8) * 10 - (absi(n.x - toy_c.x) + absi(n.y - toy_c.y))
		if s > bs:
			bs = s
			bestd = d
	if bestd != dir: turn(bestd)
