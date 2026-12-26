extends "res://src/life/scene.gd"
## Nine toys, nine ways to play. The cat really runs, stalks, slaps and leaps after the toy.
const TIP := {"toy_wand": "Wave the feathers", "toy_yarn": "Flick the yarn to roll it", "toy_mouse": "Drag the mouse, then let it run", "toy_laser": "Move the red dot", "toy_tunnel": "Tap an end of the tunnel", "toy_fish": "Wiggle the fish!", "toy_cyber": "Throw it hard: it bounces!", "toy_bat": "Pull the bat and let go", "toy_ball": "Flick the bell ball"}
const BALL := {"toy_yarn": [0.145, 0.30, 1.1], "toy_ball": [0.105, 0.55, 0.7], "toy_cyber": [0.105, 0.86, 0.35]}      # radius, bounce, drag
var id := ""
var toy: Node3D
var spd := Vector3.ZERO
var lure: Node3D
var rope: MeshInstance3D
var pts := PackedVector3Array()
var old := PackedVector3Array()
var trail := PackedVector3Array()
var line: MeshInstance3D
var cool := 0.0                   # pause between tricks
var steer := 0.0
var goal := Vector3.INF
var leap_t := -1.0
var sc := 1.4
var inside := false
var runs := 0.0
var hush := 0.0
var wound := false
func begin() -> void:
	step = 1
	view = [Vector3(0.0, 2.05, 6.7), Vector3(0, 0.95, 0.5), 42]
	h.make_way(Vector3(0, 0, 0.8), 1.5)
	h.tip.text = TIP[id]
	h.show_bar(UI.MINT)
	me.a.mood = "focused_hunt"
	call("_set_" + id.trim_prefix("toy_") if has_method("_set_" + id.trim_prefix("toy_")) else "_set_ball")
	if id == State.fav(me.c, "toy"):
		me.a.emote("heart")
func gain(k: float) -> void:
	if step != 1: return
	amt += k
	h.bar.value = amt
	if amt >= 1.0: win()
func win() -> void:
	step = 9
	me.a.hop = 0
	leap_t = -1
	State.care(3, 55, me.c)
	State.care(2, -6, me.c)
	State.note("played_toy", id)
	if id == State.fav(me.c, "toy"): State.bond(me.c, 3)
	if State.discover(me.c, "toy", id):
		me.say(id + "+ic_love", 3.0, true)
		Main.me.toast("%s's favourite toy!" % me.c.name, id, 2.6)
	if inside: return
	me.stop()
	me.turn_to = 0.0
	if not await wait(0.5): return
	h.finish("ic_star", h.cheer(me, true))
# ---- what the cat can do
func reach_spot(p: Vector3, d := 0.62) -> Vector3:
	var v := (me.position - p) * Vector3(1, 0, 1)
	if v.length() < 0.05: v = Vector3(0.3, 0, -0.3)
	return p * Vector3(1, 0, 1) + v.normalized() * d
func chase(p: Vector3, d := 0.62, run := true) -> void:
	if leap_t >= 0 or not me.seat.is_empty() or not me._hop.is_empty(): return
	var q := reach_spot(p, d)
	if me.moving and goal.distance_to(q) < 0.35: return
	if hush > 0.0: return
	hush = 0.22
	goal = q
	me.walk_to(q, func() -> void:
		me.look_to(p)
		if me.a.anim == "sit" and me.fits("crouch", me.rotation.y): me.a.play("crouch"), run)
	me.a.mood = "focused_hunt"
func swat() -> void:
	me.a.play("slap", 0.08, 1.5)
	me.a.phase = 0.0
	me.a.finished = false
	cool = 0.55
	Sfx.play("swipe", 1.3, -8)
	Sfx.buzz(25)
func leap(up := 0.6) -> void:
	if leap_t >= 0 or cool > 0: return
	me.stop()
	leap_t = 0.0
	steer = up
	me.a.mood = "ecstatic"
	Sfx.play("jump")
	Sfx.buzz(30)
	if randi() % 2: me.talk("chirp")
