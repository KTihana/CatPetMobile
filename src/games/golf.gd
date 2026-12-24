extends Game
## Yarn Golf: pull back, let go, nine holes. Fewer shots, more points.
const R := 0.2
var hole := 0
var shots := 0
var tot := 0
var p := Vector2.ZERO
var v := Vector2.ZERO
var cup := Vector2.ZERO
var walls := []                # Rect2
var bumps := []                # {p, r, n}
var ice := []                  # Rect2 sand (slow)
var crs: Node3D
var ball: Node3D
var arrow := []
var pull := Vector2.ZERO
var from := Vector2.ZERO
var aiming := false
var done := false
var c: Cat3D
var info: Label
var bt := 0.0
const L := 2.45
const T := 3.55
# start, cup, walls [x,y,w,h], bumpers [x,y,r], sand [x,y,w,h]
const HOLES := [
	[[0, -3], [0, 2.7], [], [], []],
	[[-1.6, -3], [1.6, 2.7], [[-2.45, -0.2, 3.1, 0.35]], [], []],
	[[0, -3], [0, 2.8], [[-0.8, 0.6, 1.6, 0.35]], [[-1.7, -0.6, 0.4], [1.7, -0.6, 0.4]], []],
	[[-1.7, -3], [-1.7, 2.8], [[-2.45, 0, 3.4, 0.35]], [[1.5, 1.8, 0.45]], [[-1, 1.4, 1.4, 1.2]]],
	[[1.7, -3], [0, 0.3], [[-1.1, -0.7, 2.2, 0.3], [-1.1, -0.7, 0.3, 1.9], [0.8, -0.7, 0.3, 1.9]], [], []],
	[[0, -3], [0, 2.9], [[-2.45, -1, 2.0, 0.3], [0.45, 0.6, 2.0, 0.3]], [[0, 1.7, 0.35]], []],
	[[-1.8, -3], [1.8, -2.8], [[-0.2, -3.55, 0.4, 5.2]], [[0, 2.7, 0.4]], [[0.6, -0.9, 1.85, 0.9]]],
	[[0, -3], [0, 2.8], [], [[-1.2, -0.8, 0.42], [0, -0.1, 0.42], [1.2, -0.8, 0.42], [-0.65, 1.1, 0.42], [0.65, 1.1, 0.42]], []],
	[[1.8, -3], [-1.8, 2.9], [[-0.9, -2.1, 3.35, 0.3], [-2.45, -0.3, 3.35, 0.3], [-0.9, 1.5, 3.35, 0.3]], [[1.9, 0.6, 0.35]], []]]
func build() -> void:
	gid = "golf"
	tune = "fish"
	how = "Pull back anywhere and let go to roll the yarn. Nine holes!"
	per_coin = 22
	show_lives = false
	field()
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, flat(Data.col("green", 0)))
	w.position.z = -2
	add_child(w)
	for i in 9:
		var d := Data.solid("ball", "white", Vector3.ONE * 0.12)
		d.visible = false
		add_child(d)
		arrow.append(d)
	c = my_cat(0.8)
	c.position = Vector3(1.9, -half.y + 0.1, 0.6)
	info = UI.label("", 46, Color.WHITE, 16)
	info.position = Vector2(40, 44 + UI.safe().y)
	ui.add_child(info)
	lay()
