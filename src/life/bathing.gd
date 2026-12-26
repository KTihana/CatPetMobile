extends "res://src/life/scene.gd"
## A bath in the claw-foot tub: hop in, foam, rinse, hop out, shake, fluff.
const FLOOR := 0.15
const LEVEL := 0.50
const RIM := 0.60
var tub: Node3D
var water: Node3D
var tool: Node3D
var foam: Array[Node3D] = []
var soap := []                    # floating bubbles [node, velocity, life]
var drops := []                   # [node, velocity]
var hidden: Array[Node3D] = []
var rub := 0.0
var shakes := 0
var shaking := 0.0
var spot := Vector3.ZERO
func begin() -> void:
	step = 0
	spot = _place()
	view = [spot + Vector3(0, 1.75, 4.9), spot + Vector3(0, 0.72, 0), 38]
	me.a.mood = "grumpy_glare" if me.way.get("main", "") == "goth_grunge" else "teary_pout"
	me.a.emote("sweat")
	h.make_way(spot, 1.75)
	var side := signf(me.position.x) if absf(me.position.x) > 0.1 else 1.0
	me.walk_to(me.edge_near(spot + Vector3(side * 1.5, 0, 0.2)))
	for i in 66:                                    # wait until the floor is free
		if not await wait(0.15): return
		if i in [26, 40, 54]:                              # whoever is still there jumps clear
			for p in h.pets: if not _off(p) and p._hop.is_empty():
				var sd := signf(p.position.x - spot.x + 0.01)
				for w in [Vector3(sd * 1.55, 0, -0.1), Vector3(-sd * 1.55, 0, -0.1), Vector3(sd * 1.5, 0, 0.6), Vector3(-sd * 1.5, 0, 0.6), Vector3(0, 0, -1.3)]:
					var q: Vector3 = p.edge_near(spot + w)
					if Vector2(maxf(absf(q.x - spot.x) - 0.95, 0), maxf(absf(q.z - spot.z) - 0.6, 0)).length() < 0.44: continue
					p.stop()
					p.look_to(q)
					p.hop_to(q)
					break
		if h.pets.all(_off): break
	tub = Data.prop("tub")
	tub.position = spot + Vector3(0, 2.6, 0)
	tub.set_meta("foot", AABB(Vector3(-0.98, 0, -0.56), Vector3(1.8, 0.6, 1.12)))
	add_child(tub)
	h.extra(tub)
	water = MeshInstance3D.new()
	water.mesh = Data.model("tub_water").mesh
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("paint", load("res://assets/models/paint_tub_water.png"))
	water.material_override = m
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tub.add_child(water)
	water.position.y = FLOOR + 0.02
	var tw := create_tween()
	tw.tween_property(tub, "position:y", 0.0, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		Sfx.play("clank", 0.8, -6)
		Sfx.buzz(50)
		h.shake = 0.15)
	tw.tween_property(tub, "scale", Vector3(1.05, 0.92, 1.05), 0.07)
	tw.tween_property(tub, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: Sfx.play("pour", 0.8))
	tw.tween_property(water, "position:y", LEVEL, 0.9)
	if not await wait(1.75): return
	hop_in()
func _off(p: Pet) -> bool: return p._hop.is_empty() and (not p.seat.is_empty() or Vector2(maxf(absf(p.position.x - spot.x) - 0.95, 0), maxf(absf(p.position.z - spot.z) - 0.6, 0)).length() > 0.42)
func _place() -> Vector3:
	for p in [Vector3(0.08, 0, 0.75), Vector3(0.08, 0, 0.95), Vector3(0.3, 0, 0.85), Vector3(-0.2, 0, 0.85), Vector3(0.08, 0, 0.5), Vector3(0.08, 0, 1.15)]:
		if _blockers(p).is_empty(): return p
	var q := Vector3(0.08, 0, 0.9)
	hidden = _blockers(q)
	for n in hidden: n.visible = false               # furniture steps out for the bath and comes back
	return q
func _blockers(p: Vector3) -> Array[Node3D]:
	var o: Array[Node3D] = []
	for s in Pet.solids(h.room):
		if s[5] in o: continue
		for i in 9: for j in 5:
			var v := Vector2(p.x - 0.98 + i * 0.225, p.z - 0.56 + j * 0.28) - (s[0] as Vector2)
			if absf(v.dot(s[1])) < s[3] and absf(v.dot(s[2])) < s[4] and not (s[5] in o): o.append(s[5])
	return o
func inside() -> Vector3:
	var chest: float = float(me.a.S.r) * 0.72 + float(me.a.S.L) * 0.496
	return tub.position + Vector3(0.05, maxf(FLOOR, 0.76 - chest), 0.02)
