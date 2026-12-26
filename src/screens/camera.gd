extends Screen
## Your cats in your real room. Drag to move, pinch to size, twist to turn. Two photo ideas a day; the camera sees by itself when one fits.
const Scrap := preload("res://src/v3/scrapbook.gd")
var view: CamView
var crew: Array = []              # the cats in front of the camera: {c, n, pose, spot, sc, yaw}
var who := 0                      # the one your fingers move
var c: Cat3D:
	get: return crew[who].n if who < crew.size() else null
var moved := 0.0
var chips: Control
var look_t := 0.0
var pick_row: Control
const POSES := ["sit", "happy", "wave", "loaf", "sleep", "stand", "stretch", "roll", "scared"]
const MOODS := ["neutral", "purr_bliss", "ecstatic", "sleepy_drowsy", "asleep", "neutral", "purr_bliss", "ecstatic", "shocked_comic"]
func setup() -> void:
	show_coins = false
	aim(Vector3.ZERO, Vector3(0, 0, -1), 50)
	if not State.s.set.cam and not State.test_mode and not load("res://src/rooms_bar.gd")._going:      # going to another room does not ask again
		Main.me.ask("Use the camera?", "See %s in your real room and take a photo. The picture stays on this phone. You can also use a painted room." % State.cat().name, "Camera", func():
			State.s.set.cam = true
			State.touch()
			begin(), "Painted room")
		var d: Control = Main.me.dialogs.get_child(-1)
		d.set_meta("cancel", func():
			d.queue_free()
			begin())
	else: begin()
func begin() -> void:
	view = CamView.new()
	add_child(view)
	view.quad(40, cam)
	if not view.real: painted()
	join(State.cat())
	Sfx.music("cafe")
	hud()
## A cat walks into the picture.
func join(d: Dictionary) -> void:
	var n := Cat3D.from_state(d)
	add_child(n)
	var i := crew.size()
	crew.append({"c": d, "n": n, "pose": 0, "spot": Vector3([0.0, -0.85, 0.85][i % 3], -1.45 + 0.15 * i, -5.0 - 0.35 * i), "sc": 1.0, "yaw": 0.0})
	if i == 1 and absf(crew[0].spot.x) < 0.3:                 # the first one makes room
		crew[0].spot.x = 0.55
		crew[1].spot.x = -0.6
	who = i
	for q in crew: place(q)
	n.squash = 0.85
func part(i: int) -> void:
	if crew.size() < 2: return
	crew[i].n.queue_free()
	crew.remove_at(i)
	who = clampi(who, 0, crew.size() - 1)
func hud() -> void:
	header("Camera")
	chips = Scrap.ideas(496)
	chips.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	chips.grow_horizontal = Control.GROW_DIRECTION_BOTH
	chips.offset_top = 152 + UI.safe().y
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(chips)
	for x in chips.find_children("*", "Control", true, false): x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_t = 0.0
	var shut := UI.pic("ic_photo", snap, UI.PINK, 210)
	var side := []
	if State.s.cats.size() > 1: side.append(UI.pic("ic_friends", choose_cats, UI.LILAC, 130, "Cats"))
	else: side.append(UI.pic("ic_turn", view.rotate_view, UI.LILAC, 130, "Turn view"))
	side.append(UI.pic("ic_turn", flip, UI.LILAC, 130, "Flip"))
	var o := side + [shut, UI.pic("ic_paw", next_pose, UI.LILAC, 130, "Pose"), UI.pic("polaroid", album, UI.LILAC, 130, "Album")]
	bottom(UI.row(o, 22), 40)
	if State.s.cats.size() > 1 and view.real:
		var t := UI.pic("ic_turn", view.rotate_view, UI.LILAC, 100)
		t.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		t.offset_left = -124
		ui.add_child(t)
