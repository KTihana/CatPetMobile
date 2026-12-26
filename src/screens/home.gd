extends Screen
## Home: a 3D room your cats live in. Everything they need is done with your hands.
const Scene := preload("res://src/life/scene.gd")
const RoomsBar := preload("res://src/rooms_bar.gd")
var room: Room
var pets: Array[Pet] = []
var me: Pet
var mode := ""                      # "" food water play bath treat gift
var act: Scene                      # the care scene going on
var fun: Node3D                     # wishes, tricks, floor toys, visitors: src/v3/fun.gd
var hud: Control
var need_bars := []
var care_row: Control
var care_dot: Control
var name_btn: Button
var stamp_btn: Button
var tray: Control
var bar: ProgressBar
var tip: Label
var orbit := Vector2.ZERO           # how far you have walked round the room
var orbit_v := Vector2.ZERO
var look := Vector2.ZERO
var dish: Node3D                    # the food bowl and the water bowl stay in the room
var drink: Node3D
var box: Node3D                     # some days a cardboard box is left standing about
var hold := false
var finger := Vector2.ZERO
var finger_v := Vector2.ZERO
var moved := 0.0
var gift: Node3D
var stroking := false
var stroke_n := 0.0
var stroke_total := 0.0
var _petted := false
var spot := ""                      # chin head back belly
var purr_t := 0.0
var shy := 0.0
var turns := 0
var lights := true
var dark: ColorRect
var bolt := 0.0
var bolt_in := 6.0
var greet_at := 0.0
var taps := ""
var eye := Vector3(0, 2.35, 8.1)
var eye_to := Vector3(0, 1.02, 0)
var eye_fov := 42.0

func setup() -> void:
	back_z = -Room.D / 2
	room = Room.new().build(State.here())
	add_child(room)
	room.set_meta("extra", [])
	Pet.wide = clampf(2.7 * size().x / size().y - 0.4, 0.7, 1.35)
	_bowls()
	if State.today() % 3 == 0 and State.now() - int(State.cat().born) > 86400: _box()
	if State.has_cat(): State.cat().at = State.s.where          # the active cat is always with you
	for c in State.s.cats.filter(func(q): return q.get("at", "room") == State.s.where):
		var i := pets.size()
		var p := Pet.make(c, room, fx)
		add_child(p)
		pets.append(p)
		p.position = p.edge_near(Vector3([0.0, -Pet.wide, Pet.wide][i % 3], 0, [0.75, 0.0, 0.0][i % 3]))
		if is_same(c, State.cat()): me = p
	for p in pets: if State.asleep_hours(int(p.c.kind)) and not p.c.grump: p.go_sleep()
	_hud()
	fun = load("res://src/v3/fun.gd").new()
	add_child(fun)
	fun.begin(self)
	State.bond_up.connect(_bond_up)
	State.stamped.connect(_stamped)
	greet()
	if arg is String and arg == "play": play.call_deferred()
	if int(State.s.get("refund", 0)) > 0:
		Main.me.toast("Old things swapped for %d coins" % int(State.s.refund), "ic_coin", 3.4)
		State.s.refund = 0
		State.touch()
	Phone.shaken.connect(_shaken)
	Sfx.music("lofi" if State.daylight() < 0.3 else "")
	var w := State.weather()
	Sfx.rain(w == 2 or w == 5)
	_grown.call_deferred()
func leave() -> void:
	Main.me.top.visible = true                        # left while a picture was being taken
	Sfx.rain(false)
	Sfx.purr(false)

# --- things standing on the floor that are not furniture
func extra(n: Node3D, on := true) -> void:
	var e: Array = room.get_meta("extra")
	e = e.filter(func(x): return is_instance_valid(x) and x != n)
	if on: e.append(n)
	room.set_meta("extra", e)
	Pet._seen_frame = -1
## The first free place for something of this half-width; far from what is already standing there.
func free_floor(wish: Array, r: float) -> Vector3:
	Pet._seen_frame = -1
	Pet.solids(room)
	var best := Vector3.INF
	var bg := -9.0
	for p in wish:
		var g := Pet.raw_gap(Vector2(p.x, p.z)) - r
		for q in pets: g = minf(g, Vector2(q.position.x - p.x, q.position.z - p.z).length() - r - 0.45)
		if g > 0.0: return p
		if g > bg:
			bg = g
			best = p
	return best
func _bowl(id: String, wish: Array) -> Node3D:
	var k := 1.12
	var n := Node3D.new()
	var m := Data.prop(id, k)
	n.add_child(m)
	n.add_child(Data.blob_shadow(0.34))
	var in_: Node3D = Node3D.new()
	in_.name = "in"
	n.add_child(in_)
	var b := Data.bounds(id)
	n.set_meta("foot", AABB(Vector3(-0.30, 0, -0.27), Vector3(0.60, 0.2, 0.54)))
	n.set_meta("mouth", Vector3(0, 0, 0))
	n.set_meta("mouth_r", 0.25 * k)
	if id == "bowl_wood":                            # a double feeder: dinner goes in the right-hand bowl
		n.set_meta("foot", AABB(Vector3(-0.46, 0, -0.23), Vector3(0.92, 0.2, 0.46)))
		n.set_meta("mouth", Vector3(0.195 * k, 0.062 * k, 0))
		n.set_meta("mouth_r", 0.168 * k)
	if id == "bowl_moon": n.set_meta("mouth_r", 0.205 * k)
	n.set_meta("id", id)
	add_child(n)
	# a place to stand while eating, seen from the side
	var probe := Pet.make(State.cat(), room, null)
	add_child(probe)
	probe.visible = false
	var need := probe.reach() + 0.20
	var best := -9.0
	for p in wish:
		if Pet.raw_gap(Vector2(p.x, p.z)) < 0.30: continue
		for yaw in [0.55, -0.55, 0.85, -0.85, 0.25, -0.25, 1.2, -1.2, 1.6, -1.6]:
			var m0: Vector3 = p + n.get_meta("mouth")
			var st := Vector3(m0.x - sin(yaw) * need, 0, m0.z - cos(yaw) * need)
			var g := minf(Pet.raw_gap(Vector2(st.x, st.z)) - 0.42, 0.25) - absf(absf(yaw) - 0.55) * 0.10 - (0.5 if absf(st.x) > Pet.wide + 0.1 else 0.0)
			if g > best + 0.03:
				best = g
				n.position = p
				n.set_meta("stand", st)
				n.set_meta("yaw", yaw)
		if best > 0.10: break
	probe.free()
	if not n.has_meta("stand"):
		n.position = wish[0]
		n.set_meta("stand", wish[0] + Vector3(-need, 0, 0))
		n.set_meta("yaw", PI / 2)
	n.position.y = room.floor_y(n.position.x, n.position.z)          # on the rug, not in it
	extra(n)
	return n