func lay() -> void:
	if crs: crs.queue_free()
	crs = Node3D.new()
	add_child(crs)
	walls.clear()
	bumps.clear()
	ice.clear()
	var h: Array = HOLES[hole]
	p = Vector2(h[0][0], h[0][1])
	cup = Vector2(h[1][0], h[1][1])
	v = Vector2.ZERO
	shots = 0
	done = false
	var g := Data.solid("box", "lime", Vector3(L * 2, T * 2, 0.2))
	g.position.z = -0.35
	crs.add_child(g)
	for q in h[4]:
		ice.append(Rect2(q[0], q[1], q[2], q[3]))
		var s := Data.quad(q[2], q[3], flat(Data.col("tan", 0)))
		s.position = Vector3(q[0] + q[2] / 2, q[1] + q[3] / 2, -0.24)
		crs.add_child(s)
	for q in h[2]: walls.append(Rect2(q[0], q[1], q[2], q[3]))
	for r in walls + [Rect2(-L - 0.2, -T - 0.2, L * 2 + 0.4, 0.2), Rect2(-L - 0.2, T, L * 2 + 0.4, 0.2), Rect2(-L - 0.2, -T, 0.2, T * 2), Rect2(L, -T, 0.2, T * 2)]:
		var b := Data.solid("box", "brown", Vector3(r.size.x, r.size.y, 0.45))
		b.position = Vector3(r.get_center().x, r.get_center().y, -0.08)
		crs.add_child(b)
	for q in h[3]:
		var n := Data.solid("cyl", "rose", Vector3(q[2] * 2, 0.4, q[2] * 2))
		n.rotation.x = PI / 2
		n.position = Vector3(q[0], q[1], -0.05)
		crs.add_child(n)
		var m := Data.solid("cyl", "white", Vector3(q[2] * 1.3, 0.05, q[2] * 1.3))
		m.rotation.x = PI / 2
		m.position = Vector3(q[0], q[1], 0.17)
		crs.add_child(m)
		bumps.append({"p": Vector2(q[0], q[1]), "r": q[2], "n": n, "z": Vector3(q[2] * 2, 0.4, q[2] * 2)})
	var cp := Data.solid("cyl", "night", Vector3(0.58, 0.02, 0.58))
	cp.rotation.x = PI / 2
	cp.position = Vector3(cup.x, cup.y, -0.24)
	crs.add_child(cp)
	var fl := Data.solid("box", "white", Vector3(0.05, 0.9, 0.05))
	fl.position = Vector3(cup.x + 0.2, cup.y + 0.5, 0)
	crs.add_child(fl)
	var fg := Data.solid("box", "red", Vector3(0.42, 0.26, 0.04))
	fg.position = Vector3(cup.x + 0.42, cup.y + 0.82, 0)
	crs.add_child(fg)
	ball = fit("toy_yarn", R * 2.3)
	crs.add_child(ball)
	ball.position = Vector3(p.x, p.y, 0)
	text()
func text() -> void: info.text = "Hole %d/9\nShots %d" % [hole + 1, shots]
func down(_i: int, q: Vector2) -> void:
	if v != Vector2.ZERO or done: return
	from = q
	aiming = true
	pull = Vector2.ZERO
func move(_i: int, q: Vector2, _r: Vector2) -> void: if aiming: pull = ((from - q) * Vector2(1, -1) / 300.0).limit_length(1)
func up(_i: int, _q: Vector2) -> void:
	if aiming and pull.length() > 0.08: hit(pull)
	aiming = false
	pull = Vector2.ZERO
func hit(a: Vector2) -> void:
	v = a * 9.0
	shots += 1
	tot += 1
	text()
	Sfx.play("wood", 0.9 + a.length() * 0.4)
	Sfx.buzz(int(20 + a.length() * 50), 0.8)
	c.play("bat")
## One small step of the ball; shared by the game and the bot's planning.
func roll(q: Vector2, u: Vector2, dt: float) -> Array:
	var tick_ := 0
	var bump: Variant = null
	q += u * dt
	if absf(q.x) > L - R: q.x = clampf(q.x, -L + R, L - R); u.x = -u.x * 0.85; tick_ = 1
	if absf(q.y) > T - R: q.y = clampf(q.y, -T + R, T - R); u.y = -u.y * 0.85; tick_ = 1
	for r in walls:
		var n := q.clamp(r.position, r.end)
		var d := q - n
		if d.length() < R:
			var k := d.normalized() if d.length() > 0.001 else -u.normalized()
			q = n + k * R
			if u.dot(k) < 0: u -= k * u.dot(k) * 1.8; tick_ = 1
	for b in bumps:
		var d: Vector2 = q - b.p
		if d.length() < R + b.r:
			q = b.p + d.normalized() * (R + b.r)
			u = u.bounce(d.normalized()).normalized() * maxf(u.length() * 1.05, 3.2)
			bump = b
	var slow := 1.1
	for s in ice: if s.has_point(q): slow = 5.0
	u = u.move_toward(Vector2.ZERO, (0.55 + u.length() * 0.45) * slow * dt)
	return [q, u, tick_, bump]
