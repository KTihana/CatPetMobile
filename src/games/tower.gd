extends Game
## Icy Tower. Run up speed, leap, bounce off the walls, and skip floors for a combo.
## All the rules live in Sim, which knows nothing about pictures, so tests can check the numbers.

class Sim extends RefCounted:
	const GAP := 1.3              # from one floor to the next
	const GRAV := 24.0
	const VMAX := 9.0             # top running speed
	const RUN := 13.0             # speeding up on ice
	const TURN := 34.0            # turning round digs the claws in
	const SLIDE := 3.2            # ice hardly slows you down
	const AIR := 9.0
	const MARGIN := 0.34          # a jump peaks this far above the floor it can reach
	const COMBO_TIME := 3.0
	const WORDS := [[4, "Good!"], [7, "Great!"], [12, "Super!"], [18, "Wow!"], [26, "Amazing!"], [36, "Cat-tastic!"]]
	var wall := 2.3               # the cat's middle turns round here
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var ground := true
	var floor_i := 0              # the last floor stood on
	var best := 0
	var combo := 0                # floors in this combo
	var hops := 0
	var timer := 0.0
	var bonus := 0
	var plats := {}               # floor -> Vector2(middle, width)
	var made := 0
	var events := []              # [name, value]
	var rng := RandomNumberGenerator.new()
	var coyote := 0.0
	var plain := false            # tests: every floor as wide as the tower
	var leap := 1.0               # floors this jump can reach
	static func reach(vx: float) -> float: return 1.0 + 4.0 * pow(clampf(absf(vx) / VMAX, 0, 1), 1.15)
	static func jump_speed(vx: float) -> float: return sqrt(2.0 * GRAV * (reach(vx) * GAP + MARGIN))
	static func word_for(floors: int) -> String:
		var w := ""
		for q in WORDS: if floors >= q[0]: w = q[1]
		return w
	func score() -> int: return best * 10 + bonus
	func plat(i: int) -> Vector2:
		while made <= i:
			var hard := clampf(made / 220.0, 0, 1)
			var full := (wall + 0.35) * 2.0
			if plain or made % 50 == 0: plats[made] = Vector2(0, full)
			else:
				var w := rng.randf_range(2.1, 3.0) - hard * 0.8
				plats[made] = Vector2(rng.randf_range(-1, 1) * (full - w) / 2.0, w)
			made += 1
		return plats[i]
	func over_floor(i: int, x: float) -> bool:
		var q := plat(i)
		return absf(x - q.x) <= q.y / 2.0 + 0.16
	func end_combo(why: String) -> void:
		if combo > 0:
			bonus += combo * combo
			events.append(["combo_end", combo, why])
		combo = 0
		hops = 0
		timer = 0.0
	func land(i: int) -> void:
		var d := i - floor_i
		if d >= 2:
			combo += d
			hops += 1
			timer = COMBO_TIME
			events.append(["combo", combo, d])
		elif d == 1: end_combo("step")
		elif d < 0: end_combo("fall")
		floor_i = i
		best = maxi(best, i)
		ground = true
		p.y = i * GAP
		v.y = 0
		events.append(["land", i, d])
	func step(dt: float, dir: float, jump: bool) -> void:
		if timer > 0:
			timer -= dt
			if timer <= 0: end_combo("time")
		if dir != 0:
			var a := (TURN if v.x * dir < 0 else RUN) if ground else AIR
			v.x = clampf(v.x + dir * a * dt, -VMAX, VMAX)
		elif ground: v.x = move_toward(v.x, 0, SLIDE * dt)
		if ground: coyote = 0.07
		else: coyote -= dt
		if jump and coyote > 0:
			leap = reach(v.x)
			v.y = jump_speed(v.x)
			ground = false
			coyote = 0
			events.append(["jump", leap])
		if not ground: v.y -= GRAV * dt
		var oy := p.y
		p += v * dt
		if absf(p.x) > wall:
			var s := signf(p.x)
			p.x = s * wall - (p.x - s * wall)
			if not ground:
				v.x = -s * absf(v.x)          # all of it comes back
				if absf(v.x) > 2.0: events.append(["wall", s])
			else:
				p.x = s * wall
				v.x = -s * absf(v.x) * 0.45
		if ground:
			if not over_floor(floor_i, p.x): ground = false
		elif v.y <= 0:
			var i := int(floor(oy / GAP + 0.0001))
			if i >= 0 and p.y <= i * GAP and over_floor(i, p.x): land(i)