func _bowls() -> void:
	Pet._seen_frame = -1
	Pet.solids(room)
	var w := Pet.wide
	dish = _bowl(State.s.bowl, [Vector3(w - 0.10, 0, 1.10), Vector3(-w + 0.10, 0, 1.10), Vector3(w - 0.1, 0, 0.6), Vector3(-w + 0.1, 0, 0.6), Vector3(0.55, 0, 1.35), Vector3(-0.55, 0, 1.35), Vector3(0, 0, 1.4), Vector3(w, 0, 0.1), Vector3(-w, 0, 0.1)])
	Pet.solids(room)
	var s := -signf(dish.position.x) if dish.position.x != 0 else 1.0
	drink = _bowl("bowl_water", [Vector3(s * (w - 0.10), 0, 1.10), Vector3(-s * (w - 0.1), 0, 0.35), Vector3(s * (w - 0.1), 0, 0.6), Vector3(s * 0.6, 0, 1.40), Vector3(s * w, 0, 0.0), Vector3(-s * w, 0, -0.1), Vector3(0, 0, 1.5)])
func clear_dish(n: Node3D) -> void:
	for x in n.get_node("in").get_children(): x.queue_free()
func serve(n: Node3D, thing: Node3D) -> void: n.get_node("in").add_child(thing)
var toast_y: float:                     # messages stay clear of the hint and its bar
	get: return 400.0 if mode != "" else 356.0
func _box() -> void:
	var p := free_floor([Vector3(-1.1, 0, 0.35), Vector3(1.1, 0, 0.3), Vector3(-0.9, 0, 0.9), Vector3(0.9, 0, -0.2), Vector3(-0.4, 0, -0.3), Vector3(0.3, 0, 0.2)], 0.72)
	if Pet.raw_gap(Vector2(p.x, p.z)) < 0.66: return
	box = Data.prop("cardbox", 1.12)
	box.position = p
	box.set_meta("foot", AABB(Vector3(-0.72, 0, -0.62), Vector3(1.44, 0.5, 1.24)))
	box.set_meta("inside", Vector3(0, 0.04, -0.04))
	add_child(box)
	extra(box)

# --- controls on screen
func _hud() -> void:
	dark = ColorRect.new()
	dark.color = Color(0.07, 0.05, 0.2, 0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(dark)
	ui.add_child(dark)
	hud = UI.full(Control.new())
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	var sf := UI.safe()
	name_btn = UI.button(me.c.name, profile, UI.PAPER, 46, "cat_%d" % int(me.c.kind))
	name_btn.position = Vector2(24 + sf.x, 20 + sf.y)
	hud.add_child(name_btn)
	stamp_btn = Button.new()
	stamp_btn.focus_mode = Control.FOCUS_NONE
	UI.tint_button(stamp_btn, UI.PAPER, 26, 14, 8)
	stamp_btn.position = Vector2(24 + sf.x, 148 + sf.y)
	stamp_btn.custom_minimum_size = Vector2(232, 84)
	stamp_btn.pressed.connect(stamp_card)
	hud.add_child(stamp_btn)
	_stamps()
	RoomsBar.add(self, func(): return mode == "" and not stroking).reparent(hud)
	var care := []
	need_bars.clear()
	for k in [["ic_food", 0, food], ["ic_water", 1, water], ["ic_play", 3, play], ["ic_bath", 5, bath], ["ic_sleep", 2, sleep_now], ["ic_treat", -1, treat]]:
		var v: Control = UI.pic(k[0], k[2], UI.PAPER, 148, "", "×%d" % State.have("treat_fish") if k[1] < 0 else "")
		if k[1] >= 0:
			var b := ProgressBar.new()
			b.show_percentage = false
			b.custom_minimum_size = Vector2(136, 26)
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.add_theme_stylebox_override("background", UI.box(Color("5a4a78"), 13, 4, 0, 0, 0))
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(b)
			need_bars.append([k[1], b, -1])
		else:
			var g := Control.new()
			g.custom_minimum_size.y = 26
			v.add_child(g)
		care.append(v)
	care_row = UI.panel(UI.row(care, 10))
	care_row.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.94), 44, 6, 8, 18, 14))
	care_row.visible = false
	var nav := []
	for k in [["ic_love", "Care", show_care, UI.PINK], ["ic_play", "Play", func(): Main.me.go("games"), UI.MINT], ["ic_town", "Town", func(): Main.me.go("town"), UI.SKY], ["ic_more", "Menu", more, UI.GOLD]]:
		nav.append(UI.pic(k[0], k[2], k[3], 176, k[1]))
	care_dot = UI.label("!", 50, Color.WHITE, 18)
	care_dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	care_dot.offset_left = -44
	care_dot.offset_top = -14
	nav[0].get_node("b").add_child(care_dot)
	bottom(UI.column([care_row, UI.row(nav, 44)], 14), 14).reparent(hud)
	tip = UI.label("", 50, Color.WHITE, 16)
	tip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tip.offset_top = 210 + sf.y
	tip.offset_bottom = 290 + sf.y
	ui.add_child(tip)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UI.box(Color("5a4a78"), 24, 6, 0, 0, 0))
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -300
	bar.offset_right = 300
	bar.offset_top = 300 + sf.y
	bar.offset_bottom = 352 + sf.y
	bar.max_value = 1
	bar.visible = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bar)

func show_care() -> void:
	care_row.visible = not care_row.visible
	if care_row.visible: UI.pop(care_row)
