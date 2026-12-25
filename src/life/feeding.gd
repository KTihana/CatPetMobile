extends "res://src/life/scene.gd"
## Dinner in four steps: trot to the bowl, pour real pieces, eat the pile down, lick the whiskers.
const FOOD := {"food_kibble": ["bit_kibble", 27, "brown"], "food_tuna": ["bit_tuna", 15, "peach"], "food_salmon": ["bit_salmon", 11, "peach"], "food_cake": ["bit_cake", 14, "yellow"], "food_sushi": ["bit_sushi", 11, "white"], "treat_fish": ["bit_fish", 9, "gold"]}
const LIP := {"food_kibble": 0.34, "food_tuna": 0.11, "food_salmon": 0.06, "food_cake": 0.12, "food_sushi": 0.09, "food_milk": 0.24, "water": 0.29}
var id := ""
var bowl: Node3D
var tool: Node3D
var pile: Array[Node3D] = []
var falling := []                 # [node, from, to, t, secs, spin]
var slots: Array[Vector3] = []
var fluid: Node3D
var stream: Node3D
var let_go := 0.0
var bs := 1.0
var here := false
var loved := false
func begin() -> void:
	var wet := id in ["water", "food_milk"]
	bowl = h.drink if id == "water" else h.dish
	h.clear_dish(bowl)
	bs = bowl.get_meta("mouth_r", 0.25) / 0.25
	loved = id == State.fav(me.c, "food")
	var c: Vector3 = mouth()
	var mid: Vector3 = c.lerp(bowl.get_meta("stand"), 0.42)
	view = [mid + Vector3(0, 2.0, 4.9), mid + Vector3(0, 0.62, 0), 42]
	if wet:
		fluid = Data.prop("fluid_water" if id == "water" else "fluid_milk", bs)
		fluid.scale = Vector3.ONE * 0.01
		h.serve(bowl, fluid)
		stream = Data.solid("cyl", "sky" if id == "water" else "white", Vector3(0.045, 1, 0.045))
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
	tool = Data.prop("jug" if id == "water" else id, 1.45)
	add_child(tool)
	tool.position = c + Vector3(0.75, 1.15, 0.25)
	UI.pop.call_deferred(h.tip)
	h.tip.text = "Hold it over the bowl"
	h.show_bar(UI.SKY if id == "water" else UI.GOLD)
	step = 1
	me.a.mood = "starry_awe" if loved else "ecstatic" if way("cutesy") else "focused_hunt"
	if loved: me.a.emote("sparkle")
	place = bowl.get_meta("stand") if me.stage() else bowl.get_meta("stand") + (c - bowl.get_meta("stand")).normalized() * 0.18
	place.y = 0
	var back: Vector3 = ((place - c) * Vector3(1, 0, 1)).normalized()
	me.walk_to(me.edge_near(place + back * 0.36), func() -> void:             # waits a step back until the bowl is full
		me.look_to(c)
		me._pivot_then(func() -> void:
			me.a.mood = "starry_awe" if loved else "focused_hunt"
			here = true), not way("goth_grunge"))
var place := Vector3.ZERO
var near_ := false
func way(k: String) -> bool: return me.way.get("main", "") == k
func mouth() -> Vector3: return bowl.position + bowl.basis.orthonormalized() * (bowl.get_meta("mouth") as Vector3)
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
	if step != 1 or not is_instance_valid(tool): return
	var c := mouth()
	var lip: float = LIP[id] * 1.45
	var rest := c + Vector3(0.78, 1.10 + 0.03 * sin(t * 2.0), 0.2)
	var q := rest
	var over_it := false
	if h.hold:
		q = finger_on(Plane(Vector3.BACK, c.z + 0.15))
		q.y = maxf(q.y, c.y + 0.45)
		over_it = Vector2(q.x - c.x, q.y - c.y - 0.6).length() < 0.95 and absf(q.x - c.x) < 0.75
		if over_it: q = c + Vector3(lip * 0.80, 0.46 + lip * 0.35, 0.02)
	tool.position = tool.position.lerp(q, 1 - exp(-dt * 11))
	var solid_plate := id in ["food_salmon", "food_cake", "food_sushi", "food_tuna"]
	tool.rotation.z = lerp_angle(tool.rotation.z, (1.45 if solid_plate else 2.0) if over_it else 0.16, 1 - exp(-dt * 8))
	var on := over_it and tool.rotation.z > 1.1
	if on: tool.position += Vector3(sin(t * 34.0), cos(t * 29.0), 0) * 0.004
	me.a.look_at_point = tool.position
	if fluid:
		stream.visible = on
		if on:
			amt = minf(1.0, amt + dt * 0.62)
			var y0 := tool.to_global(Vector3(0, LIP[id], 0) / 1.0)
			stream.position = Vector3(c.x, (y0.y + c.y) / 2 + 0.02, c.z)
			stream.scale = Vector3(0.045 + 0.010 * sin(t * 40), maxf(0.05, y0.y - c.y), 0.045)
			fluid.position = (bowl.get_meta("mouth") as Vector3) + Vector3(0, (0.040 + 0.062 * amt) * bs, 0)
			fluid.scale = Vector3(1, 1, 1) * bs * lerpf(0.66, 0.98, amt)
			if fmod(t, 0.12) < dt:
				Sfx.play("pour", 1.0 + amt * 0.4, -8)
				Sfx.buzz(12, 0.2)
				h.fx.burst(c + Vector3(0, 0.12, 0), ["ball:sky" if id == "water" else "ball:white"], 1, 0.5, 6, 0.045, 0.35)
	elif on:
		let_go -= dt
		if let_go <= 0.0 and pile.size() < slots.size():
			let_go = 1.7 / slots.size()
			var b := Data.prop(FOOD[id][0], 1.30)
			h.serve(bowl, b)
			var to := bowl.global_transform.orthonormalized() * ((bowl.get_meta("mouth") as Vector3) + slots[pile.size()])
			var from := tool.to_global(Vector3(randf_range(-0.03, 0.03), LIP[id], 0))
			b.rotation = Vector3(randf_range(-0.7, 0.7), randf() * TAU, randf_range(-0.7, 0.7))
			b.global_position = from
			pile.append(b)
			falling.append([b, from, to, 0.0, 0.34, Vector3(randf(), randf(), randf()) * 9.0])
		amt = float(pile.size()) / slots.size()
		if fmod(t, 0.14) < dt: Sfx.play("rattle", 1.3, -14)
	h.bar.value = amt
	if amt >= 1.0 and falling.is_empty() and here:
		step = 2
		eat()