func hop_in() -> void:
	var foot: Vector3 = me.edge_near(spot + Vector3(signf(me.position.x - spot.x) * 1.42, 0, 0.35))
	me.walk_to(foot, func() -> void:
		me.look_to(tub.position)
		me._pivot_then(func() -> void:
			var q := inside()
			me.seat = {"node": tub, "i": 0, "pos": q}
			me.turn_to = 0.0
			me.hop_to(q, func() -> void:
				Poses.rim = Vector2(0.53 - (q.z - tub.position.z), RIM - q.y + 0.01)
				me.turn_to = 0.0
				me.rotation.y = 0.0
				me.a.play("bath", 0.18)                 # paws land on the rim, hidden by the splash
				splash(16)
				me.a.set_dirt(clampf(1.0 - float(me.c.need[5]) / 100.0 + 0.25, 0.25, 1.0))
				step = 1
				h.tip.text = "Rub to scrub"
				tool = Data.prop("sponge", 1.35)
				tool.position = spot + Vector3(0.7, 1.2, 0.75)
				add_child(tool)
				h.show_bar(UI.PINK), 0.45)))
func splash(n: int) -> void:
	Sfx.play("splash")
	Sfx.buzz(40)
	for i in n: drop(spot + Vector3(randf_range(-0.5, 0.5), LEVEL + 0.1, randf_range(-0.2, 0.3)), Vector3(randf_range(-1.6, 1.6), randf_range(1.6, 3.2), randf_range(-0.4, 1.4)))
func drop(p: Vector3, v: Vector3, sc := 0.0) -> void:
	if drops.size() > 90: return
	var d := Data.prop("drop", sc if sc > 0 else randf_range(0.5, 1.0))
	d.position = p
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(d)
	drops.append([d, v])
func bubble(p: Vector3) -> void:
	if soap.size() > 26: return
	var b := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 24
	sm.rings = 12
	b.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/soap.gdshader")
	m.set_shader_parameter("seed", randf())
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.scale = Vector3.ONE * randf_range(0.07, 0.20)
	b.position = p
	add_child(b)
	soap.append([b, Vector3(randf_range(-0.12, 0.12), randf_range(0.18, 0.40), 0), randf_range(1.4, 3.6)])
func lather() -> void:
	if foam.size() >= 34: return
	var c := me.a.head_pos()
	var r: float = me.a.S.head
	var an := randf_range(0.05, 0.85) * (1.0 if foam.size() % 2 else -1.0)         # a cap of suds on top, never on the face
	var p := c + Vector3(sin(an) * r * 0.98, cos(an) * r * 0.92 + 0.03, randf_range(-0.16, -0.04))
	var cap: bool = foam.size() % 3 == 0
	if foam.size() % 3 == 1: p = tub.position + Vector3(randf_range(-0.52, 0.52), LEVEL + 0.02, randf_range(-0.10, 0.33))
	elif foam.size() % 3 == 2: p = me.position + Vector3(randf_range(-0.30, 0.30), randf_range(0.36, 0.48), 0.20)
	var b := Data.solid("ball", "white", Vector3.ONE * randf_range(0.12, 0.24))
	b.position = p
	if cap: b.set_meta("cap", p - c)               # rides along on the head
	add_child(b)
	foam.append(b)
	var s := b.scale
	b.scale = s * 0.1
	b.create_tween().tween_property(b, "scale", s, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func drag(rel: Vector2) -> void:
	if step == 1:
		var c := at(me.a.head_pos() - Vector3(0, 0.25, 0))
		if h.finger.distance_to(c) > h.size().y * 0.20: return
		amt += rel.length() * 0.00026
		rub += rel.length()
		if rub > 85:
			rub = 0
			lather()
			if randi() % 2: bubble(tool.position + Vector3(randf_range(-0.2, 0.2), 0.1, 0.1))
			if randi() % 3 == 0: Sfx.play("bubble", randf_range(0.9, 1.4), -6)
			if randi() % 16 == 0: me.talk(["ask", "sad"].pick_random())
			me.a.set_dirt(maxf(0.0, (1.0 - amt) * 0.6))
	elif step == 4 and rel.length() > 9 and shaking <= 0.0: shake_dry()
func shaken() -> void: if step == 4 and shaking <= 0.0: shake_dry()
func shake_dry() -> void:
	shakes += 1
	h.bar.value = shakes / 3.0
	shaking = 0.95
	me.a.play("shake", 0.08)
	me.a.mood = "dizzy_woozy" if shakes == 2 else "shocked_comic"
	Sfx.play("rattle", 0.8, -4)
	Sfx.buzz(120, 0.6)
	h.tip.text = ""
func tick(dt: float) -> void:
	t += dt
	for q in soap.duplicate():
		q[2] -= dt
		q[0].position += (q[1] + Vector3(sin(t * 2.2 + q[1].y * 40) * 0.10, 0, 0)) * dt
		if q[2] <= 0:
			if randi() % 3 == 0: Sfx.play("pop", 1.6, -16)
			q[0].queue_free()
			soap.erase(q)
	for q in drops.duplicate():
		q[1] += Vector3.DOWN * 9.0 * dt
		q[0].position += q[1] * dt
		q[0].rotation.z = atan2(q[1].x, -q[1].y) * 0.0 - atan2(q[1].x, absf(q[1].y) + 0.01) * signf(q[1].y) 
		if q[0].position.y < 0.04 or (q[1].y < 0 and is_instance_valid(tub) and step < 4 and q[0].position.y < LEVEL and absf(q[0].position.x - spot.x) < 0.62 and absf(q[0].position.z - spot.z) < 0.4):
			q[0].queue_free()
			drops.erase(q)
	for f in foam: if f.has_meta("cap"): f.position = f.position.lerp(me.a.head_pos() + (f.get_meta("cap") as Vector3), 1.0 - exp(-dt * 30.0))
	if step in [1, 2] and is_instance_valid(tool):
		var q := finger_on(Plane(Vector3.BACK, spot.z + 0.62)) if h.hold else spot + (Vector3(0.80, 1.25, 0.7) if step == 1 else Vector3(0.45, 1.95, 0.25))
		if step == 2: q = Vector3(clampf(q.x, spot.x - 0.7, spot.x + 0.7), maxf(q.y, 1.70), spot.z + 0.12)
		tool.position = tool.position.lerp(q, 1 - exp(-dt * 15))
		if step == 1 and h.hold: tool.rotation.z = sin(t * 11) * 0.12
		h.bar.value = amt
		me.a.look_at_point = tool.position
	if step == 1:
		if fmod(t, 0.7) < dt and foam.size() > 5: bubble(spot + Vector3(randf_range(-0.6, 0.6), LEVEL + 0.12, 0.2))
		if h.hold and amt > 0.3: me.a.mood = "grumpy_glare" if me.way.get("main", "") == "goth_grunge" and amt < 0.7 else "purr_bliss"
		if amt >= 1.0:
			step = 2
			amt = 0.0
			tool.queue_free()
			tool = Data.prop("shower", 1.35)
			tool.position = spot + Vector3(0.6, 2.8, 0.2)
			add_child(tool)
			h.tip.text = "Hold to rinse"
			h.show_bar(UI.SKY)
			me.a.set_dirt(0)
	elif step == 2:
		if h.hold:
			amt += dt * 0.42
			me.a.mood = "sleepy_drowsy"
			for i in 2: drop(tool.position + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.10, 0.10)), Vector3(randf_range(-0.2, 0.2), -2.6, 0), 0.6)
			if fmod(t, 0.10) < dt:
				Sfx.play("pour", 1.2, -10)
				Sfx.buzz(12, 0.15)
				if foam.size():
					var f: Node3D = foam.pop_front()
					var tw := f.create_tween()
					tw.tween_property(f, "position:y", LEVEL, 0.35)
					tw.parallel().tween_property(f, "scale", Vector3.ONE * 0.01, 0.38)
					tw.tween_callback(f.queue_free)
		else: me.a.mood = "teary_pout"
		if amt >= 1.0: hop_out()
	elif step == 4 and shaking > 0.0:
		shaking -= dt
		for i in 3:
			var an := randf() * TAU
			drop(me.position + Vector3(0, randf_range(0.35, 1.1), 0) + Vector3(cos(an), 0, sin(an)) * 0.3, Vector3(cos(an) * 2.8, randf_range(1.0, 2.6), sin(an) * 2.0))
		if shaking <= 0.0:
			me.a.play("sit", 0.2)
			if shakes >= 3: fluff()
			else:
				me.a.mood = "neutral"
				h.tip.text = "Again!"