func profile() -> void:
	var c := me.c
	var col := Main.me.sheet(c.name)
	var days := (State.now() - int(c.born)) / 86400
	var way := State.persona(c)
	col.add_child(UI.wrap(UI.label("%s %s, day %d. %s nature.%s" % ["A" if me.stage() < 2 else "An", Data.STAGES[me.stage()], days + 1, State.nature(c), " Today: %s." % way.name if way.name != "" else ""], 40), 800))
	var l := State.bond_level(c)
	col.add_child(UI.label("Friendship %d" % l, 46, UI.ROSE))
	var hearts := []
	for i in 10:
		var im := UI.image("ic_love", 62)
		im.modulate = Color.WHITE if i < l else Color(0.35, 0.28, 0.45, 0.28)
		hearts.append(im)
	col.add_child(UI.row(hearts, 6))
	var fb := meter(State.bond_part(c) * 100.0, UI.ROSE)
	fb.custom_minimum_size.x = 680
	col.add_child(fb)
	col.add_child(UI.wrap(UI.label(State.PERKS[l - 1] if l >= 10 else "Next: " + State.PERKS[l].to_lower(), 34, UI.DIM), 800))
	var favs := []
	for k in ["food", "toy", "spot"]:
		var known: bool = k in c.known
		var id := State.fav(c, k)
		var v := UI.column([UI.image((id if k != "spot" else "ic_love") if known else {"food": "ic_food", "toy": "ic_play", "spot": "ic_love"}[k], 104), UI.label(({"chin": "Chin", "head": "Head", "back": "Back"}[id] if k == "spot" else Data.item_name(id)) if known else "?", 30)], 0)
		if not known: v.get_child(0).modulate = Color(0.3, 0.25, 0.4, 0.35)
		v.custom_minimum_size.x = 230
		favs.append(v)
	col.add_child(UI.label("Favourites", 38))
	col.add_child(UI.row(favs, 14))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in 5:
		g.add_child(UI.label(State.PERS[i], 34))
		g.add_child(meter(c.pers[i], [UI.ROSE, UI.GOLD, UI.SKY, UI.MINT, UI.LILAC][i]))
	col.add_child(g)
	if State.s.cats.size() > 1:
		var r := []
		for i in State.s.cats.size(): r.append(UI.pic("cat_%d" % int(State.s.cats[i].kind), func() -> void:
			Main.me.close_sheet()
			for q in pets: if is_same(q.c, State.s.cats[i]): return choose(q)
			State.s.active = i                               # in another room: go and see
			RoomsBar.travel(State.s.cats[i].at), UI.PINK if is_same(State.s.cats[i], me.c) else UI.PAPER, 150))
		col.add_child(UI.row(r))
	if State.s.cats.size() < State.max_cats(): col.add_child(UI.button("Call another comet", func(): Main.me.go("hatch", "more"), UI.GOLD, 42, "ic_star"))
	col.add_child(UI.row([UI.button("Diary", func() -> void:
		Main.me.close_sheet()
		diary(), UI.PINK), UI.button("Close", Main.me.close_sheet, UI.LILAC)], 24))
func meter(v: float, c: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(440, 34)
	b.add_theme_stylebox_override("background", UI.box(Color("e4d8ef"), 16, 5, 0, 0, 0))
	b.add_theme_stylebox_override("fill", UI.box(c, 16, 5, 0, 0, 0))
	b.value = v
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b

func choose(p: Pet) -> void:
	me = p
	for i in State.s.cats.size(): if is_same(State.s.cats[i], p.c): State.s.active = i
	State.touch()
	name_btn.text = p.c.name
	name_btn.icon = UI.icon("cat_%d" % int(p.c.kind))
	p.talk("chirp")
	if p.seat.is_empty() and not p.sleeping(): p.do("happy", "purr_bliss", 2)

func more() -> void:
	var col := Main.me.sheet("")
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 26)
	for k in [["ic_wear", "Dress up", "wear"], ["ic_room", "Decorate", "decorate"], ["ic_photo", "Camera", "camera"], ["polaroid", "Diary", ""], ["ic_study", "Study", "study"], ["ic_friends", "Friends", "friends"], ["ic_set", "Settings", "settings"]]:
		var v := UI.pic(k[0], func() -> void:
			Main.me.close_sheet()
			if k[2] == "": diary()
			else: Main.me.go(k[2]), UI.LILAC, 210)
		v.add_child(UI.label(k[1], 36))
		g.add_child(v)
	col.add_child(g)

func back() -> void:
	if mode != "": stop_mode()
	else: Main.me.ask("Leave Cat Pet?", "%s will be fine until you're back." % me.c.name, "Leave", func() -> void:
		State.save_now()
		get_tree().quit(), "Stay")

# --- the diary: moments and photos of the room
func picture() -> Image:
	var was := ui.visible
	ui.visible = false
	Main.me.top.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	ui.visible = was
	Main.me.top.visible = true
	if im == null: return Image.create(8, 8, false, Image.FORMAT_RGB8)
	var w := im.get_width()
	var hh := im.get_height()
	var q := mini(w, hh)
	im = im.get_region(Rect2i((w - q) / 2, int((hh - q) * 0.55), q, q))
	im.convert(Image.FORMAT_RGB8)
	im.resize(640, 640, Image.INTERPOLATE_LANCZOS)
	return im
var _posing := false
func photo() -> void:
	if _posing: return
	_posing = true
	for p in pets:                                   # everyone who is awake strikes a pose
		if p.lock != "" or p.sleeping() or p.c.grump or not p._hop.is_empty(): continue
		if p.moving: p.stop()
		var how: Array = State.photo_pose(p.c)
		if p.seat.is_empty(): p.turn_to = clampf(atan2(cam.global_position.x - p.position.x, cam.global_position.z - p.position.z), -0.7, 0.7)
		p.do(how[0] if p.seat.is_empty() else "sit", how[1], 3.0)
		if String(p.way.get("main", "")) == "y2k": p.a.emote("sparkle")
	await get_tree().create_timer(0.65).timeout
	_posing = false
	if not is_inside_tree(): return
	Sfx.play("shutter")
	Sfx.buzz(50)
	var im := await picture()
	State.remember("photo", "%s at home" % me.c.name, me.c, im)
	var done := func() -> int: return Prompts.today().filter(func(p): return p.done).size()
	var before: int = done.call()
	State.note("photo", Prompts.look(pets.filter(func(p): return cam.is_position_in_frustum(p.a.head_pos())).map(func(p): return [p.c, p.sleeping()])))
	var won: int = done.call() - before
	if won: Main.me.toast("Photo idea! +%d coins" % (won * Prompts.COINS), "ic_coin", 2.4)
	else: Main.me.toast("Kept in the diary", "polaroid")
static func when(t: int) -> String:
	var d := State.today() - t / 86400
	return "Today" if d <= 0 else "Yesterday" if d == 1 else "%d days ago" % d
