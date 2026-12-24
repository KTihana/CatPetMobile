extends Game
## Drop balls in the box. Two alike become a bigger one. Shake the phone to settle them.
const T := [["ic_treat", "sky", 0.24], ["ic_note", "lilac", 0.32], ["toy_mouse", "pink", 0.40], ["fish_gold", "yellow", 0.50], ["toy_yarn", "rose", 0.60], ["food_cake", "mint", 0.72], ["plush_bun", "coral", 0.85], ["plush_frog", "green", 0.98], ["plush_bear", "orange", 1.12], ["crown", "purple", 1.28]]
var W := 2.45
var floor_y := -3.6
var lid := 2.3
var balls := []                # {n, k, p, o, r, age}
var cur := 0
var nxt := 1
var hand_n: Node3D
var nxt_n: Node3D
var hx := 0.0
var cool := 0.0
var over_t := 0.0
var shakes := 3
var shake_b: Button
var line: Node3D
var c: Cat3D
var bt := 0.0
func build() -> void:
	gid = "merge"
	tune = "lofi"
	how = "Drop two alike to merge them. Shake your phone to mix the box, three times only!"
	how_icon = "ic_shake"
	per_coin = 60
	show_lives = false
	field()
	floor_y = -half.y + 1.5
	lid = half.y - 2.7
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, Data.surface("wall_leaf"))
	w.position.z = -3
	add_child(w)
	var bk := Data.quad(W * 2, lid - floor_y + 0.3, flat(Color("fff3dd")))
	bk.position = Vector3(0, (lid + floor_y) / 2 + 0.15, -1.6)
	var kk := (cam_base.origin.z + 1.6) / cam_base.origin.z      # drawn behind the balls, sized to look level with them
	bk.position *= Vector3(kk, kk, 1)
	bk.scale = Vector3(kk, kk, 1)
	add_child(bk)
	for s in [-1, 1]:
		var b := Data.solid("box", "wood", Vector3(0.18, lid - floor_y + 0.5, 1.0))
		b.position = Vector3(s * (W + 0.09), (lid + floor_y) / 2 + 0.1, 0)
		add_child(b)
	var f := Data.solid("box", "wood", Vector3(W * 2 + 0.36, 0.2, 1.0))
	f.position = Vector3(0, floor_y - 0.1, 0)
	add_child(f)
	line = Data.quad(W * 2, 0.05, flat(UI.ROSE))
	line.position = Vector3(0, lid, -1.5)
	add_child(line)
	c = my_cat(0.8)
	c.position = Vector3(-1.4, -half.y + 0.1, 0.6)
	shake_b = UI.button("Shake ×3", func(): mix(0.7), UI.LILAC, 42, "ic_shake")
	bottom(shake_b, 50).set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 40)
	Phone.shaken.connect(mix)
	cur = randi() % 3
	nxt = randi() % 4
	hand()
func ball(k: int) -> Node3D:
	var n := Node3D.new()
	var r: float = T[k][2]
	n.add_child(Data.solid("ball", T[k][1], Vector3.ONE * r * 2))
	var f := fit(T[k][0], r * 1.25)
	f.scale.z = 0.4
	f.position.z = r * 0.95
	n.add_child(f)
	return n
func hand() -> void:
	if hand_n: hand_n.queue_free()
	if nxt_n: nxt_n.queue_free()
	hand_n = ball(cur)
	add_child(hand_n)
	nxt_n = ball(nxt)
	nxt_n.scale = Vector3.ONE * 0.24 / T[nxt][2]
	nxt_n.position = Vector3(half.x - 0.45, half.y - 1.9, 0)
	add_child(nxt_n)
func down(_i: int, p: Vector2) -> void: hx = at(p).x
func move(_i: int, p: Vector2, _r: Vector2) -> void: hx = at(p).x
func up(_i: int, _p: Vector2) -> void: drop()
func drop() -> void:
	if cool > 0: return
	cool = 0.5
	var p := Vector2(clampf(hx, -W + T[cur][2], W - T[cur][2]), lid + 0.7)
	put(cur, p)
	cur = nxt
	nxt = [0, 0, 1, 1, 2, 2, 3, 4].pick_random()
	hand()
	Sfx.play("move", 0.8)
	Sfx.buzz(12, 0.3)
