extends Node3D
## Small surprises at home: a butterfly or a glowing moth, a neighbour at the window, a cat that is afraid of the storm,
## birds at the feeder. Rare, never during a scene, and only where they make sense.
const Hunter := preload("res://src/v3/hunter.gd")
var h: Screen
var now := ""                     # butterfly moth neighbour storm bird
var t := 0.0
var wait_t := 40.0                # calm seconds until the next one
var last := ""
var k: Hunter
var fly: Node3D
var wings := []
var spd := Vector3.ZERO
var goal := Vector3.ZERO
var goal_t := 0.0
var misses := 0
var part := 0                     # which part of the story
var part_t := 0.0
var glow: OmniLight3D
var guest: Cat3D
var guest_y := 0.0
var greeted := false
var hug := 0.0
var hug_seen := 0.0
var bird: Node3D
var bird_at := Vector3.ZERO
var bird_t := 25.0
static var calm_since := 0        # shared by all visits home, so leaving and coming back brings nothing extra
func begin(home: Screen) -> void:
	h = home
	var e: Dictionary = State.s.get("events", {})
	wait_t = randf_range(25, 50) if int(e.get("day", 0)) != State.today() else randf_range(240, 480)
	if calm_since > 0: wait_t = maxf(wait_t, 200.0 - maxi(0, State.now() - calm_since))
	bird_t = randf_range(6, 14)
func kind() -> String: return h.room.kind
func night() -> bool: return State.daylight() < 0.3
func stormy() -> bool: return State.weather() in [2, 5]
func comforted_today() -> bool: return int(State.s.get("events", {}).get("storm", 0)) == State.today()
## What could happen here and now.
func possible() -> Array:
	var o := []
	if kind() == "nook": return ["moth"] if night() and not stormy() else ["butterfly"] if not State.weather() in [2, 3, 5] else []
	if not stormy() and State.weather() != 3: o.append("moth" if night() else "butterfly")
	o.append("neighbour")
	if stormy() and not comforted_today(): o = ["storm"]
	return o
func start(what: String) -> void:
	stop()
	now = what
	last = what
	t = 0.0
	part = 0
	part_t = 0.0
	misses = 0
	calm_since = State.now()
	if not State.s.get("events") is Dictionary: State.s.events = {}
	State.s.events.day = State.today()
	State.touch()
	wait_t = randf_range(260, 520)
	match what:
		"butterfly", "moth": _fly_in(what)
		"neighbour": _guest()
		"storm": _afraid()
func stop() -> void:
	if k: k.drop("")
	k = null
	for n in [fly, guest]: if is_instance_valid(n): n.queue_free()
	fly = null
	guest = null
	wings.clear()
	for q in h.pets: if q.lock == "storm":                       # not always h.me: you may have turned to another cat meanwhile
		q.let_go(1.0)
		q.shiver = 0.0
	now = ""
func hands_off() -> void:
	if now in ["neighbour", "storm"]: stop()
	elif now != "" and part < 3: _part(3)
	for q in [k, bird_cat]: if q: q.drop("")
	k = null
	bird_cat = null
func tick(dt: float) -> void:
	var ok: bool = h.mode == "" and h.lights
	if k and k.p != h.me:                                        # you turned to another cat: the first one is free again
		k.drop("")
		k = null
	if bird_cat and bird_cat.p != h.me:
		bird_cat.drop("")
		bird_cat = null
	if kind() == "nook": _birds(dt, ok)
	if now == "":
		if not ok or Main.me.busy or Main.me.dialogs.get_child_count() or not Hunter.fit(h.me) or not h.me.seat.is_empty() or h.fun.toys.hunters.size() or State.asleep_hours(int(h.me.c.kind)): return
		if stormy() and not comforted_today(): wait_t = minf(wait_t, 18.0)
		wait_t -= dt
		if wait_t > 0.0: return
		var o := possible()
		if o.size() > 1: o.erase(last)
		if o.is_empty(): wait_t = 60.0
		else: start(o.pick_random())
		return
	if not ok:
		if now in ["butterfly", "moth"] and part < 3:            # it slips away while you are busy
			if k: k.drop("")
			k = null
			_part(3)
		elif now in ["neighbour", "storm"]: return stop()
	t += dt
	part_t += dt
	match now:
		"butterfly", "moth": _fly(dt)
		"neighbour": _visit(dt)
		"storm": _hug(dt)