## Who is in the picture? Tap to bring a cat in or send it off.
func choose_cats() -> void:
	if is_instance_valid(pick_row):
		pick_row.queue_free()
		pick_row = null
		return
	var o := []
	for d in State.s.cats:
		var at := -1
		for i in crew.size(): if is_same(crew[i].c, d): at = i
		o.append(UI.pic("cat_%d" % int(d.kind), func() -> void:
			if at < 0: join(d)
			elif crew.size() > 1: part(at)
			else:
				Main.me.toast("Somebody has to stay!", "ic_paw")
				return
			Sfx.play("pop")
			choose_cats()
			choose_cats(), UI.MINT if at >= 0 else UI.PAPER, 150))
	pick_row = bottom(UI.panel(UI.row(o, 14)), 330)
	UI.pop(pick_row)
func leave() -> void:
	Main.me.toast_box.visible = true                  # left while a picture was being taken
	if view: view.stop()
## Without a camera the painted room is mirrored; looking for a camera again would swap it for the stand-in picture.
func flip() -> void:
	if view.real: view.flip()
	else:
		view.front = not view.front
		view.both("mirror", 1.0 if view.front else 0.0)
func place(q: Dictionary) -> void:
	q.n.position = q.spot
	q.n.scale = Vector3.ONE * q.sc
	q.n.rotation.y = q.yaw
func next_pose() -> void:
	if not c: return
	var q: Dictionary = crew[who]
	q.pose = (q.pose + 1) % POSES.size()
	c.play(POSES[q.pose])
	c.mood = MOODS[q.pose]
	c.squash = 0.9
	if q.pose != 4: c.meow("chirp")
func press(i: int, p: Vector2) -> void:
	moved = 0
	if i > 0: return
	var bd := 1e9
	for k in crew.size():
		var d := p.distance_to(mid(crew[k]))
		if cat_near(crew[k], p) and d < bd:
			bd = d
			who = k
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	if not c: return
	var q: Dictionary = crew[who]
	moved += rel.length()
	if fingers.size() >= 2 and fingers.has(0) and fingers.has(1):
		var o: Vector2 = fingers[1 - i] if i < 2 else fingers[0]
		var a := p - rel - o
		var b := p - o
		q.sc = clampf(q.sc * b.length() / maxf(a.length(), 1), 0.35, 2.6)
		q.yaw -= a.angle_to(b) * 1.6
	elif cat_near(q, p - rel):
		var k := 2.0 * 5.0 * tan(deg_to_rad(25)) / size().y
		q.spot += Vector3(rel.x * k, -rel.y * k, 0)
		q.spot = q.spot.clamp(Vector3(-1.7, -2.3, -9), Vector3(1.7, 1.6, -3))
	else: view.look(rel)
	place(q)
func mid(q: Dictionary) -> Vector2: return cam.unproject_position(q.spot + Vector3(0, 0.6 * q.sc, 0))
func cat_near(q: Dictionary, p: Vector2) -> bool: return p.distance_to(mid(q)) < 300 * q.sc + 50
func release(_i: int, p: Vector2) -> void:
	if c and moved < 20:
		if cat_near(crew[who], p):
			c.meow("happy")
			if crew[who].pose != 4: c.mood = "purr_bliss"
			c.squash = 0.86
			fx.rise(c.head_pos() + Vector3(0, 0.5, 0), "ic_love", 0.3)
		else: c.look_at_point = cam.project_position(p, 2.0)
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and c:
		crew[who].sc = clampf(crew[who].sc * (1.08 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.92), 0.35, 2.6)
		place(crew[who])
	super(e)
## What the lens sees: only cats whose head is really inside the picture.
func seen() -> Array:
	var z := Rect2(Vector2.ZERO, size()).grow(-20)
	return crew.filter(func(q): return z.has_point(cam.unproject_position(q.n.head_pos()))).map(func(q): return [q.c, q.n.anim == "sleep"])
