extends "res://src/life/scene.gd"
## Dinner in four steps: trot to the bowl and sit, pour, head down and chew while the pile shrinks, sit up and lick the whiskers.
## The cat sits where it will eat from the start, so between two steps it never has to get up, turn or slide.
const FOOD := {"food_kibble": ["bit_kibble", 27, "brown"], "food_tuna": ["bit_tuna", 15, "peach"], "food_salmon": ["bit_salmon", 11, "peach"], "food_cake": ["bit_cake", 14, "yellow"], "food_sushi": ["bit_sushi", 11, "white"], "food_ramen": ["bit_ramen", 13, "yellow"], "treat_fish": ["bit_fish", 9, "gold"]}
## Drinks: what pours, what lies in the bowl, crumbs, and the colours of the stream.
const WET := {"water": ["jug", "fluid_water", "sky", "7fd0ee", "f2fcff", "4a9ad0"], "food_milk": ["milk_open", "fluid_milk", "white", "fff6e6", "ffffff", "e2cdb6"], "food_cocoa": ["food_cocoa", "fluid_cocoa", "brown", "9a5a3a", "d79a6a", "6a3826"]}
const SC := 1.45
const BITES := 8
const BITE := 0.5                 # seconds, one turn of the chewing pose
var id := ""
var bowl: Node3D
var tool: Node3D
var pile: Array[Node3D] = []
var falling := []                 # [node, from, to, t, secs, spin]
var slots: Array[Vector3] = []
var fluid: Node3D
var stream: Node3D
var spill := 0.0
var let_go := 0.0
var bs := 1.0
var here := false
var loved := false
var side := 1.0                   # the jug comes from the side away from the cat
var mouth_at := Vector3.ZERO      # the pouring lip, in the model's own measure
var lip := Vector3.ZERO           # and where it is held in the room
var tilt := 0.12
var turned := false               # a jug with one spout faces the other way when it comes from the left
var eaten := -1.0
var place := Vector3.ZERO
## Where a model pours from when it leans to its left: the point of its opening that sticks out furthest that way.
static var _lips := {}
static func lip_of(model: String) -> Vector3:
	if _lips.has(model): return _lips[model]
	var V: PackedVector3Array = (Data.model(model).mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var top := Data.bounds(model).end.y
	var best := Vector3.ZERO
	var bd := 1e9
	for v in V:
		if v.y < top * 0.72 or absf(v.z) > 0.03: continue
		var d := v.x * 1.0 - v.y * 0.7
		if d < bd:
			bd = d
			best = v
	best.z = 0.0
	_lips[model] = best
	return best
func begin() -> void:
	bowl = h.drink if id == "water" else h.dish
	h.clear_dish(bowl)
	bs = bowl.get_meta("mouth_r", 0.25) / 0.25
	loved = id == State.fav(me.c, "food")
	var c: Vector3 = mouth()
	var stand: Vector3 = bowl.get_meta("stand")
	var mid: Vector3 = c.lerp(stand, 0.46)
	view = [mid + Vector3(0, 2.0, 4.9), mid + Vector3(0, 0.62, 0), 42]
	side = 1.0 if c.x >= stand.x else -1.0
	var model := id
	if WET.has(id):
		model = WET[id][0]
		fluid = Data.prop(WET[id][1], bs)
		fluid.visible = false
		h.serve(bowl, fluid)
		stream = load("res://src/life/stream.gd").new()
		stream.colours(Color(WET[id][3]), Color(WET[id][4]), Color(WET[id][5]))
		stream.visible = false
		add_child(stream)
	else:
		var n: int = FOOD[id][1]
		var k := 0
		for l in 4:
			for i in [10, 9, 7, 4][l]:
				if k >= n: break
				var a: float = i * 2.4 + l * 0.9
				var R: float = [0.140, 0.150, 0.115, 0.055][l] * sqrt((i + 0.6) / [10.0, 9.0, 7.0, 4.0][l])
				slots.append(Vector3(cos(a) * R, 0.050 + l * 0.030, sin(a) * R) * bs)
				k += 1
	tool = Data.prop(model, SC)
	add_child(tool)
	mouth_at = lip_of(model) + Vector3(0.009, -0.008, 0)          # the stream is as thick as a finger: its middle runs just inside the edge
	turned = model == "jug" and side < 0
	if side < 0 and not turned: mouth_at.x = -mouth_at.x
	lip = c + Vector3(side * 1.1, 1.6, 0.2)
	_hold()
	UI.pop.call_deferred(h.tip)
	h.tip.text = "Hold it over the bowl"
	h.show_bar(UI.SKY if id == "water" else UI.GOLD)
	step = 1
	me.a.mood = "starry_awe" if loved else "ecstatic" if way("cutesy") else "focused_hunt"
	if loved: me.a.emote("sparkle")
	place = stand if me.stage() else stand + (c - stand).normalized() * 0.18
	place.y = 0
	_come(not way("goth_grunge"))
func _come(run: bool) -> void:
	here = false
	me.walk_to(place, func() -> void:
		me.look_to(mouth())
		me._pivot_then(func() -> void: here = true), run)
func way(k: String) -> bool: return me.way.get("main", "") == k
func mouth() -> Vector3: return bowl.position + bowl.basis.orthonormalized() * (bowl.get_meta("mouth") as Vector3)
## Puts the tool so that its lip is exactly at `lip`, at any tilt.
func _hold() -> void:
	tool.basis = (Basis(Vector3.BACK, tilt * side) * Basis(Vector3.UP, PI if turned else 0.0)).scaled(Vector3.ONE * SC)
	tool.position = lip - tool.basis * mouth_at
func lip_now() -> Vector3: return tool.global_transform * mouth_at
func level(k: float) -> float: return (0.040 + 0.062 * k) * bs
func _pool(k: float) -> void:                   # the drink in the bowl, k full
	fluid.visible = k > 0.005
	fluid.position = (bowl.get_meta("mouth") as Vector3) + Vector3(0, level(k), 0)
	fluid.scale = Vector3(bs, bs, bs) * lerpf(0.70, 0.98, k) * smoothstep(0.0, 0.06, k)
func tick(dt: float) -> void:
	t += dt
	for q in falling.duplicate():
		q[3] += dt / q[4]
		var k := clampf(q[3], 0, 1)
		var p: Vector3 = q[1].lerp(q[2], k)
		p.y = lerpf(q[1].y, q[2].y, k * k)
		if k >= 1.0:
			p = q[2]
			falling.erase(q)
			Sfx.play("glass" if pile.size() < 9 else "crunch", randf_range(1.7, 2.3), -21 if pile.size() < 9 else -17)
			Sfx.buzz(8, 0.15)
		q[0].global_position = p
		q[0].rotation += q[5] * dt * (1.0 - k)
	if eaten >= 0.0: _shrink(dt)
	if step != 1 or not is_instance_valid(tool): return
	var c := mouth()
	var solid_plate := id in ["food_salmon", "food_cake", "food_sushi", "food_tuna"]
	var steep := 1.5 if solid_plate else 2.0
	if fluid: steep = lerpf(1.18, 1.62, amt)             # the emptier it gets, the further it leans
	var q := c + Vector3(side * 0.62, 1.02 + 0.03 * sin(t * 2.0), 0.16)
	var over_it := false
	if h.hold and amt < 1.0:
		var f := finger_on(Plane(Vector3.BACK, c.z + 0.15))
		over_it = absf(f.x - c.x) < 0.75 and f.y - c.y < 1.55 and f.y > c.y - 0.35
		if over_it: q = c + Vector3(side * 0.07 + clampf((f.x - c.x) * 0.30, -0.09, 0.09), clampf(f.y - c.y - 0.22, 0.36, 0.68), 0.02)
		else: q = Vector3(clampf(f.x, c.x - 1.4, c.x + 1.4), maxf(f.y, c.y + 0.55), c.z + 0.12)
	var flows: bool = stream != null and stream.full > 0.0
	if over_it or not flows: lip = lip.lerp(q, 1 - exp(-dt * 11))      # the last of the stream runs out before the jug leaves
	tilt = lerpf(tilt, steep if over_it else 0.75 if flows else 0.12, 1 - exp(-dt * 8))
	var over_bowl := Vector2(lip.x - c.x, lip.z - c.z).length() < 0.21 * bs
	var on := over_it and over_bowl and tilt > (0.98 if fluid else 1.1)
	if on: lip += Vector3(sin(t * 34.0), cos(t * 29.0), 0) * (0.0015 if fluid else 0.004)
	_hold()
	me.a.look_at_point = tool.position
	if fluid:
		var top := c + Vector3(0, level(amt) + 0.004, 0)
		stream.pour(dt, on, lip_now(), top, 0.085 * bs, Vector3(-side * 0.07, 0, 0))
		if on and stream.down >= 1.0:
			amt = minf(1.0, amt + dt * 0.50)
			_pool(amt)
			spill -= dt
			if spill <= 0.0:
				spill = 0.11
				Sfx.play("pour", 1.0 + amt * 0.4, -8)
				Sfx.buzz(12, 0.2)
				h.fx.burst(stream.land + Vector3(0, 0.02, 0), ["ball:" + WET[id][2]], 2, 0.50, 5.0, 0.030, 0.20)
	elif on:
		let_go -= dt
		if let_go <= 0.0 and pile.size() < slots.size():
			let_go = 1.7 / slots.size()
			var b := Data.prop(FOOD[id][0], 1.30)
			h.serve(bowl, b)
			var to := bowl.global_transform.orthonormalized() * ((bowl.get_meta("mouth") as Vector3) + slots[pile.size()])
			var from := lip_now() + Vector3(-side * 0.01, 0, randf_range(-0.03, 0.03))
			b.rotation = Vector3(randf_range(-0.7, 0.7), randf() * TAU, randf_range(-0.7, 0.7))
			b.global_position = from
			pile.append(b)
			falling.append([b, from, to, 0.0, 0.34, Vector3(randf(), randf(), randf()) * 9.0])
		amt = float(pile.size()) / slots.size()
		if fmod(t, 0.14) < dt: Sfx.play("rattle", 1.3, -14)
	h.bar.value = amt
	if amt >= 1.0 and falling.is_empty() and here and (stream == null or stream.full <= 0.0):
		step = 2
		eat()
## Every bite makes the topmost pieces smaller until they are gone; a drink sinks and draws in.
func _shrink(dt: float) -> void:
	eaten = minf(1.0, eaten + dt / (BITES * BITE))
	if fluid: return _pool(1.0 - eaten)
	var n := pile.size()
	for i in n:
		var b := pile[i]
		if not is_instance_valid(b): continue
		var from := float(n - 1 - i) / (n + 2.0)
		var k := clampf((eaten - from) * (n + 2.0) / 3.0, 0.0, 1.0)
		b.scale = Vector3.ONE * 1.30 * maxf(0.001, 1.0 - floorf(k * 4.0 + 0.001) * 0.15)      # bitten away in four nibbles
		b.visible = k < 1.0
func eat() -> void:
	h.bar.visible = false
	h.tip.text = ""
	var out := tool.create_tween().set_parallel()
	out.tween_property(tool, "position", tool.position + Vector3(side * 1.5, 1.3, 0), 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	out.chain().tween_callback(tool.queue_free)
	if id != "water" and (id != "food_kibble" or State.have(id) > 1): State.use(id)
	if Vector2(me.position.x - place.x, me.position.z - place.z).length() > 0.16:      # somebody stood in the way on the walk here
		_come(false)
		for i in 30:
			if here: break
			if not await wait(0.1): return
		if Vector2(me.position.x - place.x, me.position.z - place.z).length() > 0.16:
			me.stop()
			me.hop_to(place)
			if not await wait(0.8): return
			me.look_to(mouth())
	for i in 20:                                    # it never eats facing away
		if absf(angle_difference(me.rotation.y, me.turn_to)) < 0.05 and me._pivot == "": break
		if not await wait(0.08): return
	me.a.look_at_point = mouth()                    # a good look first
	me.a.mood = "purr_bliss" if not loved else "starry_awe"
	if not await wait(0.40): return
	me.a.look_at_point = Vector3.INF
	me.a.play("chew", 0.62)                         # the head goes down slowly, then the jaw works
	if not await wait(0.62): return
	me.a.mood = "purr_bliss"
	eaten = 0.0
	for i in BITES:
		if not await wait(BITE * 0.45): return
		Sfx.play("bubble" if fluid else "crunch", randf_range(0.9, 1.1), -6)
		Sfx.buzz(22, 0.35)
		h.fx.burst(mouth() + Vector3(0, 0.13, 0.06), ["ball:" + (WET[id][2] if fluid else FOOD[id][2])], 2 if fluid else 3, 0.7, 6, 0.034, 0.40)
		if not await wait(BITE * 0.55): return
	h.clear_dish(bowl)
	pile.clear()
	fluid = null
	eaten = -1.0
	if id == "water":
		State.care(1, 60, me.c)
		State.note("watered")
	else: _fed()
	me.a.play("lick", 0.55)                         # up again, tongue round the whiskers
	if not await wait(2.0): return
	if State.discover(me.c, "food", id):
		me.a.mood = "starry_awe"
		me.say(id + "+ic_love", 3.0, true)
		Main.me.toast("%s's favourite dinner!" % me.c.name, id, 2.6)
	elif me.star(): me.speak(["dobro", "hvala"].pick_random(), 3.0, true)
	h.finish("ic_love", h.cheer(me, loved))
func _fed() -> void:
	var v := float(Data.items[id].get("val", 30))
	State.care(0, v, me.c)
	State.care(4, 6 if v > 50 else 2, me.c)
	if id == "food_cocoa": State.care(1, 25, me.c)
	if loved: State.bond(me.c, 2)
	State.note("fed", id)
