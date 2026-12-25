extends Node
## Close-up sheets for looking at the art:  --test=qa_shots -- --only=expressions,turnaround,walk
var stage3: Node3D
var cam: Camera3D
func _ready() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.trim_prefix("--only=")
	Main.me.fade.color.a = 0
	State.light_mood(State.MOODS.afternoon)
	for k in only.split(",") if only != "" else ["expressions", "turnaround", "walk"]: await call(k)
	get_tree().quit()
func begin(bg := Color("e9dcc8")) -> void:
	if stage3: stage3.queue_free()
	stage3 = Screen.new()
	add_child(stage3)
	cam = stage3.cam
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = bg
	stage3.add_child(e)
func look(from: Vector3, to: Vector3, fov: float) -> void: stage3.aim(from, to, fov)
func snap() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()
func save(tiles: Array, cols: int, name_: String) -> void:
	var w: int = tiles[0].get_width()
	var h: int = tiles[0].get_height()
	var im := Image.create(w * cols, h * int(ceil(float(tiles.size()) / cols)), false, tiles[0].get_format())
	for i in tiles.size(): im.blit_rect(tiles[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	im.save_png("res://evidence/%s.png" % name_)
func expressions() -> void:
	begin()
	var t := []
	var ks := [0, 4]
	var i := 0
	for f in Cat3D.FACES.keys() + ["neutral", "starry_awe"]:
		var c := Cat3D.make(ks[0] if i < 14 else ks[1], 2)
		stage3.add_child(c)
		c.free_phase = false
		c.play("sit", 0)
		c.mood = f
		await get_tree().create_timer(0.7).timeout
		c._blink = 9.0
		c._bt = -1.0
		var h := c.head_pos()
		look(h + Vector3(0.55, 0.12, 3.0), h + Vector3(0, 0.02, 0), 25)
		await get_tree().create_timer(0.12).timeout
		t.append(await snap())
		c.queue_free()
		i += 1
	save(t, 4, "qa_expressions")
func turnaround() -> void:
	begin()
	var t := []
	for k in [0, 4]:
		var c := Cat3D.make(k, 2)
		stage3.add_child(c)
		c.free_phase = false
		c.play("stand", 0)
		look(Vector3(0, 1.25, 5.4), Vector3(0, 0.72, 0), 24)
		for y in [0.0, -0.7, -1.57, PI]:
			c.rotation.y = y
			await get_tree().create_timer(0.35).timeout
			c._bt = -1.0
			await get_tree().process_frame
			t.append(await snap())
		c.queue_free()
	save(t, 4, "qa_turnaround")
## Every pose from three sides, big enough to see a pinch.
func poses() -> void:
	begin()
	var t := []
	stage3.add_child(Data.solid("box", "ink", Vector3(4, 0.012, 0.012)))
	for a in ["sit", "loaf", "sleep", "groom", "stretch", "roll", "tumble", "happy", "eat", "bat", "crouch", "run"]:
		var c := Cat3D.make(0, 2)
		stage3.add_child(c)
		c.free_phase = false
		c.play(a, 0)
		look(Vector3(0, 1.3, 6.2), Vector3(0, 0.60, 0), 22)
		for y in [-0.7, -PI / 2, 2.4]:
			c.rotation.y = y
			c.phase = 0.4
			await get_tree().create_timer(0.12).timeout
			t.append(await snap())
		c.queue_free()
	save(t, 9, "qa_poses")
func room_day_night() -> void:
	begin()
	var r := Room.new()
	stage3.add_child(r)
	r.build({"wall": "wall_paint", "floor": "floor_wood", "curtain": "cur_pink", "lights": "light_warm", "things": [{"id": "bed_basket", "x": -1.35, "z": -0.55, "r": 0.3}]})
	var a := Cat3D.make(0, 2, {"body": "knit", "head": "headphones"})
	var b := Cat3D.make(4, 2, {"head": "helm_senna"})
	var s := Cat3D.make(4, 2)
	for q in [[a, Vector3(0.10, 0, 0.55), 0.15, "sit"], [b, Vector3(1.45, 0, 0.2), -0.45, "sit"], [s, Vector3(-1.35, 0.22, -0.55), 0.5, "sleep"]]:
		stage3.add_child(q[0])
		q[0].position = q[1]
		q[0].rotation.y = q[2]
		q[0].play(q[3], 0)
	b.mood = "smug_mischief"
	look(Vector3(0.25, 2.35, 7.4), Vector3(-0.1, 1.55, 0), 38)
	var t := []
	for k in [[MOODS_[0]], [MOODS_[1]], [MOODS_[2]], [MOODS_[3]]]:
		State.light_mood(State.MOODS[k[0]])
		await get_tree().create_timer(0.7).timeout
		t.append(await snap())
	save(t, 2, "qa_room_day_night")
	State.light_mood(State.MOODS.afternoon)
const MOODS_ := ["morning", "afternoon", "sunset", "night"]
## Any props: --only=props --ids=a,b,c
func props() -> void:
	begin(Color("d9c6b4"))
	var ids := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bias="): stage3.sun.shadow_bias = float(a.trim_prefix("--bias="))
		if a.begins_with("--nb="): stage3.sun.shadow_normal_bias = float(a.trim_prefix("--nb="))
	if "--noshadow" in OS.get_cmdline_user_args(): for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false): l.shadow_enabled = false
	for a in OS.get_cmdline_user_args(): if a.begins_with("--ids="): ids = a.trim_prefix("--ids=")
	var fl := Data.tiled("floor_wood", Rect2(-6, -6, 12, 12))
	fl.rotation.x = -PI / 2
	stage3.add_child(fl)
	var t := []
	for id in ids.split(","):
		if not Data.has_mesh(id): continue
		var n := Data.prop(id)
		stage3.add_child(n)
		var b := Data.bounds(id)
		fl.position.y = b.position.y - 0.001
		fl.visible = b.position.y > -0.01 or b.size.y < 0.6
		var c := b.get_center()
		var r := b.size.length() * 0.5
		look(c + Vector3(0.45, 0.45, 1.0).normalized() * r * 5.0, c, 25)
		await get_tree().create_timer(0.12).timeout
		t.append(await snap())
		n.queue_free()
	var out := "qa_props"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	save(t, mini(5, t.size()), out)
func cats() -> void:
	begin()
	var t := []
	for st in 3:
		for k in 8:
			var c := Cat3D.make(k, st)
			stage3.add_child(c)
			c.free_phase = false
			c.play("sit" if k % 2 else "stand", 0)
			c.rotation.y = -0.6
			look(Vector3(0, 1.3, 5.6), Vector3(0, 0.72, 0), 21)
			await get_tree().create_timer(0.25).timeout
			t.append(await snap())
			c.queue_free()
	save(t, 8, "qa_cats")
func helmets() -> void:
	begin()
	var t := []
	for h in [["helm_senna", 0], ["helm_schumi", 4], ["helm_max", 2], ["helm_kimi", 5], ["helm_charles", 3]]:
		for y in [-0.5, -PI / 2, 2.6]:
			var c := Cat3D.make(h[1], 1 if y > 0 else 2, {"head": h[0]})
			stage3.add_child(c)
			c.free_phase = false
			c.play("sit", 0)
			c.rotation.y = y
			c.mood = "grumpy_glare" if y < -1 else "neutral"
			await get_tree().create_timer(0.4).timeout
			var p := c.head_pos()
			look(p + Vector3(0, 0.55, 3.6), p + Vector3(0, 0.05, 0), 24)
			await get_tree().create_timer(0.08).timeout
			t.append(await snap())
			c.queue_free()
	save(t, 6, "qa_helmets")
func outfit() -> void:
	begin()
	var t := []
	for k in [0, 4]:
		for q in [["stand", -0.6], ["sit", 0.4], ["walk", -PI / 2], ["sleep", 0.5]]:
			var c := Cat3D.make(k, 2, {"body": "knit", "head": "headphones" if k == 0 else "helm_senna"})
			stage3.add_child(c)
			c.free_phase = false
			c.play(q[0], 0)
			c.phase = 0.3
			c.rotation.y = q[1]
			look(Vector3(0, 1.4, 5.6), Vector3(0, 0.70, 0), 24)
			await get_tree().create_timer(0.35).timeout
			t.append(await snap())
			c.queue_free()
	save(t, 4, "qa_outfit")
func walk() -> void:
	begin()
	var t := []
	var line := Data.solid("box", "ink", Vector3(4, 0.012, 0.012))
	stage3.add_child(line)
	for a in ["walk", "sit", "loaf", "sleep", "groom", "stretch"]:
		var c := Cat3D.make(0, 2)
		stage3.add_child(c)
		c.rotation.y = -PI / 2 if a in ["walk", "stretch"] else -0.6
		c.free_phase = false
		look(Vector3(0, 0.9, 6.2), Vector3(0, 0.62, 0), 24)
		if a == "walk":
			c.play("walk", 0)
			for i in 6:
				c.phase = i / 6.0
				await get_tree().create_timer(0.1).timeout
				t.append(await snap())
		else:
			c.free_phase = true
			c.play(a, 0)
			await get_tree().create_timer(0.6).timeout
			t.append(await snap())
		c.queue_free()
	t.append(t[-1])
	save(t, 6, "qa_walk")