func put(k: int, p: Vector2) -> Dictionary:
	var n := ball(k)
	add_child(n)
	n.position = Vector3(p.x, p.y, 0)
	var b := {"n": n, "k": k, "p": p, "o": p, "r": T[k][2], "age": 0.0, "a": randf() * 0.6 - 0.3}
	balls.append(b)
	return b
func mix(s: float) -> void:
	if state != 1 or paused or shakes <= 0: return
	shakes -= 1
	shake_b.text = "Shake ×%d" % shakes
	shake_b.disabled = shakes == 0
	shake = 1.2
	Sfx.play("rattle")
	Sfx.buzz(200, 1)
	for b in balls: b.o = b.p - Vector2(randf_range(-0.12, 0.12), randf_range(0.05, 0.14)) * (0.6 + s)
func play(dt: float) -> void:
	cool -= dt
	var r: float = T[cur][2]
	hand_n.position = Vector3(clampf(hx, -W + r, W - r), lid + 0.7, 0)
	hand_n.visible = cool <= 0.2
	var tl := Phone.tilt.x * 2.5
	var h := dt / 3
	for s in 3:
		for b in balls:
			var v: Vector2 = (b.p - b.o) * 0.996
			b.o = b.p
			b.p += v.limit_length(0.16) + Vector2(tl, -13) * h * h
		for it in 5:
			for i in balls.size():
				var a: Dictionary = balls[i]
				for j in range(i + 1, balls.size()):
					var b: Dictionary = balls[j]
					var d: Vector2 = b.p - a.p
					var m: float = a.r + b.r
					if absf(d.x) > m or absf(d.y) > m: continue
					var l := d.length()
					if l >= m or l < 0.0001: continue
					if a.k == b.k and a.age >= 0 and b.age >= 0 and a.k < 9:
						return join(a, b)
					var wa: float = b.r * b.r / (a.r * a.r + b.r * b.r)
					var u := d / l * (m - l) * 0.9
					a.p -= u * wa
					b.p += u * (1 - wa)
				a.p.x = clampf(a.p.x, -W + a.r, W - a.r)
				if a.p.y < floor_y + a.r:
					a.p.y = floor_y + a.r
					a.o.x = lerpf(a.o.x, a.p.x, 0.12)
	var high := false
	for b in balls:
		b.age += dt
		b.a -= (b.p.x - b.o.x) / b.r * 1.5
		b.n.position = Vector3(b.p.x, b.p.y, 0)
		b.n.rotation.z = b.a
		if b.age > 1.2 and b.p.y + b.r * 0.4 > lid: high = true
	over_t = over_t + dt if high else 0.0
	line.visible = not high or fmod(time, 0.3) > 0.15
	if over_t > 1.6: over("Box is full!")
func join(a: Dictionary, b: Dictionary) -> void:
	var p: Vector2 = (a.p + b.p) / 2
	for q in [a, b]:
		q.n.queue_free()
		balls.erase(q)
	var k: int = a.k + 1
	var n := put(k, p)
	n.age = 0.0
	n.n.scale = Vector3.ONE * 0.5
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n.n, "scale", Vector3.ONE, 0.2)
	add((k + 1) * (k + 2) * 2, Vector3(p.x, p.y, 1.5))
	Sfx.play("pop", 1.5 - k * 0.09)
	Sfx.buzz(20 + k * 12, 0.3 + k * 0.07)
	fx.burst(Vector3(p.x, p.y, 1), ["ball:" + T[k][1], "ic_star"], 6 + k, 2, 3, 0.2)
	c.mood = "happy"
	c.squash = 1.12
	if k >= 6: c.meow("happy")
func bot(dt: float) -> void:
	bt -= dt
	if bt > 0 or cool > 0: return
	bt = 0.7
	hx = randf_range(-W, W)
	var bl := balls.filter(func(b): return b.k == cur)
	if bl: hx = bl.pick_random().p.x
	drop()