func diary(page := 0) -> void:
	var col := Main.me.sheet("")
	col.add_child(load("res://src/v3/badge_view.gd").tabs(0, self))
	var E: Array = State.s.diary.duplicate()
	E.reverse()
	page = clampi(page, 0, maxi(0, (E.size() - 1) / 8))      # the last picture of a page may be gone
	var list := UI.column([], 18)
	list.custom_minimum_size.x = 800
	if E.is_empty(): list.add_child(UI.label("Nothing yet. It fills up by itself.", 40))
	for e in E.slice(page * 8, page * 8 + 8):
		var pic := TextureRect.new()
		if String(e.get("pic", "")) != "" and FileAccess.file_exists(State.memory_path(e)):
			var im := Image.load_from_file(State.memory_path(e))
			if im: pic.texture = ImageTexture.create_from_image(im)
		var tx := UI.column([UI.wrap(UI.label(e.text, 38), 440), UI.label(when(int(e.t)), 30, UI.DIM)], 2)
		tx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if pic.texture:
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.custom_minimum_size = Vector2(270, 270)
			if e.has("frame"): pic.custom_minimum_size = Vector2(270, 333)      # decorated: it has its own frame
			var card := PanelContainer.new()                 # a print with a white edge
			var st := UI.box(Color.WHITE, 8, 5, 26, 14, 14)
			st.border_width_bottom = 5
			card.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if e.has("frame") else st)
			card.add_child(pic)
			var bin := UI.button("", func() -> void: Main.me.ask("Remove this picture?", "It leaves the diary for good.", "Remove", func() -> void:
				State.forget(e)
				Main.me.close_sheet()
				diary(page), "Keep", true), UI.LILAC, 28, "ic_close")
			bin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			list.add_child(UI.row([card, tx, bin], 18))
		else: list.add_child(UI.row([UI.image({"love": "ic_love", "star": "ic_star", "grow": "ic_gift"}.get(e.k, "ic_love"), 92), tx], 22))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(820, clampf(size().y * 0.52, 500, 1100))
	sc.add_child(list)
	for n in list.find_children("*", "Button", true, false): n.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(sc)
	var go := func(d: int) -> void:
		Main.me.close_sheet()
		diary(page + d)
	var nav := []
	if page > 0: nav.append(UI.button("‹", go.bind(-1), UI.LILAC, 48))
	nav.append(UI.button("Photo", func() -> void:
		Main.me.close_sheet()
		photo(), UI.PINK, 46, "ic_photo"))
	nav.append(UI.button("Close", Main.me.close_sheet, UI.LILAC))
	if E.size() > page * 8 + 8: nav.append(UI.button("›", go.bind(1), UI.LILAC, 48))
	col.add_child(UI.row(nav, 20))

# --- three small stamps a day
func _stamps() -> void:
	for x in stamp_btn.get_children(): x.queue_free()
	var got := State.stamps()
	var o := []
	for i in 3:
		var im := UI.image(["ic_food", "ic_play", "ic_love"][i], 56)
		im.modulate = Color.WHITE if State.STAMPS[i] in got else Color(0.35, 0.28, 0.45, 0.28)
		o.append(im)
	var r := UI.row(o, 8)
	UI.full(r)
	r.offset_bottom = -8
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp_btn.add_child(r)
func _stamped(what: String, done: bool) -> void:
	_stamps()
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree(): return
	Main.me.toast("Today's card is full! +30" if done else {"feed": "Dinner stamp! +5", "play": "Play stamp! +5", "cuddle": "Cuddle stamp! +5"}[what], "ic_coin")
	Sfx.play("coin")
func stamp_card() -> void:
	Sfx.play("page")
	var col := Main.me.sheet("Today's card")
	var got := State.stamps()
	var o := []
	for i in 3:
		var on: bool = State.STAMPS[i] in got
		var im := UI.image(["ic_food", "ic_play", "ic_love"][i], 150)
		im.modulate = Color.WHITE if on else Color(0.35, 0.28, 0.45, 0.22)
		im.pivot_offset = Vector2(75, 75)
		im.rotation = [-0.12, 0.08, -0.05][i] if on else 0.0
		var p := UI.panel(im, [UI.GOLD, UI.MINT, UI.PINK][i] if on else Color("efe6f2"))
		o.append(UI.column([p, UI.label(["Dinner", "Play", "Cuddle"][i], 36)], 6))
	col.add_child(UI.row(o, 26))
	col.add_child(UI.wrap(UI.label("5 coins each, 30 for the last one. A fresh card every day, no hurry.", 36, UI.DIM), 780))
	if int(State.s.stamps.full) > 0: col.add_child(UI.label("Full cards: %d" % int(State.s.stamps.full), 40, UI.ROSE))
	col.add_child(UI.button("Close", Main.me.close_sheet, UI.LILAC))
func _bond_up(c: Dictionary, l: int) -> void:
	await get_tree().create_timer(2.4).timeout
	if not is_inside_tree(): return
	Main.me.toast("Friendship %d! %s" % [l, State.PERKS[l - 1]], "ic_love", 3.4)
	Sfx.play("win", 1.1, -4)
	for p in pets: if p.c == c: fx.burst(p.top(), ["ic_love"], 12, 1.8, 0.6, 0.24, 1.3)
	if l == 10: State.add_coins(100)
## A birthday of sorts: kitten to teen, teen to grown cat.
## The card never covers a scene, a trick lesson, a visitor or a toy: every wait is followed by a fresh look, and it starts over if you began something.
func _party_ok(p: Pet) -> bool:
	return mode == "" and lights and not Main.me.busy and Main.me.dialogs.get_child_count() == 0 and not hold and not stroking and p.lock == "" \
		and not (fun and (fun.busy or fun.events.now != "" or fun.toys.held or fun.toys.hunters.size()))
func _grown() -> void:
	for p in pets:
		var c := p.c
		var st := State.stage_of(c)
		if st <= int(c.get("seen_grown", 0)): continue
		await get_tree().create_timer(0.8).timeout
		while is_inside_tree() and is_instance_valid(p) and not _party_ok(p): await get_tree().create_timer(0.5).timeout   # the party waits
		if not is_inside_tree() or not is_instance_valid(p): return
		if not p.seat.is_empty() or p.sleeping(): 
			p.snooze = false
			p.walk_to(Vector3(0, 0, 0.9))
			await get_tree().create_timer(2.5).timeout
			if not is_inside_tree(): return
			if not is_instance_valid(p) or not _party_ok(p):
				_grown()
				return
		choose(p)
		p.stop()
		p.turn_to = 0.0
		p.do("happy", "ecstatic", 8)
		Sfx.play("win")
		for i in 3: fx.burst(p.top() + Vector3(randf_range(-0.8, 0.8), 0.3, 0), ["ball:pink", "ball:yellow", "ball:sky", "ball:mint", "ic_star"], 18, 2.4, 2.4, 0.12, 1.6)
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree(): return
		if not is_instance_valid(p) or not _party_ok(p):
			_grown()
			return
		var im := await picture()
		if not is_inside_tree(): return
		if not is_instance_valid(p) or not _party_ok(p):    # you began something while the picture was taken
			_grown()
			return
		State.remember("grow", "%s is %s now" % [c.name, ["a kitten", "a teen", "all grown up"][st]], c, im)
		c.seen_grown = st                               # only now: leaving early never loses the party
		State.add_coins(50)
		State.touch()
		var col := Main.me.sheet("%s grew up!" % c.name if st == 2 else "%s is a teen!" % c.name)
		var pic := TextureRect.new()
		pic.texture = ImageTexture.create_from_image(im)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.custom_minimum_size = Vector2(620, 620)
		var fr := UI.panel(pic, Color.WHITE)
		fr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(fr)
		col.add_child(UI.label("Kept in the diary", 38, UI.DIM))
		col.add_child(UI.button("Lovely", Main.me.close_sheet, UI.PINK, 52, "ic_love"))
		return

