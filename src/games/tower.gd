extends Game
## Bounce up a tower to the stars. Tilt or drag to steer; skip steps for a combo.
var c: Cat3D
var p := Vector2(0, 0)
var v := Vector2.ZERO
var plats := []                 # {n, x, y, w, k, i}
var top_y := 0.0
var last_i := 0
var cam_y := 0.0
var hold := false
var fx_x := 0.0
var sky: MeshInstance3D
var stars := []
var idx := 0
func build() -> void:
	gid = "tower"
	tune = "tower"
	how = "Tilt or drag to steer. Skip steps for a combo!"
	how_icon = "ic_tilt"
	per_coin = 60
	show_lives = false
	field()
	sky = sky_quad(half.x * 2 + 6, half.y * 2 + 6, -5, 0)
	space(sky.material_override)
	for s in [-1, 1]:
		for i in 14:
			var b := Data.solid("box", "purple" if i % 2 else "lilac", Vector3(0.5, 1.0, 0.7))
			b.position = Vector3(s * (half.x - 0.05), i - 6.0, -0.4)
			b.set_meta("wall", i)
			add_child(b)
			stars.append(b)
	add_plat(0, -3.6, half.x * 2, 0)
	top_y = -3.6
	while top_y < 9: next_plat()
	c = my_cat(0.82)
	p = Vector2(0, -3.4)
	c.position = Vector3(p.x, p.y, 0.2)
func add_plat(x: float, y: float, w: float, k: int) -> void:
	var n := Node3D.new()
	var b := Data.solid("box", ["pink", "sky", "mint", "yellow"][k], Vector3(w, 0.26, 0.9))
	n.add_child(b)
	var t := Data.solid("box", "white", Vector3(w + 0.06, 0.09, 0.96))
	t.position.y = 0.13
	n.add_child(t)
	if idx % 10 == 0 and idx:
		var s := fx.word(Vector3.ZERO, str(idx), Color.WHITE, 90, 9e9, 0)
		fx.list.pop_back()
		s.reparent(n)
		s.position = Vector3(0, -0.02, 0.6)
	n.position = Vector3(x, y, 0)
	add_child(n)
	plats.append({"n": n, "x": x, "y": y, "w": w, "k": k, "i": idx, "t": randf() * TAU})
	idx += 1
func next_plat() -> void:
	var h := clampf(idx / 120.0, 0, 1)
	top_y += randf_range(1.15, 1.5 + h * 0.35)
	var w := randf_range(1.5, 2.2) - h * 0.75
	var k := 0
	var r := randf()
	if idx > 8 and r < 0.16 + h * 0.18: k = 1            # slides
	elif idx > 5 and r > 0.90: k = 3                     # spring
	elif idx > 15 and r > 0.90 - 0.12 * h - 0.05: k = 2  # crumbles
	add_plat(randf_range(-half.x + 1.2, half.x - 1.2), top_y, w, k)
	if randf() < 0.35:
		var s := Data.prop("ic_star", 0.5)
		s.position = Vector3(randf_range(-half.x + 0.8, half.x - 0.8), top_y + 0.75, 0.2)
		s.set_meta("star", 1)
		add_child(s)
		stars.append(s)
func begin() -> void: bounce(9.2)
func bounce(s: float) -> void:
	v.y = s
	c.squash = 0.72
	Sfx.play("jump", 1.0 + minf(combo, 12) * 0.03, -4)
	Sfx.buzz(12, 0.3)
func down(_i: int, q: Vector2) -> void:
	hold = true
	fx_x = at(q).x
func move(_i: int, q: Vector2, _r: Vector2) -> void: fx_x = at(q).x
func up(_i: int, _q: Vector2) -> void: hold = false
func play(dt: float) -> void:
	var ax := Phone.tilt.x * 7.5
	if hold: ax = clampf((fx_x - p.x) * 6.0, -7, 7)
	v.x = lerpf(v.x, ax, 1 - exp(-dt * 9))
	var oy := p.y
	v.y -= 14.5 * dt
	p += v * dt
	if p.x > half.x - 0.5 or p.x < -half.x + 0.5:
		p.x = clampf(p.x, -half.x + 0.5, half.x - 0.5)
		v.x = -v.x * 0.5
	for q in plats:
		if q.k == 1:
			q.x = clampf(q.x + cos(time * 1.3 + q.t) * dt * 1.4, -half.x + 1, half.x - 1)
			q.n.position.x = q.x
		if v.y < 0 and oy >= q.y + 0.15 and p.y <= q.y + 0.18 and absf(p.x - q.x) < q.w / 2 + 0.28 and not q.has("gone"):
			p.y = q.y + 0.18
			var jumpd: int = q.i - last_i
			if jumpd > 0:
				if jumpd >= 2: hit_combo()
				else: no_combo()
				add(jumpd * 10 + combo * 5 * (1 if jumpd >= 2 else 0))
			last_i = maxi(last_i, q.i)
			bounce(14.6 if q.k == 3 else 9.2 + minf(combo, 6) * 0.35)
			if q.k == 3: Sfx.play("whoosh")
			fx.burst(Vector3(p.x, p.y, 0.4), ["ball:white"] if q.k != 3 else ["ic_star"], 5, 1.0, 3, 0.12, 0.5)
			if q.k == 2:
				q.gone = true
				Sfx.play("crack", 1, -4)
				var tw := create_tween()
				tw.tween_property(q.n, "position:y", q.y - 9, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			break
	for i in range(stars.size() - 1, -1, -1):
		var s: Node3D = stars[i]
		if s.has_meta("star"):
			s.rotation.y = time * 2.5
			if Vector2(s.position.x, s.position.y).distance_to(p + Vector2(0, 0.5)) < 0.75:
				add(25, s.position)
				Sfx.play("coin", 1.2, -6)
				s.queue_free()
				stars.remove_at(i)
	cam_y = maxf(cam_y, p.y - 0.3)
	while top_y < cam_y + 9: next_plat()
	while plats[0].y < cam_y - half.y - 2: plats.pop_front().n.queue_free()
	if p.y < cam_y - half.y - 0.6:
		Sfx.play("lose")
		c.meow("sad")
		over("Whoops!")
	c.position = Vector3(p.x, p.y, 0.2)
	c.jump_pose(clampf(2.5 - v.y * 0.24, 0, 5))
	c.rotation.y = lerp_angle(c.rotation.y, clampf(v.x * 0.35, -1.2, 1.2), 1 - exp(-dt * 8))
func idle(_dt: float) -> void:
	field(cam_y)
	sky.position.y = cam_y
	(sky.material_override as ShaderMaterial).set_shader_parameter("horizon", 0.2 - cam_y * 0.02)
	for s in stars:
		if s.has_meta("wall"): s.position.y = fposmod(s.get_meta("wall") - cam_y, 14.0) + cam_y - 7.0
func bot(_dt: float) -> void:
	hold = true
	var b := {}
	for q in plats:
		if q.has("gone"): continue
		var lim := p.y + (v.y * v.y / 29.0 if v.y > 0 else 0.0) - 0.25
		if q.y < lim and (b.is_empty() or q.y > b.y): b = q
	if b: fx_x = b.x
