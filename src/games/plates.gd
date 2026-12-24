extends Game
## Plate Party: tilt to keep the tower on your cat's head as more and more lands on it.
var c: Cat3D
var pile: Node3D
var items := []
var a := 0.0                   # lean
var w := 0.0
var push := 0.0
var next_ := 3.0
var t := 0.0
var part := 0.0
var gust := 0.0
var x := 0.0
var fall: Variant = null
var finger := 0.0
var touched := false
const STUFF := ["plates", "food_cake", "teapot", "mug", "bookpile", "food_sushi", "duck", "strawberry", "bowl_blue", "globe", "toaster", "plush_bun", "snowglobe", "crown"]
func build() -> void:
	gid = "plates"
	tune = "cafe"
	how = "Tilt to balance the tower! Or drag left and right."
	how_icon = "ic_tilt"
	per_coin = 12
	show_lives = false
	field()
	var wl := Data.quad(half.x * 2 + 5, half.y * 2 + 5, Data.surface("wall_ging"))
	wl.position.z = -3
	add_child(wl)
	var f := Data.solid("box", "wood", Vector3(half.x * 2 + 4, 1.4, 4))
	f.position = Vector3(0, -half.y + 0.25, -0.5)
	add_child(f)
	c = my_cat(1.25)
	c.position = Vector3(0, -half.y + 0.95, 0)
	pile = Node3D.new()
	add_child(pile)
	put("plates")
func put(id: String) -> void:
	var b := Data.bounds(id)
	var wide := maxf(b.size.x, b.size.z)
	var k := minf(1.25 / wide, 0.95 / b.size.y)
	var n := Data.prop(id, k)
	var y := 0.0
	for q in items: y += q[1]
	n.position = Vector3(-b.get_center().x * k, y - b.position.y * k, -b.get_center().z * k)
	pile.add_child(n)
	items.append([n, b.size.y * k * 0.94])
func tall() -> float:
	var y := 0.0
	for q in items: y += q[1]
	return y
func down(_i: int, q: Vector2) -> void: move(0, q, Vector2.ZERO)
func move(_i: int, q: Vector2, _r: Vector2) -> void:
	touched = true
	finger = clampf((q.x / size().x - 0.5) * 3, -1, 1)
func up(_i: int, _q: Vector2) -> void:
	touched = false
	finger = 0
func play(dt: float) -> void:
	t += dt
	push = finger if touched or auto else Phone.tilt.x
	gust = lerpf(gust, randf_range(-1, 1) * (0.5 + minf(t / 40.0, 1.2)), dt * 1.4)
	w += (a * (2.6 + items.size() * 0.12) + push * 4.2 + gust) * dt
	w *= exp(-dt * 0.8)
	a += w * dt
	x = lerpf(x, clampf(push * 0.8, -1, 1), 1 - exp(-dt * 5))
	part += dt * items.size()
	if part >= 1:
		add(int(part))
		part -= int(part)
	next_ -= dt
	if next_ <= 0 and fall == null:
		next_ = maxf(2.4, 5.0 - t * 0.03)
		var id: String = STUFF.pick_random()
		var n := fit(id, 1.0)
		n.position = Vector3(0, half.y + 1, 0)
		add_child(n)
		fall = [n, id, 0.0]
	if fall:
		fall[2] += dt * 7
		fall[0].position.y -= fall[2] * dt
		var top := c.head_pos().y + 0.4 + tall()
		fall[0].position.x = c.position.x + sin(-a) * tall()
		if fall[0].position.y <= top + 0.4:
			fall[0].queue_free()
			put(fall[1])
			fall = null
			w += randf_range(-0.35, 0.35)
			c.squash = 0.82
			Sfx.play("clank", randf_range(0.9, 1.2), -5)
			Sfx.buzz(50)
			add(5, Vector3(c.position.x + 1.2, minf(top, half.y - 2.4), 1))
			c.meow("chirp")
	c.mood = "wide" if absf(a) > 0.25 else "happy"
	if absf(a) > 0.2 and fmod(time, 0.3) < dt: Sfx.buzz(18, absf(a))
	if absf(a) > 0.62:
		Sfx.play("glass")
		shake = 1.2
		c.play("scared")
		c.meow("sad")
		pile.visible = false
		for q in items: fx.burst(q[0].global_position, ["box:white", "ball:sky", "ic_star"], 4, 3, 6, 0.24)
		over("Crash! %d high" % items.size())
func idle(_dt: float) -> void:
	c.position.x = x
	c.rotation.z = -x * 0.08
	pile.position = c.head_pos() + Vector3(0, 0.36, 0)
	pile.rotation.z = -a
	var k := minf(1.0, (half.y * 2 - 5.4) / maxf(0.1, tall()))      # a very tall tower shrinks to fit
	pile.scale = Vector3.ONE * k
	for i in items.size(): items[i][0].rotation.z = -a * 0.25 * (i % 3 - 1)
func bot(_dt: float) -> void: finger = clampf(-a * 3.2 - w * 1.5, -1, 1)
