extends Game
## Tilt the phone to roll the yarn through the maze. Mind the holes!
const W := 6
const H := 8
const S := 0.86
var board: Node3D
var open_ := {}                 # "x,y,dir" that you can pass
var ball: Node3D
var p := Vector2.ZERO
var v := Vector2.ZERO
var holes := []
var stars := []
var goal := Vector2i.ZERO
var home := Vector2i.ZERO
var level := 0
var left := 90.0
var clock: Label
var from := Vector2.ZERO
var pull := Vector2.ZERO
var push := Vector2.ZERO
var busy := false
const D := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
func build() -> void:
	gid = "maze"
	tune = "cups"
	how = "Tilt your phone to roll the yarn home. Or drag a finger to push it."
	how_icon = "ic_tilt"
	per_coin = 28
	show_lives = false
	field(-0.3)
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, Data.surface("wall_leaf"))
	w.position.z = -2.5
	add_child(w)
	clock = clock_label()
	make()
func pos(c: Vector2i) -> Vector2: return Vector2((c.x - (W - 1) / 2.0) * S, (c.y - (H - 1) / 2.0) * S - 0.4)
func cell(q: Vector2) -> Vector2i: return Vector2i(clampi(int(round(q.x / S + (W - 1) / 2.0)), 0, W - 1), clampi(int(round((q.y + 0.4) / S + (H - 1) / 2.0)), 0, H - 1))
func can(c: Vector2i, d: int) -> bool: return open_.has([c, d])
func link(c: Vector2i, d: int) -> void:
	open_[[c, d]] = true
	open_[[c + D[d], (d + 2) % 4]] = true
