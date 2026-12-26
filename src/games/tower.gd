extends Game
## Icy Tower. Run up speed, leap, bounce off the walls, and skip floors for a combo.
## All the rules live in Sim, which knows nothing about pictures, so tests can check the numbers.
## Touch: the first thumb runs, to the left on the left half of the screen and to the right on the right half.
## Any other finger leaps, and so does a flick upwards. Thumbs works that out.
const Sketch := preload("res://src/games/sketch.gd")

class Thumbs extends RefCounted:
	const TRADE := 0.05           # both thumbs down this briefly is a change of direction, not a leap
	const FLICK := 0.055          # of the screen's width, upwards
	var wide := 1080.0
	var list := []                # fingers on the glass, oldest first
	var dir := 0.0
	var held := false             # a leaping finger rests on the glass: keep hopping
	var hop := false              # leap once, now
	func find(i: int) -> int:
		for k in list.size(): if list[k].i == i: return k
		return -1
	func press(i: int, p: Vector2) -> void:
		release(i, p, true)
		list.append({"i": i, "p": p, "low": p.y, "top": p.y, "armed": true, "still": 0.0, "t": 0.0, "told": false, "lead": list.is_empty()})
		read()
	func drag(i: int, p: Vector2) -> void:
		var k := find(i)
		if k < 0: return
		var f: Dictionary = list[k]
		if absf(p.y - f.p.y) > wide * 0.002: f.still = 0.0
		f.p = p
		f.low = maxf(f.low, p.y)
		f.top = minf(f.top, p.y)
		if f.armed and f.low - p.y > FLICK * wide:
			f.armed = false
			f.top = p.y
			hop = true
		elif not f.armed and p.y > f.top + 0.02 * wide: arm(f)
		read()
	func arm(f: Dictionary) -> void:
		f.armed = true
		f.low = f.p.y
		f.top = f.p.y
	func release(i: int, _p := Vector2.ZERO, quiet := false) -> void:
		var k := find(i)
		if k < 0: return
		var f: Dictionary = list[k]
		list.remove_at(k)
		if not quiet and not f.lead and not f.told and f.armed: hop = true          # a very quick tap
		if f.lead and list.size(): list[0].lead = true                    # the thumb that stays steers at once
		read()
	func tick(dt: float) -> void:
		for f in list:
			f.t += dt
			f.still += dt
			if not f.armed and f.still > 0.08: arm(f)
			f.low = lerpf(f.low, f.p.y, 1 - exp(-dt * 6))               # a slow drift is not a flick
			if not f.lead and f.t >= TRADE and not f.told:
				f.told = true
				hop = true
		read()
	func read() -> void:
		dir = 0.0
		held = false
		for f in list:
			if f.lead: dir = -1.0 if f.p.x < wide / 2 else 1.0
			elif f.told: held = true

