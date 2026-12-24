extends Game
## Tilt or drag the cat to catch falling snacks. Boots and bombs are not snacks.
const GOOD := [["food_cake", 0.9], ["food_sushi", 0.9], ["food_star", 0.9], ["food_salmon", 0.9], ["fish_gold", 1.0], ["fish_koi", 1.0], ["food_milk", 1.0], ["treat_fish", 1.8], ["strawberry", 0.9]]
const BAD := [["fish_boot", 1.1], ["gas", 1.1], ["pl_cactus", 1.1]]
var c: Cat3D
var x := 0.0
var want := 0.0
var hold := false
var items := []
var t := 0.5
var n_drop := 0
var gold := 0.0
var fl := -3.2
func build() -> void:
	gid = "cafe"
	tune = "cafe"
	how = "Tilt or drag to catch snacks. Miss the boots and bombs!"
	how_icon = "ic_tilt"
	per_coin = 28
	field()
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 4, Data.surface("wall_stripe"))
	w.position.z = -2.2
	add_child(w)
	var f := Data.solid("box", "peach", Vector3(half.x * 2 + 5, 3.4, 4))
	f.position = Vector3(0, fl - 1.72, 0)
	add_child(f)
	for s in [-1, 1]:
		var sh := Data.prop("shelf_potion" if s < 0 else "shelf_books", 1.6)
		sh.position = Vector3(s * 1.7, 2.6 + s * 0.4, -2.0)
		add_child(sh)
	var ct := Data.prop("counter", 1.8)
	ct.position = Vector3(0, fl, -1.5)
	add_child(ct)
	var k := Data.prop("kp_fox", 1.4)
	k.position = Vector3(1.3, fl + 0.55, -1.9)
	add_child(k)
	c = my_cat(0.95)
	c.wear.head = "chef"
	c.dress(c.wear)
	c.free_phase = false
	c.position = Vector3(0, fl, 0.3)
func down(_i: int, p: Vector2) -> void:
	hold = true
	want = at(p).x
func move(_i: int, p: Vector2, _r: Vector2) -> void: want = at(p).x
func up(_i: int, _p: Vector2) -> void: hold = false
func play(dt: float) -> void:
	var ov := x
	if not hold: want = clampf(x + Phone.tilt.x * 1.6, -half.x, half.x) if absf(Phone.tilt.x) > 0.06 else x
	x = move_toward(x, clampf(want, -half.x + 0.5, half.x - 0.5), dt * 7.5)
	var m := x - ov
	if absf(m) > 0.004:
		c.play("run" if absf(m) / dt > 3 else "walk", 0.1)
		c.step(absf(m))
		c.rotation.y = lerp_angle(c.rotation.y, signf(m) * 1.1, 1 - exp(-dt * 14))
	else:
		c.play("happy" if combo > 4 else "sit", 0.15)
		c.rotation.y = lerp_angle(c.rotation.y, 0, 1 - exp(-dt * 10))
	c.position.x = x
	var h := clampf(n_drop / 90.0, 0, 1)
	t -= dt
	if t <= 0:
		t = lerpf(1.0, 0.42, h)
		n_drop += 1
		var bad := n_drop > 5 and randf() < 0.16 + h * 0.16
		var g: Array = (BAD if bad else GOOD).pick_random()
		var star := not bad and randf() < 0.06
		var n := Data.prop("ic_star" if star else g[0], (0.9 if star else g[1]) * 1.4)
		n.position = Vector3(clampf(x + randf_range(-2.6, 2.6), -half.x + 0.6, half.x - 0.6), half.y + 0.7, 0.3)
		add_child(n)
		items.append({"n": n, "bad": bad, "v": lerpf(2.4, 4.6, h) * randf_range(0.85, 1.15), "star": star, "r": randf_range(-2, 2)})
	for i in range(items.size() - 1, -1, -1):
		var q: Dictionary = items[i]
		q.n.position.y -= q.v * dt
		q.n.rotation += Vector3(0, q.r, q.r * 0.5) * dt
		var d := Vector2(q.n.position.x - x, q.n.position.y - (fl + 1.0))
		if absf(d.x) < 0.8 and absf(d.y) < 0.6:
			q.n.queue_free()
			items.remove_at(i)
			if q.bad:
				c.meow("angry")
				c.mood = "angry"
				fx.burst(q.n.position, ["ball:grey", "ball:black"], 12, 2.4, 2, 0.25)
				lose_life()
			else:
				hit_combo()
				add((50 if q.star else 10) + mini(combo, 20), q.n.position)
				Sfx.play("combo" if q.star else "crunch", 1 + minf(combo, 15) * 0.02, -3)
				Sfx.buzz(15, 0.3)
				c.mood = "happy"
				c.mouth = 1.0
				get_tree().create_timer(0.15).timeout.connect(func(): if is_instance_valid(c): c.mouth = 0.0)
				c.squash = 0.88
		elif q.n.position.y < fl + 0.1:
			fx.burst(Vector3(q.n.position.x, fl + 0.1, 0.3), ["ball:pink", "ball:white"] if not q.bad else ["ball:grey"], 6, 1.4, 5, 0.16, 0.5)
			q.n.queue_free()
			items.remove_at(i)
			if not q.bad:
				Sfx.play("soft", 0.8)
				c.mood = "sad"
				lose_life(0.4)
func bot(_dt: float) -> void:
	hold = true
	var low := 1e9
	for q in items:
		if not q.bad and q.n.position.y < low and q.n.position.y > fl + 0.6:
			low = q.n.position.y
			want = q.n.position.x
	for q in items:
		if q.bad and q.n.position.y < fl + 2.6 and absf(q.n.position.x - want) < 0.95: want += 1.3 * signf(x - q.n.position.x + 0.01)
