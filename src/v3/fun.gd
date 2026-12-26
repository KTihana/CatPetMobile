extends Node3D
## Everything playful at home that is not a care scene: the wish card, tricks shown off, toys on the floor, visitors.
## Home makes one, ticks it and offers it every finger first.
const Hunter := preload("res://src/v3/hunter.gd")
const Moments := preload("res://src/v3/moments.gd")
var h: Screen
var toys: Node3D
var events: Node3D
var card: Button
var _of: Pet                      # whose wishes the card shows
var _day := 0                     # and of which day
var calm := 0.0
var show_t := 50.0                # until the cat shows a trick by itself
var busy := false                 # a little celebration is running
func begin(home: Screen) -> void:
	h = home
	toys = load("res://src/v3/floor_toys.gd").new()
	add_child(toys)
	toys.begin(h)
	events = load("res://src/v3/events.gd").new()
	add_child(events)
	events.begin(h)
	show_t = randf_range(45, 80)
	card = Button.new()
	card.focus_mode = Control.FOCUS_NONE
	UI.tint_button(card, UI.PAPER, 26, 14, 8)
	card.position = Vector2(24 + UI.safe().x, 250 + UI.safe().y)
	card.pressed.connect(wish_sheet)
	h.hud.add_child(card)
	draw_card()
func tick(dt: float) -> void:
	if _of != h.me or _day != State.today(): draw_card()
	toys.tick(dt)
	events.tick(dt)
	var quiet: bool = h.mode == "" and h.lights and not Main.me.busy and Main.me.dialogs.get_child_count() == 0 and not h.stroking and not h.hold
	calm = calm + dt if quiet else 0.0
	if calm < 0.8 or busy: return
	for w in Wishes.today(h.me.c):
		if w.done and not w.shown:
			_true(w)
			return
	var bn: Array = State.s.get("badge_new", [])
	if bn.size() and calm > 1.6:
		var b: Array = bn.pop_front()
		State.touch()
		return Moments.badge(b[0], b[1] if b.size() > 1 else "")
	show_t -= dt
	if show_t <= 0.0 and events.now == "" and toys.hunters.is_empty():
		show_t = randf_range(70, 140)
		var can := Tricks.learned(h.me.c)
		if can.size() and Hunter.fit(h.me) and h.me.seat.is_empty() and not h.me.moving and h.me.a.anim in ["sit", "watch", "happy", "stand"]: perform(h.me, can.pick_random())
## A care scene begins: nobody of ours may hold a cat any longer, or it would be let go in the middle of its bath.
func hands_off() -> void:
	toys.held = false
	toys._calm("")
	toys._wand_off()
	events.hands_off()
	for p in h.pets: if p.lock == "trick": p.let_go(1.0)
	busy = false
func press(p: Vector2) -> bool: return events.press(p) or toys.press(p)
func drag(p: Vector2) -> bool: return toys.drag(p)
func release() -> bool: return toys.release()

# ------------------------------------------------------------------ tricks
## The cat turns to you and does it. Yours to call only when nobody else holds the cat.
func perform(p: Pet, id: String) -> void:
	var t := Tricks.info(id)
	var room := ["rollover", "playdead"]
	if id in room and not p.fits(t[5], 0.0): return
	busy = true
	p.seize("trick")
	p.a.mood = "smug_mischief"
	p.turn_to = 0.0
	await get_tree().create_timer(0.45).timeout
	if not _mine(p): return
	p.a.play(t[5], 0.18)
	await get_tree().create_timer(float(t[6])).timeout
	if not _mine(p): return
	p.a.play("sit", 0.3)
	p.a.mood = "purr_bliss"
	p.a.emote("sparkle")
	h.fx.burst(p.top(), ["ic_star"], 5, 1.1, 0.8, 0.16)
	Sfx.play("sparkle", 1.1, -8)
	p.talk("chirp")
	busy = false
	p.let_go(3.0)
