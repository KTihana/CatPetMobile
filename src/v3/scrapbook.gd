extends Control
## Decorating a print: choose a frame, put stickers on, push, turn and size them. The finished print goes into the diary.
const Print := preload("res://src/v3/print.gd")
var paper: Control                # the print
var after := Callable()
var cat := {}
var sel := -1
var grab := ""                    # "" move turn
var off := Vector2.ZERO
var was := Vector2.ZERO
var touches := {}
var two := []                     # [distance, angle, scale, turn] when a second finger came down
var tray: Control
var tab := 0
var k := 1.0
var saving := false
## The table with your print on it. im: the photo; done(saved) is called at the end.
static func decorate(im: Image, words: String, c: Dictionary, done := Callable()) -> Control:
	var e: Control = load("res://src/v3/scrapbook.gd").new()
	e.cat = c
	e.after = done
	UI.full(e)
	Main.me.dialogs.add_child(e)
	e.lay(im, words)
	return e
func lay(im: Image, words: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("cancel", func() -> void: _leave())
	var z := get_viewport_rect().size
	var sf := UI.safe()
	paper = Print.new()
	paper.photo = ImageTexture.create_from_image(im)
	paper.words = words
	k = minf((z.x - 150) / Print.SIZE.x, (z.y - 760 - sf.y - sf.w) / Print.SIZE.y)
	paper.scale = Vector2.ONE * k
	paper.position = Vector2((z.x - Print.SIZE.x * k) / 2, 150 + sf.y)
	add_child(paper)
	var marks := UI.full(Control.new())
	marks.name = "marks"
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.draw.connect(_marks.bind(marks))
	add_child(marks)
	var x := UI.button("", _leave, UI.LILAC, 60, "ic_left")
	x.position = Vector2(24 + sf.x, 20 + sf.y)
	add_child(x)
	var t := UI.label("Decorate", 60, Color.WHITE, 16)
	t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	t.offset_top = 36 + sf.y
	add_child(t)
	_tray()
func _draw() -> void:                                         # a wooden table top
	var z := size
	draw_rect(Rect2(Vector2.ZERO, z), Color("a8714a"))
	var g := RandomNumberGenerator.new()
	g.seed = 4
	var n := 7
	for i in n:
		var w := z.x / n
		var c := Color("b67d52").lerp(Color("8f5c3e"), g.randf())
		draw_rect(Rect2(i * w, 0, w, z.y), c)
		for j in 16: 
			var y := g.randf() * z.y
			var x := i * w + 12 + g.randf() * (w - 24)
			draw_line(Vector2(x, y), Vector2(x + g.randf_range(-6, 6), y + g.randf_range(120, 420)), Color(c.darkened(0.25), 0.5), g.randf_range(3, 8), true)
		draw_line(Vector2(i * w, 0), Vector2(i * w, z.y), Color("0e0a14", 0.85), 6)
	if paper:                                                # the print casts a soft plum shade
		for i in 5: draw_rect(Rect2(paper.position + Vector2(10 + i * 3, 14 + i * 5), Print.SIZE * k), Color("2e1a3c", 0.13))
func _tray() -> void:
	if is_instance_valid(tray): tray.queue_free()
	var o := []
	if tab == 0:
		var two_rows := GridContainer.new()
		var mine := Stickers.owned()
		two_rows.columns = maxi(6, ceili(mine.size() / 2.0))
		two_rows.add_theme_constant_override("h_separation", 12)
		two_rows.add_theme_constant_override("v_separation", 8)
		for id in mine: two_rows.add_child(UI.pic(id, _add.bind(id), UI.PAPER, 122))
		o.append(two_rows)
		var gone := Stickers.missing().size()
		if gone > 0:
			var m := UI.wrap(UI.label("%d more to find: capsules, photo ideas, friends next door" % gone, 30, UI.DIM), 270)
			o.append(m)
	else:
		for f in Print.FRAMES:
			var p: Control = Print.new()
			p.photo = paper.photo
			p.frame = f
			var q := 0.205
			p.scale = Vector2.ONE * q
			var open: bool = Print.open(f)
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Print.SIZE * q + Vector2(20, 20)
			UI.tint_button(b, UI.GOLD if f == paper.frame else UI.PAPER, 20, 8, 8)
			p.position = Vector2(10, 7)
			b.add_child(p)
			if not open:
				p.modulate = Color(0.6, 0.55, 0.7, 0.6)
				var l := UI.image("ic_lock", 80)
				l.position = b.custom_minimum_size / 2 - Vector2(40, 40)
				b.add_child(l)
			b.pressed.connect(func() -> void:
				if not open:
					Sfx.play("no")
					Main.me.toast(_who(f), "ic_lock", 2.6)
					return
				paper.frame = f
				paper.queue_redraw()
				Sfx.play("page")
				_tray())
			o.append(b)
	var r := UI.row(o, 16)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(minf(size.x if size.x > 0 else 1080.0, get_viewport_rect().size.x) - 110, 268)
	sc.add_child(r)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	for b in sc.find_children("*", "Button", true, false): b.mouse_filter = Control.MOUSE_FILTER_PASS
	var set_tab := func(i: int) -> void:
		tab = i
		_tray()
	var tabs := UI.row([UI.button("Stickers", set_tab.bind(0), UI.PINK if tab == 0 else Color("eadff2"), 42, "ic_sticker" if UI.icon("ic_sticker") else ""), UI.button("Frames", set_tab.bind(1), UI.SKY if tab == 1 else Color("eadff2"), 42)], 16)
	tray = UI.panel(UI.column([tabs, sc, UI.button("Into the diary", _save, UI.MINT, 52, "ic_scrapbook" if UI.icon("ic_scrapbook") else "polaroid")], 12))
	tray.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tray.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tray.offset_bottom = -20 - UI.safe().w
	tray.offset_top = tray.offset_bottom
	add_child(tray)
static func _who(f: String) -> String:
	for b in Badges.LIST: if b[5].get("frame", "") == f: return "Badge: %s" % b[1]
	return "Not yet"
func _add(id: String) -> void:
	if paper.stickers.size() >= 24:
		Main.me.toast("That's a full print!", id)
		return
	var c := Print.WIN.get_center() + Vector2(randf_range(-170, 170), randf_range(-210, 210))
	paper.stickers.append({"id": id, "p": c, "a": randf_range(-0.25, 0.25), "s": 1.0})
	sel = paper.stickers.size() - 1
	Sfx.play("peel", randf_range(0.95, 1.1))
	Sfx.buzz(15)
	_again()
func _again() -> void:
	paper.queue_redraw()
	get_node("marks").queue_redraw()
func to_paper(p: Vector2) -> Vector2: return (p - paper.position) / k
func to_table(p: Vector2) -> Vector2: return paper.position + p * k
func _r(q: Dictionary) -> float: return 105.0 * float(q.s)
func _corner(q: Dictionary, s: Vector2) -> Vector2: return to_table(q.p + (s * _r(q)).rotated(q.a)) + (s * 26.0).rotated(q.a)
func _marks(m: Control) -> void:
	if sel < 0 or sel >= paper.stickers.size() or saving: return
	var q: Dictionary = paper.stickers[sel]
	var c := []
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: c.append(_corner(q, s))
	for i in 4: m.draw_dashed_line(c[i], c[(i + 1) % 4], UI.INK, 10, 22)
	for i in 4: m.draw_dashed_line(c[i], c[(i + 1) % 4], Color.WHITE, 5, 22)
	for h in [[c[2], UI.GOLD, "ic_turn"], [c[0], UI.ROSE, "ic_close"]]:
		m.draw_circle(h[0], 45, UI.INK, true, -1, true)
		m.draw_circle(h[0], 38, h[1], true, -1, true)
		m.draw_texture_rect(UI.icon(h[2]), Rect2(h[0] - Vector2(29, 29), Vector2(58, 58)), false)
func _gui_input(e: InputEvent) -> void:
	if saving: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: _down(e.position)
		else: grab = ""
	elif e is InputEventMouseMotion and grab != "" and two.is_empty(): _move(e.position)
	elif e is InputEventMouseButton and e.pressed and sel >= 0 and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var q: Dictionary = paper.stickers[sel]
		q.s = clampf(float(q.s) * (1.08 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.92), 0.4, 2.6)
		_again()
func _down(p: Vector2) -> void:
	was = p
	grab = ""
	if sel >= 0 and sel < paper.stickers.size():
		var q: Dictionary = paper.stickers[sel]
		if p.distance_to(_corner(q, Vector2(1, 1))) < 62:
			grab = "turn"
			return
		if p.distance_to(_corner(q, Vector2(-1, -1))) < 62:
			paper.stickers.remove_at(sel)
			sel = -1
			Sfx.play("peel", 0.8)
			return _again()
	sel = -1
	for i in range(paper.stickers.size() - 1, -1, -1):
		var q: Dictionary = paper.stickers[i]
		if to_paper(p).distance_to(q.p) < maxf(_r(q), 62.0 / k):
			paper.stickers.remove_at(i)                       # the one you touch comes to the top
			paper.stickers.append(q)
			sel = paper.stickers.size() - 1
			grab = "move"
			off = q.p - to_paper(p)
			Sfx.play("soft", 1.5, -14)
			break
	_again()
func _move(p: Vector2) -> void:
	if sel < 0: return
	var q: Dictionary = paper.stickers[sel]
	if grab == "move": q.p = (to_paper(p) + off).clamp(Vector2.ZERO, Print.SIZE)
	elif grab == "turn":
		var v := p - to_table(q.p)
		q.s = clampf((v.length() - 36.0) / (105.0 * k * sqrt(2.0)), 0.4, 2.6)
		q.a = v.angle() - PI / 4
	_again()
func _input(e: InputEvent) -> void:                           # two fingers on a sticker: size and turn at once
	if e is InputEventScreenTouch:
		if e.pressed: touches[e.index] = e.position
		else: touches.erase(e.index)
		two = []
		if touches.size() == 2 and sel >= 0:
			var v: Vector2 = touches.values()[1] - touches.values()[0]
			two = [maxf(v.length(), 1.0), v.angle(), float(paper.stickers[sel].s), float(paper.stickers[sel].a)]
	elif e is InputEventScreenDrag:
		touches[e.index] = e.position
		if two.size() and touches.size() == 2 and sel >= 0:
			var v: Vector2 = touches.values()[1] - touches.values()[0]
			paper.stickers[sel].s = clampf(two[2] * v.length() / two[0], 0.4, 2.6)
			paper.stickers[sel].a = two[3] + v.angle() - two[1]
			_again()
func _save() -> void:
	if saving: return
	saving = true
	sel = -1
	_again()
	var im: Image = await paper.develop()
	if im == null:
		saving = false
		Main.me.toast("That didn't work. Try again", "ic_photo")
		return
	State.remember("photo", paper.words, cat, im)
	if State.s.diary.size(): State.s.diary[-1].frame = 1
	State.touch()
	Sfx.play("gift")
	Sfx.buzz(40)
	tray.visible = false
	var tw := create_tween().set_parallel()
	paper.pivot_offset = Vector2.ZERO
	tw.tween_property(paper, "position", paper.position + Vector2(Print.SIZE.x * k * 0.35, size.y * 0.5), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(paper, "scale", Vector2.ONE * k * 0.25, 0.55)
	tw.tween_property(paper, "rotation", 0.5, 0.55)
	await get_tree().create_timer(0.6).timeout
	Main.me.toast("Kept in the diary", "polaroid")
	_end(true)
func _leave() -> void:
	if saving: return
	if paper.stickers.is_empty(): return _end(false)
	Main.me.ask("Leave the print?", "It isn't in the diary yet.", "Leave", _end.bind(false), "Stay")
func _end(ok: bool) -> void:
	if is_inside_tree(): get_parent().remove_child(self)
	queue_free()
	if after.is_valid(): after.call(ok)

# ------------------------------------------------------------------ the Photos page of the diary
static func when(t: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(t)
	return "%d %s" % [d.day, ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][int(d.month) - 1]]
static func ideas(w := 390.0) -> Control:
	var o := []
	for p in Prompts.today():
		var im := UI.image("ic_ok" if p.done else Prompts.ICON[p.id] if UI.icon(Prompts.ICON[p.id]) else "ic_photo", 84)
		var l := UI.wrap(UI.label(Prompts.ALL[p.id], 30, UI.DIM if p.done else UI.INK), w - 150)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var c := UI.panel(UI.row([im, l], 12), Color("fff1c4") if p.done else Color("e6f3fd"))
		c.add_theme_stylebox_override("panel", UI.box(Color("fff1c4") if p.done else Color("e6f3fd"), 26, 5, 5, 14, 12))
		c.custom_minimum_size = Vector2(w, 132)
		c.set_meta("id", p.id)
		o.append(c)
	return UI.row(o, 18)
static func pic_of(e: Dictionary) -> Image:
	if String(e.get("pic", "")) == "" or not FileAccess.file_exists(State.memory_path(e)): return null
	return Image.load_from_file(State.memory_path(e))
static func album(home: Screen, page := 0) -> void:
	var col: VBoxContainer = Main.me.sheet("")
	col.add_child(load("res://src/v3/badge_view.gd").tabs(1, home))
	col.add_child(UI.label("Photo ideas today, +%d each" % Prompts.COINS, 34, UI.DIM))
	col.add_child(ideas())
	var E: Array = State.s.diary.filter(func(e): return String(e.get("pic", "")) != "" and FileAccess.file_exists(State.memory_path(e)))
	E.reverse()
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 18)
	const N := 12
	for e in E.slice(page * N, page * N + N):
		var im := pic_of(e)
		if im == null: continue
		im.resize(256, int(256.0 * im.get_height() / im.get_width()), Image.INTERPOLATE_LANCZOS)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		UI.tint_button(b, Color("fffaf2"), 12, 10, 10)
		b.custom_minimum_size = Vector2(256, 312)
		var t := TextureRect.new()
		t.texture = ImageTexture.create_from_image(im)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if e.has("frame") else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.clip_contents = true
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(t)
		for s in [[SIDE_LEFT, 14], [SIDE_TOP, 14], [SIDE_RIGHT, -14], [SIDE_BOTTOM, -22]]: t.set_offset(s[0], s[1])
		b.add_child(t)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(big.bind(e, home, page))
		g.add_child(b)
	if E.is_empty(): col.add_child(UI.wrap(UI.label("No photos yet. Take the first one!", 40), 780))
	else:
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(820, minf(ceilf(g.get_child_count() / 3.0) * 330.0, clampf(home.size().y * 0.42, 400, 990)))
		sc.add_child(g)
		col.add_child(sc)
	var nav := []
	var go := func(d: int) -> void:
		Main.me.close_sheet()
		album(home, page + d)
	if page > 0: nav.append(UI.button("‹", go.bind(-1), UI.LILAC, 48))
	nav.append(UI.button("Camera", func() -> void:
		Main.me.close_sheet()
		Main.me.go("camera"), UI.PINK, 46, "ic_photo"))
	nav.append(UI.button("Close", Main.me.close_sheet, UI.LILAC))
	if E.size() > page * N + N: nav.append(UI.button("›", go.bind(1), UI.LILAC, 48))
	col.add_child(UI.row(nav, 20))
static func big(e: Dictionary, home: Screen, page: int) -> void:
	var im := pic_of(e)
	if im == null: return
	Main.me.close_sheet()
	var back := func() -> void: album(home, page)
	var col: VBoxContainer = Main.me.sheet("", back)
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(im)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(760, 760.0 * im.get_height() / im.get_width())
	col.add_child(t)
	col.add_child(UI.wrap(UI.label("%s, %s" % [e.text, when(int(e.t))], 38), 780))
	var o := []
	if not e.has("frame"): o.append(UI.button("Decorate", func() -> void:
		Main.me.close_sheet()
		var who: Array = State.s.cats.filter(func(c): return int(c.kind) == int(e.get("cat", -1)))
		var c: Dictionary = who[0] if who.size() else State.cat()
		decorate(im, "%s, %s" % [c.name, when(int(e.t))], c, func(_ok): album(home)), UI.PINK, 46, "ic_sticker" if UI.icon("ic_sticker") else "ic_star"))
	o.append(UI.button("Remove", func() -> void: Main.me.ask("Remove this picture?", "It leaves the diary for good.", "Remove", func() -> void:
		State.forget(e)
		Main.me.close_sheet()
		album(home), "Keep", true), UI.GREY, 38))
	o.append(UI.button("Back", func() -> void:
		Main.me.close_sheet()
		album(home, page), UI.LILAC, 42))
	col.add_child(UI.row(o, 16))