func play(dt: float) -> void:
	for i in arrow.size():
		arrow[i].visible = aiming and pull.length() > 0.08
		var q := p + pull * (i + 1) * 0.28
		arrow[i].position = Vector3(q.x, q.y, 0.2)
	if done or v == Vector2.ZERO: return
	for s in 4:
		var r := roll(p, v, dt / 4)
		p = r[0]
		v = r[1]
		if r[2]:
			Sfx.play("wood", 1.4, -12 + v.length())
			Sfx.buzz(15, 0.4)
		if r[3]:
			Sfx.play("pop", 1.3)
			Sfx.buzz(35, 0.7)
			var b: Dictionary = r[3]
			b.n.scale = b.z * Vector3(1.25, 1, 1.25)
			create_tween().tween_property(b.n, "scale", b.z, 0.2)
			add(1)
		if p.distance_to(cup) < 0.26 and v.length() < 5.5: return sink()
	ball.position = Vector3(p.x, p.y, 0)
	if v.length() > 0.02: ball.rotate(Vector3(-v.y, v.x, 0).normalized(), v.length() * dt / R)
	c.look_at_point = ball.position
	if v == Vector2.ZERO and shots >= 8:
		fx.word(Vector3(0, 0.6, 1), "Next hole!", Color.WHITE, 110)
		done = true
		get_tree().create_timer(1.0).timeout.connect(after)
func sink() -> void:
	done = true
	v = Vector2.ZERO
	var pts := maxi(5, [0, 60, 40, 28, 20, 14, 10, 7][mini(shots, 7)])
	add(pts, Vector3(clampf(cup.x, -1.2, 1.2), cup.y - 0.7, 1), ("Hole in one! +%d" if shots == 1 else "In! +%d") % pts)
	if shots <= 2: hit_combo()
	else: no_combo()
	Sfx.play("win" if shots == 1 else "combo")
	Sfx.buzz(120, 1)
	fx.burst(Vector3(cup.x, cup.y, 0.4), ["ic_star", "ic_love"], 14, 2.2, 2, 0.24)
	c.play("happy")
	c.meow("happy")
	var tw := create_tween().set_parallel()
	tw.tween_property(ball, "position", Vector3(cup.x, cup.y, -0.2), 0.15)
	tw.tween_property(ball, "scale", Vector3.ONE * 0.05, 0.25)
	get_tree().create_timer(1.1).timeout.connect(after)
func after() -> void:
	if state != 1: return
	c.play("sit")
	hole += 1
	if hole >= HOLES.size(): over("%d shots in all" % tot); return
	lay()
func bot(dt: float) -> void:
	bt -= dt
	if done or v != Vector2.ZERO or bt > 0: return
	bt = 0.5
	var best := 1e9
	var ba := Vector2(0, 1)
	for i in 36: for pw in [0.45, 0.7, 1.0]:
		var a: Vector2 = Vector2.from_angle(TAU * i / 36.0 + randf() * 0.05) * pw
		var q := p
		var u: Vector2 = a * 9
		var sc := 1e9
		for s in 220:
			var r := roll(q, u, 0.016)
			q = r[0]
			u = r[1]
			if q.distance_to(cup) < 0.24 and u.length() < 5.5: sc = -1; break
			if u == Vector2.ZERO: break
		if sc > 0: sc = q.distance_to(cup) + (3.0 if q.y < cup.y - 1 and randf() < 0.3 else 0.0)
		if sc < best:
			best = sc
			ba = a
	hit(ba)