const THEMES := ["tw_stone", "tw_wood", "tw_ice", "tw_candy", "tw_star"]
const WALLS := ["tw_wall0", "tw_wall0", "tw_wall1", "tw_wall1", "tw_wall2"]
const BASE := -3.6                 # where floor 0 is drawn
var sim := Sim.new()
var c: Cat3D
var pivot: Node3D
var nodes := {}
var walls := []
var clouds := []
var cam_y := 0.0
var climb := 0.0
var level := 0
var clock := 0.0
var sky: MeshInstance3D
var bar: ProgressBar
var bar_l: Label
var nums := []                   # floor numbers; they show once clear of the score
var flip := 0.0
var flip_t := -1.0
var flip_len := 1.0
var flip_dir := 1.0
var keys := Vector2.ZERO
var key_jump := false
var pads := []
var dir := 0.0
var jump_now := false
var said := ""
var wall_t := 0.0
func build() -> void:
	gid = "tower"
	tune = "tower"
	how = "Run with the arrows, leap with the paw. More speed, higher leaps! Skip floors to keep a combo going."
	per_coin = 60
	show_lives = false
	sim.rng.randomize()
	field()
	sim.wall = half.x - 0.62
	sky = sky_quad(half.x * 2 + 9, half.y * 2 + 9, -6, 0)
	space(sky.material_override)
	for i in 5:
		var q := Data.prop("lo_cloud%d" % (1 + i % 2), randf_range(0.9, 1.5))
		q.position = Vector3(randf_range(-2.4, 2.4), 0, -4.4 + i * 0.2)
		q.set_meta("y", i * 3.6)
		add_child(q)
		clouds.append(q)
	for s in [-1, 1]:
		for i in int(ceil(half.y)) + 3:
			var h := Node3D.new()
			add_child(h)
			walls.append([h, i, s, ""])
	warm(THEMES + WALLS)
	pivot = Node3D.new()
	add_child(pivot)
	c = my_cat(0.82)
	c.reparent(pivot)
	c.position = Vector3(0, -0.45, 0)
	c.free_phase = false
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = Sim.COMBO_TIME
	bar.custom_minimum_size = Vector2(430, 40)
	var sb := StyleBoxFlat.new()
	sb.bg_color = UI.GOLD
	sb.set_corner_radius_all(20)
	sb.set_border_width_all(6)
	sb.border_color = UI.INK
	bar.add_theme_stylebox_override("fill", sb)
	var sc := sb.duplicate()
	sc.bg_color = Color(UI.INK, 0.6)
	bar.add_theme_stylebox_override("background", sc)
	bar_l = UI.label("", 60, UI.GOLD, 20)
	var col := UI.column([bar_l, bar], 2)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.offset_top = 160 + UI.safe().y
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(col)
	bar.modulate.a = 0
	for i in 3:
		var im := UI.image(["ic_left", "ic_right", "ic_paw"][i], 120)
		var pc := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color([UI.SKY, UI.SKY, UI.PINK][i], 0.72)
		st.set_corner_radius_all(100)
		st.set_border_width_all(8)
		st.border_color = UI.INK
		st.set_content_margin_all(34)
		pc.add_theme_stylebox_override("panel", st)
		pc.add_child(im)
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(pc)
		pc.position = Vector2([40, 270, size().x - 235][i], size().y - 260 - UI.safe().w)
		pads.append(pc)
	place()
func place() -> void:
	nums = nums.filter(func(l): return is_instance_valid(l))
	for l in nums:
		if l.is_inside_tree(): l.visible = cam.unproject_position(l.global_position).y > size().y * 0.17
	pivot.position = Vector3(sim.p.x, BASE + sim.p.y + 0.45, 0.62)
func theme(i: int) -> int: return mini(i / 25, 4) if i >= 0 else 0
func show_floor(i: int) -> void:
	var q := sim.plat(i)
	var n := Node3D.new()
	var b := Data.prop(THEMES[theme(i)])
	b.scale = Vector3(q.y / 2.4, 1, 1)
	n.add_child(b)
	if i % 10 == 0 and i:
		var s := fx.word(Vector3.ZERO, str(i), Color.WHITE, 110, 9e9, 0)
		fx.list.pop_back()
		s.reparent(n)
		s.position = Vector3(0, -0.13, 0.6)
		nums.append(s)
	n.position = Vector3(q.x, BASE + i * Sim.GAP, 0)
	add_child(n)
	nodes[i] = n
func begin() -> void: read_fingers()
## Left third of the screen: arrows. The rest: leap (hold to keep hopping).
func read_fingers() -> void:
	dir = 0.0
	jump_now = key_jump
	if keys.x + keys.y != 0: dir = keys.x + keys.y
	for q in fingers.values():
		var u: float = q.x / size().x
		if u < 0.24: dir = -1.0
		elif u < 0.50: dir = 1.0
		else: jump_now = true
