extends Screen
## Your cat in your real room. Drag to move, pinch to size, twist to turn.
var view: CamView
var c: Cat3D
var pose := 0
var spot := Vector3(0, -1.45, -5.0)
var sc := 1.0
var yaw := 0.0
var moved := 0.0
const POSES := ["sit", "happy", "wave", "loaf", "sleep", "stand", "stretch", "roll", "scared"]
const MOODS := ["open", "happy", "happy", "sleepy", "sleep", "open", "happy", "happy", "wide"]
func setup() -> void:
	show_coins = false
	aim(Vector3.ZERO, Vector3(0, 0, -1), 50)
	if not State.s.set.cam and not State.test_mode:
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
	c = Cat3D.from_state(State.cat())
	add_child(c)
	place()
	Sfx.music("cafe")
	hud()
func hud() -> void:
	header("Camera")
	var shut := UI.pic("ic_photo", snap, UI.PINK, 210)
	bottom(UI.row([UI.pic("ic_turn", view.rotate_view, UI.LILAC, 130, "Turn view"), UI.pic("ic_friends", func(): view.flip(), UI.LILAC, 130, "Flip"), shut, UI.pic("ic_play", next_pose, UI.LILAC, 130, "Pose"), UI.pic("post_cat", album, UI.LILAC, 130, "Album")], 22), 40)
func leave() -> void:
	if view: view.stop()
func place() -> void:
	c.position = spot
	c.scale = Vector3.ONE * sc
	c.rotation.y = yaw + atan2(-spot.x, -spot.z) * 0.0
func next_pose() -> void:
	pose = (pose + 1) % POSES.size()
	c.play(POSES[pose])
	c.mood = MOODS[pose]
	c.squash = 0.9
	if pose != 4: c.meow("chirp")
func press(_i: int, _p: Vector2) -> void: moved = 0
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	if not c: return
	moved += rel.length()
	if fingers.size() >= 2 and fingers.has(0) and fingers.has(1):
		var o: Vector2 = fingers[1 - i] if i < 2 else fingers[0]
		var a := p - rel - o
		var b := p - o
		sc = clampf(sc * b.length() / maxf(a.length(), 1), 0.35, 2.6)
		yaw -= a.angle_to(b) * 1.6
	elif cat_near(p - rel):
		var k := 2.0 * 5.0 * tan(deg_to_rad(25)) / size().y
		spot += Vector3(rel.x * k, -rel.y * k, 0)
		spot = spot.clamp(Vector3(-1.5, -2.3, -9), Vector3(1.5, 1.6, -3))
	else: view.look(rel)
	place()
func cat_near(p: Vector2) -> bool: return p.distance_to(cam.unproject_position(spot + Vector3(0, 0.7 * sc, 0))) < 330 * sc + 60
func release(_i: int, p: Vector2) -> void:
	if c and moved < 20:
		if cat_near(p):
			c.meow("happy")
			c.mood = "happy"
			c.squash = 0.86
			fx.rise(c.head_pos() + Vector3(0, 0.5, 0), "ic_love", 0.3)
		else: c.look_at_point = cam.project_position(p, 2.0)
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and c:
		sc = clampf(sc * (1.08 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.92), 0.35, 2.6)
		place()
	super(e)
var posing := false
func snap() -> void:
	if posing or not c: return
	posing = true
	if pose == 0:                                    # no pose chosen: it strikes its own
		var how: Array = State.photo_pose(State.cat())
		c.play(how[0])
		c.mood = how[1]
		if State.persona(State.cat()).main == "y2k": c.emote("sparkle")
		await get_tree().create_timer(0.5).timeout
	posing = false
	if not is_inside_tree(): return
	Sfx.play("shutter")
	Sfx.buzz(50)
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
	DirAccess.make_dir_recursive_absolute("user://photos")
	var n := "CatPet_%s.png" % Time.get_datetime_string_from_system().replace(":", "").replace("T", "_").replace("-", "")
	var ok := im.save_png("user://photos/" + n) == OK
	var pics := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var out := false
	if not State.test_mode and pics != "":
		DirAccess.make_dir_recursive_absolute(pics.path_join("Cat Pet"))
		out = im.save_png(pics.path_join("Cat Pet").path_join(n)) == OK
	Main.me.toast("Saved to Pictures" if out else "Saved in the album" if ok else "Couldn't save the photo", "ic_photo")
static func photos() -> Array:
	var o := []
	for f in DirAccess.get_files_at("user://photos"):
		if f.ends_with(".png"): o.append("user://photos/" + f)
	o.sort()
	o.reverse()
	return o
func album() -> void:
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
func tick(_dt: float) -> void: pass
