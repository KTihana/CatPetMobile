extends "res://src/life/scene.gd"
## Learning and showing tricks. Pick one; swipe, circle or tap; a fish cracker for every good go.
static var pics := {}             # little pictures of your own cat doing each trick
var id := ""
var row: Control
var hint: Control                 # shows the finger what to do
var hint_k := ""
var hint_t := 0.0
var pts: PackedVector2Array = []
var down := false
var told := false
var treat: Node3D
var five := false                 # the paw is up, waiting for your finger
var touched := false
const PHASE := {"sitpretty": 0.2, "twirl": 0.42, "highfive": 0.2, "rollover": 0.50, "playdead": 0.75}
func begin() -> void:
	view = [Vector3(0.0, 1.95, 6.1), Vector3(0, 0.95, 0.6), 42]
	h.make_way(Vector3(0, 0, 0.9), 1.5)
	me.walk_to(me.edge_near(Vector3(0, 0, 0.95)), func() -> void:
		me.turn_to = 0.0
		me.a.play("sit")
		me.a.mood = "wide")
	hint = Control.new()
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(hint)
	hint.draw.connect(_draw_hint)
	h.ui.add_child(hint)
	await _snap()
	if over(): return
	menu()
func _exit_tree() -> void:
	Poses.five = Vector3.INF
	if is_instance_valid(hint): hint.queue_free()
	if is_instance_valid(me): me.a.mood = me.rest_face()
## Five small portraits, drawn once for each cat and its clothes.
func _snap() -> void:
	var key := Wishes.key(me.c) + str(me.c.wear)
	if pics.get("key", "") == key: return
	var out := {"key": key}
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 320)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(0.46, -0.66, -0.78))
	vp.add_child(sun)
	var c := Cat3D.from_state(me.c)
	vp.add_child(c)
	c.rotation.y = 0.45
	var cam := Camera3D.new()
	cam.fov = 26
	vp.add_child(cam)
	var tall: float = c.S.leg + c.S.r * 2.0 + c.S.head * 2.2
	for t in Tricks.LIST:
		c.auto_emote = false
		c.play(t[5], 0.0, 0.0)
		c.phase = PHASE[t[5]]
		c.mood = {"playdead": "dizzy_woozy", "rollover": "ecstatic"}.get(t[0], "wide")
		c.rotation.y = {"highfive": 0.0, "twirl": 0.45, "spin": 0.45}.get(t[0], 0.2)
		var flat: bool = t[0] in ["rollover", "playdead"]
		var mid := Vector3(0, tall * (0.26 if flat else 0.45), 0)
		cam.look_at_from_position(mid + Vector3(0, tall * 0.35, tall * (1.75 if flat else 1.95)), mid)
		for i in 9: await RenderingServer.frame_post_draw
		if over():
			vp.queue_free()
			return
		c.phase = PHASE[t[5]]
		var im := vp.get_texture().get_image()
		if im: out[t[0]] = ImageTexture.create_from_image(im)
	vp.queue_free()
	pics = out
func menu() -> void:
	id = ""
	step = 0
	hint_k = ""
	Poses.five = Vector3.INF
	five = false
	h.bar.visible = false
	h.tip.text = "Pick a trick"
	if is_instance_valid(h.tray): h.tray.queue_free()
	var o := []
	for t in Tricks.LIST:
		var open := Tricks.open(me.c, t[0])
		var known := Tricks.knows(me.c, t[0])
		var b := UI.pic("ic_star", pick.bind(t[0]), UI.MINT if known else UI.PAPER if open else Color("b9aecb"), 196)
		var im: TextureRect = b.get_node("b").get_child(0)
		if pics.has(t[0]): im.texture = pics[t[0]]
		im.modulate = Color(1.52, 1.47, 1.38) if open else Color(0.25, 0.18, 0.36, 0.55)
		b.add_child(UI.label(t[1], 28, Color.WHITE, 10))
		var under: Control
		if known: under = UI.image("ic_star", 40)
		elif open:
			var pb: ProgressBar = h.meter(Tricks.part(me.c, t[0]) * 100.0, UI.GOLD)
			pb.custom_minimum_size = Vector2(140, 28)
			under = pb
		else: under = UI.row([UI.image("ic_love", 38), UI.label(str(t[2]), 32, Color.WHITE, 10)], 4)
		under.custom_minimum_size.y = 42
		b.add_child(under)
		o.append(b)
	var g := UI.row(o, 8)
	h.tray = h.bottom(g, 50)
	row = h.tray
	UI.pop(h.tray)
func pick(what: String) -> void:
	if step != 0 or me.moving: return
	if not Tricks.open(me.c, what):
		Sfx.play("no")
		me.a.emote("?")
		Main.me.toast("Opens at friendship %d" % int(Tricks.info(what)[2]), "ic_love")
		return
	id = what
	if is_instance_valid(h.tray): h.tray.queue_free()
	h.tray = null
	me.turn_to = 0.0
	if Tricks.knows(me.c, id) and id != "highfive":
		go()
		return
	ask()