func _unhandled_key_input(e: InputEvent) -> void:
	if e.echo: return
	match e.keycode:
		KEY_LEFT, KEY_A: keys.x = -1.0 if e.pressed else 0.0
		KEY_RIGHT, KEY_D: keys.y = 1.0 if e.pressed else 0.0
		KEY_SPACE, KEY_UP, KEY_W: key_jump = e.pressed
func play(dt: float) -> void:
	if not auto: read_fingers()
	for i in 3: pads[i].modulate.a = 1.0 if (i == 0 and dir < 0) or (i == 1 and dir > 0) or (i == 2 and jump_now) else 0.62
	var n := maxi(1, int(ceil(dt / 0.009)))
	for i in n: sim.step(dt / n, dir, jump_now)
	for e in sim.events: happened(e)
	sim.events.clear()
	score = sim.score()
	combo = sim.combo
	best_combo = maxi(best_combo, combo)
	bar.value = sim.timer
	bar.modulate.a = move_toward(bar.modulate.a, 1.0 if sim.timer > 0 else 0.0, dt * 6)
	bar_l.text = "%d floors!" % sim.combo if sim.combo else ""
	# the tower only starts to rise once you are on your way, then quicker every half minute
	if sim.best >= 4:
		clock += dt
		if int(clock / 30.0) > level:
			level = int(clock / 30.0)
			fx.word(Vector3(0, cam_y + 1.5, 1), "Hurry up!", UI.ROSE, 150, 1.5, 0.6)
			Sfx.play("bell")
			shake = 0.6
		climb = 0.55 + 0.38 * level + clock * 0.004
		cam_y += climb * dt
	var y := BASE + sim.p.y
	cam_y = maxf(cam_y, lerpf(cam_y, y - 0.4, 1 - exp(-dt * 7)))
	if y < cam_y - half.y - 0.7:
		sim.end_combo("fall")
		score = sim.score()
		Sfx.play("lose")
		c.meow("sad")
		c.mood = "shocked_comic"
		over("Whoops!")
	pose(dt)
func happened(e: Array) -> void:
	var at_ := pivot.position
	match e[0]:
		"jump":
			Sfx.play("jump", 0.95 + e[1] * 0.07, -4)
			Sfx.buzz(12, 0.3)
			c.squash = 1.18
			if e[1] >= 2.0:                      # two floors or more: a flip
				flip_t = 0.0
				flip_len = 2.0 * Sim.jump_speed(sim.v.x) / Sim.GRAV * 0.62
				flip_dir = -signf(sim.v.x)
				Sfx.play("whoosh", 1.2, -6)
		"land":
			c.squash = 0.76
			Sfx.play("land", 1, -8)
			fx.burst(at_ + Vector3(0, -0.42, 0.3), ["puff"], 5 if e[2] < 2 else 10, 1.2, 3, 0.11, 0.5)
			if e[2] >= 2: shake = maxf(shake, 0.12 * e[2])
			if e[1] > 0 and e[1] % 50 == 0 and e[1] == sim.best and e[2] > 0: fx.word(at_ + Vector3.UP, "Floor %d!" % e[1], UI.MINT, 140, 1.4)
		"wall":
			wall_t = 0.22
			Sfx.play("land", 1.4, -5)
			Sfx.buzz(18, 0.4)
			fx.burst(Vector3(e[1] * (half.x - 0.4), at_.y, 0.4), ["puff", "ic_star"], 5, 1.4, 3, 0.12, 0.45)
		"combo":
			var w := Sim.word_for(e[1])
			if w != said and w != "":
				fx.word(Vector3(0, cam_y + 1.7, 1), w, UI.GOLD, 190, 1.2, 0.7)
				Sfx.play("combo", 0.9 + Sim.WORDS.size() * 0.02)
				fx.burst(at_, ["ic_star"], 14, 3.0, 3, 0.24)
			else: Sfx.play("coin", 1.0 + minf(e[1], 24) * 0.02, -6)
			said = w
		"combo_end":
			said = ""
			if e[1] >= 4: fx.word(at_ + Vector3(0, 0.9, 0.5), "+%d" % (e[1] * e[1]), UI.MINT, 120, 1.1)