func near() -> float: return Vector2(toy.position.x - me.position.x, toy.position.z - me.position.z).length()
func tick(dt: float) -> void:
	t += dt
	cool = maxf(0, cool - dt)
	hush = maxf(0, hush - dt)
	if leap_t >= 0:
		leap_t += dt / 0.62
		me.a.jump_pose(clampf(leap_t, 0, 1) * 5.0)
		me.a.hop = sin(clampf(leap_t, 0, 1) * PI) * steer
		if leap_t >= 1.0:
			leap_t = -1.0
			me.a.hop = 0
			me.a.play("sit", 0.15)
			me.a.squash = 0.86
			Sfx.play("land", 1.2, -10)
			cool = 0.7
	if step == 9: return
	if not is_instance_valid(toy): return
	call("_" + id.trim_prefix("toy_") if not BALL.has(id) else "_balls", dt)
	if step == 1 and t > 20.0 and not inside: gain(dt * 0.05)       # a cat that cannot get at it still has its fun
	if is_instance_valid(toy) and not inside: me.a.look_at_point = lure.global_position if lure else toy.global_position
func floor_at(margin := 0.12) -> Vector3:
	var q := finger_on(Plane(Vector3.UP, 0.05))
	if absf(q.x) > 4 or q.z > 4: q = Vector3(clampf(q.x, -1.5, 1.5), 0, 1.5)
	q = Vector3(clampf(q.x, -Pet.wide - 0.15, Pet.wide + 0.15), 0, clampf(q.z, 0.30, 1.55))          # in front, where it can be seen
	for i in 12:                                 # slide off the furniture
		var g := me.gap(Vector2(q.x, q.z))
		if g > margin: break
		q += slope(q) * (margin - g + 0.03)
	return q
func slope(p: Vector3) -> Vector3:               # the way out of the furniture
	var u := Vector3.ZERO
	for k in 8:
		var v := Vector2.from_angle(TAU * k / 8.0)
		u += Vector3(v.x, 0, v.y) * me.gap(Vector2(p.x, p.z) + v * 0.1)
	return u.normalized()
# ---- balls: yarn unwinds, the bell jingles, the cyber ball will not stop bouncing
func _set_ball() -> void:
	sc = 1.4
	toy = Data.prop(id, sc)
	add_child(toy)
	toy.position = Vector3(0.5, 1.2, 1.2)
	if id == "toy_yarn": line = _line_node(Color("e24e6c"))
func _balls(dt: float) -> void:
	var B: Array = BALL[id]
	var r: float = B[0] * sc
	var was := toy.position
	if h.hold:
		var q := finger_on(Plane(Vector3.BACK, 1.15))
		q = Vector3(clampf(q.x, -1.5, 1.5), clampf(q.y, r, 2.4), 1.15)
		toy.position = toy.position.lerp(q, 1 - exp(-dt * 18))
		spd = spd.lerp((toy.position - was) / maxf(dt, 0.001), 0.35)
		if near() < 1.0 and toy.position.y < 1.0 and cool <= 0:
			me.look_to(toy.position)
			swat()
			gain(0.03)
		else: chase(toy.position, 0.75)
		return
	spd.y -= 11.0 * dt
	toy.position += spd * dt
	if toy.position.y < r:
		toy.position.y = r
		if spd.y < -0.8:
			spd.y = -spd.y * float(B[1])
			Sfx.play("bell" if id == "toy_ball" else "bubble" if id == "toy_cyber" else "soft", randf_range(0.95, 1.2), clampf(spd.y * 3.0 - 16.0, -20, -4))
			if id == "toy_cyber": h.fx.burst(toy.position, ["ic_star"], 2, 0.7, 1, 0.12, 0.5)
		else: spd.y = 0
		spd.x *= exp(-dt * float(B[2]) * 1.6)
		spd.z *= exp(-dt * float(B[2]) * 1.6)
	var g := me.gap(Vector2(toy.position.x, toy.position.z))
	if (g < r or toy.position.z > 1.6) and toy.position.y < 1.4:                        # off a chair leg, the wall or the glass
		var n := slope(toy.position) if g < r else Vector3.FORWARD
		var out := spd.dot(n)
		if out < 0: spd -= n * out * 1.6
		toy.position += n * (maxf(0.0, r - g) if g < r else toy.position.z - 1.6)
	var flat := (toy.position - was) * Vector3(1, 0, 1)
	if flat.length() > 0.0005: toy.global_rotate(Vector3.UP.cross(flat).normalized(), flat.length() / r)
	if line and toy.position.y < r + 0.05:
		if trail.is_empty() or trail[-1].distance_to(toy.position * Vector3(1, 0, 1)) > 0.07: trail.append(toy.position * Vector3(1, 0, 1) + Vector3(randf_range(-0.015, 0.015), 0.012, randf_range(-0.015, 0.015)))
		if trail.size() > 90: trail.remove_at(0)
		_draw_line(line, trail, 0.014, Vector3.UP)
	var d := near()
	if d < 0.92 and cool <= 0:
		me.look_to(toy.position)
		if toy.position.y > 0.75: leap(clampf(toy.position.y - 0.5, 0.3, 1.0))
		else:
			swat()
			if me.moving: me.stop()
			me.a.play("slap", 0.08, 1.5)
			var away := ((toy.position - me.position) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, randf_range(-0.8, 0.8))
			if toy.position.z > 1.0: away.z = -absf(away.z)
			var hit := away * randf_range(1.6, 2.8) + Vector3(0, 2.2 if id != "toy_yarn" else 0.8, 0)
			get_tree().create_timer(0.16).timeout.connect(func() -> void: if is_instance_valid(self): spd = hit)
			Sfx.play("bell" if id == "toy_ball" else "hit", 1.2, -8)
		gain(0.11)
	elif d > 0.85 and cool <= 0.2: chase(toy.position + spd * 0.12, 0.60)
	h.finger = at(toy.position)