# --- small daily things
func greet() -> void:
	greet_at = time + 30
	if State.asleep_hours(): return
	if int(State.s.hello) != State.today():
		State.s.hello = State.today()
		State.add_coins(25)
		Main.me.toast("Hello! +25", "ic_coin")
		if not me.c.grump and me.seat.is_empty(): me.do({"tippytap": "tippytap", "headbob": "headbob", "slow": "sit"}.get(me.way.hello, "wave") if State.bond_level(me.c) < 8 else "twirl", "ecstatic" if me.way.main != "goth_grunge" else "cool_sassy", 3)
		me.talk("hi")
	var last := int(State.s.get("gift", State.now() - 6 * 3600))
	State.s.gift = last
	var morning: bool = State.bond_level(me.c) >= 4 and State.minute() < 660 and State.now() - last > 9 * 3600
	if (morning or (State.now() - last > 7 * 3600 and randi() % 2)) and not gift and not me.c.grump and mode == "": put_gift()
func put_gift() -> void:
	if gift: return
	var p := free_floor([Vector3(0.45, 0, 1.25), Vector3(-0.45, 0, 1.25), Vector3(0.0, 0, 1.45), Vector3(0.75, 0, 0.75), Vector3(-0.75, 0, 0.75), Vector3(0, 0, 0.3), Vector3(1.0, 0, 0.2), Vector3(-1.0, 0, 0.2)], 0.26)
	gift = Node3D.new()
	gift.position = p
	gift.add_child(Data.prop("gift_box", 1.45))
	var lid := Data.prop("gift_lid", 1.45)
	lid.position.y = 0.245 * 1.45
	gift.add_child(lid)
	gift.set_meta("lid", lid)
	gift.set_meta("foot", AABB(Vector3(-0.26, 0, -0.26), Vector3(0.52, 0.5, 0.52)))
	gift.add_child(Data.blob_shadow(0.34))
	add_child(gift)
	extra(gift)
	gift.scale = Vector3.ONE * 0.1
	create_tween().tween_property(gift, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
static func roll_gift(better := false) -> Array:            # [text, icon, id, how many]
	var r := randi() % 100 + (12 if better else 0)
	if r >= 62:
		var big := r >= 94
		var lim := 260 if big else 70
		var pool := []
		for id in Data.items:
			var it: Dictionary = Data.items[id]
			if it.price <= 0 or it.get("only", "") != "" or id in Data.pending or it.price > lim or (big and it.price < 110) or State.have(id) >= (90 if it.cat == "food" else 1): continue
			if not big and not (it.cat in ["trinket", "plant", "food", "neck", "toy"]): continue
			pool.append(id)
		if pool.size():
			var id: String = pool.pick_random()
			var n := 3 if Data.items[id].cat == "food" and int(Data.items[id].price) < 10 else 1
			State.give(id, n)
			return [Data.item_name(id), id, id, n]
	var n := randi_range(2, 6) * 5 if not better else randi_range(6, 12) * 5
	State.add_coins(n)
	return ["+%d coins" % n, "ic_coin", "coins", n]
func open_gift() -> void:
	if gift and start("gift", ""): play_scene("giving", {"gift": gift})
func gift_done() -> void:
	if not gift: return
	extra(gift, false)
	var g := gift
	gift = null
	var tw := g.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(g, "scale", Vector3.ONE * 0.05, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(g.queue_free)

# --- care
func start(m: String, t: String) -> bool:
	if mode != "" or not is_instance_valid(me): return false
	if me.c.grump and not (m in ["treat", "gift"]):
		me.say("ic_angry")
		me.talk("angry")
		Main.me.toast("Grumpy! Try a fish cracker", "ic_treat")
		return false
	if not lights: sleep_now()
	fun.hands_off()                                    # toys and visitors let go of the cats first
	mode = m
	for c in Main.me.toast_box.get_children(): if c is Control: c.position.y = maxf(c.position.y, toast_y + UI.safe().y)
	stroking = false
	me.seize("scene")
	if not me.seat.is_empty(): me.leave_bed()
	elif me._hop.is_empty():
		me.stop()
		me.do("sit")
	tip.text = t
	hud.visible = false
	show_coins = false
	orbit_v = Vector2.ZERO
	var x := UI.button("", stop_mode, UI.LILAC, 60, "ic_left")
	x.name = "leave"
	x.position = Vector2(24 + UI.safe().x, 20 + UI.safe().y)
	ui.add_child(x)
	return true
var _boxed := false
func play_scene(n: String, set_ := {}) -> void:
	act = load(n if n.begins_with("res://") else "res://src/life/%s.gd" % n).new()
	act.h = self
	act.me = me
	for k in set_: act.set(k, set_[k])
	add_child(act)
	if n in ["bathing", "playing"] and is_instance_valid(box) and not pets.any(func(p): return p.seat.get("node") == box):
		extra(box, false)                              # the box makes room, and is back afterwards
		var b := box
		box = null
		_boxed = true
		b.create_tween().tween_property(b, "scale", Vector3.ONE * 0.02, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		get_tree().create_timer(0.24).timeout.connect(b.queue_free)
	act.begin()
## The others trot out of the way and watch from the side.
func make_way(p: Vector3, r: float) -> void:
	for q in pets:
		if q == me: continue
		if q.lock != "" and q.lock != "watch": continue
		if q.sleeping() or not q.seat.is_empty():             # asleep or up on something: stays, but no ideas now
			q.part()
			q.lock = "watch"
			q.auto = false
		else: q.seize("watch")
		if not q.seat.is_empty() and Vector2(q.position.x - p.x, q.position.z - p.z).length() > r * 0.6: continue
		if Vector2(q.position.x - p.x, q.position.z - p.z).length() > r: continue
		var best := q.position
		var bd := -1.0
		for i in 60:
			var v := Vector3(randf_range(-2.0, 2.0), 0, randf_range(-1.0, 1.5))
			if q.gap(Vector2(v.x, v.z)) < 0.5 or not q.roomy(v): continue
			var d := minf(v.distance_to(p), r + 0.35) - 0.12 * v.distance_to(q.position) - 0.25 * maxf(0.0, absf(v.x) - Pet.wide)
			if d > bd:
				bd = d
				best = v
		q.walk_to(best, func() -> void:
			q.look_to(p)
			q.do("sit", "focused_hunt"), true)
		get_tree().create_timer(2.2).timeout.connect(func() -> void:       # boxed in behind a chair: jump out
			if mode == "" or not is_instance_valid(q) or not q._hop.is_empty() or not q.seat.is_empty(): return
			if Vector2(q.position.x - p.x, q.position.z - p.z).length() > r * 0.8: return
			var e := q.edge_near(best)
			if e.distance_to(p) < r * 0.8: return
			q.stop()
			q.look_to(e)
			q.hop_to(e, func() -> void: q.look_to(p), 0.3))
func stop_mode() -> void:
	mode = ""
	if is_instance_valid(act): act.queue_free()
	act = null
	if _boxed:
		_boxed = false
		_box.call_deferred()
	if is_instance_valid(tray): tray.queue_free()
	tray = null
	hold = false
	tip.text = ""
	bar.visible = false
	hud.visible = true
	show_coins = true
	if ui.has_node("leave"):
		ui.get_node("leave").name = "gone"
		ui.get_node("gone").queue_free()
	for q in pets:
		if q.lock in ["scene", "watch", ""]: q.let_go(1.5 + randf() * 3.0)
	me.think_t = 3
	me.a.speed = 1.0
	me.a.set_dirt(0)
	me.a.position = Vector3.ZERO
	if me.a.anim in ["chew", "bath", "roll", "flop", "shake", "lick", "air", "run"] and me._hop.is_empty() and not me.moving:
		me.a.air_k = -1.0
		me.a.play("sit")
	if not me.seat.is_empty() and not is_instance_valid(me.seat.get("node")): me.seat = {}
	if me.seat.is_empty() and me._hop.is_empty() and me.position.y > 0.12: me.hop_to(me.edge_near(me.position))
	State.touch()
## How this cat, in these clothes, says thank you.
func cheer(p: Pet, big: bool) -> Array:
	match String(p.way.get("main", "")):
		"goth_grunge": return ["watch", "smug_mischief"] if not big else ["happy", "purr_bliss"]
		"y2k": return ["headbob", "starry_awe" if big else "cool_sassy"]
		"skater": return ["wave", "ecstatic" if big else "smug_mischief"]
		"cutesy": return ["tippytap", "ecstatic"]
	return ["happy", "ecstatic" if big else "purr_bliss"]
func finish(ic := "ic_love", how := ["happy", "purr_bliss"]) -> void:
	if mode == "" or not is_instance_valid(act): return
	act.step = 9
	bar.visible = false
	tip.text = ""
	me.a.hop = 0
	me.a.play(how[0])
	me.a.mood = how[1]
	if me.way.get("main", "") == "goth_grunge": me.a.slow_blink()
	me.talk("happy")
	Sfx.play("combo")
	Sfx.buzz(60)
	fx.burst(me.top() - Vector3(0, 0.3, -0.2), [ic], 9, 1.3, 0.2, 0.26, 1.2)
	var was := act
	await get_tree().create_timer(1.9).timeout
	if mode != "" and act == was: stop_mode()

func show_bar(c: Color) -> void:
	bar.add_theme_stylebox_override("fill", UI.box(c, 24, 6, 0, 0, 0))
	bar.value = 0
	bar.visible = true

func shelf(ids: Array, cb: Callable) -> void:
	var r := []
	for id in ids:
		var n := State.have(id)
		var known: bool = (id == State.fav(me.c, "food") and "food" in me.c.known) or (id == State.fav(me.c, "toy") and "toy" in me.c.known)
		var v := UI.pic(id, func() -> void:
			tray.queue_free()
			tray = null
			cb.call(id), UI.PINK if known else UI.PAPER, 190, "", "×%d" % n if n > 1 else "")
		v.add_child(UI.label("Tricks" if id == "ic_trick" else Data.item_name(id), 28, Color.WHITE, 10))
		r.append(v)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(minf(1000, r.size() * 214), 270)
	sc.add_child(UI.row(r, 18))
	for n in sc.find_children("*", "Button", true, false): n.mouse_filter = Control.MOUSE_FILTER_PASS
	tray = bottom(sc, 60)
	UI.pop(tray)

func food() -> void:
	if not start("food", "What's for dinner?"): return
	var ids := ["food_kibble"]
	for id in Data.by_cat.food:
		if State.have(id) and not (id in ["treat_fish", "food_kibble"]): ids.append(id)
	shelf(ids, func(id) -> void:
		make_way(dish.position, 1.4)
		play_scene("feeding", {"id": id}))
func water() -> void:
	if start("water", ""):
		make_way(drink.position, 1.4)
		play_scene("feeding", {"id": "water"})
func play() -> void:
	if not start("play", "Pick a toy"): return
	shelf(["ic_trick"] + Data.by_cat.toy.filter(func(i): return State.have(i)), func(id) -> void:
		if id == "ic_trick": play_scene("res://src/v3/trick_scene.gd")
		else: play_scene("playing", {"id": id}))
func bath() -> void:
	if start("bath", ""): play_scene("bathing")
func treat() -> void:
	if mode != "": return
	if State.have("treat_fish") <= 0:
		if not me.c.grump:
			Main.me.toast("No fish crackers left. The shop has some", "ic_treat", 2.6)
			return
		State.give("treat_fish")
		Main.me.toast("Found one in a drawer!", "ic_treat")
	var was: bool = me.c.grump
	if not start("treat", ""): return
	State.use("treat_fish")
	play_scene("snack", {"was": was})

func sleep_now() -> void:
	lights = not lights
	room.create_tween().tween_property(room, "hush_lamps", 1.0 if lights else 0.30, 0.8)      # lamps become night-lights
	Sfx.play("move", 0.7)
	if not lights: State.note("slept")
	for p in pets:
		p.lights_off = not lights
		if not lights:
			p.part()
			p.stop()
			p.think_t = randf_range(0.3, 1.5)
		else: p.think_t = 1.0
	Main.me.toast("Lights off. Sweet dreams!" if not lights else "Lights on", "ic_sleep", 1.4)

# --- shaking the phone rattles the treat box, or helps a wet cat dry
func _shaken(k: float) -> void:
	if mode == "bath" and is_instance_valid(act): return act.shaken()
	if mode != "" or not lights: return
	Sfx.play("rattle")
	Sfx.buzz(40)
	shake = 0.3 * k
	for i in pets.size():
		var p := pets[i]
		if p.c.grump or not p.auto or p.sleeping(): continue
		p.part()
		p.talk("ask")
		p.a.emote("!")
		p.walk_to(p.edge_near(Vector3((i - (pets.size() - 1) / 2.0) * 1.05, 0, 1.5)), func() -> void:
			p.turn_to = 0
			p.do("sit", "starry_awe", 5)
			p.say("ic_treat"), true)
		p.a.mood = "focused_hunt"

# --- fingers
func cat_at(p: Vector2) -> Pet:
	var best: Pet = null
	var bd := 1e9
	for q in pets:
		var hd := cam.unproject_position(q.a.head_pos())
		var b := cam.unproject_position(q.a.global_position + Vector3(0, 0.3, 0))
		var r := size().y * 0.42 / tan(deg_to_rad(cam.fov / 2)) / cam.global_position.distance_to(q.a.head_pos())
		var d := minf(p.distance_to(hd) - r, p.distance_to(b) - r * 1.1)
		if d < 0 and d < bd:
			bd = d
			best = q
	return best
## Which part of the cat is under the finger.
func part_at(p: Vector2) -> String:
	if me.a.anim in ["roll", "flop"]: return "belly"
	var hd := cam.unproject_position(me.a.head_pos())
	var up := cam.unproject_position(me.a.head_pos() + Vector3.UP * float(me.a.S.head))
	var r := hd.distance_to(up)
	var d := p - hd
	if d.length() < r * 1.35: return "chin" if d.y > r * 0.30 else "head"
	return "back"
func press(i: int, p: Vector2) -> void:
	if i > 0: return
	finger = p
	finger_v = Vector2.ZERO
	hold = true
	moved = 0
	if mode != "":
		if is_instance_valid(act): act.press()
		return
	if gift and p.distance_to(cam.unproject_position(gift.global_position + Vector3.UP * 0.25)) < 130: return open_gift()
	if fun.press(p): return
	var c := cat_at(p)
	if c:
		if c != me and pets.size() > 1: choose(c)
		stroking = true
		stroke_n = 0
		stroke_total = 0
		_petted = false
		shy = 0
		spot = part_at(p)
		me.a.look_at_point = Vector3.INF
	var side := "L" if p.x < size().x / 3 else "R" if p.x > size().x * 2 / 3 else "M"
	taps = (taps + side).right(9)             # the old goodbye code, now on the walls
	if taps == "LLRRLRLRM":
		taps = ""
		Sfx.play("gift")
		Main.me.ask("Call a new comet?", "%s will wave goodbye and walk to the stars. This can't be undone." % me.c.name, "Goodbye", func(): Main.me.go("hatch", "again"), "Stay", true)
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	if i > 0: return
	finger = p
	moved += rel.length()
	finger_v = finger_v.lerp(rel * 60.0, 0.4)
	if mode != "":
		if is_instance_valid(act): act.drag(rel)
		return
	if stroking: _stroke(rel)
	elif fun.drag(p): return
	else:
		var v := Vector2(-rel.x * 0.0019, rel.y * 0.0011)
		orbit += v
		orbit_v = orbit_v.lerp(v * 60, 0.5)
func release(i: int, p: Vector2) -> void:
	if i > 0: return
	hold = false
	if mode != "":
		if is_instance_valid(act): act.release()
		return
	if fun.release(): return
	if stroking and stroke_n < 40 and stroke_total < 40: poke()
	elif not stroking and moved < 24: _tap(p)
	stroking = false
## A tap on the room: the cat goes and uses the thing you pointed at.
func _tap(p: Vector2) -> void:
	var lamp := room.lamp_at(p, cam)
	if lamp: return room.toggle_lamp(lamp)
	var hit := _thing_at(p)
	if hit and hit in room.things and hit.get_meta("id") == "polybius":          # the arcade cabinet is the door to the mini games
		Sfx.play("ok")
		Sfx.buzz(30)
		fx.burst(hit.global_position + Vector3(0, 1.3, 0.5), ["ic_star"], 8, 1.4, 1.0, 0.18)
		Main.me.go("games")
		return
	if me.c.grump or not me.auto or me.lock != "" or me.moving or not me._hop.is_empty(): return
	var wake_ := me.sleeping()
	if hit == dish or hit == drink:
		me.say("ic_food" if hit == dish else "ic_water")
		return
	if hit and hit.has_meta("inside") or hit and hit in room.things and Room.perch(hit.get_meta("id")).size():
		me.snooze = false
		me.climb_up(hit)
		return
	if hit and hit in room.things and Data.items[hit.get_meta("id")].cat == "bed" and not wake_: return me.go_sleep()
	var wp := on_plane(p, Plane(Vector3.BACK, -Room.D / 2))
	if Room.WIN.has_point(Vector2(wp.x, wp.y)): return me.to_window()
	var f := on_plane(p)
	if hit == null and State.bond_level(me.c) >= 7 and f.z < 1.6 and f.z > -1.2 and absf(f.x) < 2.0 and not wake_: me.walk_to(me.edge_near(f))
## The thing under the finger, the nearest one first.
func _thing_at(p: Vector2) -> Node3D:
	var hit: Node3D = null
	var bd := 1e9
	for n in room.things + room.get_meta("extra"):
		if not is_instance_valid(n) or n == gift: continue
		var b: AABB = Data.bounds(n.get_meta("id")) if n in room.things else n.get_meta("foot")
		var k := Room.FS if n in room.things else 1.0
		var r2 := Rect2(cam.unproject_position(n.to_global(b.get_center() * (1.0 if n.scale.x > 1.01 else k))), Vector2.ZERO)
		for c in 8:
			var e := b.get_endpoint(c) * (1.0 if n.scale.x > 1.01 else k)
			r2 = r2.expand(cam.unproject_position(n.to_global(e)))
		if r2.has_point(p):
			var d := cam.global_position.distance_to(n.global_position)
			if d < bd:
				bd = d
				hit = n
	return hit

func poke() -> void:
	if me.sleeping():
		purr_t = 1.5
		fx.rise(me.top(), "ic_love")
		return
	if me.c.grump:
		me.say("ic_angry")
		me.talk("angry")
		Main.me.toast("Grumpy! Try a fish cracker", "ic_treat")
		return
	if not me._hop.is_empty(): return
	if spot == "belly": return _belly()
	me.part()
	if me.moving: me.stop()
	if me.seat.is_empty(): me.turn_to = 0
	var main: String = me.way.main
	if main == "goth_grunge":                    # one slow look, that is all you get
		me.do("sit", "cool_sassy", 3)
		me.a.slow_blink()
	elif main == "y2k":                          # strikes a pose
		me.do("wave", "cool_sassy", 2.4)
		me.a.emote("sparkle")
	elif main == "skater": me.do("headbob", "smug_mischief", 2.4)
	elif main == "cutesy" and me.seat.is_empty(): me.do("tippytap", "ecstatic", 2.4)
	else:
		me.do("happy", "purr_bliss", 2.5)
		if State.bond_level(me.c) >= 2: me.a.slow_blink()
	me.a.hop = 0
	me.a.squash = 0.86
	me.talk("chirp")
	Sfx.buzz(20)
	fx.rise(me.top(), "ic_love", 0.26)
	if float(me.c.need[4]) < 70: State.care(4, 2, me.c)
## A soft tummy is a trap, unless you are very good friends.
func _belly() -> void:
	if State.bond_level(me.c) >= 5 or (State.bond_level(me.c) >= 3 and float(me.c.pers[0]) > 70):
		purr_t = 1.5
		me.a.mood = "ecstatic"
		me.think_t = 3
		State.pet_bond(me.c, 0.2)
		return
	if me.a.anim == "slap": return
	me.a.play("slap", 0.2)
	me.a.mood = "smug_mischief"
	me.think_t = 2.5
	stroking = false
	Sfx.play("swipe", 1.4, -8)
	Sfx.buzz(45, 0.7)
	me.talk("chirp", 1.2)
	me.say("ic_angry", 1.6)
func _stroke(rel: Vector2) -> void:
	stroke_n += rel.length()
	stroke_total += rel.length()
	if stroke_n < 60 or not me._hop.is_empty(): return
	if me.c.grump:
		if stroke_n > 400:
			stroke_n = 0
			me.say("ic_angry")
			me.talk("angry")
		return
	spot = part_at(finger)
	if spot == "belly": return _belly()
	var main: String = me.way.main
	me.part()
	if main == "goth_grunge" and stroke_total < 900 and not me.sleeping():      # not in front of people
		if me.a.mood != "grumpy_glare":
			if me.moving: me.stop()
			me.turn_to = me.rotation.y + 0.36 * signf(cam.unproject_position(me.a.head_pos()).x - finger.x + 0.01)
			me.a.play("sit")
			me.a.mood = "grumpy_glare"
			me.think_t = 4
		if stroke_total > 620: me.a.mood = "cool_sassy"
		return
	purr_t = 1.4
	var good := spot == State.fav(me.c, "spot")
	if not me.sleeping():
		if me.moving: me.stop()
		if not (me.a.anim in ["happy", "knead", "loaf", "tippytap"]):
			if main == "cutesy" and me.seat.is_empty(): me.do("tippytap", "ecstatic", 4)
			else: me.do("happy", "purr_bliss", 4)
		me.a.mood = "ecstatic" if good and stroke_total > 500 else "purr_bliss"
		me.think_t = 3
		if me.seat.is_empty(): me.turn_to = 0.2 * signf(finger.x - size().x / 2)
		if State.bond_level(me.c) >= 6 and stroke_total > 3000 and me.seat.is_empty() and me.a.anim != "knead": me.do("knead", "purr_bliss", 6)
	State.care(4, rel.length() * (0.020 if good else 0.012), me.c)
	State.pet_bond(me.c, rel.length() * (0.0011 if good else 0.0006))
	if stroke_total > 900 and not _petted:      # once for every good long stroke
		_petted = true
		State.stamp("cuddle")
		State.note("petted")
	if good and stroke_total > 1200 and State.discover(me.c, "spot", spot):
		me.say("ic_love+ic_star", 2.8)
		Main.me.toast("%s's favourite spot!" % me.c.name, "ic_love", 2.4)
	turns += int(rel.length())
	if turns > (420 if good else 700):
		turns = 0
		fx.rise(cam.project_position(finger, 5.0), "ic_love", 0.24)
		Sfx.buzz(16, 0.3)
		if randi() % 4 == 0:
			me.talk("chirp")
			me.a.slow_blink()

func tick(dt: float) -> void:
	for p in pets: p.tick(dt)
	if is_instance_valid(act) and mode != "": act.tick(dt)
	# the camera walks round the room and leans in for a scene
	orbit += orbit_v * dt * (0.0 if hold else 1.0)
	orbit_v *= exp(-dt * 5.0)
	orbit = Vector2(clampf(orbit.x, -0.46, 0.46), clampf(orbit.y, -0.16, 0.30))
	look = look.lerp(Phone.tilt, 1.0 - exp(-dt * 6.0))
	var wide := clampf(size().x / size().y / 0.5625, 0.8, 1.6)
	var yaw := orbit.x + look.x * 0.085
	var pit := 0.165 + orbit.y - look.y * 0.04
	var mid := Vector3(orbit.x * 1.9, 1.02, 0)
	var from := mid + Vector3(sin(yaw) * cos(pit), sin(pit), cos(yaw) * cos(pit)) * 8.2
	var to := mid
	var fov := 42.0 if wide < 1.2 else 38.0
	if mode != "" and is_instance_valid(act) and act.view.size():
		from = act.view[0] + Vector3(look.x * 0.3, -look.y * 0.15, 0)
		to = act.view[1]
		fov = act.view[2] if wide < 1.2 else act.view[2] - 3.0
		var up := Vector3(0, from.distance_to(to) * tan(deg_to_rad(fov / 2)) * 0.20, 0)      # less floor below, more wall above
		from += up
		to += up
	var k := 1.0 - exp(-dt * (4.0 if mode != "" else 9.0))
	eye = eye.lerp(from, k)
	eye_to = eye_to.lerp(to, k)
	eye_fov = lerpf(eye_fov, fov, k)
	aim(eye, eye_to, eye_fov)
	_light(dt)
	purr_t = maxf(0, purr_t - dt)
	Sfx.purr(purr_t > 0)
	if mode == "" and time > greet_at: greet()
	if gift and mode != "gift":
		var b := fmod(time, 2.6)
		gift.rotation.z = sin(b * 40) * 0.05 if b < 0.35 else 0.0
	if mode == "" and not stroking:
		if hold and State.bond_level(me.c) >= 3 or hold and me.a.anim == "sit": me.gaze(cam.project_position(finger, 4.5))
		elif me.mate == null: me.gaze(cam.global_position if me.a.anim == "sit" and fmod(time, 9.0) > 5.0 else Vector3.INF)
	fun.tick(dt)
	care_dot.visible = need_bars.any(func(b): return float(me.c.need[b[0]]) < 28.0) and not care_row.visible
	for b in need_bars:
		var v: float = me.c.need[b[0]]
		b[1].value = v
		var lv := 2 if v > 55 else 1 if v > 28 else 0
		if lv != b[2]:
			b[2] = lv
			b[1].add_theme_stylebox_override("fill", UI.box([Color("f0586a"), UI.GOLD, UI.MINT][lv], 13, 4, 0, 0, 0))
	if State.cold() and mode == "" and fmod(time, 7.0) < 2.0:
		me.shiver = 0.1
		if int(time * 3) != int((time - dt) * 3): fx.burst(me.a.head_pos() + Vector3(0, -0.1, 0.5), ["ball:white"], 1, 0.4, -0.5, 0.09, 0.9)

func _light(dt: float) -> void:
	State.set_tint(State.tint() * (Color(1, 1, 1) if lights else Color(0.55, 0.55, 0.75)))
	State.light_mood(State.hour_mood())
	if State.weather() == 5:
		bolt_in -= dt
		if bolt_in <= 0:
			bolt_in = randf_range(8, 22)
			bolt = 1.0
			_thunder()
	bolt = maxf(0, bolt - dt * 3)
	room.sky.set_shader_parameter("bolt", bolt)
func _thunder() -> void:
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree(): return
	Sfx.play("thunder")
	if mode != "": return
	for p in pets:
		if p.lock != "" or p.a.anim == "scared" or p.c.grump or not p.seat.is_empty() or not p._hop.is_empty(): continue
		p.part()
		p.stop()
		p.do("scared", "shy_hiding", 6)
		p.shiver = 5
		p.talk("sad")