func inside(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H
func path(a: Vector2i, b: Vector2i) -> Array:
	var prev := {a: a}
	var q := [a]
	while q:
		var c: Vector2i = q.pop_front()
		if c == b: break
		for d in 4:
			var n: Vector2i = c + D[d]
			if can(c, d) and not prev.has(n):
				prev[n] = c
				q.append(n)
	var out := [b]
	while out[0] != a: out.push_front(prev[out[0]])
	return out
func make() -> void:
	level += 1
	if board: board.queue_free()
	board = Node3D.new()
	add_child(board)
	open_.clear()
	holes.clear()
	stars.clear()
	var seen := {Vector2i(0, H - 1): true}
	var st := [Vector2i(0, H - 1)]
	while st:
		var c: Vector2i = st[-1]
		var o := []
		for d in 4: if inside(c + D[d]) and not seen.has(c + D[d]): o.append(d)
		if o.is_empty(): st.pop_back()
		else:
			var d: int = o.pick_random()
			link(c, d)
			seen[c + D[d]] = true
			st.append(c + D[d])
	home = Vector2i(0, H - 1)
	goal = Vector2i(W - 1, 0)
	var way := path(home, goal)
	var ends := []
	for x in W: for y in H:
		var c := Vector2i(x, y)
		if not c in way and range(4).filter(func(d): return can(c, d)).size() == 1: ends.append(c)
	for i in 5:                                 # a few extra openings, so there is more than one way
		var c := Vector2i(randi() % (W - 1), randi() % (H - 1))
		if not c in ends: link(c, randi() % 2) if not (c + D[0] in ends or c + D[1] in ends) else null
	var b := Data.solid("box", "wood", Vector3(W * S + 0.3, H * S + 0.3, 0.3))
	b.position = Vector3(0, -0.4, -0.45)
	board.add_child(b)
	var fl := Data.solid("box", ["cream", "mint", "lilac", "sky", "pink"][(level - 1) % 5], Vector3(W * S, H * S, 0.1))
	fl.position = Vector3(0, -0.4, -0.27)
	board.add_child(fl)
	for x in W: for y in H:
		for d in 4:
			if d > 1 and inside(Vector2i(x, y) + D[d]): continue
			if can(Vector2i(x, y), d): continue
			var q := pos(Vector2i(x, y)) + Vector2(D[d]) * S / 2
			var wl := Data.solid("box", "brown", Vector3(0.12, S + 0.12, 0.42) if D[d].x else Vector3(S + 0.12, 0.12, 0.42))
			wl.position = Vector3(q.x, q.y, -0.05)
			board.add_child(wl)
	ends.shuffle()
	for i in ends.size():
		var q := pos(ends[i])
		if i < mini(level - 1, 5):
			holes.append(q)
			var h := Data.solid("cyl", "night", Vector3(0.5, 0.03, 0.5))
			h.rotation.x = PI / 2
			h.position = Vector3(q.x, q.y, -0.2)
			board.add_child(h)
		else:
			var s := fit("ic_star", 0.4)
			s.position = Vector3(q.x, q.y, 0)
			board.add_child(s)
			stars.append(s)
	var g := pos(goal)
	var bed := fit("bed_basket", 0.72)
	bed.position = Vector3(g.x, g.y, -0.05)
	bed.rotation.x = 1.0
	board.add_child(bed)
	ball = fit("toy_yarn", 0.42)
	board.add_child(ball)
	reset()
func reset() -> void:
	p = pos(home)
	v = Vector2.ZERO
	busy = false
	ball.scale = Vector3.ONE
	ball.position = Vector3(p.x, p.y, 0.0)
func down(_i: int, q: Vector2) -> void: from = q
func move(_i: int, q: Vector2, _r: Vector2) -> void: pull = ((q - from) / 220.0 * Vector2(1, -1)).limit_length(1)
func up(_i: int, _q: Vector2) -> void: pull = Vector2.ZERO
func play(dt: float) -> void:
	left -= dt
	clock.text = str(int(ceil(left)))
	if left <= 0: over("Time's up!"); return
	push = pull if pull != Vector2.ZERO else Vector2(Phone.tilt.x, -Phone.tilt.y)
	if auto: push = pull
	board.rotation = board.rotation.lerp(Vector3(-push.y * 0.16, push.x * 0.16, 0), 1 - exp(-dt * 10))
	if busy: return
	v += push * 8.5 * dt
	v *= exp(-dt * 0.9)
	v = v.limit_length(4.6)
	var hit := 0.0
	for s in 3:
		p += v * dt / 3
		var c := cell(p)
		var m := pos(c)
		var r := S / 2 - 0.06 - 0.2
		for d in 4:                               # flat walls of this cell
			var a := Vector2(D[d])
			var k := (p - m).dot(a)
			if not can(c, d) and k > r:
				p -= a * (k - r)
				if v.dot(a) > 0:
					hit = maxf(hit, v.dot(a))
					v -= a * v.dot(a) * 1.35
		for cx in [-1, 1]: for cy in [-1, 1]:    # the posts at its corners
			var q := m + Vector2(cx, cy) * S / 2
			var e := (p - q)
			var n := e - e.clamp(Vector2(-0.06, -0.06), Vector2(0.06, 0.06))
			if n.length() < 0.2 and n.length() > 0.001:
				var u := n.normalized()
				p += u * (0.2 - n.length())
				if v.dot(u) < 0: v -= u * v.dot(u) * 1.2
	if hit > 0.8:
		Sfx.play("wood", 1.5, -16 + hit * 2)
		Sfx.buzz(12, hit * 0.12)
	ball.position = Vector3(p.x, p.y, 0.0)
	if v.length() > 0.02: ball.rotate(Vector3(-v.y, v.x, 0).normalized(), v.length() * dt / 0.2)
	for s in stars.duplicate():
		s.rotation.y += dt * 2
		if Vector2(s.position.x, s.position.y).distance_to(p) < 0.36:
			add(15, s.global_position + Vector3(0, 0.3, 0.5))
			fx.burst(s.global_position, ["ic_star"], 6, 1.6, 2, 0.18)
			Sfx.play("coin")
			stars.erase(s)
			s.queue_free()
	for h in holes:
		if h.distance_to(p) < 0.24:
			busy = true
			left -= 5
			Sfx.play("lose", 1.4)
			Sfx.buzz(200, 1)
			fx.word(Vector3(h.x, h.y + 0.5, 0.6), "-5 seconds", UI.ROSE, 80)
			var tw := create_tween()
			tw.tween_property(ball, "scale", Vector3.ONE * 0.05, 0.3)
			tw.tween_interval(0.25)
			tw.tween_callback(reset)
			return
	if pos(goal).distance_to(p) < 0.3:
		busy = true
		hit_combo()
		left = minf(left + 12, 99)
		add(40 + level * 10, Vector3(pos(goal).x - 0.6, pos(goal).y + 0.7, 0.8))
		Sfx.play("win")
		Sfx.buzz(80)
		fx.burst(Vector3(p.x, p.y, 0.5), ["ic_star", "ic_love"], 14, 2.4, 2, 0.24)
		get_tree().create_timer(0.7).timeout.connect(func(): if state == 1: make())
func bot(_dt: float) -> void:
	var w := path(cell(p), goal)
	var t: Vector2 = pos(w[1]) if w.size() > 1 else pos(goal)
	if cell(p) != goal and (p - pos(cell(p))).length() > 0.2 and absf((p - pos(cell(p))).dot((t - pos(cell(p))).orthogonal().normalized())) > 0.08: t = pos(cell(p))
	pull = ((t - p) * 3.0 - v * 1.1).limit_length(1)
