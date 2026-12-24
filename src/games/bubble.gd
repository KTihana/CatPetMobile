extends Game
## Bath time! Aim, let go, and pop three or more bubbles of one colour.
const R := 0.32
const COLS := 8
const COL := ["rose", "yellow", "sky", "green", "purple", "orange"]
const ROWH := 0.555
var g := {}                    # Vector2i(col,row) -> {n, k}
var shift := 0                 # rows pushed so far (keeps the honeycomb lined up)
var shot: Variant = null       # {n, k, p, v}
var cur := 0
var nxt := 0
var cur_n: Node3D
var nxt_n: Node3D
var dots := []
var aimv := Vector2(0.2, 1)
var aiming := false
var shots := 0
var top := 0.0
var base := Vector2.ZERO
var c: Cat3D
var bt := 0.0
var kinds := 4
func build() -> void:
	gid = "bubble"
	tune = "fish"
	how = "Drag to aim, let go to shoot. Pop three of a colour!"
	per_coin = 48
	show_lives = false
	field()
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, flat(Data.col("sky", 0)))
	w.position.z = -2
	add_child(w)
	top = half.y - 1.9
	base = Vector2(0, -half.y + 1.75)
	var tub := fit("tub", 2.6)
	tub.position = Vector3(0, -half.y + 0.5, -0.6)
	add_child(tub)
	c = my_cat(0.72)
	c.position = Vector3(-1.75, -half.y + 0.15, 0)
	var ln := Data.quad(half.x * 2, 0.05, flat(UI.ROSE))
	ln.position = Vector3(0, limit() - 0.1, -1)
	add_child(ln)
	for i in 16:
		var d := Data.solid("ball", "white", Vector3.ONE * 0.12)
		d.visible = false
		add_child(d)
		dots.append(d)
	for r in 5: add_row(true)
	cur = pick()
	nxt = pick()
	hand()
func limit() -> float: return base.y + 1.1
func bub(k: int, s := 1.0) -> Node3D:
	var n := Node3D.new()
	n.add_child(Data.solid("ball", COL[k], Vector3.ONE * R * 1.94 * s))
	var h := Data.solid("ball", "white", Vector3(0.17, 0.11, 0.06) * s)
	h.position = Vector3(-0.11, 0.14, R * 0.86) * s
	h.rotation.z = 0.6
	n.add_child(h)
	return n
func pos(q: Vector2i) -> Vector2: return Vector2((q.x - (COLS - 1) / 2.0) * R * 2 + (R * 0.5 if odd(q.y) else -R * 0.5), top - q.y * ROWH)
func odd(r: int) -> bool: return (r + shift) % 2 != 0
func near(q: Vector2i) -> Array:
	var o := 1 if odd(q.y) else 0
	return [q + Vector2i(1, 0), q + Vector2i(-1, 0), q + Vector2i(o, 1), q + Vector2i(o - 1, 1), q + Vector2i(o, -1), q + Vector2i(o - 1, -1)]
func add_row(quick := false) -> void:
	shift += 1
	var m := {}
	for q in g: m[q + Vector2i(0, 1)] = g[q]
	g = m
	for x in COLS:
		var k := randi() % kinds
		if x > 0 and randf() < 0.45: k = g[Vector2i(x - 1, 0)].k
		var n := bub(k)
		add_child(n)
		g[Vector2i(x, 0)] = {"n": n, "k": k}
		var p := pos(Vector2i(x, 0))
		n.position = Vector3(p.x, p.y + (0.0 if quick else ROWH), 0)
	for q in g:
		var p := pos(q)
		if quick: g[q].n.position = Vector3(p.x, p.y, 0)
		else: create_tween().tween_property(g[q].n, "position", Vector3(p.x, p.y, 0), 0.2)
	if not quick:
		Sfx.play("soft", 0.7)
		for q in g: if pos(q).y < limit(): over("Bath's full!"); return
func pick() -> int:
	var have := {}
	for q in g: have[g[q].k] = true
	return have.keys().pick_random() if have else randi() % kinds
func hand() -> void:
	if cur_n: cur_n.queue_free()
	if nxt_n: nxt_n.queue_free()
	cur_n = bub(cur)
	cur_n.position = Vector3(base.x, base.y, 0.3)
	add_child(cur_n)
	nxt_n = bub(nxt, 0.62)
	nxt_n.position = Vector3(1.1, base.y - 0.35, 0.3)
	add_child(nxt_n)
func down(i: int, p: Vector2) -> void:
	aiming = true
	move(i, p, Vector2.ZERO)
func move(_i: int, p: Vector2, _r: Vector2) -> void:
	var q := at(p)
	var d := Vector2(q.x, q.y) - base
	if d.y < 0.25: d = Vector2(d.x, 0.25)
	aimv = d.normalized()
	if absf(aimv.angle()) < 0.17: aimv = Vector2.from_angle(0.17)
	if aimv.angle() > PI - 0.17: aimv = Vector2.from_angle(PI - 0.17)
func up(_i: int, _p: Vector2) -> void:
	aiming = false
	fire()
