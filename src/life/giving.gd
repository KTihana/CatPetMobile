extends "res://src/life/scene.gd"
## A present: it shivers, the lid flies, the thing itself rises into the light, and a card says exactly what it is.
var gift: Node3D
var got: Array                    # [text, icon, id, count]
var prize: Node3D
var beam: MeshInstance3D
var card: Control
var here := false                 # the cat sits beside it, watching
func begin() -> void:
	var p := gift.position
	var side_ := signf(me.position.x - p.x) if absf(me.position.x - p.x) > 0.15 else 1.0      # from the side it is already on
	if absf(p.x + side_) > 1.75: side_ = -side_
	view = [p + Vector3(side_ * 0.42, 1.8, 5.2), p + Vector3(side_ * 0.42, 0.95, 0), 45]
	h.make_way(p, 1.5)
	me.auto = false
	me.walk_to(me.edge_near(p + Vector3(side_ * 1.0, 0, -0.05)), func() -> void:
		me.look_to(p + Vector3(0, 0, 0.45))
		me._pivot_then(func() -> void:
			me.a.play("sit")
			here = true))
	me.a.mood = "starry_awe"
	me.a.look_at_point = p + Vector3(0, 0.4, 0)
	got = h.roll_gift(State.bond_level(me.c) >= 9)
	State.s.gift = State.now()
	var lid: Node3D = gift.get_meta("lid")
	for i in 30:                                      # it trots over first
		if here: break
		if not await wait(0.1): return
	for i in 3:                                       # something is alive in there
		var tw := create_tween()
		for a in [0.10, -0.10, 0.06, 0.0]: tw.tween_property(gift, "rotation:z", a * (0.6 + i * 0.4), 0.06)
		Sfx.play("wood", 1.1 + i * 0.15, -8)
		Sfx.buzz(20 + i * 15)
		if not await wait(0.42): return
	var l0 := lid.position
	Sfx.play("pop", 0.8)
	Sfx.play("gift")
	Sfx.buzz(90)
	h.shake = 0.12
	h.fx.burst(p + Vector3.UP * 0.45, ["ic_star", "ball:yellow", "ball:pink", "ball:sky"], 26, 2.6, 3.5, 0.13)
	var side := 1.0 if p.x < 0.9 else -1.0
	var tl := create_tween()
	tl.tween_method(func(k: float) -> void:
		var y := lerpf(l0.y, 0.0, k) + 5.2 * k * (1.0 - k)
		if k > 0.8: y = absf(sin((k - 0.8) / 0.2 * PI)) * 0.10
		lid.position = Vector3(l0.x + side * 0.42 * minf(k / 0.8, 1.0), y, l0.z - 0.05 * k)
		lid.rotation = Vector3(0, k * 1.2, -side * TAU * minf(k / 0.8, 1.0)), 0.0, 1.0, 0.85)
	tl.tween_callback(func() -> void: Sfx.play("wood", 1.3, -6))
	beam = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 2.6)
	beam.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/beam.gdshader")
	beam.material_override = m
	beam.position = p + Vector3(0, 1.45, -0.30)
	add_child(beam)
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("power", v), 0.0, 0.55, 0.5)
	prize = Node3D.new()
	add_child(prize)
	var id: String = got[2]
	var model := "coins" if id == "coins" else id
	model = Data.worn(model)
	if Data.has_mesh(model):
		var b := Data.bounds(model)
		var k := 0.56 / maxf(0.05, maxf(b.size.x, maxf(b.size.y, b.size.z)))
		var n := Data.prop(model, k)
		n.position = -b.get_center() * k
		prize.add_child(n)
	else:
		var s: Sprite3D = h.fx.sprite(got[1], 0.6)
		s.no_depth_test = false
		prize.add_child(s)
	prize.position = p + Vector3(0, 0.15, 0)
	prize.scale = Vector3.ONE * 0.05
	var tp := create_tween().set_parallel()
	tp.tween_property(prize, "position:y", maxf(1.45, me.top().y + 0.42), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tp.tween_property(prize, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	me.a.look_at_point = p + Vector3(0, 1.5, 0.3)
	if not await wait(1.25): return
	Sfx.play("win", 1.0, -6)
	step = 5
	show_card()
func show_card() -> void:
	var it: Dictionary = Data.items.get(got[2], {})
	var kind: String = "Lucky find" if got[2] == "coins" else {"food": "New snack", "toy": "New toy", "bowl": "New bowl", "furn": "New furniture", "bed": "New bed", "trinket": "New trinket", "plant": "New plant", "poster": "New poster"}.get(it.get("cat", ""), "New outfit" if it.get("cat", "") in Data.SLOTS else "New for the room")
	var rows := []
	var ic := UI.image(got[1], 150)
	var tx := UI.column([UI.label(kind, 38, UI.ROSE), UI.wrap(UI.label(got[0], 58), 520)], 2)
	if int(got[3]) > 1 and got[2] != "coins": tx.add_child(UI.label("×%d" % int(got[3]), 44, UI.DIM))
	rows.append(UI.row(([ic] if ic.texture else []) + [tx], 26))
	rows.append(UI.button("Collect", collect, UI.GOLD, 60, "ic_gift"))
	card = h.bottom(UI.panel(UI.column(rows, 20)), 70)
	UI.pop.call_deferred(card)
func collect() -> void:
	if step != 5: return
	step = 6
	if is_instance_valid(card): card.queue_free()
	Sfx.play("coin" if got[2] == "coins" else "buy")
	Sfx.buzz(50)
	var tw := create_tween().set_parallel()
	tw.tween_property(prize, "position:y", 2.6, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(prize, "scale", Vector3.ONE * 0.05, 0.35)
	tw.tween_method(func(v: float) -> void: (beam.material_override as ShaderMaterial).set_shader_parameter("power", v), 0.55, 0.0, 0.35)
	h.fx.burst(prize.position, ["ic_coin" if got[2] == "coins" else "ic_star"], 14, 2.0, 3, 0.18)
	h.gift_done()
	h.finish("ic_star", h.cheer(me, true))
func _exit_tree() -> void:
	if is_instance_valid(card): card.queue_free()
func tick(dt: float) -> void:
	t += dt
	if is_instance_valid(prize): prize.rotation.y += dt * 1.3
	if is_instance_valid(beam) and step >= 0: beam.look_at(Vector3(h.cam.global_position.x, beam.global_position.y, h.cam.global_position.z), Vector3.UP, true)
