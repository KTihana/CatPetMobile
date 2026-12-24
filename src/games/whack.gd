extends Game
## Mice pop out of the cheese. Bonk them, but never the duck!
var holes := []                # {p, n, t, up, k, hit}
var left := 45.0
var t := 0.4
var clock: Label
var c: Cat3D
var paw: Node3D
func build() -> void:
	gid = "whack"
	tune = "whack"
	how = "Bonk the mice! Not the duck."
	per_coin = 26
	show_lives = false
	var a := maxf(1.0, 0.5625 / (size().x / size().y))
	aim(Vector3(0, 7.8 * a, 7.4 * a), Vector3(0, 0, -0.15), 42)
	var f := Data.quad(20, 24, Data.surface("floor_check"))
	f.rotation.x = -PI / 2
	f.position.y = -0.6
	add_child(f)
	var b := Data.solid("box", "yellow", Vector3(4.9, 0.6, 6.0))
	b.position = Vector3(0, -0.3, 0.7)
	add_child(b)
	for i in 12:
		var p := Vector3(-1.55 + 1.55 * (i % 3), 0, -1.45 + 1.45 * (i / 3))
		var r := Data.solid("cyl", "gold", Vector3(1.32, 0.05, 1.15))
		r.position = p
		add_child(r)
		var h := Data.solid("cyl", "choc", Vector3(1.12, 0.06, 0.96))
		h.position = p + Vector3(0, 0.01, 0)
		add_child(h)
		holes.append({"p": p, "n": null, "t": 0.0, "k": "", "hit": false, "life": 1.0})
	c = my_cat(1.0)
	c.position = Vector3(0, -0.6, -3.5)
	paw = Data.prop("paw", 1.0)
	paw.visible = false
	add_child(paw)
	clock = UI.label("45", 64, Color.WHITE, 18)
	clock.position = Vector2(40, 40 + UI.safe().y)
	ui.add_child(clock)
func play(dt: float) -> void:
	left -= dt
	clock.text = str(int(ceil(left)))
	if left <= 0: over("Time's up!"); return
	var h := 1 - left / 45.0
	t -= dt
	if t <= 0:
		t = lerpf(0.78, 0.32, h)
		var fr := holes.filter(func(q): return q.n == null)
		if fr.size() > 5:
			var q: Dictionary = fr.pick_random()
			var r := randf()
			q.k = "duck" if r < 0.15 else "gold" if r < 0.23 else "mouse"
			q.n = Node3D.new()
			var m: Node3D = Data.prop("duck" if q.k == "duck" else "toy_mouse", 1.5 if q.k == "duck" else 1.7)
			if q.k != "duck":
				m.rotation.y = -PI / 2
				var up := Node3D.new()
				up.rotation.x = -1.0
				up.add_child(m)
				m = up
			q.n.add_child(m)
			if q.k == "gold":
				var s := Data.prop("crown", 0.42)
				s.position = Vector3(0, 0.75, 0.25)
				q.n.add_child(s)
			add_child(q.n)
			q.t = 0
			q.hit = false
			q.life = lerpf(1.35, 0.75, h) * (0.8 if q.k == "gold" else 1.0)
			Sfx.play("pop", 1.4, -14)
	for q in holes:
		if q.n == null: continue
		q.t += dt
		var k := clampf(q.t / 0.13, 0, 1) if not q.hit else clampf(1 - q.t / 0.18, 0, 1)
		if not q.hit and q.t > q.life: k = clampf(1 - (q.t - q.life) / 0.15, 0, 1)
		q.n.position = q.p + Vector3(0, 0.12 + (k - 1) * 0.9, 0)
		q.n.scale = Vector3(1, 1, 1) * maxf(k, 0.02) if not q.hit else Vector3(1.4, 0.4, 1.4) * maxf(k, 0.02)
		if k <= 0 and q.t > 0.1:
			if not q.hit and q.k != "duck": no_combo()
			q.n.queue_free()
			q.n = null
func down(_i: int, p: Vector2) -> void:
	var g := on_plane(p, Plane(Vector3.UP, 0.25))
	var b: Variant = null
	var bd := 0.85
	for q in holes:
		var d := Vector2(q.p.x - g.x, q.p.z - g.z).length()
		if d < bd:
			bd = d
			b = q
	if b != null: bonk(b)
func bonk(q: Dictionary) -> void:
	paw.visible = true
	paw.position = q.p + Vector3(1.3, 1.6, -0.6)
	paw.rotation = Vector3(0, -0.5, 0.9)
	var tw := create_tween()
	tw.tween_property(paw, "position", q.p + Vector3(0.6, 0.45, -0.1), 0.06)
	tw.tween_interval(0.08)
	tw.tween_property(paw, "position", q.p + Vector3(1.5, 2.2, -0.8), 0.12)
	tw.tween_callback(func(): paw.visible = false)
	if q.n == null or q.hit:
		Sfx.play("soft", 0.8, -4)
		no_combo()
		return
	q.hit = true
	q.t = 0
	if q.k == "duck":
		add(-30, q.p + Vector3(0, 1.4, 0), "-30")
		score = maxi(0, score)
		no_combo()
		Sfx.play("duck")
		Sfx.buzz(160, 1)
		shake = 0.7
		c.mood = "sad"
	else:
		hit_combo()
		add((40 if q.k == "gold" else 10) + mini(combo, 20), q.p + Vector3(0, 1.4, 0))
		Sfx.play("bubble" if q.k != "gold" else "coin", 1 + minf(combo, 16) * 0.03)
		Sfx.play("wood", 1.3, -6)
		Sfx.buzz(35, 0.7)
		fx.burst(q.p + Vector3(0, 0.5, 0.2), ["ic_star"], 5, 1.9, 4, 0.22, 0.5)
		c.mood = "happy"
		c.squash = 0.9
func bot(_dt: float) -> void:
	for q in holes:
		if q.n and not q.hit and q.k != "duck" and q.t > 0.35 and randf() < 0.2: return bonk(q)
