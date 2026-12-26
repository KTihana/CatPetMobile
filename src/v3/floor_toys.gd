extends Node3D
## Toys on the real floor. Take one out, flick it, and the cat goes after it: across the rug, round the furniture.
## The yarn, the balls and the mouse stay where they stopped, also when you come back later. The wand follows your finger.
const Hunter := preload("res://src/v3/hunter.gd")
class Wand extends "res://src/life/playing.gd":
	## Always from behind, so that the feathers dance in front of the cat and not behind its head.
	var shy := 0.0
	func _wand(dt: float) -> void:
		if me.lock == "wand" and leap_t < 0.0 and me.position.z > 0.60 and shy < 3.0:      # it stands right under the feathers: first a few steps back
			shy += dt
			cool = maxf(cool, 0.12)
			super(dt)
			if not me.moving: chase(pts[8], 0.80, false)
			return
		if me.position.z <= 0.60: shy = 0.0
		super(dt)
	func reach_spot(p: Vector3, d := 0.62) -> Vector3: return p * Vector3(1, 0, 1) + Vector3(clampf(me.position.x - p.x, -0.45, 0.45), 0, -0.6).normalized() * d
const CAN := ["toy_yarn", "toy_ball", "toy_cyber", "toy_mouse", "toy_wand"]
const BALL := {"toy_yarn": [0.145, 0.28, 1.25], "toy_ball": [0.105, 0.52, 0.75], "toy_cyber": [0.105, 0.82, 0.42], "toy_mouse": [0.10, 0.20, 1.6]}      # radius, bounce, drag
const SC := 1.45
const FAST := 7.0
const NEAR := 1.62                # the glass in front of the camera
var h: Screen
var id := ""
var toy: Node3D
var r := 0.15
var spd := Vector3.ZERO
var held := false
var btn: Control
var drawer: Control
var hunters: Array = []
var bats := 0                     # since you last touched it
var keen := 0                     # slaps the cat still feels like
var fun := 0                      # slaps that count towards a good game
var still := 0.0
var block := 0.0
var own_t := 40.0                 # until a cat starts by itself
var run_t := 0.0                  # the clockwork mouse
var head := 0.0
var wand: Node3D
var wand_t := 0.0
var trail := PackedVector3Array()
var line: MeshInstance3D
var _pull := []                   # the last places of the finger, for the flick
func begin(home: Screen) -> void:
	h = home
	_button()
	var o: Variant = State.s.get("toy_out")
	if o is Dictionary and o.get("id", "") in BALL and State.have(o.id) > 0: put(o.id, Vector3(float(o.get("x", 0.4)), 0, float(o.get("z", 1.0))), true)
func own() -> Array: return CAN.filter(func(i): return State.have(i) > 0)

# ------------------------------------------------------------------ the button and its little drawer
func _button() -> void:
	btn = UI.pic("toy_yarn", open, UI.PAPER, 124)
	btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	btn.offset_left = -148 - UI.safe().z
	btn.offset_right = -24 - UI.safe().z
	btn.offset_top = 262 + UI.safe().y
	h.hud.add_child(btn)
	_face()
func _face() -> void:
	var b: Button = btn.get_node("b")
	(b.get_child(0) as TextureRect).texture = UI.icon(id if id != "" else "toy_yarn" if State.have("toy_yarn") else own()[0] if own().size() else "toy_yarn")
	UI.tint_button(b, UI.MINT if id != "" else UI.PAPER)
func shut() -> void:
	if is_instance_valid(drawer): drawer.queue_free()
	drawer = null
	if is_instance_valid(btn): _face()
func open() -> void:
	if is_instance_valid(drawer): return shut()
	var o := []
	for i in own():
		o.append(UI.pic(i, func() -> void:
			shut()
			if i == id: away()
			else: take_out(i), UI.MINT if i == id else UI.PAPER, 124))
	if own().size() < CAN.size(): o.append(UI.pic("ic_town", func(): Main.me.go("shop", 2), UI.GOLD, 124))
	drawer = UI.column(o, 10)
	drawer.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	drawer.offset_left = -148 - UI.safe().z
	drawer.offset_right = -24 - UI.safe().z
	drawer.offset_top = 408 + UI.safe().y
	h.hud.add_child(drawer)
	UI.pop(drawer)
	(btn.get_node("b").get_child(0) as TextureRect).texture = UI.icon("ic_close")