func _part(i: int) -> void:
	part = i
	part_t = 0.0
func press(p: Vector2) -> bool:
	if is_instance_valid(guest) and p.distance_to(h.cam.unproject_position(guest.head_pos())) < 130:
		_greet()
		return true
	if is_instance_valid(fly) and p.distance_to(h.cam.unproject_position(fly.global_position)) < 80 and part < 3:
		spd += Vector3(randf_range(-1.6, 1.6), 1.4, randf_range(-0.4, 0.8))
		h.fx.burst(fly.global_position, ["ic_star"], 4, 0.9, 0.4, 0.12)
		Sfx.play("sparkle", 1.2, -8)
		goal_t = 0.0
		return true
	return false

# ------------------------------------------------------------------ butterfly and moth
func gate() -> Vector3: return Vector3(Room.WIN.get_center().x, Room.WIN.get_center().y, -Room.D / 2 + 0.12)
func _fly_in(what: String) -> void:
	fly = Node3D.new()
	add_child(fly)
	var moth := what == "moth"
	var m := "moth" if moth else "butterfly"
	var b := Data.prop(m + "_body", 1.35)
	fly.add_child(b)
	for s in [1, -1]:
		var piv := Node3D.new()
		fly.add_child(piv)
		var w := Data.prop(m + "_wing", 1.35)
		w.scale = Vector3(1.35 * s, 1.35, 1.35)
		piv.add_child(w)
		wings.append([piv, float(s)])
	Data.no_shadow(fly)
	if moth:
		var g := Sprite3D.new()                               # a soft round shine; no real light, so every phone keeps up
		var gr := Gradient.new()
		gr.colors = PackedColorArray([Color(0.85, 1.0, 1.0, 0.85), Color(0.55, 0.80, 1.0, 0.30), Color(0.5, 0.6, 1.0, 0.0)])
		gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var tx := GradientTexture2D.new()
		tx.gradient = gr
		tx.fill = GradientTexture2D.FILL_RADIAL
		tx.fill_from = Vector2(0.5, 0.5)
		tx.fill_to = Vector2(1.0, 0.5)
		tx.width = 128
		tx.height = 128
		g.texture = tx
		g.pixel_size = 1.1 / 128.0
		g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		g.name = "shine"
		fly.add_child(g)
	fly.global_position = gate()
	fly.scale = Vector3.ONE * 0.1
	fly.create_tween().tween_property(fly, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	spd = Vector3(0.3, 0.2, 0.9)
	goal = Vector3(gate().x + 0.5, 2.3, 0.2)
	goal_t = 1.8
	Sfx.play("sparkle", 1.0, -6)
	h.me.gaze(fly.global_position)
	if not State.s.events.get(what, false):
		State.s.events[what] = true
		State.remember("star", "A glowing moth came in" if moth else "A butterfly came to visit", h.me.c)
func _wander() -> Vector3:
	var c: Vector3 = h.me.position
	var low := randf() < 0.55 and part == 1                 # now and then right past the cat's nose
	var a := randf() * TAU
	var d := randf_range(0.5, 0.8) if low else randf_range(0.5, 1.5)
	return Vector3(clampf(c.x + sin(a) * d, -Pet.wide, Pet.wide), randf_range(0.85, 1.15) if low else randf_range(1.5, 2.4), clampf(c.z + cos(a) * d * 0.7 + 0.2, -0.7, 1.5))
func _fly(dt: float) -> void:
	if not is_instance_valid(fly): return stop()
	var p := fly.global_position
	if k: k.tick(dt, h.fx)
	goal_t -= dt
	var flap := 21.0 if now == "butterfly" else 27.0
	var rest := false
	match part:
		0:                                                    # in through the window; the cat looks up
			if part_t > 1.6 and k == null and Hunter.fit(h.me):
				k = Hunter.new(h.me, "fly")
				k.take()
				k.cool = 0.8
				h.me.talk("chirp")
			if part_t > 2.4: _part(1)
		1:
			if goal_t <= 0.0 or p.distance_to(goal) < 0.25:
				goal = _wander()
				goal_t = randf_range(1.0, 2.2)
			if k: _hunt(p)
			if k and not k.mine(): k = null
			if part_t > 26.0 or (misses >= 4 and part_t > 9.0):
				if k and k.at_ease(): _nose()
				elif part_t > 28.0: _part(3)
		2:                                                    # it sits down on the cat's nose
			var n := _nose_at()
			goal = n
			if h.stroking or not k or not k.mine(): _part(3)
			elif part_t < 2.2 and p.distance_to(n) > 0.05: pass
			else:
				rest = true
				fly.global_position = p.lerp(n, 1.0 - exp(-dt * 12.0))
				if not greeted:
					greeted = true
					part_t = 2.2
					h.me.a.mood = "starry_awe"
					Sfx.play("sparkle", 1.3, -4)
					Sfx.buzz(20)
					h.fx.burst(h.me.top() + Vector3(0, 0.2, 0), ["ic_star", "ic_love"], 7, 1.0, -0.1, 0.15)
					State.care(3, 12, h.me.c)
					State.pet_bond(h.me.c, 1.5)
				h.me.a.look_at_point = n + Vector3(0, 0.05, 0.6)
				if part_t > 5.6:
					h.me.a.play("sit")
					h.me.talk("happy")
					_part(3)
		3:                                                    # and out again
			if k and part_t > 0.8:
				k.drop("purr_bliss", 3.0)
				k = null
			goal = gate() + Vector3(0, 0.1, 0) if part_t > 1.4 else Vector3(gate().x + 0.4, 2.4, -0.3)
			if part_t > 1.4 and (p.distance_to(gate()) < 0.35 or part_t > 9.0):
				_part(4)
				fly.create_tween().tween_property(fly, "scale", Vector3.ONE * 0.05, 0.5)
		4:
			goal = gate() + Vector3(0, 0.3, 0)
			if part_t > 0.55: return stop()
	if not rest:
		var want := (goal - p).limit_length(1.0) * (1.5 if part < 3 else 2.0)
		spd = spd.lerp(want, 1.0 - exp(-dt * 2.6))
		var bob := Vector3(sin(t * 5.1) * 0.35, sin(t * 7.7) * 0.75 + cos(t * 3.3) * 0.3, 0)
		p += (spd + bob * (0.6 if part != 2 else 0.15)) * dt
		p.y = maxf(p.y, 0.55)
		p.z = maxf(p.z, -Room.D / 2 + 0.10)
		fly.global_position = p
		if Vector2(spd.x, spd.z).length() > 0.1: fly.rotation.y = lerp_angle(fly.rotation.y, atan2(spd.x, spd.z), 1.0 - exp(-dt * 5.0))
		fly.rotation.x = lerpf(fly.rotation.x, -0.65, 1.0 - exp(-dt * 6.0))
	else:
		fly.rotation.y = lerp_angle(fly.rotation.y, h.me.rotation.y + 0.5, 1.0 - exp(-dt * 6.0))
		fly.rotation.x = lerpf(fly.rotation.x, -1.0, 1.0 - exp(-dt * 6.0))
	var a := (0.25 + 0.95 * (0.5 + 0.5 * sin(t * flap))) if not rest else 0.75 + 0.45 * sin(t * 3.0)
	for w in wings: w[0].rotation = Vector3(0, 0, a * w[1])
	if fly.has_node("shine"): (fly.get_node("shine") as Sprite3D).modulate.a = 0.8 + 0.2 * sin(t * 6.0)
	if now == "moth" and fmod(t, 0.22) < dt and not rest: h.fx.burst(p, ["ic_star"], 1, 0.12, 0.35, 0.07, 0.8)
	if not k and part < 3 and h.me.lock == "": h.me.gaze(p)
func _hunt(p: Vector3) -> void:
	var c: Pet = k.p
	if h.stroking:
		k.drop("purr_bliss")
		k = null
		return
	c.a.look_at_point = p
	var d := k.dist(p)
	if d > 1.15: k.chase(p, 0.55, d > 1.9)
	elif k.cool <= 0.0 and k.at_ease():
		c.look_to(p)
		if p.y < 1.25:
			k.swat()
			_dodge(p)
		elif p.y < 1.75 and randi() % 3 == 0:
			k.leap(clampf(p.y - 0.95, 0.25, 0.7))
			_dodge(p)
		elif not c.moving and c.a.anim != "crouch" and c.a.anim != "slap" and c.fits("crouch", c.rotation.y): c.a.play("crouch", 0.2)
func _dodge(p: Vector3) -> void:
	misses += 1
	spd = Vector3(randf_range(-1.2, 1.2), 1.7, randf_range(-0.5, 0.6))
	goal = Vector3(clampf(p.x + spd.x, -Pet.wide, Pet.wide), randf_range(1.9, 2.3), clampf(p.z, -0.4, 1.2))
	goal_t = 1.2
	Sfx.play("flutter", randf_range(0.95, 1.1), -6)
	h.fx.burst(p, ["ic_star"], 2, 0.7, 1.0, 0.10)
func _nose() -> void:
	_part(2)
	greeted = false
	k.p.stop()
	k.p.turn_to = 0.15
	k.p.a.play("sit", 0.3)
func _nose_at() -> Vector3:
	var c: Cat3D = h.me.a
	var f := c.global_basis.z.normalized()
	return c.head_pos() + f * float(c.S.head) * 1.06 + Vector3(0, float(c.S.head) * 0.10, 0)

# ------------------------------------------------------------------ the neighbour
func _guest() -> void:
	var own: Array = State.s.cats.map(func(c): return int(c.kind))
	var kinds := range(5).filter(func(i): return not i in own)
	guest = Cat3D.make(kinds.pick_random(), 2, {"neck": ["scarf", "bow_blue", "bandana_green"].pick_random()})
	add_child(guest)
	guest.scale = Vector3(0.62, 0.62, 0.20)                    # there is only a hand's breadth between the glass and the painted sky
	guest.shadow.visible = false
	Data.no_shadow(guest)
	guest.play("sit", 0.0)
	guest.auto_emote = false
	guest_y = -1.1
	greeted = false
	guest.position = Vector3(Room.WIN.get_center().x + Room.WIN.size.x * 0.22, Room.WIN.position.y - 0.30 + guest_y, -Room.D / 2 - 0.29)
func _visit(dt: float) -> void:
	if not is_instance_valid(guest): return stop()
	var c: Pet = h.me
	match part:
		0:                                                    # two ears, two eyes
			guest_y = move_toward(guest_y, -0.42 if part_t < 1.6 else 0.0, dt * 0.9)
			if part_t > 0.6 and part_t - dt <= 0.6: Sfx.play("knock", 1.0, -6)
			if part_t > 2.2: _part(1)
		1:                                                    # your cat trots over
			if part_t - dt <= 0.0:
				guest.meow("hi")
				if Hunter.fit(c):
					k = Hunter.new(c, "visit")
					k.take()
					c.a.mood = "wide"
					var x := clampf(Room.WIN.get_center().x + 0.55, -1.6, 1.6)
					c.walk_to(c.edge_near(Vector3(x, 0, -0.35)), func() -> void:
						if now != "neighbour" or c.lock != "visit": return
						c.look_to(guest.position)
						c.a.play("sit")
						c.a.mood = "starry_awe"
						c.talk("chirp"))
			if part_t > 3.4:
				guest.play("wave")
				guest.mood = "purr_bliss"
				_part(2)
		2:                                                    # hello, hello
			if part_t > 2.6 and part_t - dt <= 2.6 and k and k.mine():
				c.a.play("wave")
				c.a.mood = "purr_bliss"
				c.talk("happy")
			if part_t > 5.0 and guest.anim == "wave": guest.play("sit")
			if part_t > 12.0 or (greeted and part_t > 6.5): _part(3)
		3:
			if part_t - dt <= 0.0:
				guest.slow_blink()
				guest.meow("chirp")
			if part_t > 0.9: guest_y = move_toward(guest_y, -1.2, dt * 1.3)
			if part_t > 2.4:
				if k: k.drop("purr_bliss", 2.5)
				k = null
				return stop()
	guest.position.y = Room.WIN.position.y - 0.30 + guest_y
	guest.look_at_point = c.a.head_pos() if part == 1 or part == 3 else h.cam.global_position
	if k and k.mine(): c.a.look_at_point = guest.head_pos()
	elif c.lock == "": c.gaze(guest.head_pos())
## Tap the neighbour: it is delighted, and sometimes leaves a sticker.
func _greet() -> void:
	guest.meow("happy")
	guest.squash = 0.86
	guest.mood = "ecstatic"
	h.fx.rise(guest.head_pos() + Vector3(0, 0.25, 0.4), "ic_love", 0.26)
	Sfx.buzz(20)
	if greeted: return
	greeted = true
	var s := Stickers.surprise() if randi() % 2 else ""
	if s != "": Main.me.toast("A sticker from next door!", s, 2.6)
	else:
		State.add_coins(5)
		Main.me.toast("A little hello! +5", "ic_coin")
	State.pet_bond(h.me.c, 1.0)

# ------------------------------------------------------------------ storm
func _afraid() -> void:
	hug = 0.0
	hug_seen = 0.0
	var c: Pet = h.me
	c.seize("storm")
	c.a.mood = "shy_hiding"
	c.talk("sad")
	c.walk_to(c.edge_near(Vector3(0, 0, 1.45)), func() -> void:
		if now != "storm" or c.lock != "storm": return
		c.turn_to = 0.0
		c.a.play("scared")
		c.a.mood = "shy_hiding"
		c.say("ic_love", 5.0, true)
		Main.me.toast("%s needs a cuddle" % c.c.name, "ic_love", 2.6), true)
func _hug(dt: float) -> void:
	var c: Pet = h.me
	if c.lock != "storm": return stop()
	if c.moving: return
	match part:
		0:
			c.a.look_at_point = h.cam.global_position
			c.shiver = 0.2 if hug < 0.55 else 0.0
			if h.stroking and h.finger_v.length() > 60.0:
				hug += dt / 3.2
				if fmod(t, 0.5) < dt: h.fx.rise(h.cam.project_position(h.finger, 5.0), "ic_love", 0.2)
				if hug > 0.12: c.hush()
				h.purr_t = 0.6
			if hug > 0.5 and c.a.anim == "scared":
				c.hush()
				c.a.play("loaf" if c.fits("loaf", c.rotation.y) else "sit", 0.5)
				c.a.mood = "purr_bliss"
			elif c.a.anim != "scared" and hug <= 0.5: c.a.play("scared")
			if fmod(part_t, 9.0) < dt and hug < 0.3 and part_t > 1.0:
				c.say("ic_love", 4.0, true)
				c.talk("sad")
			if hug >= 1.0:
				_part(1)
				c.hush()
				c.a.play("knead" if c.fits("knead", c.rotation.y) else "happy", 0.4)
				c.a.mood = "purr_bliss"
				c.talk("happy")
				State.s.events.storm = State.today()
				State.care(4, 30, c.c)
				State.bond(c.c, 4)
				State.stamp("cuddle")
				State.remember("love", "A storm, and %s in your arms" % c.c.name, c.c)
				State.note("comforted")
				h.fx.burst(c.top() + Vector3(0, 0.35, 0), ["ic_love"], 12, 1.4, -0.2, 0.2, 1.4)
				Sfx.play("combo", 1.0, -6)
				Main.me.toast("All safe with you", "ic_love", 2.4)
			elif part_t > 75.0: stop()                           # nobody has to: after a while it is brave by itself
		1:
			h.purr_t = 0.6
			if part_t > 6.0: stop()

# ------------------------------------------------------------------ birds on the balcony
func feeder() -> Node3D:
	for o in h.room.things: if is_instance_valid(o) and o.get_meta("id") == "birdfeeder": return o
	return null
func _birds(dt: float, ok: bool) -> void:
	var f := feeder()
	if is_instance_valid(bird): return _bird(dt, ok)
	if f == null or not ok or night() or State.weather() in [2, 5]: return
	bird_t -= dt
	if bird_t > 0.0: return
	var ids := ["bird_robin", "bird_tit"].filter(func(i): return Data.has_model(i))
	if ids.is_empty(): return
	bird_t = 9e9
	land(ids.pick_random(), f)
const BIRD := 1.7                 # a little larger than life, so a phone shows it
var bird_w := []
var bird_part := 0
var bird_n := 0.0
var bird_from := Vector3.ZERO
var bird_cat: Hunter
func land(id: String, f: Node3D) -> void:
	bird = Node3D.new()
	add_child(bird)
	bird.add_child(Data.prop(id, BIRD))
	bird_w.clear()
	if Data.has_model(id + "_wing"):
		for s in [1, -1]:
			var piv := Node3D.new()
			piv.position = Vector3(0.028 * s, 0.064, 0.002) * BIRD
			bird.add_child(piv)
			var w := Data.prop(id + "_wing", BIRD)
			w.scale = Vector3(BIRD * s, BIRD, BIRD)
			piv.add_child(w)
			bird_w.append([piv, float(s)])
	var q: Vector3 = [Vector3(0.27, 0.977, 0.0), Vector3(-0.27, 0.977, 0.0), Vector3(0.06, 0.984, 0.163), Vector3(-0.08, 0.984, 0.163)].pick_random()      # the pegs and the front rim of the tray
	bird_at = f.to_global(q * (1.0 if f.scale.x > 1.01 else Room.FS))
	bird_from = bird_at + Vector3(2.4 if bird_at.x > 0 else -2.4, 2.0, -1.0)
	bird.global_position = bird_from
	bird_part = 0
	bird_n = 0.0
	Sfx.play("tweet", randf_range(0.95, 1.1), -5)
func _bird(dt: float, ok: bool) -> void:
	bird_n += dt
	var c: Pet = h.me
	if bird_part < 2 and not h.hold and ok:                      # the camera leans over to see who has come
		h.orbit.x = lerpf(h.orbit.x, clampf(bird_at.x * 0.24, -0.42, 0.42), 1.0 - exp(-dt * 1.2))
	for w in bird_w:                                            # wings open for the flight and tuck in on the perch
		var open := 1.25 + 0.95 * sin(bird_n * 46.0) if bird_part != 1 or bird_n < 0.25 else 0.0
		w[0].rotation.z = lerpf(w[0].rotation.z, open * w[1], 1.0 - exp(-dt * 40.0))
	match bird_part:
		0:                                                    # swoops down in a curve
			var e := smoothstep(0.0, 1.3, bird_n)
			var p := bird_from.lerp(bird_at, e) + Vector3(0, -0.5 * sin(PI * e), 0)
			var v := p - bird.global_position
			bird.global_position = p
			if v.length() > 0.001: bird.rotation = Vector3(0, atan2(v.x, v.z), 0.25 * sin(bird_n * 40.0))
			if bird_n > 1.3:
				bird_part = 1
				bird_n = 0.0
				bird.rotation = Vector3(0, randf_range(-0.6, 0.6), 0)
				Sfx.play("soft", 1.8, -16)
				if ok and Hunter.fit(c) and now == "" and h.fun.toys.hunters.is_empty():
					bird_cat = Hunter.new(c, "bird")
					bird_cat.take()
					var at := c.edge_near(bird_at * Vector3(1, 0, 1) + Vector3(-0.9 * signf(bird_at.x), 0, 0.7))
					c.walk_to(at, func() -> void:
						if not is_instance_valid(bird) or c.lock != "bird": return
						c.look_to(bird_at)
						c.a.play("crouch" if c.fits("crouch", c.rotation.y) else "sit")
						c.a.mood = "focused_hunt")
		1:                                                    # pecks, hops, looks round; the cat chatters at it
			var b := fmod(bird_n, 2.4)
			bird.rotation.x = 0.7 * maxf(0.0, sin(b * 16.0)) if b < 0.75 else 0.0
			bird.global_position = bird_at + Vector3(0, 0.05 * absf(sin((b - 1.3) * 12.0)) if b > 1.3 and b < 1.82 else 0.0, 0)
			if b > 1.3 and b - dt <= 1.3: bird.rotation.y = randf_range(-1.0, 1.0)
			if fmod(bird_n, 3.7) < dt: Sfx.play("tweet", randf_range(0.9, 1.2), -8)
			if bird_cat and bird_cat.mine():
				c.a.look_at_point = bird.global_position
				if not c.moving and bird_n > 2.0 and fmod(bird_n, 2.9) < dt:
					c.talk("chirp", randf_range(1.0, 1.25))
					c.a.emote("note")
					if not bird.has_meta("told"):
						bird.set_meta("told", true)
						State.note("chirped")
						State.care(3, 6, c.c)
			if bird_n > 13.0 or not ok or h.stroking:
				bird_part = 2
				bird_n = 0.0
				bird_from = bird_at + Vector3(2.6 if bird_at.x < 0 else -2.6, 2.4, -0.8)
				Sfx.play("flutter", 1.2, -8)
				if bird_cat: bird_cat.drop("purr_bliss", 2.0)
				bird_cat = null
		2:
			var e := smoothstep(0.0, 1.4, bird_n)
			var p := bird_at.lerp(bird_from, e * e)
			var v := p - bird.global_position
			bird.global_position = p
			if v.length() > 0.001: bird.rotation = Vector3(-0.3, atan2(v.x, v.z), 0.3 * sin(bird_n * 44.0))
			if bird_n > 1.4:
				bird.queue_free()
				bird = null
				bird_t = randf_range(45, 110)
