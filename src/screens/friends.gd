extends Screen
## Postcards to send anywhere, and a list of the cats you have met.
var list: Control
func setup() -> void:
	dusk_stage()
	var c := Cat3D.from_state(State.cat())
	c.position = Vector3(0, -0.62, 1.3)
	add_child(c)
	c.play("wave", 0)
	show_coins = false
	header("Friends")
	Sfx.music("cafe")
	fill()
func fill() -> void:
	if list: list.queue_free()
	var col := UI.column([], 24)
	col.add_child(UI.panel(UI.column([UI.row([UI.image("ic_mail", 110), UI.wrap(UI.label("Send %s to a friend as a postcard, in any chat. Paste theirs here and their cat comes to visit." % State.cat().name, 36), 700)]), UI.row([UI.button("Copy my postcard", copy, UI.PINK, 40), UI.button("Paste a postcard", paste, UI.MINT, 40)], 20)], 18)))
	col.add_child(UI.panel(UI.column([UI.row([UI.image("ic_friends", 110), UI.wrap(UI.label("On the same Wi-Fi? Open Meet-up on both phones and the cats play together in the park.", 36), 700)]), UI.row([UI.button("Meet-up", func(): Main.me.go("meet"), UI.GOLD, 46), UI.button("Paw Duel", func(): Main.me.go("game:duel", "friends"), UI.LILAC, 46)], 16)], 18)))
	var ids: Array = State.s.friends.keys()
	ids.sort_custom(func(a, b): return State.s.friends[a].last > State.s.friends[b].last)
	for id in ids:
		var f: Dictionary = State.s.friends[id]
		var t := UI.column([UI.label(f.card.name, 48, UI.ROSE), UI.label("%s, met %d time%s" % [State.friend_word(f), int(f.visits), "" if int(f.visits) == 1 else "s"], 32, UI.DIM)], 0)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UI.panel(UI.row([UI.image("cat_%d" % int(f.card.kind), 130), t, UI.button("Invite", func(): Main.me.go("meet", f.card), UI.PINK, 40)])))
	if ids.is_empty(): col.add_child(UI.wrap(UI.label("No friends yet. Send the first postcard!", 40, Color.WHITE, 12), 800))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_top = 170 + UI.safe().y
	sc.offset_left = 40
	sc.offset_right = -40
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.offset_bottom = -UI.safe().w
	sc.add_child(col)
	for n in col.find_children("*", "Control", true, false): if n.mouse_filter == Control.MOUSE_FILTER_STOP: n.mouse_filter = Control.MOUSE_FILTER_PASS
	ui.add_child(sc)
	list = sc
func copy() -> void:
	DisplayServer.clipboard_set("Meet %s! Paste this in Cat Pet: %s" % [State.cat().name, State.postcard()])
	Main.me.toast("Copied. Paste it in any chat!", "ic_mail", 2.6)
func paste() -> void:
	var c := State.read_postcard(DisplayServer.clipboard_get())
	if c.is_empty():
		Sfx.play("no")
		Main.me.toast("No postcard found. Copy one first", "ic_mail", 2.6)
	elif c.from == str(int(State.s.id)): Main.me.toast("That's your own postcard!", "ic_mail")
	else: Main.me.go("meet", c)