# ---- feather wand: a bending stick, a string, feathers that lag behind
func _set_wand() -> void:
	toy = Data.prop("wand_stick", 1.5)
	add_child(toy)
	lure = Data.prop("wand_lure", 1.55)
	add_child(lure)
	line = _line_node(Color("fbeed6"))
	for i in 9:
		pts.append(Vector3(0.7, 1.9 - i * 0.09, 1.0))
		old.append(pts[i])
func _wand(dt: float) -> void:
	var q := finger_on(Plane(Vector3.BACK, 1.05)) if h.hold else Vector3(0.7 + 0.25 * sin(t * 1.3), 1.75 + 0.12 * sin(t * 2.1), 1.05)
	q = Vector3(clampf(q.x, -1.5, 1.5), clampf(q.y, 0.85, 2.7), 1.05)
	var tip := pts[0].lerp(q, 1 - exp(-dt * 16))
	var bend := (tip - pts[0]) / maxf(dt, 0.001)
	pts[0] = tip
	old[0] = tip
	for i in range(1, 9):
		var v := (pts[i] - old[i]) * 0.965
		old[i] = pts[i]
		pts[i] += v + Vector3.DOWN * 7.0 * dt * dt
	for k in 6:
		for i in range(1, 9):
			var d := pts[i] - pts[i - 1]
			var e := d * (1.0 - 0.092 / maxf(d.length(), 0.001))
			pts[i] -= e if i == 1 else e * 0.5
			if i > 1: pts[i - 1] += e * 0.5
	for i in range(1, 9): pts[i].y = maxf(pts[i].y, 0.10)
	var base := tip + Vector3(0.55 - tip.x * 0.12 + clampf(bend.x * 0.03, -0.35, 0.35), -0.95 + clampf(bend.y * 0.02, -0.2, 0.2), 0.55)
	var up := (tip - base).normalized()
	toy.position = tip - up * 0.75 * 1.5
	toy.basis = Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * 1.5)
	_draw_line(line, pts, 0.008, Vector3.BACK)
	var dn := (pts[8] - pts[6]).normalized()
	lure.position = pts[8]
	lure.basis = Basis(Quaternion(Vector3.DOWN, dn) if dn.dot(Vector3.UP) < 0.99 else Quaternion.IDENTITY).scaled(Vector3.ONE * 1.55)
	var p := pts[8]
	var d := Vector2(p.x - me.position.x, p.z - me.position.z).length()
	var quick := ((pts[8] - old[8]) / maxf(dt, 0.001)).length()
	if d > 1.05 and leap_t < 0: chase(p, 0.72, d > 1.6)
	elif cool <= 0 and leap_t < 0:
		me.look_to(p)
		if p.y > 1.05 and quick > 0.8:
			leap(clampf(p.y - 0.75, 0.25, 1.0))
			gain(0.13)
			h.fx.burst(p, ["ic_star"], 2, 0.8, 1.5, 0.14)
		elif quick > 0.25:
			if me.moving: me.stop()
			me.a.play("bat", 0.12, 1.3)
			gain(dt * 0.10)
# ---- clockwork mouse: it scurries, the cat stalks
func _set_mouse() -> void:
	sc = 1.35
	toy = Data.prop(id, sc)
	add_child(toy)
	toy.position = Vector3(0.7, 0, 1.2)
	runs = 3.0