func tick(dt: float) -> void:
	if view and view.real and is_instance_valid(bar):       # permission came late: no rooms to go to any more
		bar.queue_free()
		bar = null
	look_t -= dt
	if look_t > 0.0 or not is_instance_valid(chips): return
	look_t = 0.25
	var i := Prompts.look(seen())
	for x in chips.get_children():                            # an idea lights up as soon as the picture would answer it
		var done := false
		for p in Prompts.today(): if p.id == x.get_meta("id"): done = p.done
		var on: bool = not done and int(i.cats) > 0 and Prompts.fits(x.get_meta("id"), i)
		if x.get_meta("on", false) == on: continue
		x.set_meta("on", on)
		x.add_theme_stylebox_override("panel", UI.box(Color("b8f0cf") if on else Color("fff1c4") if done else Color("e6f3fd"), 26, 9 if on else 5, 5, 14, 12))
		if on: UI.pop(x)
var posing := false
func snap() -> void:
	if posing or not c: return
	posing = true
	if is_instance_valid(pick_row): choose_cats()
	var own := false
	for q in crew:
		if q.pose != 0: continue                              # no pose chosen: it strikes its own
		own = true
		var how: Array = State.photo_pose(q.c)
		q.n.play(how[0])
		q.n.mood = how[1]
		if State.persona(q.c).main == "y2k": q.n.emote("sparkle")
	if own: await get_tree().create_timer(0.5).timeout
	if not is_inside_tree(): return
	Sfx.play("shutter")
	Sfx.buzz(50)
	var info := Prompts.look(seen())
	var heads: Array = crew.map(func(q): return cam.unproject_position(q.n.global_position + Vector3(0, 0.55 * q.sc, 0)).y / size().y)
	ui.visible = false
	Main.me.toast_box.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	ui.visible = true
	Main.me.toast_box.visible = true
	Main.me.fade.color = Color(1, 1, 1, 0.9)
	var tw := Main.me.create_tween()
	tw.tween_property(Main.me.fade, "color:a", 0.0, 0.35)
	tw.tween_callback(func(): Main.me.fade.color = Color(UI.INK, 0))
	if im == null:
		posing = false
		Main.me.toast("Couldn't take the photo", "ic_photo")
		return
	im.convert(Image.FORMAT_RGB8)
	var ok := keep(im)
	State.note("photo", info)
	var brain: Node = load("res://src/v3/brain.gd").me
	var won: Array = brain.answers.duplicate() if brain else []
	chips.queue_free()
	hud_again()
	# the print shows the middle of it, around the cats
	var w := im.get_width()
	var hh := mini(im.get_height(), int(w * 1.0684))
	w = mini(w, int(hh / 1.0684))
	var mid_y: float = heads.reduce(func(a, b): return a + b, 0.0) / maxf(1, heads.size()) * im.get_height()
	var cut := im.get_region(Rect2i((im.get_width() - w) / 2, clampi(int(mid_y - hh * 0.55), 0, im.get_height() - hh), w, hh))
	if cut.get_width() != 760: cut.resize(760, 812, Image.INTERPOLATE_LANCZOS)
	await get_tree().create_timer(0.45).timeout
	posing = false
	if is_inside_tree(): review(cut, won, ok)
func hud_again() -> void:
	chips = Scrap.ideas(496)
	chips.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	chips.grow_horizontal = Control.GROW_DIRECTION_BOTH
	chips.offset_top = 152 + UI.safe().y
	ui.add_child(chips)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in chips.find_children("*", "Control", true, false): x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_t = 0.0
## Into the album on this phone.
func keep(im: Image) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder()))
	var n := "CatPet_%s.png" % Time.get_datetime_string_from_system().replace(":", "").replace("T", "_").replace("-", "")
	var ok := im.save_png(folder().path_join(n)) == OK
	var pics := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if not State.test_mode and pics != "":
		DirAccess.make_dir_recursive_absolute(pics.path_join("Cat Pet"))
		im.save_png(pics.path_join("Cat Pet").path_join(n))
	return ok
