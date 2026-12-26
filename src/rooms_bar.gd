extends Control
## The little pill that moves you between the bedroom, the den and the balcony. A swipe in from the side does the same.
## Any screen that shows a room: preload("res://src/rooms_bar.gd").add(self)  - and rebuild from State.here() in setup(), because travelling reloads the screen.
const ICONS := {"room": ["ic_rooms", "ic_room"], "den": ["ic_den", "ic_study"], "nook": ["ic_balcony", "ic_town"]}
const EDGE := 150.0                # a swipe starts this close to the side (the phone keeps the outermost part for itself)
var may := Callable()              # false: not now (somebody is holding something)
var _from := Vector2.INF
static func add(s: Screen, may_ := Callable(), y := 148.0) -> Control:
	var b: Control = load("res://src/rooms_bar.gd").new()
	b.may = may_
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(b)
	s.ui.add_child(b)
	var r := []
	for k in Room.KINDS:
		var on: bool = State.s.where == k
		var open := Room.is_open(k)
		var ic: String = ICONS[k][0] if UI.icon(ICONS[k][0]) else ICONS[k][1]
		var c := Button.new()
		c.focus_mode = Control.FOCUS_NONE
		c.name = k
		c.custom_minimum_size = Vector2(92, 84)
		UI.tint_button(c, UI.GOLD if on else UI.PAPER, 24, 6, 4)
		if not on:                                    # the others lie flat in the pill
			for st in ["normal", "hover", "pressed"]: c.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		c.pressed.connect(func(): travel(k))
		var im := UI.image(ic, 64)
		im.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_KEEP_SIZE, 8)
		if on: im.offset_bottom -= 8
		im.modulate = Color.WHITE if open else Color(0.62, 0.56, 0.72, 0.55)
		c.add_child(im)
		if not open:
			var l := UI.image("ic_lock", 38)
			l.position = Vector2(50, 42)
			c.add_child(l)
		elif not on and State.s.cats.any(func(q): return q.get("at", "room") == k):
			var p := UI.image("ic_paw", 32)              # somebody is in there
			p.position = Vector2(58, 48)
			c.add_child(p)
		r.append(c)
	var pill := UI.panel(UI.row(r, 2))
	pill.name = "pill"
	pill.add_theme_stylebox_override("panel", UI.box(UI.PAPER, 34, 5, 5, 8, 5))
	pill.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pill.offset_right = -24 - UI.safe().z
	pill.offset_top = y + UI.safe().y
	b.add_child(pill)
	return b
static var _going := false
## Goes to a room and takes the active cat along. The old view slides away like a page.
static func travel(k: String) -> void:
	if _going or Main.me.busy or k == State.s.where: return
	if not Room.is_open(k): return offer(k)
	_going = true
	var dir := signf(Room.KINDS.find(k) - Room.KINDS.find(State.s.where))
	var im: Image = null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		im = Main.me.get_viewport().get_texture().get_image()
	var pic := TextureRect.new()
	if im: pic.texture = ImageTexture.create_from_image(im)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_STOP
	Main.me.top.add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sfx.play("whoosh", 1.1, -8)
	State.s.where = k
	if State.has_cat(): State.cat().at = k
	State.touch()
	await Main.me.go(Main.me.name_now, null, true)
	var tw := pic.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(pic, "position:x", -dir * pic.size.x, 0.36)
	tw.tween_callback(pic.queue_free)
	_going = false
## A closed room: what it is, what it costs.
static func offer(k: String) -> void:
	var cost: int = Room.PRICE[k]
	var what: String = {"den": "A second room with wood panels and a wide window. Good for desks, shelves and cars.", "nook": "Open air, a view over the roofs and a place for plants and a hammock."}[k]
	if int(State.s.coins) < cost: return Main.me.ask(Room.NAMES[k], "%s It costs %d coins. You have %d." % [what, cost, int(State.s.coins)], "Play for coins", func(): Main.me.go("games"), "Later")
	Main.me.ask(Room.NAMES[k], "%s Open it for %d coins?" % [what, cost], "Open it", func():
		if not Room.unlock(k): return
		Sfx.play("win")
		await travel(k)
		Main.me.toast("The %s is yours!" % Room.NAMES[k].to_lower(), "ic_star", 2.6))
func _input(e: InputEvent) -> void:
	var p := Vector2.INF
	var down := false
	var up := false
	if e is InputEventScreenTouch and e.index == 0:
		p = e.position
		down = e.pressed
		up = not e.pressed
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		p = e.position
		down = e.pressed
		up = not e.pressed
	elif e is InputEventScreenDrag and e.index == 0 or e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION: p = e.position
	else: return
	var s := get_viewport_rect().size
	if down: _from = p if (p.x < EDGE or p.x > s.x - EDGE) and p.y > 260 and p.y < s.y - 640 and Main.me.dialogs.get_child_count() == 0 else Vector2.INF
	elif up: _from = Vector2.INF
	elif _from.is_finite():
		if may.is_valid() and not may.call():
			_from = Vector2.INF
			return
		var f: Variant = Main.me.scr.get("fun") if is_instance_valid(Main.me.scr) else null
		if f and f.toys.drag(p):                             # this finger is flicking a toy or waving the wand
			_from = Vector2.INF
			return
		var d := p - _from
		if absf(d.y) > 130: _from = Vector2.INF
		elif absf(d.x) > 190 and (d.x > 0) == (_from.x < EDGE):
			_from = Vector2.INF
			var i := Room.KINDS.find(State.s.where) - int(signf(d.x))
			if i < 0 or i >= Room.KINDS.size(): return
			if Room.is_open(Room.KINDS[i]): travel(Room.KINDS[i])
			else: Main.me.toast("%s: %d coins" % [Room.NAMES[Room.KINDS[i]], Room.PRICE[Room.KINDS[i]]], "ic_lock")
