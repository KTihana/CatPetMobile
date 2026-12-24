extends Game
## Your finger is the laser dot. Tease the cat close, then flick away before it pounces.
var c: Cat3D
var dot: Node3D
var dp := Vector3(1, 0, 1)
var target := Vector3(1, 0, 1)
var left := 60.0
var wind := 0.0
var air := 0.0
var from := Vector3.ZERO
var to := Vector3.ZERO
var near_t := 0.0
var clock: Label
var bored := 0.0
var bt := 0.0
func build() -> void:
	gid = "laser"
	tune = "laser"
	how = "Drag the red dot. Let the cat get close, then flick away!"
	per_coin = 26
	show_lives = false
	var f := Data.quad(16, 20, Data.surface("floor_wood"))
	f.rotation.x = -PI / 2
	add_child(f)
	var r := Data.prop("rug_round", 1.5)
	r.position = Vector3(0, 0, 0.4)
	add_child(r)
	for p in [["pl_monstera", -2.5, -3.4], ["cattree", 2.4, -3.6], ["pl_cactus", 2.5, 3.0], ["plush_bear", -2.6, 2.6]]:
		var n := Data.prop(p[0], 1.6)
		n.position = Vector3(p[1], 0, p[2])
		add_child(n)
	var a := size().x / size().y
	aim(Vector3(0, 11.6 * maxf(1, 0.5625 / a), 7.0 * maxf(1, 0.5625 / a)), Vector3(0, 0, 0.3), 42)
	c = my_cat(0.95)
	c.free_phase = false
	dot = Node3D.new()
	var g := Data.solid("cyl", "coral", Vector3(0.52, 0.01, 0.52))
	g.material_override = _glow(Color(1, 0.3, 0.3, 0.45))
	g.position.y = 0.03
	dot.add_child(g)
	var k := Data.solid("cyl", "red", Vector3(0.24, 0.02, 0.24))
	k.material_override = _glow(Color(1, 0.1, 0.15, 1))
	k.position.y = 0.05
	dot.add_child(k)
	add_child(dot)
	clock = UI.label("60", 64, Color.WHITE, 18)
	clock.position = Vector2(40, 40 + UI.safe().y)
	ui.add_child(clock)
func _glow(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if col.a < 1 else BaseMaterial3D.TRANSPARENCY_DISABLED
	return m
func lim(p: Vector3) -> Vector3: return Vector3(clampf(p.x, -1.9, 1.9), 0, clampf(p.z, -3.0, 3.4))
func down(_i: int, p: Vector2) -> void: target = lim(on_plane(p))
func move(_i: int, p: Vector2, _r: Vector2) -> void: target = lim(on_plane(p))
func play(dt: float) -> void:
	left -= dt
	clock.text = str(int(ceil(left)))
	var o := dp
	dp = dp.lerp(target, 1 - exp(-dt * 24))
	dot.position = dp
	var v := (dp - o).length() / dt
	var d := dp - c.position
	d.y = 0
	var l := d.length()
	c.look_at_point = dp + Vector3(0, 0.1, 0)
	if air > 0:                                      # in the pounce
		air -= dt / 0.42
		var k := 1 - clampf(air, 0, 1)
		c.position = from.lerp(to, k)
		c.hop = sin(k * PI) * 0.9
		c.jump_pose(k * 5)
		if air <= 0:
			c.hop = 0
			c.squash = 0.75
			Sfx.play("land")
			if Vector2(dp.x - c.position.x, dp.z - c.position.z).length() < 0.72:
				Sfx.play("hit")
				Sfx.buzz(120, 0.9)
				c.meow("happy")
				c.mood = "happy"
				fx.word(c.head_pos() + Vector3.UP * 0.6, "Caught!", UI.ROSE)
				no_combo()
				c.play("knead")
				wind = -1.3
				target = lim(-dp)
			else:
				hit_combo()
				add(10 + 4 * mini(combo, 15), c.head_pos() + Vector3.UP * 0.6)
				Sfx.play("coin", 1 + minf(combo, 14) * 0.04, -4)
				Sfx.buzz(25)
				c.play("sit")
				c.mood = "wide"
				wind = -0.25
		return
	if wind < 0:
		wind += dt
		return
	c.rotation.y = lerp_angle(c.rotation.y, atan2(d.x, d.z), 1 - exp(-dt * 11))
	if v < 0.2: bored += dt
	else: bored = 0
	if l < 1.75:
		c.play("crouch")
		c.mood = "wide"
		wind += dt * (1.0 + minf(combo, 14) * 0.06)
		near_t += dt
		if near_t > 0.25:
			near_t = 0
			add(1)
		if wind > 0.62:
			wind = 0
			air = 1
			from = c.position
			to = lim(dp)
			c.meow("chirp")
			Sfx.play("jump")
	else:
		wind = maxf(0, wind - dt)
		var sp := minf(4.2 + combo * 0.12, 6.5) * (0.4 if bored > 2.5 else 1.0)
		c.play("run" if sp > 2.5 else "walk")
		c.position += d / l * sp * dt
		c.step(sp * dt)
	if left <= 0: over("Time's up!")
func bot(dt: float) -> void:
	bt -= dt
	if air > 0.5 and air < 0.9: target = lim(c.position + (to - from).normalized().rotated(Vector3.UP, 1.9) * 3.2)
	elif bt <= 0 and air <= 0:
		bt = 0.5
		target = lim(c.position + Vector3(randf_range(-1.4, 1.4), 0, randf_range(-1.4, 1.4)))