## The fresh print: put it in the diary, decorate it, or just go on.
func review(im: Image, won: Array, ok: bool) -> void:
	var names: String = " & ".join(crew.map(func(q): return q.c.name))
	var words := "%s, %s" % [names, Scrap.when(State.now())]
	var first: Dictionary = crew[0].c
	var col := Main.me.sheet("")
	var pr: Control = Scrap.Print.new()
	pr.photo = ImageTexture.create_from_image(im)
	pr.words = words
	var k := clampf((size().y - 760) / Scrap.Print.SIZE.y, 0.5, 0.88)
	pr.scale = Vector2.ONE * k
	var hold_ := Control.new()
	hold_.custom_minimum_size = Scrap.Print.SIZE * k
	hold_.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hold_.add_child(pr)
	hold_.rotation = -0.02
	col.add_child(hold_)
	for a in won:
		var r := [UI.image("ic_ok", 64), UI.label("Photo idea! +%d" % Prompts.COINS, 44, UI.ROSE), UI.image("ic_coin", 60)]
		if a[1] != "": r += [UI.label("and", 36, UI.DIM), UI.image(a[1], 96)]
		col.add_child(UI.row(r, 12))
	if won.size():
		Sfx.play("combo")
		c.mood = "starry_awe"
	if not ok: col.add_child(UI.label("The album is full, but the diary has room", 32, UI.DIM))
	col.add_child(UI.button("Decorate", func() -> void:
		Main.me.close_sheet()
		Scrap.decorate(im, words, first), UI.PINK, 54, "ic_sticker" if UI.icon("ic_sticker") else "ic_star"))
	col.add_child(UI.row([UI.button("Diary", func() -> void:
		Main.me.close_sheet()
		State.remember("photo", names, first, im)
		Sfx.play("page")
		Main.me.toast("Kept in the diary", "polaroid"), UI.MINT, 44), UI.button("Next one", Main.me.close_sheet, UI.LILAC, 44)], 20))
static func folder() -> String: return State.folder.path_join("photos")
static func photos() -> Array:
	var o := []
	if not DirAccess.dir_exists_absolute(folder()): return o
	for f in DirAccess.get_files_at(folder()):
		if f.ends_with(".png"): o.append(folder().path_join(f))
	o.sort()
	o.reverse()
	return o
func album() -> void:
	if posing: return                                 # it would be in the picture, or under the print
	var P := photos()
	var col := Main.me.sheet("Album")
	if P.is_empty():
		col.add_child(UI.label("No photos yet", 44))
		return
	var idx := [0]
	var im := TextureRect.new()
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.custom_minimum_size = Vector2(700, 1000)
	var load_ := func():
		var i := Image.load_from_file(P[idx[0]])
		if i: im.texture = ImageTexture.create_from_image(i)
	load_.call()
	col.add_child(im)
	var go := func(d: int):
		idx[0] = posmod(idx[0] + d, P.size())
		load_.call()
	col.add_child(UI.row([UI.button("‹", go.bind(1), UI.LILAC, 54), UI.button("Delete", func(): Main.me.ask("Delete this photo?", "It goes from the album for good.", "Delete", func():
		DirAccess.remove_absolute(P[idx[0]])
		Main.me.close_sheet()
		album(), "Keep", true), UI.GREY, 40), UI.button("›", go.bind(-1), UI.LILAC, 54)], 24))
## Without a camera: the room you are in, painted, and the pill to go to another one.
var bar: Control
func painted() -> void:
	bar = load("res://src/rooms_bar.gd").add(self, func(): return not crew.any(func(q): return cat_near(q, bar._from)), 24)
	var pic: Texture2D = await Room.picture(self)
	if pic and is_instance_valid(view) and not view.real: view.both("ty", pic)
	elif is_instance_valid(bar) and view.real: bar.queue_free()