func _mine(p: Pet) -> bool:
	if not is_instance_valid(self) or not is_inside_tree(): return false
	if is_instance_valid(p) and p.lock == "trick": 
		if h.mode == "": return true
		p.lock = ""                                          # a care scene wants the cat: leave it to that
	busy = false
	return false

# ------------------------------------------------------------------ wishes
func draw_card() -> void:
	_of = h.me
	_day = State.today()
	for x in card.get_children(): x.queue_free()
	var L := Wishes.today(h.me.c)
	card.visible = L.size() > 0
	var o := [UI.image(Wishes.pick(["ic_wish", "ic_star"]), 58)]
	for w in L:
		var im := UI.image(Wishes.icon(w), 64)
		if w.done:
			im.modulate = Color(1, 1, 1, 0.45)
			var ok := UI.image("ic_ok", 40)
			ok.position = Vector2(30, 28)
			im.add_child(ok)
			ok.modulate = Color(1, 1, 1, 2.0)
		o.append(im)
	var r := UI.row(o, 8)
	UI.full(r)
	r.offset_bottom = -8
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(28 + 58 + 72 * L.size() + 8, 88)
	card.reset_size()
	card.add_child(r)
## A wish came true: stars in its eyes.
func _true(w: Dictionary) -> void:
	busy = true
	w.shown = true
	State.touch()
	draw_card()
	card.pivot_offset = card.size / 2
	UI.pop(card)
	var p: Pet = h.me
	var free := Hunter.fit(p) and p.seat.is_empty()
	if free:
		if p.moving: p.stop()
		p.turn_to = 0.0
		p.do("tippytap" if p.fits("tippytap", 0.0) else "happy", "starry_awe", 3.2)
	Sfx.play("sparkle")
	Sfx.buzz(40)
	h.fx.burst(p.top() + Vector3(0, 0.35, 0.1), ["ic_star", "ic_love"], 14, 1.8, 0.0, 0.2, 1.2)
	Main.me.toast("Wish come true!" + (" +%d" % Wishes.COINS if not w.get("told", false) else ""), Wishes.icon(w), 2.6)
	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree(): return
	p.talk("happy")
	await get_tree().create_timer(2.2).timeout
	busy = false
func wish_sheet() -> void:
	Sfx.play("page")
	var col: VBoxContainer = Main.me.sheet("%s wishes for..." % h.me.c.name)
	var o := []
	for w in Wishes.today(h.me.c):
		var im := UI.image(Wishes.icon(w), 210)
		im.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var tx := UI.wrap(UI.label(Wishes.text(w), 40), 330)
		tx.custom_minimum_size.y = 104
		tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var foot: Control
		if w.done: foot = UI.row([UI.image("ic_ok", 72), UI.label("Done!", 44, UI.ROSE)], 8)
		else: foot = UI.button("Let's go", _go.bind(w), UI.MINT, 44)
		foot.custom_minimum_size.y = 96
		var c := UI.panel(UI.column([im, tx, foot], 10), Color("fff1c4") if w.done else Color("f3ebfb"))
		c.custom_minimum_size = Vector2(388, 0)
		o.append(c)
	var r := UI.row(o, 22)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(r)
	col.add_child(UI.wrap(UI.label("+%d coins each. New wishes every day." % Wishes.COINS, 36, UI.DIM), 780))
	col.add_child(UI.button("Close", Main.me.close_sheet, UI.LILAC))
func _go(w: Dictionary) -> void:
	Main.me.close_sheet()
	match String(w.kind):
		"fed":
			if State.have(w.id) > 0: h.food()
			else: Main.me.go("shop", 2)
		"treat":
			if State.have("treat_fish") > 0: h.treat()
			else: Main.me.go("shop", 2)
		"played_toy": h.play()
		"visit": Main.me.go("shop", int(w.id))
		"game": Main.me.go("games")
		"bathed": h.bath()
		"photo": Main.me.go("camera")
		"trick": tricks()
func tricks() -> void:
	if h.start("trick", "Pick a trick"): h.play_scene("res://src/v3/trick_scene.gd")
