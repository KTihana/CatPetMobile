extends Game
## Bounce the yarn off your cat's tray and clear the boxes.
var x := 0.0
var want := 0.0
var wide := 1.9
var c: Cat3D
var tray: Node3D
var balls := []                # {n, p, v, stuck}
var bricks := []
var drops := []
var wave := 0
var py := -3.6
var big_t := 0.0
const RP := ["rose", "orange", "yellow", "mint", "sky", "lilac"]
func build() -> void:
	gid = "yarn"
	tune = "yarn"
	how = "Drag to move, lift to throw. Clear every box!"
	per_coin = 75
	field()
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, Data.surface("wall_leaf"))
	w.position.z = -1.6
	add_child(w)
	tray = Node3D.new()
	var b := Data.solid("box", "gold", Vector3(1, 0.24, 0.8))
	tray.add_child(b)
	add_child(tray)
	c = my_cat(0.62)
	c.free_phase = false
	new_wave()
	ball(true)
func new_wave() -> void:
	wave += 1
	var rows := mini(4 + wave, 8)
	for r in rows:
		for k in 6:
			var shape := wave % 4
			if shape == 2 and (k + r) % 2: continue
			if shape == 3 and absi(k * 2 - 5) > r * 2 + 1: continue
			if shape == 0 and (k == 2 or k == 3) and r % 3 == 1: continue
			var hp := 2 if (r == 0 and wave > 1) or (wave > 2 and randf() < 0.18) else 1
			var n := Data.solid("box", "steel" if hp == 2 else RP[r % 6], Vector3(0.82, 0.42, 0.6))
			n.position = Vector3(-2.2 + k * 0.88, 3.3 - r * 0.5, 0)
			add_child(n)
			bricks.append({"n": n, "p": Vector2(n.position.x, n.position.y), "hp": hp, "r": RP[r % 6]})
			n.scale *= 0.01
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n, "scale", Vector3(0.82, 0.42, 0.6), 0.3).set_delay(r * 0.05)
func ball(stuck: bool, p := Vector2.ZERO, v := Vector2.ZERO) -> void:
	var n := Data.prop("toy_yarn", 0.95)
	add_child(n)
	balls.append({"n": n, "p": p, "v": v, "stuck": stuck})
func speed() -> float: return minf(6.0 + wave * 0.5 + score * 0.0006, 9.5)
func down(_i: int, p: Vector2) -> void: want = at(p).x
func move(_i: int, p: Vector2, _r: Vector2) -> void: want = at(p).x
func up(_i: int, _p: Vector2) -> void: throw()
func throw() -> void:
	for b in balls:
		if b.stuck:
			b.stuck = false
			b.v = Vector2(randf_range(-0.5, 0.5), 1).normalized() * speed()
			Sfx.play("swipe")
