extends Game
## Drop each layer just right. What hangs over the edge is sliced off.
var y := 0.0
var w := Vector2(2.4, 2.4)
var c0 := Vector2.ZERO
var cur: Node3D
var cp := Vector2.ZERO
var axis := 0
var sp := 2.4
var t := 0.0
var cat: Cat3D
var ufo: Node3D
var cam_y := 0.0
const LAYERS := ["white", "coral", "yellow", "white", "green", "orange", "white", "rose", "gold", "white", "mint", "red"]
func build() -> void:
	gid = "stack"
	tune = "stack"
	how = "Tap to drop. Line them up!"
	per_coin = 9
	show_lives = false
	var w_ := Data.quad(40, 90, Data.surface("wall_ging"))
	w_.position = Vector3(0, 30, -9)
	add_child(w_)
	var pl := Data.solid("cyl", "navy", Vector3(4.4, 0.18, 4.4))
	pl.position.y = -0.1
	add_child(pl)
	var pl2 := Data.solid("cyl", "white", Vector3(4.0, 0.06, 4.0))
	pl2.position.y = 0.0
	add_child(pl2)
	var tb := Data.solid("box", "wood", Vector3(20, 0.5, 12))
	tb.position.y = -0.45
	add_child(tb)
	piece(Vector2.ZERO, w, 0.03, 0)
	y = 0.45
	ufo = Data.prop("toy_ufo", 2.4)
	add_child(ufo)
	cat = my_cat(0.8)
	cam_now(1)
	spawn()
func piece(c: Vector2, s: Vector2, yy: float, i: int) -> Node3D:
	var n := Data.solid("box", LAYERS[i % LAYERS.size()], Vector3(s.x, 0.42, s.y))
	n.position = Vector3(c.x, yy + 0.21, c.y)
	add_child(n)
	return n
func spawn() -> void:
	axis = 1 - axis
	t = 0 if randf() < 0.5 else PI
	cur = piece(c0, w, y, score + 1)
	sp = minf(2.1 + score * 0.045, 4.6)
	place(0)
func place(dt: float) -> void:
	t += dt * sp * 0.75
	cp = c0
	var a := cos(t) * 3.0
	if axis == 0: cp.x += a
	else: cp.y += a
	cur.position.x = cp.x
	cur.position.z = cp.y
func down(_i: int, _p: Vector2) -> void: drop()
func drop() -> void:
	if cur == null: return
	var d: float = cp[axis] - c0[axis]
	var over_ := absf(d)
	if over_ >= w[axis]:
		fall(cur, d)
		cur = null
		Sfx.play("lose")
		cat.meow("sad")
		cat.mood = "sad"
		over("Splat!"); return
	if over_ < 0.11 + 0.01 * minf(combo, 5):
		hit_combo()
		cp = c0
		if combo >= 3:
			w[axis] = minf(w[axis] + 0.14, 2.4)
			fx.word(Vector3(c0.x, y + 1.0, c0.y), "Purrfect!", UI.GOLD, 90)
		Sfx.play("coin", 1.0 + minf(combo, 12) * 0.06)
		Sfx.buzz(45)
		fx.burst(Vector3(c0.x, y + 0.3, c0.y + w.y / 2), ["ic_star"], 6, 1.8, 2, 0.2)
		cat.mood = "happy"
	else:
		no_combo()
		cat.mood = "open"
		w[axis] -= over_
		var cut := w
		cut[axis] = over_
		var cc := cp
		cc[axis] = c0[axis] + signf(d) * (w[axis] / 2 + over_) if false else cp[axis] + signf(d) * (w[axis] / 2)
		cp[axis] = c0[axis] + d / 2
		fall(piece(cc, cut, y, score + 1), d)
		Sfx.play("soft")
		Sfx.buzz(20)
	cur.scale = Vector3(w.x, 0.42, w.y)
	cur.position = Vector3(cp.x, y + 0.21, cp.y)
	c0 = cp
	y += 0.42
	add(1)
	cat.squash = 0.9
	if score % 10 == 0: cat.meow("happy")
	spawn()
func fall(n: Node3D, d: float) -> void:
	var tw := create_tween().set_parallel()
	var off := Vector3(signf(d) if axis == 0 else 0.0, 0, signf(d) if axis == 1 else 0.0)
	tw.tween_property(n, "position", n.position + off * 1.6 + Vector3.DOWN * 9, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "rotation", Vector3(off.z, 0, -off.x) * 2.5, 0.95)
	tw.chain().tween_callback(n.queue_free)
func play(dt: float) -> void: if cur: place(dt)
func idle(dt: float) -> void:
	cam_now(1 - exp(-dt * 4))
	ufo.position = Vector3(-1.15, cam_y + 1.75 + sin(time * 1.6) * 0.1, 0.72)
	cat.position = ufo.position + Vector3(0, 0.62, 0)
	cat.rotation.y = 0.7
	cat.look_at_point = Vector3(cp.x, y, cp.y)
func cam_now(k: float) -> void:
	cam_y = lerpf(cam_y, y, k)
	var z := maxf(1.0, 0.5625 / (size().x / size().y))
	aim(Vector3(4.6 * z, cam_y + 5.6, 7.4 * z), Vector3(0, cam_y - 0.4, 0), 42)
func bot(_dt: float) -> void: if cur and absf(cp[axis] - c0[axis]) < 0.13: drop()
