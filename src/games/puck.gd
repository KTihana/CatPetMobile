extends Game
## Puck Paws: air hockey, first to five. Alone against a cat, or one friend at each end of the phone.
var two := false
var W := 2.5
var H := 4.3
const G := 1.05                # half the goal's width
const RP := 0.33
const RM := 0.52
var P := []                    # {n, p, v, want, pts, cat, fin}
var pk: Node3D
var p := Vector2(0, -0.9)
var v := Vector2.ZERO
var wait := 0.8
var lb := []
var stuck := 0.0
var rest := Vector2.ZERO
var shy := 0.0
func build() -> void:
	gid = "puck"
	tune = "duel"
	two = arg is String and arg == "friends"
	how = "Drag your paddle and knock the puck into the far goal. First to five!" + (" One player at each end." if two else "")
	per_coin = 1
	show_lives = false
	lab.visible = false
	field()
	W = half.x - 0.35
	H = half.y - 0.75
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, Data.surface("wall_night"))
	w.position.z = -2
	add_child(w)
	var t := Data.solid("box", "white", Vector3(W * 2, H * 2, 0.2))
	t.position.z = -0.32
	add_child(t)
	for q in [[Vector3(W * 2, 0.06, 0.02), Vector3(0, 0, -0.2), "rose"], [Vector3(G * 2, 0.4, 0.02), Vector3(0, -H + 0.2, -0.2), "pink"], [Vector3(G * 2, 0.4, 0.02), Vector3(0, H - 0.2, -0.2), "sky"]]:
		var l := Data.quad(q[0].x, q[0].y, flat(Data.col(q[2], 1)))
		l.position = q[1]
		add_child(l)
	var ring := Data.solid("cyl", "pink", Vector3(1.5, 0.02, 1.5))
	ring.rotation.x = PI / 2
	ring.position.z = -0.215
	add_child(ring)
	for s in [-1, 1]:
		var b := Data.solid("box", "purple", Vector3(0.2, H * 2 + 0.4, 0.5))
		b.position = Vector3(s * (W + 0.1), 0, -0.1)
		add_child(b)
		for e in [-1, 1]:
			var g := Data.solid("box", "purple", Vector3(W - G, 0.2, 0.5))
			g.position = Vector3(s * (G + (W - G) / 2), e * (H + 0.1), -0.1)
			add_child(g)
	for i in 2:
		var n := Node3D.new()
		var a := Data.solid("cyl", "rose" if i == 0 else "blue", Vector3(RM * 2, 0.22, RM * 2))
		a.rotation.x = PI / 2
		n.add_child(a)
		var c := Data.solid("ball", "pink" if i == 0 else "sky", Vector3.ONE * 0.55)
		c.position.z = 0.25
		n.add_child(c)
		add_child(n)
		var s := -1 if i == 0 else 1
		P.append({"n": n, "p": Vector2(0, s * H * 0.65), "v": Vector2.ZERO, "want": Vector2(0, s * H * 0.65), "pts": 0, "s": s, "fin": -1})
		var l := UI.label("0", 120, UI.ROSE if i == 0 else Data.col("blue", 1), 24, Color.WHITE)
		l.size = Vector2(160, 150)
		l.pivot_offset = l.size / 2
		l.position = cam.unproject_position(Vector3(-W + 0.6, s * 0.7, 0)) - l.size / 2
		if two and i == 1: l.rotation = PI
		ui.add_child(l)
		lb.append(l)
	pk = Node3D.new()
	var d := Data.solid("cyl", "gold", Vector3(RP * 2, 0.16, RP * 2))
	d.rotation.x = PI / 2
	pk.add_child(d)
	var f := fit("treat_fish", 0.42)
	f.position.z = 0.14
	pk.add_child(f)
	add_child(pk)
func who(q: Vector2) -> int: return 0 if not two or q.y > size().y / 2 else 1
func aim_at(k: int, q: Vector2) -> void:
	var a := at(q)
	P[k].want = Vector2(a.x, a.y + (0.75 if k == 0 else -0.75))       # sits just ahead of the finger, so you can see it
func down(i: int, q: Vector2) -> void:
	var k := who(q)
	if P[k].fin == -1: P[k].fin = i
	if P[k].fin == i: aim_at(k, q)