class Sim extends RefCounted:
	const GAP := 1.3              # from one floor to the next
	const GRAV := 24.0
	const VMAX := 9.0             # top running speed
	const RUN := 13.0             # speeding up on ice
	const TURN := 34.0            # turning round digs the claws in
	const SLIDE := 3.2            # ice hardly slows you down
	const AIR := 9.0
	const AIR_TURN := 17.0        # against the way you fly
	const COYOTE := 0.10          # you may still leap this long after running off an edge
	const EARLY := 0.13           # a leap asked for this long before landing still counts
	const BOUNCE := 0.24          # after a wall, holding on towards it doesn't eat your speed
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
	var early := 0.0
	var off := 0.0                # seconds left of a wall bounce, and which wall
	var off_s := 0.0
	var plain := false            # tests: every floor as wide as the tower
	var leap := 1.0               # floors this jump can reach
	static func reach(vx: float) -> float: return 1.0 + 4.0 * pow(clampf(absf(vx) / VMAX, 0, 1), 1.15)
	static func jump_speed(vx: float) -> float: return sqrt(2.0 * GRAV * (reach(vx) * GAP + MARGIN))
	static func word_for(floors: int) -> String:
		var w := ""
		for q in WORDS: if floors >= q[0]: w = q[1]
		return w
	func ask_jump() -> void: early = EARLY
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
		early -= dt
		off -= dt
		if off > 0 and dir == off_s: dir = 0
		if dir != 0:
			var against := v.x * dir < 0
			var a := (TURN if against else RUN) if ground else (AIR_TURN if against else AIR)
			v.x = clampf(v.x + dir * a * dt, -VMAX, VMAX)
		elif ground: v.x = move_toward(v.x, 0, SLIDE * dt)
		if ground: coyote = COYOTE
		else: coyote -= dt
		if (jump or early > 0) and coyote > 0:
			early = 0
			leap = reach(v.x)
			v.y = sqrt(2.0 * GRAV * (leap * GAP + MARGIN + floor_i * GAP - p.y))      # just as high from thin air beside the edge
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
				off = BOUNCE
				off_s = s
				if absf(v.x) > 2.0: events.append(["wall", s])
			else:
				p.x = s * wall
				v.x = -s * absf(v.x) * 0.45 if absf(v.x) > 1.6 else 0.0      # no trembling against the wall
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
var thumbs := Thumbs.new()
var sides: Control
var glow := [0.0, 0.0]
var hint := 7.0                  # seconds the big arrows stay in view
var dir := 0.0
var jump_now := false
var said := ""
var wall_t := 0.0
func build() -> void:
	gid = "tower"
	tune = "tower"
	how = "More speed, higher leaps! Skip floors: combo!"
	per_coin = 60
	show_lives = false
	sim.rng.randomize()
	field()
	sim.wall = half.x - 0.62
	sky = sky_quad(half.x * 2 + 9, half.y * 2 + 9, -6, 0)
	space(sky.material_override)
	sun.directional_shadow_fade_start = 1.0
	for i in 5:
		var q := Data.prop("lo_cloud%d" % (1 + i % 2), randf_range(0.9, 1.5))
		q.position = Vector3(randf_range(-2.4, 2.4), 0, -4.4 + i * 0.2)
		q.set_meta("y", i * 3.6)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	thumbs.wide = size().x
	sides = Sketch.make(size(), draw_sides)
	ui.add_child(sides)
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
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # floors don't darken each other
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
func begin() -> void:
	for i in fingers: thumbs.press(i, fingers[i])      # the finger that started the game runs straight away
func down(i: int, p: Vector2) -> void: thumbs.press(i, p)
func move(i: int, p: Vector2, _rel: Vector2) -> void: thumbs.drag(i, p)
func up(i: int, p: Vector2) -> void: thumbs.release(i, p)
func read_fingers(dt: float) -> void:
	for f in thumbs.list.duplicate(): if not fingers.has(f.i): thumbs.release(f.i, f.p, true)      # lifted while paused
	thumbs.tick(dt)
	dir = keys.x + keys.y if keys.x + keys.y != 0 else thumbs.dir
	jump_now = key_jump or thumbs.held
	if thumbs.hop: sim.ask_jump()
	thumbs.hop = false
## Each half answers the thumb: a soft glow from the edge and one big arrow. Both fade once you know them.
func draw_sides(s: Control) -> void:
	if state == 2: return
	var z := s.size
	for k in 2:
		var g := -1.0 if k == 0 else 1.0
		var edge := 0.0 if k == 0 else z.x
		var a: float = glow[k]
		if a > 0.01: s.draw_polygon(PackedVector2Array([Vector2(edge, z.y * 0.42), Vector2(edge - g * z.x * 0.30, z.y * 0.62), Vector2(edge - g * z.x * 0.30, z.y), Vector2(edge, z.y)]), PackedColorArray([Color(Sketch.CREAM, 0), Color(Sketch.CREAM, 0), Color(Sketch.CREAM, 0), Color(Sketch.CREAM, 0.34 * a)]))
		a = maxf(a * 0.9, clampf(hint, 0, 1) * 0.5) if state == 1 else 0.0
		if a <= 0.01: continue
		var c := Vector2(z.x * (0.5 + g * 0.31) + g * 10.0 * glow[k], z.y * 0.93)
		var h: float = 74.0 + 8.0 * glow[k]
		s.draw_set_transform(c, 0, Vector2(g, 1) * h / 74.0)
		var p := PackedVector2Array([Vector2(-34, -78), Vector2(14, -78), Vector2(62, 0), Vector2(14, 78), Vector2(-34, 78), Vector2(14, 0)])
		s.draw_colored_polygon(p, Color(Sketch.CREAM, a))
		p.append(p[0])
		s.draw_polyline(p, Color(Sketch.INK, a), 9.0, true)
		s.draw_set_transform(Vector2.ZERO)
func _unhandled_key_input(e: InputEvent) -> void:
	if e.echo: return
	match e.keycode:
		KEY_LEFT, KEY_A: keys.x = -1.0 if e.pressed else 0.0
		KEY_RIGHT, KEY_D: keys.y = 1.0 if e.pressed else 0.0
		KEY_SPACE, KEY_UP, KEY_W:
			key_jump = e.pressed
			if e.pressed: sim.ask_jump()