func _mouse(dt: float) -> void:
	var was := toy.position
	if h.hold:
		toy.position = toy.position.lerp(floor_at(0.16), 1 - exp(-dt * 9))
		runs = 4.5
	elif runs > 0:
		runs -= dt
		steer += (sin(t * 3.1) + sin(t * 5.3 + 1.0)) * dt * 2.4
		var v := Vector3(sin(steer), 0, cos(steer)) * 1.35
		var n := toy.position + v * dt
		if me.gap(Vector2(n.x, n.z)) < 0.2 or absf(n.x) > Pet.wide + 0.1 or n.z > 1.5 or n.z < -0.8: steer += dt * 9.0
		else: toy.position = n
		if fmod(t, 0.16) < dt: Sfx.play("reel", 1.8, -20)
	var v2 := toy.position - was
	if v2.length() > 0.002: toy.rotation.y = lerp_angle(toy.rotation.y, atan2(-v2.z, v2.x), 1 - exp(-dt * 14))
	toy.position.y = absf(sin(t * 26)) * 0.012 if v2.length() > 0.003 else 0.0
	var d := near()
	if d > 1.35: chase(toy.position, 1.0, d > 1.9)
	elif cool <= 0 and leap_t < 0:
		me.look_to(toy.position)
		if me.moving: me.stop()
		if not wound:                                # wiggle first, then go
			wound = true
			if me.fits("crouch", me.rotation.y): me.a.play("crouch", 0.15)
			cool = 0.65
		else:
			var q: Vector3 = me.edge_near(reach_spot(toy.position, 0.62))
			runs = 0.0
			wound = false
			me.hop_to(q, func() -> void:
				me.a.play("slap", 0.1, 1.4)
				Sfx.play("hit", 1.4, -8)
				gain(0.20)
				cool = 1.1
				if randi() % 2: me.talk("chirp")
				get_tree().create_timer(0.7).timeout.connect(func() -> void: if is_instance_valid(self): runs = 3.5; steer = randf() * TAU), 0.15)
			cool = 1.0
# ---- laser: a red dot that never gets caught
func _set_laser() -> void:
	lure = Data.prop("toy_laser", 1.5)
	h.cam.add_child(lure)
	lure.position = Vector3(0.42, -0.95, -3.0)
	toy = Node3D.new()
	add_child(toy)
	for q in [[0.11, Color("ff2d46")], [0.05, Color("ffd9dc")]]:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		m.mesh = s
		m.scale = Vector3(q[0], 0.012 if q[0] > 0.1 else 0.018, q[0])
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = q[1]
		m.material_override = mat
		toy.add_child(m)
	toy.position = Vector3(0.6, 0.03, 1.1)
func _exit_tree() -> void:
	if is_instance_valid(lure) and lure.get_parent() == h.cam: lure.queue_free()
	if is_instance_valid(toy) and toy.has_meta("foot"): h.extra(toy, false)
	if is_instance_valid(me):
		me.a.hop = 0
		if me.seat.get("node") == toy: me.seat = {}
func _laser(dt: float) -> void:
	var q := floor_at(0.05) if h.hold else toy.position + Vector3(sin(t * 7), 0, cos(t * 9)) * 0.01
	var was := toy.position
	toy.position = toy.position.lerp(Vector3(q.x, 0.03, q.z), 1 - exp(-dt * 22))
	var u: Vector3 = (h.cam.global_transform.affine_inverse() * toy.position - lure.position).normalized()
	lure.basis = Basis(Quaternion(Vector3.RIGHT, u)).scaled(Vector3.ONE * 1.5)
	var fast := (toy.position - was).length() / maxf(dt, 0.001)
	var d := near()
	gain(minf(fast, 3.0) * dt * 0.035)
	if d > 0.95: chase(toy.position, 0.66)
	elif cool <= 0 and leap_t < 0:
		me.look_to(toy.position)
		if me.moving: me.stop()
		swat()
		gain(0.045)
		if randi() % 4 == 0: me.a.emote("?")
