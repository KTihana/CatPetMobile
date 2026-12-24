extends Game
## Flap past the clouds by moonlight. Tap, or shout: the cat flaps when you make a noise.
var c: Cat3D
var y := 0.0
var v := 0.0
var gates := []
var x := 0.0
var sp := 2.6
var next_x := 5.0
var loud := false
var wings: Array[Node3D] = []
var flap := 0.0
var sky: MeshInstance3D
func build() -> void:
	gid = "glide"
	tune = "glide"
	how = "Tap to flap." + (" Or shout! Meow! La la la!" if State.s.set.mic else "")
	how_icon = "ic_mic"
	per_coin = 9
	show_lives = false
	field()
	sky = sky_quad(half.x * 2 + 8, half.y * 2 + 8, -6, 0)
	var m: ShaderMaterial = sky.material_override
	m.set_shader_parameter("kind", 0)
	m.set_shader_parameter("day", 0.0)
	m.set_shader_parameter("dusk", 0.0)
	c = my_cat(0.85)
	c.wear.back = "wings_bat"
	c.dress(c.wear)
	c.rotation.y = PI / 2 - 0.25
	c.position = Vector3(-half.x * 0.42, 0, 0)
	c.shadow.visible = false
func begin() -> void:
	Phone.listen(true)
	beat()
func beat() -> void:
	v = 4.6
	flap = 1
	c.squash = 1.12
	Sfx.play("swipe", 1.3, -8)
	Sfx.buzz(15, 0.3)
func down(_i: int, _p: Vector2) -> void: beat()
func gate() -> void:
	var h := clampf(score / 40.0, 0, 1)
	var gap := lerpf(3.9, 2.75, h)
	var my := randf_range(-half.y + 2.6, half.y - 2.9) * 0.75
	var n := Node3D.new()
	for s in [-1, 1]:
		for k in 5:
			var b := Data.solid("ball", ["lilac", "white", "sky"][k % 3], Vector3(randf_range(1.15, 1.5), 1.2, 1.0))
			b.position = Vector3(randf_range(-0.12, 0.12), my + s * (gap / 2 + 0.55 + k * 0.85), randf_range(-0.2, 0.1))
			n.add_child(b)
	n.position.x = next_x
	add_child(n)
	var st := Data.prop("ic_star", 0.7)
	st.position = Vector3(0, my + randf_range(-0.4, 0.4), 0)
	n.add_child(st)
	gates.append({"n": n, "x": next_x, "y": my, "g": gap, "s": st, "done": false})
	next_x += lerpf(4.4, 3.8, h)
func play(dt: float) -> void:
	sp = 2.6 + minf(score * 0.03, 1.3)
	if Phone.listening:
		var l := Phone.level > 0.32
		if l and not loud: beat()
		elif l and v < 0.4: v = 1.6            # hold a long note to hover
		loud = l
	x += sp * dt
	v -= 11.5 * dt
	y += v * dt
	flap = maxf(0, flap - dt * 4)
	if y > half.y - 1.3:
		y = half.y - 1.3
		v = 0
	while next_x < x + half.x + 3: gate()
	var cx := c.position.x
	for i in range(gates.size() - 1, -1, -1):
		var g: Dictionary = gates[i]
		g.n.position.x = g.x - x
		var dx: float = g.n.position.x - cx
		if dx < -half.x - 1:
			g.n.queue_free()
			gates.remove_at(i)
			continue
		if absf(dx) < 0.85 and absf(y + 0.45 - g.y) > g.g / 2 - 0.36: return crash()
		if absf(dx) < 0.45 and is_instance_valid(g.s) and absf(g.s.position.y - y - 0.4) < 0.85:
			g.s.queue_free()
			add(1)
			Sfx.play("coin", 1.2, -5)
		if dx < -0.6 and not g.done:
			g.done = true
			add(1, Vector3(cx, y + 1.6, 0))
			Sfx.play("ok", 1.2, -6)
	if y < -half.y + 0.1: crash()
func crash() -> void:
	c.meow("sad")
	c.play("tumble")
	Sfx.play("hit")
	Sfx.buzz(200, 1)
	shake = 1
	fx.burst(c.position + Vector3(0, 0.5, 0.4), ["ic_star", "ball:white"], 14, 2.4, 3, 0.2)
	over("Bump!")
func idle(dt: float) -> void:
	if state == 0: y = sin(time * 2) * 0.25
	if state == 2: y = maxf(y - dt * 5, -half.y)
	c.position.y = y
	(sky.material_override as ShaderMaterial).set_shader_parameter("scroll", x * 0.05)
	c.rotation.z = clampf(v * 0.07, -0.5, 0.4) if state == 1 else 0.0
	if state != 2: c.jump_pose(2.0 + clampf(-v * 0.12, -0.8, 1.2))
	if c.gear.has("back"): c.gear.back.basis = c.gear.back.basis * Basis.from_scale(Vector3(1.7, 1.7 + 0.5 * sin(flap * PI * 2), 1.7))
func bot(_dt: float) -> void:
	var ty := 0.0
	for g in gates:
		if g.n.position.x > c.position.x - 0.9:
			ty = g.y
			break
	if y + 0.45 < ty - 0.45 and v < 0.6: beat()