func hop_out() -> void:
	step = 3
	h.bar.visible = false
	h.tip.text = ""
	if is_instance_valid(tool): tool.queue_free()
	for f in foam: f.queue_free()
	foam.clear()
	var q: Vector3 = me.edge_of(spot + Vector3(0, 0, 0.3))
	me.a.look_at_point = Vector3.INF
	me.seat = {}
	me.turn_to = clampf(atan2(q.x - me.position.x, q.z - me.position.z), -0.9, 0.9)
	splash(10)
	me.hop_to(q, func() -> void:
		me.turn_to = 0.0
		view = [q + Vector3(0, 1.6, 4.6), q + Vector3(0, 0.7, 0), 38]
		me.a.play("sit")
		me.a.mood = "teary_pout"
		step = 4
		h.show_bar(UI.GOLD)
		h.tip.text = "Swipe or shake to dry!"
		gone(), 0.5)
func gone() -> void:                               # the tub leaves the way it came
	var n := tub
	h.extra(n, false)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.08, 0.85, 1.08), 0.10)
	tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func() -> void: h.fx.burst(n.position + Vector3(0, 0.4, 0), ["ball:white"], 10, 1.6, 1.5, 0.12, 0.6))
	tw.tween_callback(n.queue_free)
	_furniture()
func _furniture() -> void:
	for n in hidden: if is_instance_valid(n): n.visible = true
	hidden.clear()
func _exit_tree() -> void:
	_furniture()
	if is_instance_valid(tub): h.extra(tub, false)
func fluff() -> void:
	step = 9
	h.bar.visible = false
	me.a.squash = 1.22
	Sfx.play("pop", 0.8)
	h.fx.burst(me.top() - Vector3(0, 0.4, 0), ["ic_star", "ball:white"], 16, 2.0, 2.0, 0.16, 0.8)
	State.care(5, 100, me.c)
	State.note("bathed")
	State.bond(me.c, 2)
	me.a.mood = "starry_awe"
	if not await wait(0.7): return
	h.finish("ic_star", h.cheer(me, false))