# ---- crinkle tunnel: in one end, out of the other
func _set_tunnel() -> void:
	toy = Data.prop(id, 1.36)
	toy.set_meta("foot", AABB(Vector3(-0.72, 0, -0.50), Vector3(1.44, 0.95, 1.0)))
	var best := Vector3(0, 0, 0.55)
	var bg := -9.0
	for x in [0.0, 0.2, -0.2, 0.35, -0.35]: for z in [0.2, 0.45, 0.7, 0.95]:
		var g := 9.0
		for dx in [-1.24, -0.6, 0.0, 0.6, 1.24]: for dz in [-0.3, 0.3]: g = minf(g, me.gap(Vector2(x + dx, z + dz)))
		if g > bg + 0.02:
			bg = g
			best = Vector3(x, 0, z)
	toy.position = best
	h.make_way(best, 1.7)
	var side := signf(me.position.x - best.x) if absf(me.position.x - best.x) > 0.1 else 1.0
	toy.visible = false
	me.walk_to(best + Vector3(side * 1.28, 0, 0), func() -> void:
		if absf(me.position.x - best.x) < 1.22 and absf(me.position.z - best.z) < 0.85: me.hop_to(me.edge_near(best + Vector3(side * 1.30, 0, 0)), _unfold)
		else: _unfold())
	add_child(toy)
func _unfold() -> void:
		toy.visible = true
		h.extra(toy)
		toy.scale = Vector3(0.1, 1, 1)
		Sfx.play("page", 0.8)
		create_tween().tween_property(toy, "scale", Vector3.ONE * 1.36, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		me.look_to(toy.position)
		goal = Vector3.ZERO
func release() -> void:
	if id == "toy_tunnel" and step == 1 and goal == Vector3.ZERO and not inside and is_instance_valid(toy) and toy.visible: dash()
	if id == "toy_fish": spd = Vector3.ZERO
func _tunnel(dt: float) -> void:
	if inside or goal != Vector3.ZERO: return
	cool = maxf(cool, 0.0)
	runs += dt
	if runs > 6.0: dash()                          # it cannot wait for ever
func dash() -> void:
	inside = true
	runs = 0
	var from := signf(me.position.x - toy.position.x)
	var d := me.position - toy.position
	if absf(d.z) < 0.30 and absf(d.x) < 1.6: _through(from)
	else: me.walk_to(toy.position + Vector3(from * 1.24, 0, 0), _through.bind(from))
func _through(from: float) -> void:
	me.turn_to = -PI / 2 * from
	me._pivot_then(func() -> void:
		me.seat = {"node": toy, "i": 0, "pos": toy.position}
		me.a.mood = "ecstatic"
		me.a.play("run", 0.1)
		var a0 := me.position
		var b0 := toy.position + Vector3(-from * 1.24, 0, 0)
		# somebody or something at the far end: out again on this side
		var back := me.gap(Vector2(b0.x, b0.z)) < 0.34 or me.cat_gap(b0, -PI / 2 * from, "walk") < 0.0
		me.rotation.y = -PI / 2 * from
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			var n := a0.lerp(b0, k)
			if back:
				n = a0.lerp(toy.position, 1.0 - absf(1.0 - k * 2.0))
				if k > 0.5: me.rotation.y = PI / 2 * from
			me.a.step(n.distance_to(me.position))
			me.position = n
			toy.rotation.x = sin(k * 40) * 0.02
			toy.scale = Vector3(1.36, 1.36 + sin(k * 50) * 0.025, 1.36)
			if int(k * 9) != int((k - 0.02) * 9): Sfx.play("page", randf_range(1.2, 1.6), -8), 0.0, 1.0, 0.95)
		tw.tween_callback(func() -> void:
			me.seat = {}
			inside = false
			toy.rotation.x = 0
			me.turn_to = 0.0
			me.a.play("sit")
			me.a.mood = "ecstatic"
			me.a.emote("!")
			me.talk("chirp")
			h.fx.burst(me.position + Vector3(0, 0.6, 0.2), ["ic_star"], 5, 1.4, 2, 0.16)
			gain(0.26)))
# ---- fish kicker: a hug and a flurry of back feet
func _set_fish() -> void:
	sc = 1.7
	toy = Data.prop(id, sc)
	add_child(toy)
	toy.position = me.position + Vector3(0.6, 1.6, 0.4)
	me.stop()
	var yaw := 0.0
	for y in [1.25, -1.25, 0.9, -0.9, 0.5, -0.5]:
		if me.fits("roll", y):
			yaw = y
			break
	me.turn_to = yaw
	me._pivot_then(func() -> void:
		me.a.play("flop", 0.3)
		me.a.mood = "ecstatic"
		me.a.anim_done.connect(func() -> void:
			if not over():
				me.a.play("roll", 0.1)
				goal = Vector3.ZERO, CONNECT_ONE_SHOT))
	view = [me.position + Vector3(0.3, 2.3, 4.6), me.position + Vector3(0.2, 0.45, 0), 38]