## Shows the gesture and waits for it.
func ask() -> void:
	step = 1
	hint_t = 0.0
	down = false
	pts.clear()
	me.a.play("sit")
	me.a.mood = "wide"
	h.tip.text = Tricks.info(id)[4]
	hint_k = Tricks.info(id)[3]
	if not Tricks.knows(me.c, id):
		h.show_bar(UI.GOLD)
		h.bar.value = Tricks.part(me.c, id)
	if id == "highfive": _raise()
func _raise() -> void:
	five = true
	touched = false
	Poses.five = Vector3.INF
	me.a.play("highfive", 0.25)
	me.a.mood = "wide"
func press() -> void:
	if step != 1: return
	down = true
	pts = PackedVector2Array([h.finger])
	if five and h.finger.distance_to(paw()) < 210.0: _clap()
func drag(_rel: Vector2) -> void:
	if step != 1 or not down: return
	pts.append(h.finger)
	if hint_k == "circle" and _turned() > TAU * 0.80:
		down = false
		go()
func release() -> void:
	if step != 1 or not down: return
	down = false
	if five: return
	var v := pts[-1] - pts[0]
	var got := ""
	if _turned() > TAU * 0.7: got = "circle"
	elif v.length() > 110.0: got = ("down" if v.y > 0 else "up") if absf(v.y) > absf(v.x) else "side"
	elif pts.size() < 4 or v.length() < 24.0: got = "tap"
	if got == hint_k: go()
	elif got != "":                                          # not that one: a puzzled look, and another try
		me.a.emote("?")
		me.a.mood = "dizzy_woozy"
		me.a.squash = 0.93
		Sfx.play("back", 1.1, -6)
		hint_t = 0.0
		get_tree().create_timer(0.9).timeout.connect(func() -> void: if is_instance_valid(self) and step == 1: me.a.mood = "wide")
func _turned() -> float:
	var a := 0.0
	var was := Vector2.ZERO
	var len := 0.0
	var from := pts[0] if pts.size() else Vector2.ZERO
	for p in pts:
		var d := p - from
		if d.length() < 14.0: continue
		if was != Vector2.ZERO: a += was.angle_to(d)
		was = d
		len += d.length()
		from = p
	return absf(a) if len > 260.0 else 0.0
## Where the raised paw is on screen.
func paw() -> Vector2: return h.cam.unproject_position(me.a.skel.global_transform * Rig.g(me.a.pose.paw[1]))
func _reach() -> void:
	var p3: Vector3 = me.a.skel.global_transform * Rig.g(me.a.pose.paw[1])
	var q := finger_on(Plane(Vector3.BACK, p3.z))
	var l: Vector3 = me.a.skel.global_transform.affine_inverse() * q
	Poses.five = Vector3(l.z, l.x, l.y)
func _clap() -> void:
	touched = true
	five = false
	step = 2
	hint_k = ""
	_reach()
	me.a.mood = "ecstatic"
	me.a.squash = 0.9
	Sfx.play("clap")
	Sfx.buzz(45, 0.9)
	h.fx.burst(h.cam.project_position(h.finger + Vector2(-30, -60), h.cam.global_position.distance_to(me.a.head_pos()) - 0.6), ["ic_star", "ic_paw"], 7, 1.1, 0.8, 0.13)
	if not await wait(1.3): return
	Poses.five = Vector3.INF
	_after()
## The trick itself.
func go() -> void:
	step = 2
	hint_k = ""
	var t := Tricks.info(id)
	h.tip.text = ""
	me.a.mood = "focused_hunt" if not Tricks.knows(me.c, id) else "ecstatic"
	if not await wait(0.25): return
	if id == "highfive": return ask()
	me.a.play(t[5], 0.16)
	if id == "playdead":
		me.a.mood = "shocked_comic"
		me.talk("sad", 1.3)
	else: Sfx.play("whoosh", 1.5, -14)
	if id == "playdead":
		if not await wait(1.0): return
		me.a.mood = "dizzy_woozy"
		Sfx.play("land", 0.9, -6)
		if not await wait(float(t[6]) - 1.0): return
	elif not await wait(float(t[6])): return
	_after()