func pose(dt: float) -> void:
	place()
	wall_t -= dt
	var sp := absf(sim.v.x)
	if sp > 0.35: c.rotation.y = lerp_angle(c.rotation.y, signf(sim.v.x) * 1.35, 1 - exp(-dt * 16))
	elif sim.ground: c.rotation.y = lerp_angle(c.rotation.y, 0.0, 1 - exp(-dt * 5))
	if flip_t >= 0:
		flip_t += dt
		var k := flip_t / flip_len
		if k >= 1 or sim.ground:
			flip_t = -1.0
			pivot.rotation.z = 0
		else: pivot.rotation.z = flip_dir * TAU * smoothstep(0, 1, k) * (2.0 if sim.leap > 4.2 else 1.0)
	if sim.ground:
		pivot.rotation.z = 0
		if sp > 0.6:
			c.play("run" if sp > 3 else "walk", 0.08)
			c.step(sp * dt * 0.9)
			if sp > 6 and randf() < dt * 22: fx.burst(pivot.position + Vector3(-signf(sim.v.x) * 0.3, -0.42, 0.2), ["puff"], 1, 0.7, 1, 0.10, 0.4)
		else: c.play("stand", 0.15)
	else: c.jump_pose(clampf(2.5 - sim.v.y * 0.2, 0, 5))
	if state == 1: c.mood = "ecstatic" if sim.combo >= 7 else "focused_hunt" if sim.timer > 0 or not sim.ground else "neutral"
func idle(_dt: float) -> void:
	field(cam_y)
	sky.position.y = cam_y
	(sky.material_override as ShaderMaterial).set_shader_parameter("horizon", 0.2 - cam_y * 0.02)
	var lo := maxi(0, int(floor((cam_y - half.y - 1.0 - BASE) / Sim.GAP)))
	var hi := int(ceil((cam_y + half.y + 1.0 - BASE) / Sim.GAP))
	for i in range(lo, hi + 1): if not nodes.has(i): show_floor(i)
	for i in nodes.keys():
		if i < lo or i > hi:
			nodes[i].queue_free()
			nodes.erase(i)
	var n := walls.size() / 2
	for w in walls:
		var k := posmod(w[1] - int(floor(cam_y / 2.0)), n) + int(floor(cam_y / 2.0)) - n / 2
		w[0].position = Vector3(w[2] * (half.x - 0.02), k * 2.0, 0)
		var id: String = WALLS[theme(int((k * 2.0 - BASE) / Sim.GAP))]
		if w[3] != id:
			w[3] = id
			for q in w[0].get_children(): q.queue_free()
			w[0].add_child(Data.prop(id))
	for q in clouds:
		q.position.y = fposmod(q.get_meta("y") - cam_y * 0.6, 18.0) - 9.0 + cam_y
		q.position.x += _dt * 0.06
		if q.position.x > 4.6: q.position.x = -4.6
## Runs up speed, then leaps when the arc ends on a floor above.
func bot(_dt: float) -> void:
	jump_now = false
	if not sim.ground:
		# steer to the highest floor the fall can still reach
		var b := -1
		for i in range(sim.floor_i, sim.floor_i + 7):
			var y := i * Sim.GAP
			var peak := sim.p.y + (sim.v.y * sim.v.y / (2 * Sim.GRAV) if sim.v.y > 0 else 0.0)
			if peak < y + 0.05: break
			var t := (sim.v.y + sqrt(maxf(0, sim.v.y * sim.v.y - 2 * Sim.GRAV * (y - sim.p.y)))) / Sim.GRAV
			var x := fold(sim.p.x + sim.v.x * t)
			var q := sim.plat(i)
			if absf(x - q.x) < q.y / 2 + 2.2 * t: b = i
		if b < 0: b = sim.floor_i
		var qq := sim.plat(b)
		var tt := (sim.v.y + sqrt(maxf(0, sim.v.y * sim.v.y - 2 * Sim.GRAV * (b * Sim.GAP - sim.p.y)))) / Sim.GRAV
		var xx := fold(sim.p.x + sim.v.x * tt)
		var flipd: bool = absf(sim.p.x + sim.v.x * tt) > sim.wall
		dir = 0.0 if absf(xx - qq.x) < qq.y * 0.3 else signf(qq.x - xx) * (-1.0 if flipd else 1.0)
		return
	var me := sim.plat(sim.floor_i)
	if dir == 0: dir = 1.0
	var edge := sim.p.x * dir > me.x * dir + me.y / 2 - 0.35 or sim.p.x * dir > sim.wall - 0.3
	if absf(sim.v.x) > 6.2: jump_now = true
	elif edge:
		if absf(sim.v.x) > 1.5 and sim.v.x * dir > 0 and fits(): jump_now = true
		else: dir = -dir
	elif absf(sim.v.x) < 1.2 and randf() < 0.03 and fits(): jump_now = true
func fold(x: float) -> float:
	for i in 4:
		if x > sim.wall: x = 2 * sim.wall - x
		elif x < -sim.wall: x = -2 * sim.wall - x
	return x
func fits() -> bool:
	var q := sim.plat(sim.floor_i + 1)
	return absf(fold(sim.p.x + sim.v.x * 0.55) - q.x) < q.y / 2 + 0.6