func take_out(i: String) -> void:
	away(false)
	var p: Vector3 = h.free_floor([Vector3(0.45, 0, 1.30), Vector3(-0.45, 0, 1.30), Vector3(0.0, 0, 1.45), Vector3(0.8, 0, 1.0), Vector3(-0.8, 0, 1.0), Vector3(0, 0, 0.6), Vector3(1.1, 0, 0.4), Vector3(-1.1, 0, 0.4)], 0.2)
	put(i, p)
	if i != "toy_wand":
		toy.position.y = 1.7
		spd = Vector3(randf_range(-0.6, 0.6), 0, -0.3)
		keen = 3
		run_t = 1.6
		Main.me.toast("Flick it across the floor" if i != "toy_mouse" else "Push it off and let it run", i, 2.2)
	else: Main.me.toast("Hold a finger in the room and wave", i, 2.2)
func put(i: String, p: Vector3, quiet := false) -> void:
	id = i
	fun = 0
	_face()
	if i == "toy_wand": return
	r = float(BALL[i][0]) * SC
	toy = Data.prop(i, SC)
	add_child(toy)
	toy.position = Vector3(p.x, r if i != "toy_mouse" else 0.0, p.z)
	if i == "toy_yarn":
		line = _thread()
		trail.clear()
	spd = Vector3.ZERO
	Pet.solids(h.room)
	if Pet.raw_gap(Vector2(toy.position.x, toy.position.z)) < r:
		var q: Vector3 = h.free_floor([Vector3(0.45, 0, 1.30), Vector3(-0.45, 0, 1.30), Vector3(0, 0, 0.8)], 0.2)
		toy.position = Vector3(q.x, toy.position.y, q.z)
	if not quiet: _keep()