func eat() -> void:
	h.bar.visible = false
	h.tip.text = ""
	if stream: stream.visible = false
	var tw := tool.create_tween()
	tw.tween_property(tool, "position", tool.position + Vector3(1.6, 1.4, 0), 0.4).set_ease(Tween.EASE_IN)
	tw.tween_callback(tool.queue_free)
	if id != "water" and (id != "food_kibble" or State.have(id) > 1): State.use(id)
	me.a.look_at_point = Vector3.INF
	me.walk_to(place, func() -> void:
		me.turn_to = bowl.get_meta("yaw")
		me._pivot_then(func() -> void: near_ = true))
	for i in 40:
		if near_ and me._pivot == "": break
		if not await wait(0.1): return
	me.stop()
	if Vector2(me.position.x - place.x, me.position.z - place.z).length() > 0.16:       # somebody sat in the way: over it goes
		me.hop_to(place)
		if not await wait(0.75): return
	me.turn_to = bowl.get_meta("yaw")
	for i in 20:                                    # it never eats facing away
		if absf(angle_difference(me.rotation.y, me.turn_to)) < 0.06 and me._pivot == "": break
		me.turn_to = bowl.get_meta("yaw")
		if not await wait(0.08): return
	me.rotation.y = bowl.get_meta("yaw")
	me._pivot = ""
	me.a.play("chew", 0.45)                       # the head comes down slowly, then the jaw works
	me.a.mood = "purr_bliss"
	if not await wait(0.5): return
	var bites := 8
	for i in bites:
		me.a.mouth = 0.55
		if not await wait(0.2): return
		me.a.mouth = 0.0
		Sfx.play("bubble" if fluid else "crunch", randf_range(0.9, 1.1), -6)
		Sfx.buzz(22, 0.35)
		if fluid:
			fluid.position.y -= 0.0075 * bs
			fluid.scale *= 0.965
			h.fx.burst(mouth() + Vector3(0, 0.12, 0.05), ["ball:sky" if id == "water" else "ball:white"], 2, 0.6, 6, 0.04, 0.35)
		else:
			for k in ceili(float(slots.size()) / bites):
				if pile.is_empty(): break
				pile.pop_back().queue_free()
			h.fx.burst(mouth() + Vector3(0, 0.14, 0.06), ["ball:" + FOOD[id][2]], 4, 0.9, 6, 0.038, 0.45)
		if not await wait(0.26): return
	if fluid:
		h.clear_dish(bowl)
		fluid = null
	State.care(1, 60, me.c) if id == "water" else _fed()
	me.a.play("lick", 0.35)
	me.a.mood = "purr_bliss"
	if not await wait(1.7): return
	if State.discover(me.c, "food", id):
		me.a.mood = "starry_awe"
		me.say(id, 3.0, "My favourite!")
		Main.me.toast("%s's favourite dinner!" % me.c.name, id, 2.6)
	h.finish("ic_love", h.cheer(me, loved))
func _fed() -> void:
	var v := float(Data.items[id].get("val", 30))
	State.care(0, v, me.c)
	State.care(4, 6 if v > 50 else 2, me.c)
	if loved: State.bond(me.c, 2)
