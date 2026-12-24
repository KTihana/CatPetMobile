extends Game
## Tap to hop forward, swipe to hop aside. Dodge the cars, ride the logs.
var c: Cat3D
var rows := {}                  # z -> {k, sp, gap, n:[nodes], node, coin}
var cx := 0.0
var cz := 0
var best_z := 0
var hopt := 1.0
var a := Vector3.ZERO
var b := Vector3.ZERO
var from := Vector2.ZERO
var cam_z := 0.0
var made := -4
var ride: Variant = null
var dead := false
var bt := 0.0
var run_k := ""
var run_n := 0
const CARS := ["red", "sky", "yellow", "mint", "purple", "orange"]
func build() -> void:
	gid = "hop"
	tune = "town"
	how = "Tap to hop forward. Swipe to hop to the side. Don't stand still too long!"
	per_coin = 5.5
	show_lives = false
	c = my_cat(0.62)
	c.rotation.y = PI
	c.free_phase = false
	while made < 16: row()
	idle(1)
func row() -> void:
	var z := made
	made += 1
	var k := "grass"
	if z > 1:
		if run_n <= 0:
			var hard := clampf(z / 80.0, 0, 1)
			run_k = "grass" if run_k != "grass" else "road" if randf() < 0.62 else "water"
			run_n = 1 + randi() % 2 if run_k == "grass" else 1 + randi() % (2 + int(hard * 3))
		run_n -= 1
		k = run_k
	var node := Node3D.new()
	node.position.z = -z
	add_child(node)
	var g := Data.quad(24, 1.02, flat(Data.col({"grass": "green", "road": "grey", "water": "blue"}[k], 0 if (z % 2 == 0 and k == "grass") else 1)))
	g.rotation.x = -PI / 2
	g.position.y = -0.08 if k == "water" else 0.0
	node.add_child(g)
	var r := {"k": k, "sp": 0.0, "n": [], "node": node, "coin": null, "stop": []}
	if k == "grass":
		for x in range(-9, 10):
			var side := absi(x) > 3
			if (side and randf() < 0.55) or (not side and z > 1 and randf() < 0.13 and r.stop.size() < 3):
				var id: String = ["bush", "tree1", "tree2", "flowerpot", "pl_tulip", "hydrant"].pick_random()
				if side == false and id.begins_with("tree"): id = "bush"
				var t := fit(id, 1.6 if id.begins_with("tree") else 0.75)
				t.position = Vector3(x, 0.8 if id.begins_with("tree") else 0.36, 0)
				node.add_child(t)
				if not side: r.stop.append(x)
	elif k == "road":
		for x in range(-8, 9, 2):
			var l := Data.quad(0.7, 0.07, flat(Color("fff6df")))
			l.rotation.x = -PI / 2
			l.position = Vector3(x, 0.01, 0.5)
			node.add_child(l)
		r.sp = (1.4 + randf() * 1.5 + minf(z * 0.018, 2.2)) * [-1, 1].pick_random()
		var x := -9.0
		while x < 6.5:
			var car := auto_car(CARS.pick_random(), r.sp)
			car.position.x = x + randf_range(0, 1)
			node.add_child(car)
			r.n.append(car)
			x += randf_range(3.4, 5.6)
	else:
		r.sp = (0.7 + randf() * 0.9 + minf(z * 0.006, 0.8)) * [-1, 1].pick_random()
		var x := -9.0
		while x < 7.0:
			var lg := Node3D.new()
			var w: float = [1.9, 2.6, 3.2].pick_random()
			var m := Data.solid("box", "wood", Vector3(w, 0.22, 0.72))
			m.position.y = -0.06
			lg.add_child(m)
			for e in [-1, 1]:
				var q := Data.solid("box", "brown", Vector3(0.14, 0.24, 0.74))
				q.position = Vector3(e * w * 0.36, -0.06, 0)
				lg.add_child(q)
			lg.set_meta("w", w)
			lg.position.x = x
			node.add_child(lg)
			r.n.append(lg)
			x += w + randf_range(1.1, 1.9)
	if k != "water" and z > 2 and randf() < 0.3:
		var x := randi() % 7 - 3
		if not x in r.stop:
			r.coin = fit("ic_coin", 0.45)
			r.coin.position = Vector3(x, 0.4, 0)
			node.add_child(r.coin)
	rows[z] = r
func auto_car(col: String, sp: float) -> Node3D:
	var n := Node3D.new()
	var bd := Data.solid("box", col, Vector3(1.5, 0.38, 0.72))
	bd.position.y = 0.36
	n.add_child(bd)
	var cb := Data.solid("box", "white", Vector3(0.8, 0.32, 0.62))
	cb.position = Vector3(-0.08 * signf(sp), 0.68, 0)
	n.add_child(cb)
	for x in [-0.45, 0.45]:
		var w := Data.solid("cyl", "night", Vector3(0.36, 0.4, 0.36))
		w.rotation.x = PI / 2
		w.position = Vector3(x, 0.18, 0)
		n.add_child(w)
	var li := Data.solid("box", "glow", Vector3(0.06, 0.12, 0.5))
	li.position = Vector3(0.75 * signf(sp), 0.36, 0)
	n.add_child(li)
	return n
func down(_i: int, q: Vector2) -> void: from = q
func up(_i: int, q: Vector2) -> void:
	var d := q - from
	if d.length() < 50 or (d.y < 0 and absf(d.y) > absf(d.x)): hop(0, 1)
	elif absf(d.x) > absf(d.y): hop(int(signf(d.x)), 0)
	else: hop(0, -1)