func play(dt: float) -> void:
	if Phone.tilt.x != 0 and fingers.is_empty() and not auto: want = clampf(x + Phone.tilt.x * 1.5, -half.x, half.x)
	big_t -= dt
	var ww := wide * (1.55 if big_t > 0 else 1.0)
	var ox := x
	x = move_toward(x, clampf(want, -half.x + ww / 2, half.x - ww / 2), dt * 16)
	tray.position = Vector3(x, py, 0)
	tray.scale.x = lerpf(tray.scale.x, ww, 1 - exp(-dt * 12))
	c.position = Vector3(x, py - 1.15, 0.1)
	if absf(x - ox) > 0.005:
		c.play("run", 0.1)
		c.step(absf(x - ox))
		c.rotation.y = lerp_angle(c.rotation.y, signf(x - ox) * 1.0, 1 - exp(-dt * 12))
	else:
		c.play("sit", 0.1)
		c.rotation.y = lerp_angle(c.rotation.y, 0, 1 - exp(-dt * 9))
	var W := half.x - 0.2
	for i in range(balls.size() - 1, -1, -1):
		var b: Dictionary = balls[i]
		if b.stuck:
			b.p = Vector2(x, py + 0.42)
			b.n.position = Vector3(b.p.x, b.p.y, 0)
			continue
		for s in 3:
			b.p += b.v * dt / 3
			if b.p.x < -W: b.p.x = -W; b.v.x = absf(b.v.x); Sfx.play("move", 1, -14)
			if b.p.x > W: b.p.x = W; b.v.x = -absf(b.v.x); Sfx.play("move", 1, -14)
			if b.p.y > half.y - 1.5: b.p.y = half.y - 1.5; b.v.y = -absf(b.v.y)
			if b.v.y < 0 and absf(b.p.y - py - 0.25) < 0.2 and absf(b.p.x - x) < ww / 2 + 0.2:
				var k: float = clampf((b.p.x - x) / (ww / 2), -1, 1)
				b.v = Vector2(k * 0.95, 1).normalized() * speed()
				b.p.y = py + 0.46
				no_combo()
				Sfx.play("soft", 1.1, -4)
				Sfx.buzz(12, 0.3)
				c.squash = 0.88
			for j in range(bricks.size() - 1, -1, -1):
				var q: Dictionary = bricks[j]
				var d: Vector2 = b.p - q.p
				var near := d.clamp(Vector2(-0.41, -0.21), Vector2(0.41, 0.21))
				var e := d - near
				if e.length() < 0.2:
					if absf(d.x) / 0.82 > absf(d.y) / 0.42: b.v.x = absf(b.v.x) * signf(d.x)
					else: b.v.y = absf(b.v.y) * signf(d.y)
					hit(j)
					break
		if absf(b.v.y) < 1.2: b.v.y = 1.2 * (signf(b.v.y) if b.v.y != 0 else -1.0)
		b.n.position = Vector3(b.p.x, b.p.y, 0)
		b.n.rotation.z -= b.v.x * dt * 3
		if b.p.y < -half.y - 0.5:
			b.n.queue_free()
			balls.remove_at(i)
	if balls.is_empty():
		c.meow("sad")
		lose_life()
		if state == 1: ball(true)
	for i in range(drops.size() - 1, -1, -1):
		var q: Dictionary = drops[i]
		q.n.position.y -= 2.4 * dt
		q.n.rotation.y += dt * 2
		if absf(q.n.position.y - py) < 0.4 and absf(q.n.position.x - x) < ww / 2 + 0.3:
			q.n.queue_free()
			drops.remove_at(i)
			Sfx.play("gift", 1.2, -3)
			match q.k:
				"ic_love":
					lives = mini(lives + 1, 4)
					draw_lives()
				"food_cake": big_t = 14
				"toy_yarn":
					for b in balls.duplicate(): if not b.stuck and balls.size() < 6: ball(false, b.p, b.v.rotated(0.5))
				"ic_star": add(100, Vector3(x, py + 0.8, 0.5))
		elif q.n.position.y < -half.y - 1:
			q.n.queue_free()
			drops.remove_at(i)
	if bricks.is_empty():
		add(200, Vector3(0, 0, 1), "Wave clear! +200")
		Sfx.play("win")
		for b in balls: b.n.queue_free()
		balls.clear()
		new_wave()
		ball(true)
func hit(j: int) -> void:
	var q: Dictionary = bricks[j]
	q.hp -= 1
	Sfx.play("wood" if q.hp else "pop", 1 + minf(combo, 16) * 0.04, -4)
	Sfx.buzz(14, 0.35)
	if q.hp > 0:
		q.n.queue_free()
		q.n = Data.solid("box", q.r, Vector3(0.82, 0.42, 0.6))
		q.n.position = Vector3(q.p.x, q.p.y, 0)
		add_child(q.n)
		return
	hit_combo()
	add(10 + mini(combo, 20) * 2)
	fx.burst(Vector3(q.p.x, q.p.y, 0.3), ["box:" + q.r], 5, 1.8, 6, 0.16, 0.5)
	if randf() < 0.13:
		var k: String = ["ic_star", "food_cake", "toy_yarn", "ic_star", "toy_yarn", "ic_love"].pick_random()
		var n := Data.prop(k, 0.8)
		n.position = Vector3(q.p.x, q.p.y, 0.4)
		add_child(n)
		drops.append({"n": n, "k": k})
	q.n.queue_free()
	bricks.remove_at(j)
func bot(_dt: float) -> void:
	throw()
	var low := 1e9
	for b in balls:
		if b.v.y < 0 and b.p.y < low:
			low = b.p.y
			want = b.p.x + 0.5 * sin(time * 3)