func _fish(dt: float) -> void:
	var fwd := Vector3(sin(me.rotation.y), 0, cos(me.rotation.y))
	var hug: Vector3 = me.position + fwd * 0.06 + Vector3(0, float(me.a.S.r) * 2.0 + 0.02, 0)
	var kick := clampf(steer, 0, 1)
	steer = maxf(0, steer - dt * 1.6)
	toy.position = toy.position.lerp(hug + Vector3(0, sin(t * 38) * 0.035 * kick, 0), 1 - exp(-dt * 8))
	toy.basis = (Basis(Vector3.UP, me.rotation.y - PI / 2) * Basis(Vector3.RIGHT, -PI / 2 + sin(t * 31) * 0.22 * kick)).scaled(Vector3.ONE * sc)
	if goal != Vector3.ZERO: return
	me.a.speed = 1.0 + kick * 4.5                  # the back feet drum
	if h.hold and h.finger_v.length() > 250:
		steer = minf(1.0, steer + dt * 5)
		gain(dt * 0.20)
		if fmod(t, 0.13) < dt:
			Sfx.play("soft", randf_range(1.2, 1.6), -8)
			Sfx.buzz(18, 0.3)
			h.fx.burst(toy.position, ["ball:white"], 2, 1.3, 3, 0.05, 0.5)
# ---- a little bat on elastic
func _set_bat() -> void:
	toy = Data.prop(id, 1.5)
	add_child(toy)
	line = _line_node(Color("fbeed6"))
	goal = me.edge_near(Vector3(0, 0, 0.7))
	pts = PackedVector3Array([Vector3(goal.x, 3.6, goal.z + 0.62), Vector3(goal.x, 1.15, goal.z + 0.62)])
	me.walk_to(goal, func() -> void: me.turn_to = 0.0)
func _bat(dt: float) -> void:
	var home_ := Vector3(goal.x, 1.12, goal.z + 0.66)
	if h.hold:
		var q := finger_on(Plane(Vector3.BACK, home_.z))
		q = Vector3(clampf(q.x, -1.5, 1.5), clampf(q.y, 0.35, 2.4), home_.z)
		spd = (q - pts[1]) * 9.0
	else: spd += ((home_ - pts[1]) * Vector3(16, 30, 16) - spd * 0.9) * dt
	pts[1] += spd * dt
	var up := (pts[0] - pts[1]).normalized()
	toy.basis = Basis(Quaternion(Vector3.UP, up)).scaled(Vector3(1.5 + sin(t * 13) * 0.10 * minf(1, spd.length()), 1.5, 1.5))
	toy.position = pts[1] - up * 0.29 * 1.5
	_draw_line(line, pts, 0.008, Vector3.BACK)
	var p := toy.position
	if cool <= 0 and leap_t < 0 and not me.moving and absf(p.x - me.position.x) < 0.62 and spd.length() > 0.7:
		if p.y > 0.95: leap(clampf(p.y - 0.6, 0.2, 0.7))
		else: swat()
		gain(0.12)
		if not h.hold: spd += Vector3(randf_range(-4, 4), randf_range(1, 3), 0)
		h.fx.burst(p, ["ic_star"], 2, 1.0, 1.5, 0.14)
		Sfx.play("hit", 1.3, -8)
# ---- threads
func _line_node(c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = c
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	var ink := MeshInstance3D.new()                  # its own ink line, a little wider and behind
	ink.name = "ink"
	ink.mesh = ImmediateMesh.new()
	var im := mat.duplicate()
	im.albedo_color = UI.INK
	ink.material_override = im
	m.add_child(ink)
	add_child(m)
	return m
func _draw_line(m: MeshInstance3D, P: PackedVector3Array, w: float, facing: Vector3) -> void:
	for q in [[m, w, 0.0], [m.get_node("ink"), w * 1.9, -0.004]]:
		var im: ImmediateMesh = q[0].mesh
		im.clear_surfaces()
		if P.size() < 2: continue
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in P.size():
			var d: Vector3 = P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]
			var s: Vector3 = d.cross(facing).normalized() * float(q[1])
			im.surface_add_vertex(P[i] + s + facing * q[2])
			im.surface_add_vertex(P[i] - s + facing * q[2])
		im.surface_end()