func fire() -> void:
	if shot != null or state != 1: return
	var n := bub(cur)
	add_child(n)
	shot = {"n": n, "k": cur, "p": base, "v": aimv * 13.0}
	cur = nxt
	nxt = pick()
	hand()
	Sfx.play("bubble", 1.2)
	Sfx.buzz(18, 0.4)
	c.squash = 0.85
## Follow a shot until it touches something. Returns the free cell it lands in.
func fly(p: Vector2, v: Vector2, dt: float) -> Array:
	var W := R * COLS - R * 0.5
	p += v * dt
	if p.x < -W: p.x = -W * 2 - p.x; v.x = absf(v.x)
	if p.x > W: p.x = W * 2 - p.x; v.x = -absf(v.x)
	var hit := p.y > top
	if not hit:
		for q in g: if pos(q).distance_squared_to(p) < R * R * 3.0: hit = true; break
	return [p, v, hit]
func spot(p: Vector2) -> Vector2i:
	var b := Vector2i(0, 0)
	var bd := 1e9
	var r0 := int((top - p.y) / ROWH)
	for r in range(maxi(0, r0 - 1), r0 + 3): for x in COLS:
		var q := Vector2i(x, r)
		if g.has(q) or (r > 0 and not near(q).any(func(m): return g.has(m))): continue
		var d := pos(q).distance_squared_to(p)
		if d < bd:
			bd = d
			b = q
	return b
func same(q: Vector2i, k: int) -> Array:
	var seen := {q: true}
	var st := [q]
	while st:
		for m in near(st.pop_back()):
			if g.has(m) and g[m].k == k and not seen.has(m):
				seen[m] = true
				st.append(m)
	return seen.keys()
func play(dt: float) -> void:
	for i in dots.size(): dots[i].visible = aiming
	if aiming:
		var p := base
		var v := aimv * 13.0
		var stop := false
		for i in dots.size() * 3:
			if not stop:
				var r := fly(p, v, 0.012)
				p = r[0]
				v = r[1]
				stop = r[2]
			if i % 3 == 2:
				dots[i / 3].position = Vector3(p.x, p.y, 0.2)
				if stop: dots[i / 3].visible = false
	if shot == null: return
	for s in 3:
		var r := fly(shot.p, shot.v, dt / 3)
		shot.p = r[0]
		shot.v = r[1]
		if r[2]: return stick()
	shot.n.position = Vector3(shot.p.x, shot.p.y, 0)
func stick() -> void:
	var q := spot(shot.p)
	g[q] = {"n": shot.n, "k": shot.k}
	var p := pos(q)
	shot.n.position = Vector3(p.x, p.y, 0)
	var s := same(q, shot.k)
	shot = null
	shots += 1
	if s.size() >= 3:
		hit_combo()
		for m in s: pop(m, 0)
		var held := {}                            # what still hangs from the top?
		var st := []
		for m in g: if m.y == 0: held[m] = true; st.append(m)
		while st:
			for m in near(st.pop_back()): if g.has(m) and not held.has(m): held[m] = true; st.append(m)
		var loose := g.keys().filter(func(m): return not held.has(m))
		for m in loose: pop(m, 1)
		var n := s.size() * 10 + loose.size() * 20 + mini(combo, 10) * 5
		add(n, Vector3(p.x, p.y, 1))
		Sfx.play("pop", 1 + minf(combo, 10) * 0.05)
		if loose.size() > 2: Sfx.play("combo")
		Sfx.buzz(45)
		c.mood = "happy"
		if g.is_empty():
			add(300, Vector3(0, 1, 1), "Sparkling! +300")
			Sfx.play("win")
			for i in 5: add_row(true)
	else:
		no_combo()
		c.mood = "open"
		Sfx.play("soft", 1.3, -6)
	kinds = mini(6, 4 + score / 900)
	if shots % maxi(3, 7 - score / 700) == 0: add_row()
	elif pos(q).y < limit() and g.has(q): over("Bath's full!")
func pop(m: Vector2i, drop: int) -> void:
	var n: Node3D = g[m].n
	fx.burst(n.position, ["ball:" + COL[g[m].k], "ball:white"], 4, 1.8, 3 + drop * 5, 0.14, 0.5)
	if drop: create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).tween_property(n, "position:y", -half.y - 1, 0.5).finished.connect(n.queue_free)
	else: n.queue_free()
	g.erase(m)
func bot(dt: float) -> void:
	bt -= dt
	if shot != null or bt > 0: return
	bt = 0.25
	var best := -1e9
	var ba := 1.5
	for i in 40:
		var a := 0.25 + (PI - 0.5) * i / 39.0
		var p := base
		var v := Vector2.from_angle(a) * 13
		for s in 400:
			var r := fly(p, v, 0.02)
			p = r[0]
			v = r[1]
			if r[2]: break
		var q := spot(p)
		var sc := same(q, cur).size() * 10 - q.y
		if sc > best:
			best = sc
			ba = a
	aimv = Vector2.from_angle(ba)
	fire()