func move(i: int, q: Vector2, _r: Vector2) -> void: for k in 2: if P[k].fin == i: aim_at(k, q)
func up(i: int, _q: Vector2) -> void: for k in 2: if P[k].fin == i: P[k].fin = -1
func play(dt: float) -> void:
	if not two: rival(dt)
	for k in 2:
		var q: Dictionary = P[k]
		var o: Vector2 = q.p
		var t := Vector2(clampf(q.want.x, -W + RM, W - RM), clampf(q.want.y, -H + RM, -RM * 0.6) if k == 0 else clampf(q.want.y, RM * 0.6, H - RM))
		q.p = o.lerp(t, 1 - exp(-dt * (26 if k == 0 or two else 9)))
		q.v = q.v.lerp((q.p - o) / dt, 0.5)
		q.n.position = Vector3(q.p.x, q.p.y, 0)
	wait -= dt
	if wait > 0:
		pk.position = Vector3(p.x, p.y, -0.1)
		return
	v *= exp(-dt * 0.22)
	v = v.limit_length(12)
	for s in 4:
		p += v * dt / 4
		if absf(p.x) > W - RP:
			p.x = clampf(p.x, -W + RP, W - RP)
			v.x = -v.x * 0.94
			clack(absf(v.x))
		if absf(p.y) > H - RP and absf(p.x) > G - RP * 0.6:
			p.y = clampf(p.y, -H + RP, H - RP)
			v.y = -v.y * 0.94
			clack(absf(v.y))
		for q in P:
			var d: Vector2 = p - q.p
			if d.length() < RP + RM:
				var u := d.normalized() if d.length() > 0.01 else Vector2(0, 1)
				p = q.p + u * (RP + RM)
				var rel: float = (v - q.v).dot(u)
				if rel < 0:
					v -= u * rel * 1.8
					clack(-rel)
					fx.burst(Vector3(p.x, p.y, 0.3), ["ic_star"], 2, 1.4, 0, 0.16, 0.35)
	if absf(p.y) > H + 0.3: goal(0 if p.y > 0 else 1); return
	if p.distance_to(rest) > 0.6:
		rest = p
		stuck = 0
	stuck += dt
	if stuck > 1.6:                               # pinned or asleep: send it back towards the middle
		stuck = 0
		shy = 0.6
		v = (Vector2(randf_range(-0.5, 0.5), 0) - p).normalized() * 4.5 if absf(p.y) > 0.8 else Vector2(randf_range(-0.8, 0.8), [-2.5, 2.5].pick_random())
	pk.position = Vector3(p.x, p.y, -0.1)
	pk.rotation.z += v.x * dt * 0.6
	score = P[0].pts
func clack(s: float) -> void:
	if s < 0.5: return
	Sfx.play("clank", 1.6, clampf(s * 1.5 - 18, -18, -4))
	Sfx.buzz(14, clampf(s * 0.08, 0.1, 0.9))
func goal(k: int) -> void:
	P[k].pts += 1
	lb[k].text = str(P[k].pts)
	UI.pop(lb[k])
	Sfx.play("combo" if k == 0 or two else "no")
	Sfx.buzz(200, 1)
	shake = 0.8
	fx.burst(Vector3(p.x, p.y * 0.9, 0.4), ["ic_star", "ic_love"], 16, 2.6, 0, 0.26)
	p = Vector2(0, 0.9 if k == 0 else -0.9)
	v = Vector2.ZERO
	wait = 0.9
	score = P[0].pts
	if P[k].pts < 5: return
	if not two:
		score = P[0].pts * 2 - P[1].pts + (5 if k == 0 else 0)
		over("You win!" if k == 0 else "So close!"); return
	state = 2
	State.care(3, 16)
	State.touch()
	Sfx.play("win")
	await get_tree().create_timer(1.0).timeout
	var c := Main.me.sheet("Near side wins!" if k == 0 else "Far side wins!", quit)
	c.add_child(UI.row([UI.button("Leave", quit, UI.LILAC, 50), UI.button("Rematch!", func(): Main.me.go("game:puck", arg), UI.MINT, 56)], 24))
## The cat keeps its goal, swings when the puck is in front, and goes round when it's behind.
func swing(k: int, hard: float) -> void:
	var q: Dictionary = P[k]
	var s := float(q.s)
	var ahead: float = (q.p.y - p.y) * s           # above 0: the puck is in front of the paddle
	if p.y * s > 0.1 and shy <= 0 and v.y * s < 6:
		if ahead > 0.25: q.want = p + Vector2(sin(time * 1.7) * 0.25, -0.5 * hard * s)
		else: q.want = Vector2(p.x * 0.4 - signf(p.x) * 0.7, s * H * 0.86)
	else: q.want = Vector2(clampf(p.x * 0.6, -G, G), s * H * 0.72)
func rival(dt: float) -> void:
	shy -= dt
	swing(1, 0.55 + 0.1 * float(P[0].pts))
func bot(_dt: float) -> void: swing(0, 1.0)