func play(dt: float) -> void:
	if not auto: read_fingers(dt)
	hint -= dt
	for i in 2: glow[i] = lerpf(glow[i], 1.0 if dir * [-1, 1][i] > 0 else 0.0, 1 - exp(-dt * (30 if dir * [-1, 1][i] > 0 else 9)))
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
	sun.directional_shadow_max_distance = cam_base.origin.z + 1.4      # the cat's shadow falls on the floors, never on the far clouds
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
			var m := Data.prop(id)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w[0].add_child(m)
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

## The controls in one picture: a phone cut in two halves, one thumb running, the other leaping.
func how_picture() -> Control:
	var coat: Color = [Color("f0a35c"), Color("e9cda0"), Color("6b6675"), Color("f3ece0"), Color("5a5470"), Color("b9a2e6"), Color("566398"), Color("f29a5a")][int(State.cat().kind) % 8]
	return Sketch.make(Vector2(860, 1010), func(s: Control): draw_how(s, coat))
func draw_how(s: Control, coat: Color) -> void:
	var beat := fposmod(s.clock, 2.4)
	var ph := Rect2(60, 6, 740, 590)
	s.card(ph, Color("4a3a9a"), 56, 12)
	s.inside = ph.grow(-2)
	s.corner = 50.0
	var L := StyleBoxFlat.new()
	L.bg_color = Color("6f8ff0")
	L.corner_radius_top_left = 44
	L.corner_radius_bottom_left = 44
	s.draw_style_box(L, Rect2(72, 18, 356, 566))
	var R := StyleBoxFlat.new()
	R.bg_color = Color("f08bb4")
	R.corner_radius_top_right = 44
	R.corner_radius_bottom_right = 44
	s.draw_style_box(R, Rect2(432, 18, 356, 566))
	for i in 12: s.draw_line(Vector2(430, 26 + i * 47), Vector2(430, 50 + i * 47), Sketch.CREAM, 8.0)
	s.words("Left half", Vector2(250, 66), 46, Color.WHITE, 14)
	s.words("Right half", Vector2(610, 66), 46, Color.WHITE, 14)
	var go := 10.0 * sin(s.clock * 6.0)
	s.arrow(Vector2(318, 176), Vector2(136 - go, 176), Sketch.GOLD, 56, 9)
	s.arrow(Vector2(542, 176), Vector2(724 + go, 176), Sketch.GOLD, 56, 9)
	s.words("hold to run", Vector2(250, 272), 42, Color.WHITE, 14)
	s.words("hold to run", Vector2(610, 272), 42, Color.WHITE, 14)
	s.pic("cat_%d" % int(State.cat().kind), Rect2(345, 296, 170, 170))
	s.ripple(Vector2(210, 440), 74)
	s.paw(Vector2(210, 430), Vector2(110, 680), coat, 74, 9)
	s.ripple(Vector2(650, 440), 74)
	s.paw(Vector2(650, 430), Vector2(750, 680), coat, 74, 9)
	# two ways to leap
	s.words("Leap", Vector2(430, 660), 64, Sketch.HIT, 0)
	for k in 2:
		var r := Rect2(20 + k * 420, 706, 400, 296)
		s.inside = r
		s.corner = 34.0
		s.card(r, Color("ffe9b8") if k == 0 else Color("cdeee0"), 36, 8)
		var c := r.position
		if k == 0:
			var tap := clampf(sin(beat / 2.4 * TAU * 2.0), 0, 1)
			s.paw(c + Vector2(118, 84), c + Vector2(-50, 206), coat, 46, 7)
			if tap > 0.4: s.ripple(c + Vector2(286, 84), 52, Sketch.HIT)
			s.paw(c + Vector2(286, 84 + (1.0 - tap) * 18), c + Vector2(450, 206), coat, 46, 7)
			s.words("tap with your", c + Vector2(200, 216), 38, UI.INK, 0)
			s.words("other thumb", c + Vector2(200, 256), 38, UI.INK, 0)
		else:
			var u := smoothstep(0.0, 0.5, fposmod(s.clock, 1.2))
			s.arrow(c + Vector2(262, 180), c + Vector2(262, 30), Sketch.GOLD, 46, 8)
			s.paw(c + Vector2(146, 122 - u * 60), c + Vector2(-50, 214 - u * 40), coat, 46, 7)
			s.words("or flick up", c + Vector2(200, 238), 44, UI.INK, 0)