func _after() -> void:
	var known := Tricks.knows(me.c, id)
	me.a.play("happy" if id != "playdead" else "sit", 0.35)
	me.a.mood = "ecstatic"
	me.talk("happy")
	h.fx.burst(me.top(), ["ic_star", "ic_love"], 8, 1.5, 0.8, 0.2)
	Sfx.play("combo", 1.0, -5)
	Tricks.did(me.c, id)
	if known:
		if not await wait(1.3): return
		return menu()
	var fish := State.have("treat_fish") > 0
	if fish:
		await _munch()
		if over(): return
		State.use("treat_fish")                              # only now: leaving in the middle must not cost a cracker
	elif not told:
		told = true
		Main.me.toast("Fish crackers make it stick faster", "ic_treat", 2.6)
	var done := Tricks.practise(me.c, id, fish)
	var tw := h.create_tween()
	tw.tween_property(h.bar, "value", Tricks.part(me.c, id), 0.4)
	Sfx.play("coin", 1.2, -6)
	if not await wait(0.8): return
	if done:
		me.a.mood = "starry_awe"
		me.a.play("tippytap" if me.fits("tippytap", me.rotation.y) else "happy")
		Sfx.play("tada")
		h.fx.burst(me.top(), ["ic_star", "ball:yellow", "ball:pink", "ball:mint"], 22, 2.2, 1.8, 0.16, 1.5)
		Main.me.toast("%s learned %s!" % [me.c.name, Tricks.info(id)[1]], "ic_trick" if UI.icon("ic_trick") else "ic_star", 3.0)
		if not await wait(2.2): return
		return menu()
	ask()
## A cracker flies in and is gone.
func _munch() -> void:
	treat = Data.prop("treat_fish", 1.3)
	add_child(treat)
	var from: Vector3 = h.cam.project_position(Vector2(h.size().x * 0.5, h.size().y * 0.86), 4.2)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(treat): return
		var to: Vector3 = me.a.head_pos() + me.a.global_basis.z.normalized() * float(me.a.S.head) * 0.95 - Vector3(0, float(me.a.S.head) * 0.45, 0)
		treat.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.45, 0)
		treat.rotation = Vector3(k * 5.0, k * 7.0, 0), 0.0, 1.0, 0.45)
	if not await wait(0.46): return
	treat.queue_free()
	me.a.play("chew", 0.12)
	me.a.mood = "purr_bliss"
	Sfx.play("crunch")
	h.fx.burst(me.a.head_pos() + me.a.global_basis.z * 0.3, ["ball:orange"], 6, 0.9, 4.0, 0.05, 0.6)
	await wait(0.8)
func tick(dt: float) -> void:
	t += dt
	hint_t += dt
	hint.queue_redraw()
	if five and not touched and h.finger != Vector2.ZERO: me.a.look_at_point = h.cam.global_position
	elif step == 2 and touched and h.hold: _reach()
	elif step <= 1: me.a.look_at_point = h.cam.global_position
	if step == 2 and not touched: me.a.look_at_point = Vector3.INF
	if step == 1: touched = false

# ------------------------------------------------------------------ the hand that shows how
func _draw_hint() -> void:
	if hint_k == "" or step != 1 or down: return
	var k := fmod(hint_t, 1.7) / 1.2
	if k > 1.0 and hint_k != "tap": return
	k = clampf(k, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, k)
	var c := at(me.position + Vector3(0, 0.55, 0.3))
	var way := PackedVector2Array()
	match hint_k:
		"up": way = PackedVector2Array([c + Vector2(250, 190), c + Vector2(250, -210)])
		"down": way = PackedVector2Array([c + Vector2(250, -210), c + Vector2(250, 190)])
		"side": way = PackedVector2Array([c + Vector2(-250, 230), c + Vector2(250, 230)])
		"circle": for i in 33: way.append(c + Vector2.from_angle(-PI / 2 + TAU * 0.96 * i / 32.0) * Vector2(290, 240))
		"tap": way = PackedVector2Array([paw(), paw()])
	var at_ := way[0]
	if hint_k == "tap":
		var b := 0.5 + 0.5 * sin(hint_t * 5.0)
		for q in [[UI.INK, 16.0], [UI.GOLD, 8.0]]: hint.draw_arc(way[0], 74 + 16 * b, 0, TAU, 40, Color(q[0], 0.9), q[1], true)
		at_ = way[0] + Vector2(0, 14 * b)
	else:
		var far := e * (way.size() - 1)
		var tr := PackedVector2Array()
		for i in way.size(): if i <= far: tr.append(way[i])
		at_ = way[int(far)].lerp(way[mini(int(far) + 1, way.size() - 1)], far - int(far))
		tr.append(at_)
		if tr.size() > 1 and tr[0].distance_to(at_) > 4.0 or tr.size() > 3:
			for q in [[UI.INK, 30.0], [UI.GOLD, 17.0]]:
				hint.draw_polyline(tr, q[0], q[1], true)
				hint.draw_circle(tr[0], q[1] / 2, q[0], true, -1.0, true)
				hint.draw_circle(at_, q[1] / 2, q[0], true, -1.0, true)
	var hd := UI.icon("hand")
	if hd: hint.draw_texture_rect(hd, Rect2(at_ - Vector2(34, 12), Vector2(150, 150)), false)
