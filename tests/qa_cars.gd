extends Node
## Die-cast cars, packs, minis, cups, medals and the capsule machine, large:  --test=qa_cars -- --sheet=cars,rare,packs,minis,cups,medals,machine,buddy,shelf
var st: Screen
var fl: Node3D
func _ready() -> void:
	Main.me.fade.color.a = 0
	State.light_mood(State.MOODS.afternoon)
	var want := "cars,rare,packs,minis,cups,medals,machine,buddy,shelf"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--sheet="): want = a.trim_prefix("--sheet=")
	for k in want.split(","): await call(k)
	get_tree().quit()
func begin() -> void:
	if st: st.queue_free()
	st = Screen.new()
	add_child(st)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("ead9c2")
	st.add_child(e)
	fl = Data.tiled("floor_wood", Rect2(-6, -6, 12, 12))
	fl.rotation.x = -PI / 2
	st.add_child(fl)
func snap() -> Image:
	for i in 3: await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()
func save(t: Array, cols: int, n: String) -> void:
	var w: int = t[0].get_width()
	var h: int = t[0].get_height()
	var im := Image.create(w * cols, h * ceili(float(t.size()) / cols), false, t[0].get_format())
	for i in t.size(): im.blit_rect(t[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	if im.get_width() > 2000: im.resize(2000, im.get_height() * 2000 / im.get_width(), Image.INTERPOLATE_LANCZOS)
	im.save_png("res://evidence/qa_v3_cars_%s.png" % n)
## One prop from one side; way is where the camera stands.
func shot(id: String, way: Vector3, fill := 1.0, turn := 0.0) -> Image:
	var n := Data.prop(id)
	st.add_child(n)
	n.rotation.y = turn
	var b := Data.bounds(id)
	fl.position.y = b.position.y - 0.0005
	fl.visible = b.position.y > -0.02
	var c := n.transform * b.get_center()
	st.aim(c + way.normalized() * b.size.length() * 0.5 * 6.2 * fill, c, 18)
	var im := await snap()
	n.free()
	return im
const CARS := ["rx7", "r34", "miata", "f40", "959"]
const WAYS := [Vector3(-0.75, 0.38, 1.0), Vector3(0.0, 0.08, 1.0), Vector3(0.80, 0.42, -1.0), Vector3(-1.0, 0.16, 0.0), Vector3(1.0, 0.22, 0.0), Vector3(-0.35, 1.1, 0.55)]
func cars() -> void:
	begin()
	for k in CARS:
		var t := []
		for w in WAYS: t.append(await shot("car_" + k, w, 0.78))
		save(t, 3, k)
func rare() -> void:
	begin()
	var t := []
	for k in CARS: for w in [WAYS[0], WAYS[2]]: t.append(await shot("car_%s_rare" % k, w, 0.78))
	save(t, 4, "rare")
func packs() -> void:
	begin()
	var t := []
	for k in CARS: t.append(await shot("card_" + k, Vector3(-0.28, 0.14, 1.0), 0.95))
	t.append(await shot("card_f40", Vector3(-1.0, 0.25, 0.7), 0.95))
	save(t, 3, "packs")
func many(ids: Array, w: Vector3, cols: int, n: String, fill := 0.95) -> void:
	begin()
	var t := []
	for id in ids: t.append(await shot(id, w, fill))
	save(t, cols, n)
func minis() -> void: await many(Data.items.keys().filter(func(i): return i.begins_with("mini_")), Vector3(-0.30, 0.22, 1.0), 5, "minis")
func cups() -> void: await many(["trophy_crashy", "trophy_tower", "trophy_zoomies", "trophy_duel"], Vector3(-0.25, 0.20, 1.0), 4, "cups")
func medals() -> void: await many(["medal_crashy", "medal_tower", "medal_zoomies", "medal_duel", "plaque_cars"], Vector3(-0.2, 0.1, 1.0), 5, "medals")
func machine() -> void:
	begin()
	var g = load("res://src/screens/gacha.gd")
	var m: Node3D = g.machine()
	st.add_child(m)
	var t := []
	for w in [Vector3(0, 0.12, 1.0), Vector3(-0.8, 0.3, 1.0), Vector3(0.9, 0.5, 0.8)]:
		st.aim(Vector3(0, 1.12, 0) + w.normalized() * 8.0, Vector3(0, 1.12, 0), 20)
		t.append(await snap())
	m.free()
	var a: Node3D = g.half(false)
	var b: Node3D = g.half(true)
	g.tint(a, Color("ff8ab0"))
	g.tint(b, Color("ff8ab0"))
	st.add_child(a)
	st.add_child(b)
	fl.visible = false
	b.position.y = 0.22
	b.rotation.z = -0.35
	st.aim(Vector3(-0.3, 0.6, 3.0), Vector3(0, 0.1, 0), 20)
	t.append(await snap())
	save(t, 4, "machine")
func buddy() -> void:
	begin()
	var t := []
	t.append(await shot("buddy_star", Vector3(-0.3, 0.1, 1.0)))
	for q in [[0, "sit"], [4, "stand"], [6, "loaf"]]:
		var c := Cat3D.make(q[0], 2, {"back": "buddy_star"})
		st.add_child(c)
		c.free_phase = false
		c.play(q[1], 0)
		c.rotation.y = -0.4
		fl.position.y = 0
		fl.visible = true
		st.aim(Vector3(0.2, 1.4, 6.0), Vector3(0.2, 0.75, 0), 24)
		await get_tree().create_timer(0.4).timeout
		t.append(await snap())
		c.free()
	save(t, 4, "buddy")
## As they will be lived with: on a desk at furniture scale, packs on the wall.
func shelf() -> void:
	if st: st.queue_free()
	await get_tree().process_frame
	st = Screen.new()
	add_child(st)
	const X := 1.05
	var things := [{"id": "desk_wood", "x": X, "z": -1.05, "r": 0.0}]
	for i in 5: things.append({"id": "car_" + CARS[i], "x": X + [-0.52, 0.0, 0.52, -0.27, 0.27][i], "z": -0.86 if i < 3 else -1.22, "r": 0.35, "y": 0.87})
	for i in 5: things.append({"id": "card_" + CARS[i], "x": 0.15 + i * 0.45, "z": -1.5, "y": 1.18, "wall": 1})
	things.append({"id": "medal_tower", "x": 0.55, "y": 2.2})
	things.append({"id": "plaque_cars", "x": 1.55, "y": 2.2})
	for t in things: assert(Data.items.has(t.id), t.id)
	var r := Room.new()
	st.add_child(r)
	r.build({"wall": "wall_stripe", "floor": "floor_wood", "curtain": "", "lights": "", "things": things})
	st.aim(Vector3(0.75, 1.75, 2.9), Vector3(0.95, 1.35, -1.2), 34)
	await get_tree().create_timer(0.3).timeout
	(await snap()).save_png("res://evidence/qa_v3_cars_shelf.png")
func f40() -> void:
	begin()
	var t := []
	for w in WAYS: t.append(await shot("car_f40", w, 0.78))
	save(t, 3, "f40")