func _unhandled_key_input(e: InputEvent) -> void:
	if state != 1 or not e.pressed or e.echo: return
	match e.keycode:
		KEY_UP, KEY_W, KEY_SPACE: hop(0, 1)
		KEY_DOWN, KEY_S: hop(0, -1)
		KEY_LEFT, KEY_A: hop(-1, 0)
		KEY_RIGHT, KEY_D: hop(1, 0)
func hop(dx: int, dz: int) -> void:
	if dead or hopt < 0.75: return
	if hopt < 1: land()
	if dead: return
	var nz := cz + dz
	if nz < -2 or not rows.has(nz): return
	var nx := cx + dx
	if rows[nz].k != "water": nx = roundf(nx)
	if absf(nx) > 3.6 or (rows[nz].k == "grass" and int(nx) in rows[nz].stop):
		Sfx.play("soft", 1.3, -8)
		c.squash = 0.85
		return
	a = Vector3(cx, 0, -cz)
	b = Vector3(nx, 0, -nz)
	cx = nx
	cz = nz
	ride = null
	hopt = 0
	c.rotation.y = PI if dz > 0 else 0.0 if dz < 0 else PI / 2 * dx
	Sfx.play("jump", 1.2, -9)
	Sfx.buzz(12, 0.3)
	if cz > best_z:
		best_z = cz
		add(1)
		if score % 25 == 0: fx.word(b + Vector3(0, 1.6, 0), "%d rows!" % score, UI.GOLD, 120)
func land() -> void:
	hopt = 1
	c.squash = 0.8
	var r: Dictionary = rows[cz]
	if r.k == "water":
		for l in r.n:
			if absf(l.position.x - cx) < float(l.get_meta("w")) / 2 + 0.15: ride = l
		if ride == null: return lost("splash")
	if r.coin and absf(r.coin.position.x - cx) < 0.6:
		add(3, Vector3(cx, 1.1, -cz))
		Sfx.play("coin")
		r.coin.queue_free()
		r.coin = null
func lost(s: String) -> void:
	dead = true
	Sfx.play(s)
	Sfx.buzz(250, 1)
	c.meow("sad")
	c.mood = "wide"
	shake = 0.8
	if s == "splash":
		fx.burst(Vector3(cx, 0.1, -cz), ["ball:sky", "ball:white"], 16, 2.6, 6, 0.2)
		c.visible = false
	else:
		fx.burst(Vector3(cx, 0.6, -cz), ["ic_star"], 14, 2.6, 3, 0.26)
		c.play("tumble")
	over("Soggy kitty!" if s == "splash" else "Bonk!")
func play(dt: float) -> void:
	if dead: return
	if hopt < 1:
		hopt = minf(1, hopt + dt / 0.13)
		c.position = a.lerp(b, hopt)
		c.hop = sin(hopt * PI) * 0.45
		c.jump_pose(hopt * 5)
		if hopt >= 1: land()
		if dead: return
	else:
		c.play("stand")
		if ride:
			cx += rows[cz].sp * dt
			if absf(cx) > 4.6: return lost("splash")
		c.position = Vector3(cx, 0, -cz)
		c.hop = 0
	var r: Dictionary = rows[cz]
	if r.k == "road":
		for q in r.n: if absf(q.position.x - c.position.x) < 0.93 and (hopt > 0.5): return lost("hit")
	cam_z = maxf(cam_z + dt * (0.35 + minf(score * 0.006, 0.6)), lerpf(cam_z, cz, 1 - exp(-dt * 3)))
	if cz < cam_z - 4.2: return lost("whoosh")
	while made < cam_z + 16: row()
	for z in rows.keys():
		if z < cam_z - 8:
			rows[z].node.queue_free()
			rows.erase(z)
func idle(dt: float) -> void:
	for z in rows:
		var r: Dictionary = rows[z]
		if r.coin: r.coin.rotation.y += dt * 3
		for q in r.n:
			q.position.x += r.sp * dt
			if q.position.x > 9 and r.sp > 0: q.position.x -= 18
			if q.position.x < -9 and r.sp < 0: q.position.x += 18
	var k := maxf(1.0, 0.5625 / (size().x / size().y))
	aim(Vector3(1.6, 9.2 * k, -cam_z + 5.6 * k), Vector3(0, 0, -cam_z - 1.6), 40)
func safe(z: int, x: float, t: float) -> bool:
	if not rows.has(z): return false
	var r: Dictionary = rows[z]
	if r.k == "grass": return not int(roundf(x)) in r.stop
	if r.k == "road":
		for q in r.n:
			for k in 6: if absf(q.position.x + r.sp * (t + k * 0.09) - x) < 1.15: return false
		return true
	for q in r.n: if absf(q.position.x + r.sp * t - x) < float(q.get_meta("w")) / 2 - 0.25: return true
	return false
func bot(dt: float) -> void:
	bt -= dt
	if bt > 0 or hopt < 1: return
	bt = 0.05
	if safe(cz + 1, cx, 0.13) and absf(cx) < 3.4: hop(0, 1)
	elif rows[cz].k == "road" and not safe(cz, cx, 0.25): hop([-1, 1].pick_random(), 0)
	elif rows[cz].k == "grass" and randf() < 0.12: hop([-1, 1].pick_random(), 0)
	elif ride and absf(cx) > 2.4: hop(-int(signf(cx)), 0)
