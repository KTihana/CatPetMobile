extends Game
## Swap two neighbours to line up three or more treats.
const W := 6
const H := 7
const PIC := ["fish_koi", "food_cake", "toy_yarn", "ic_love", "ic_star", "pl_cactus"]
const BG := ["sky", "pink", "lilac", "rose", "yellow", "mint"]
var S := 0.9
var g := {}                    # Vector2i -> {n, k}
var busy := false
var from: Variant = null
var fp := Vector2.ZERO
var left := 60.0
var clock: Label
var c: Cat3D
var bt := 0.0
var hint_t := 0.0
func build() -> void:
	gid = "gems"
	tune = "shop"
	how = "Swipe a treat to swap it. Line up three!"
	per_coin = 90
	show_lives = false
	field()
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, Data.surface("wall_lilac"))
	w.position.z = -2
	add_child(w)
	var b := Data.solid("box", "purple", Vector3(W * S + 0.25, H * S + 0.25, 0.2))
	b.position = Vector3(0, 0.55, -0.6)
	add_child(b)
	c = my_cat(0.95)
	c.position = Vector3(0, -half.y + 0.1, 0)
	clock = clock_label()
	while true:
		for q in g.values(): q.n.queue_free()
		g.clear()
		for x in W: for y in H: mk(Vector2i(x, y))
		if found().is_empty() and not moves().is_empty(): break
func pos(q: Vector2i) -> Vector3: return Vector3((q.x - (W - 1) / 2.0) * S, 0.55 + (q.y - (H - 1) / 2.0) * S, 0)
func mk(q: Vector2i, hi := 0) -> void:
	var k := randi() % 6
	var n := Node3D.new()
	var t := Data.solid("box", BG[k], Vector3(S * 0.92, S * 0.92, 0.2))
	t.position.z = -0.32
	n.add_child(t)
	var f := fit(PIC[k], S * 0.72)
	f.scale.z = 0.5
	n.add_child(f)
	add_child(n)
	n.position = pos(q) + Vector3(0, hi * S, 0)
	g[q] = {"n": n, "k": k}
func found() -> Dictionary:
	var out := {}
	for q in g:
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			var r := [q]
			while g.has(r[-1] + d) and g[r[-1] + d].k == g[q].k: r.append(r[-1] + d)
			if r.size() >= 3: for m in r: out[m] = maxi(out.get(m, 0), r.size())
	return out
func swap(a: Vector2i, b: Vector2i) -> void:
	var t: Dictionary = g[a]
	g[a] = g[b]
	g[b] = t
func moves() -> Array:
	var out := []
	for q in g:
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			if not g.has(q + d): continue
			swap(q, q + d)
			if not found().is_empty(): out.append([q, q + d])
			swap(q, q + d)
	return out
func down(_i: int, p: Vector2) -> void:
	var a := at(p)
	var q := Vector2i(int(round(a.x / S + (W - 1) / 2.0)), int(round((a.y - 0.55) / S + (H - 1) / 2.0)))
	from = q if g.has(q) else null
	fp = p
	if from != null and not busy: g[q].n.scale = Vector3.ONE * 1.12
func move(_i: int, p: Vector2, _r: Vector2) -> void:
	if from == null or p.distance_to(fp) < 45: return
	var d := p - fp
	var a: Vector2i = from
	from = null
	if g.has(a): g[a].n.scale = Vector3.ONE
	go(a, a + (Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, -int(signf(d.y)))))
func up(_i: int, _p: Vector2) -> void:
	if from != null and g.has(from): g[from].n.scale = Vector3.ONE
	from = null
func settle(t: float) -> void:
	var tw := create_tween().set_parallel()
	for q in g: tw.tween_property(g[q].n, "position", pos(q), t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
func go(a: Vector2i, b: Vector2i) -> void:
	if busy or not g.has(a) or not g.has(b): return
	busy = true
	hint_t = 0
	swap(a, b)
	Sfx.play("swipe", 1.3, -6)
	await settle(0.14)
	var f := found()
	if f.is_empty():
		swap(a, b)
		Sfx.play("no", 1, -6)
		await settle(0.14)
		no_combo()
		busy = false
		return
	var chain := 0
	while not f.is_empty():
		chain += 1
		hit_combo()
		var mid := Vector3.ZERO
		for q in f:
			mid += pos(q) / f.size()
			fx.burst(pos(q) + Vector3(0, 0, 0.5), ["ball:" + BG[g[q].k], "ic_star"], 3, 1.6, 3, 0.18, 0.5)
			g[q].n.queue_free()
			g.erase(q)
		var pts: int = (f.size() * 10 + maxi(0, f.size() - 3) * 15) * chain
		add(pts, mid + Vector3(0, 0, 1))
		left = minf(left + 0.4 * chain, 75)
		Sfx.play("coin", 0.9 + chain * 0.12)
		Sfx.buzz(25 + chain * 15)
		if chain == 3: Sfx.play("combo"); c.meow("happy")
		c.mood = "happy"
		await get_tree().create_timer(0.1).timeout
		for x in W:
			var to := 0
			for y in H:
				var q := Vector2i(x, y)
				if g.has(q):
					if to != y:
						g[Vector2i(x, to)] = g[q]
						g.erase(q)
					to += 1
			var gap := H - to
			for y in range(to, H): mk(Vector2i(x, y), gap + 1)
		await settle(0.24)
		f = found()
	if moves().is_empty():
		fx.word(Vector3(0, 1, 1), "Shuffle!", UI.GOLD, 130)
		Sfx.play("rattle")
		while moves().is_empty() or not found().is_empty():
			var v := g.values()
			v.shuffle()
			var i := 0
			for q in g.keys():
				g[q] = v[i]
				i += 1
		await settle(0.3)
	busy = false
func play(dt: float) -> void:
	left -= dt
	clock.text = str(int(ceil(left)))
	if left <= 0: over("Time's up!"); return
	hint_t += dt
	if hint_t > 6 and not busy:                  # a small nudge when you're stuck
		hint_t = 3
		var m := moves()
		if m:
			for q in m[0]:
				var n: Node3D = g[q].n
				var tw := create_tween()
				tw.tween_property(n, "scale", Vector3.ONE * 1.15, 0.15)
				tw.tween_property(n, "scale", Vector3.ONE, 0.15)
func bot(dt: float) -> void:
	bt -= dt
	if busy or bt > 0: return
	bt = 0.6
	var m: Array = moves().pick_random()
	go(m[0], m[1])