func away(tell := true) -> void:
	_calm("")
	if is_instance_valid(toy):
		var n := toy
		n.create_tween().tween_property(n, "scale", Vector3.ONE * 0.02, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		get_tree().create_timer(0.22).timeout.connect(n.queue_free)
	if is_instance_valid(line): line.queue_free()
	_wand_off()
	toy = null
	line = null
	id = ""
	held = false
	State.s.erase("toy_out")
	State.touch()
	if tell: Sfx.play("pop")
	_face()
func _keep() -> void:
	if is_instance_valid(toy):
		State.s.toy_out = {"id": id, "x": snappedf(toy.position.x, 0.01), "z": snappedf(toy.position.z, 0.01)}
		State.touch()

# ------------------------------------------------------------------ your finger
func press(p: Vector2) -> bool:
	if is_instance_valid(drawer): shut()
	if id == "toy_wand":
		if h.cat_at(p): return false
		_wand_on()
		return true
	if not is_instance_valid(toy): return false
	var c: Vector2 = h.cam.unproject_position(toy.global_position + Vector3(0, r * 0.4, 0))
	var near := maxf(95.0, c.distance_to(h.cam.unproject_position(toy.global_position + Vector3(r * 1.7, 0, 0))))
	if p.distance_to(c) > near: return false
	held = true
	spd = Vector3.ZERO
	_pull = [[Time.get_ticks_msec(), toy.position]]
	bats = 0
	Sfx.play("soft", 1.3, -10)
	Sfx.buzz(12)
	_call_cats()
	return true
func drag(_p: Vector2) -> bool: return held or (id == "toy_wand" and is_instance_valid(wand) and h.hold)
func release() -> bool:
	if h.stroking: return false                              # that finger was on the cat: home must hear that it is gone
	if id == "toy_wand" and is_instance_valid(wand):
		wand_t = 3.0
		return true
	if not held: return false
	held = false
	var now := Time.get_ticks_msec()
	var a: Array = _pull[0]
	for q in _pull: if now - int(q[0]) > 90: a = q
	var v: Vector3 = (toy.position - (a[1] as Vector3)) / maxf(0.03, (now - int(a[0])) / 1000.0) * Vector3(1, 0, 1)
	flick(v)
	return true
## Off it goes. v in metres a second along the floor.
func flick(v: Vector3) -> void:
	spd = (v * 1.15).limit_length(FAST)
	if spd.length() < 0.5: spd = Vector3.ZERO if id != "toy_mouse" else spd
	elif id in ["toy_ball", "toy_cyber"]: spd.y = spd.length() * 0.30
	else: spd.y = spd.length() * 0.10
	keen = 4 + randi() % 3
	still = 0.0
	if id == "toy_mouse":
		run_t = 3.5
		if spd.length() > 0.3: head = atan2(spd.x, spd.z)
		Sfx.play("reel", 1.6, -12)
	elif spd.length() > 1.5: Sfx.play("whoosh", 1.4, -12)
	_call_cats()
func _call_cats() -> void:
	keen = maxi(keen, 3)
	if hunters.is_empty():
		var who: Array = h.pets.filter(func(q): return q != h.me)      # one at a time: two would crowd the toy out of sight
		who.shuffle()
		who.insert(0 if randf() < 0.7 or held else who.size(), h.me)
		for q in who:
			if hunters.size() >= 1 or not Hunter.fit(q): continue
			var k := Hunter.new(q, "toys")
			k.take()
			k.cool = 0.25 + randf() * 0.2 + hunters.size() * 0.5
			hunters.append(k)
func _calm(face := "purr_bliss") -> void:
	for k in hunters: k.drop(face)
	hunters.clear()

# ------------------------------------------------------------------ every moment
func tick(dt: float) -> void:
	var on: bool = h.mode == ""
	btn.visible = own().size() > 0
	if is_instance_valid(toy): toy.visible = on
	if is_instance_valid(line): line.visible = on
	if not on or not h.lights:
		if hunters.size(): _calm("")
		_wand_off()
		held = false
		return
	if id == "toy_wand": return _wand(dt)
	if not is_instance_valid(toy): return
	var was := toy.position
	Pet.solids(h.room)
	if held: _follow(dt)
	else:
		var n := clampi(ceili(spd.length() * dt / (r * 0.5)), 1, 6)
		for i in n: _roll(dt / n)
	if not toy.position.is_finite() or absf(toy.position.x) > 3.0 or absf(toy.position.z) > 3.0:      # never lost, whatever happens
		spd = Vector3.ZERO
		toy.position = h.free_floor([Vector3(0.4, 0, 1.2), Vector3(-0.4, 0, 1.2)], 0.2) + Vector3(0, r, 0)
		was = toy.position
	var way := (toy.position - was) * Vector3(1, 0, 1)
	if id == "toy_mouse":
		if way.length() > 0.002: toy.rotation.y = lerp_angle(toy.rotation.y, atan2(-way.z, way.x), 1.0 - exp(-dt * 14.0))
	elif way.length() > 0.0004: toy.global_rotate(Vector3.UP.cross(way).normalized(), way.length() / r)
	_unwind()
	still = 0.0 if held or spd.length() > 0.25 or run_t > 0.0 else still + dt
	if still >= 1.0 and still - dt < 1.0: _keep()            # it came to rest, whether a cat went after it or not
	_cats(dt)
	_aside(dt)
	for q in h.pets: if q.lock == "" and not q.sleeping() and spd.length() > 0.3: q.gaze(toy.global_position)
	if hunters.is_empty() and still > 1.0:
		own_t -= dt
		if own_t <= 0.0:                                     # a cat remembers that it is there
			own_t = randf_range(60, 130)
			if Hunter.fit(h.me) and h.me.a.anim in ["sit", "watch", "stand", "happy"] and Main.me.dialogs.get_child_count() == 0:
				keen = 2 + randi() % 3
				_call_cats()
func _follow(dt: float) -> void:
	var y := r + 0.05
	var q: Vector3 = h.on_plane(h.finger, Plane(Vector3.UP, y))
	if h.finger.y < h.size().y * 0.40 or q.z < -Room.D / 2: q = Vector3(q.x if absf(q.x) < 2.4 else signf(q.x) * 2.2, y, -1.3)      # pointing at the wall: as far back as it goes
	q = Vector3(clampf(q.x, -2.3, 2.3), y, clampf(q.z, -1.4, NEAR - 0.05))
	var n := toy.position.lerp(q, 1.0 - exp(-dt * 20.0))
	n = toy.position + (n - toy.position).limit_length(FAST * dt)
	n.y = lerpf(toy.position.y, y if id != "toy_mouse" else 0.05, 1.0 - exp(-dt * 16.0))
	toy.position = _out(n)
	_pull.append([Time.get_ticks_msec(), toy.position])
	if _pull.size() > 12: _pull.pop_front()
	keen = maxi(keen, 2)
## Pushed out of walls and furniture, along the shortest way.
func _out(p: Vector3) -> Vector3:
	for i in 8:
		var g := Pet.raw_gap(Vector2(p.x, p.z)) - r
		if g >= 0.0: break
		p += _slope(p) * (0.01 - g)
	p.z = minf(p.z, NEAR)
	return p
func _slope(p: Vector3) -> Vector3:
	var u := Vector3.ZERO
	for k in 12:
		var v := Vector2.from_angle(TAU * k / 12.0)
		u += Vector3(v.x, 0, v.y) * Pet.raw_gap(Vector2(p.x, p.z) + v * 0.08)
	return u.normalized() if u.length() > 0.0001 else Vector3(-signf(p.x), 0, 0.5).normalized()
func _roll(dt: float) -> void:
	var B: Array = BALL[id]
	var low: float = r if id != "toy_mouse" else 0.0
	low += h.room.floor_y(toy.position.x, toy.position.z)
	if id == "toy_mouse" and run_t > 0.0 and toy.position.y < low + 0.05:       # clockwork: it steers itself and slows down as the spring runs out
		run_t -= dt
		head += (sin(h.time * 3.1) + sin(h.time * 5.3 + 1.0)) * dt * 2.2
		var go := Vector3(sin(head), 0, cos(head)) * lerpf(0.3, 1.7, clampf(run_t / 1.5, 0.0, 1.0))
		spd = Vector3(lerpf(spd.x, go.x, 1.0 - exp(-dt * 8.0)), spd.y, lerpf(spd.z, go.z, 1.0 - exp(-dt * 8.0)))
		if fmod(h.time, 0.16) < dt: Sfx.play("reel", 1.8, -22)
	spd.y -= 11.0 * dt
	toy.position += spd * dt
	if toy.position.y <= low:
		toy.position.y = low
		if spd.y < -0.9:
			_tock(absf(spd.y))
			spd.y = -spd.y * float(B[1])
		else: spd.y = 0.0
		var k := exp(-dt * float(B[2])) if run_t <= 0.0 else 1.0
		var flat := Vector2(spd.x, spd.z) * k
		flat = flat.move_toward(Vector2.ZERO, dt * 0.18)
		spd.x = flat.x
		spd.z = flat.y
	var g := Pet.raw_gap(Vector2(toy.position.x, toy.position.z))
	if g < r:
		var n := _slope(toy.position)
		toy.position += n * (r - g)
		_bounce(n, float(B[1]))
	var sx: float = h.cam.unproject_position(toy.global_position).x / maxf(1.0, h.size().x)      # the edge of the screen is a wall too: it never rolls out of sight
	if sx < 0.09 and spd.x < 0.0: _bounce(Vector3.RIGHT, float(B[1]))
	elif sx > 0.91 and spd.x > 0.0: _bounce(Vector3.LEFT, float(B[1]))
	if toy.position.z > NEAR:
		toy.position.z = NEAR
		_bounce(Vector3.FORWARD, float(B[1]))
func _bounce(n: Vector3, k: float) -> void:
	var v := spd.dot(n)
	if v >= 0.0: return
	spd -= n * v * (1.0 + maxf(k, 0.35))
	if v < -0.7: _tock(-v)
	if id == "toy_mouse": head = atan2(spd.x, spd.z) + randf_range(-0.4, 0.4)
func _tock(v: float) -> void: Sfx.play({"toy_ball": "bell", "toy_cyber": "bubble"}.get(id, "soft"), randf_range(0.95, 1.2), clampf(v * 3.0 - 18.0, -22.0, -5.0))
func _cats(dt: float) -> void:
	hunters = hunters.filter(func(k): return k.mine())
	for i in hunters.size():
		var k: Hunter = hunters[i]
		k.tick(dt, h.fx)
		if h.stroking and k.p == h.me:                       # being petted is better than any ball
			k.drop("purr_bliss")
			continue
		k.p.a.look_at_point = toy.global_position
		if hunters.size() == 2 and i == 1: k.side = -hunters[0].side
		elif k.side == 0.0 or absf(k.p.position.x - toy.position.x) > 0.5: k.side = signf(k.p.position.x - toy.position.x + 0.001)
		var d := k.dist(toy.position)
		if keen <= 0 or still > 7.0: continue
		k.shy = k.shy + dt if hides(k.p) else 0.0
		if k.shy > 0.0 and k.shy < 3.0:                      # it would slap with its back to you: round to its own side first
			if spd.length() < 4.5: k.chase(toy.position, 0.80, k.shy > 0.6)
			continue
		if k.p.moving and k.p._run and d < 1.35 and d > 0.75 and spd.length() < 2.0: k.slide()
		if d < 0.98 and k.cool <= 0.0 and k.at_ease():
			k.p.look_to(toy.position)
			if toy.position.y > 0.70: k.leap(clampf(toy.position.y - 0.5, 0.3, 0.8))
			else: k.swat()
			_hit(k)
		elif k.cool <= 0.15 and d > 0.85: k.chase(toy.position + spd * 0.15, 0.62 if i == 0 else 0.80, d > 1.1 or spd.length() > 0.8)
	hunters = hunters.filter(func(k): return k.mine())
	if hunters.size() and (keen <= 0 or still > 7.0) and hunters.all(func(k): return k.at_ease() and k.cool <= 0.0):
		for k in hunters:                                    # done: it sits by its catch, very pleased
			var q: Pet = k.p
			k.drop("smug_mischief", 3.5)
			if q.moving: q.stop()
			q.look_to(toy.position)
			q.do("sit", "smug_mischief", 3.5)
		hunters.clear()
		_keep()
## Does this cat stand between you and the toy?
func hides(p: Pet, at := Vector3.INF, anim := "") -> bool:
	if at == Vector3.INF: at = p.position
	var c: Vector3 = h.cam.global_position
	var q := toy.position
	var a2 := Vector2(q.x, q.z)
	var b2 := Vector2(c.x, c.z)
	for d in p.discs(anim):
		var w: Vector2 = p._disc_at(d, at, p.rotation.y if anim == "" else atan2(q.x - at.x, q.z - at.z))
		if w.y < q.z + 0.04 or w.distance_to(a2) > 3.0: continue
		if Geometry2D.get_closest_point_to_segment(w, a2, b2).distance_to(w) < float(d[1]) + r * 0.3: return true
	return false
## Cats that only sit about politely make room when they are in your way.
func _aside(dt: float) -> void:
	for p in h.pets:
		if p.lock != "" or not Hunter.fit(p) or p.moving or not p.seat.is_empty() or not hides(p): continue
		block += dt
		if block < 0.25: return
		block = 0.0
		var best := Vector3.INF
		for x in [-1.3, -0.9, -0.5, 0.0, 0.5, 0.9, 1.3]:
			for z in [-0.9, -0.4, 0.1, 0.6, 1.1]:
				var to := Vector3(x, 0, z)
				if to.distance_to(toy.position * Vector3(1, 0, 1)) < 0.75 or hides(p, to, "sit"): continue
				if best != Vector3.INF and to.distance_to(p.position) >= best.distance_to(p.position): continue
				if p.edge_near(to).distance_to(to) < 0.15: best = to
		if best != Vector3.INF: p.walk_to(best, func() -> void: if is_instance_valid(toy): p.look_to(toy.position))
		return
func _hit(k: Hunter) -> void:
	keen -= 1
	bats += 1
	fun += 1
	var away_ := ((toy.position - k.p.position) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
	if toy.position.z > 1.1 and away_.z > 0.0: away_.z *= -0.8
	elif toy.position.z < 0.5 and away_.z < 0.2: away_.z = absf(away_.z) * 0.7 + 0.2        # out into the open floor, where you can see it
	away_ = away_.normalized()
	var g := randf_range(1.7, 3.0) if keen > 0 else 0.5
	var v := away_ * g + Vector3(0, {"toy_yarn": 0.8, "toy_mouse": 0.6}.get(id, 1.9) if keen > 0 else 0.0, 0)
	get_tree().create_timer(0.16).timeout.connect(func() -> void:
		if not is_instance_valid(toy) or held: return
		spd = v
		if id == "toy_mouse":
			head = atan2(v.x, v.z)
			run_t = 1.6 if keen > 0 else 0.0
		Sfx.play("bell" if id == "toy_ball" else "hit", 1.25, -10))
	if fun >= 6: _good_game()
## Six slaps are a proper game.
func _good_game() -> void:
	fun = 0
	State.care(3, 40, h.me.c)
	State.care(2, -4, h.me.c)
	if State.discover(h.me.c, "toy", id): Main.me.toast("%s's favourite toy!" % h.me.c.name, id, 2.6)
	State.note("played_toy", id)
	h.fx.burst(h.me.top(), ["ic_star", "ic_love"], 8, 1.5, 1.0, 0.2)
	Sfx.play("combo", 1.0, -6)

# ------------------------------------------------------------------ the wand: the same bending stick and lagging feathers as in the play scene
func _wand_on() -> void:
	wand_t = 9e9
	if is_instance_valid(wand): return
	if not Hunter.fit(h.me): 
		if h.me.sleeping(): Main.me.toast("%s is asleep" % h.me.c.name, "ic_sleep")
	else: h.me.seize("wand")
	wand = Wand.new()
	wand.h = h
	wand.me = h.me
	wand.id = "toy_wand"
	add_child(wand)
	wand.step = 1
	wand._set_wand()
	var q: Vector3 = wand.finger_on(Plane(Vector3.BACK, 1.05))
	for i in 9:
		wand.pts[i] = Vector3(clampf(q.x, -1.5, 1.5), clampf(q.y, 0.85, 2.7) - i * 0.09, 1.05)
		wand.old[i] = wand.pts[i]
func _wand_off() -> void:
	if not is_instance_valid(wand): return
	var p: Pet = wand.me
	wand.queue_free()
	wand = null
	if is_instance_valid(p) and p.lock == "wand":
		p.a.hop = 0.0
		if p.a.air_k >= 0.0: p.a.play("sit", 0.15)
		p.let_go(2.5)
		p.a.mood = p.rest_face()
func _wand(dt: float) -> void:
	if not is_instance_valid(wand): return
	wand_t -= dt
	if wand_t <= 0.0 or wand.me != h.me: return _wand_off()
	if h.me.lock != "wand":                                  # asleep or busy: the feathers dance alone
		var c: float = wand.cool
		wand.cool = 9.0
		wand.hush = 9.0
		wand.leap_t = -1.0
		var keep: Vector3 = h.me.a.look_at_point
		wand._wand(dt)
		wand.cool = c
		h.me.a.look_at_point = keep
		return
	wand.tick(dt)
	if wand.step == 9:                                       # a whole game's worth of fun
		wand.step = 1
		wand.amt = 0.0
		wand.t = 0.0
		h.me.a.mood = "ecstatic"
		h.fx.burst(h.me.top(), ["ic_star", "ic_love"], 9, 1.5, 1.0, 0.2)
		Sfx.play("combo", 1.0, -6)

# ------------------------------------------------------------------ a thread of yarn
func _thread() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ImmediateMesh.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var a := StandardMaterial3D.new()
	a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	a.albedo_color = Color("e24e6c")
	a.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = a
	var ink := MeshInstance3D.new()
	ink.name = "ink"
	ink.mesh = ImmediateMesh.new()
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := a.duplicate()
	b.albedo_color = Color("0e0a14")
	ink.material_override = b
	m.add_child(ink)
	add_child(m)
	return m
func _unwind() -> void:
	if not is_instance_valid(line): return
	var p := toy.position * Vector3(1, 0, 1)
	var add := toy.position.y < r + 0.08 and (trail.is_empty() or trail[-1].distance_to(p) > 0.07)
	if add:
		if trail.size() and trail[-1].distance_to(p) > 0.6: trail.clear()
		trail.append(p + Vector3(randf_range(-0.012, 0.012), 0.014 + h.room.floor_y(p.x, p.z), randf_range(-0.012, 0.012)))
		if trail.size() > 70: trail.remove_at(0)
	elif still > 4.0 and trail.size() > 1 and fmod(h.time, 0.06) < 0.02: trail.remove_at(0)      # it winds itself up again
	else: return
	for q in [[line, 0.013, 0.0], [line.get_node("ink"), 0.025, -0.004]]:
		var im: ImmediateMesh = q[0].mesh
		im.clear_surfaces()
		if trail.size() < 2: continue
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in trail.size():
			var d: Vector3 = trail[mini(i + 1, trail.size() - 1)] - trail[maxi(i - 1, 0)]
			var s: Vector3 = d.cross(Vector3.UP).normalized() * float(q[1])
			im.surface_add_vertex(trail[i] + s + Vector3.UP * q[2])
			im.surface_add_vertex(trail[i] - s + Vector3.UP * q[2])
		im.surface_end()
