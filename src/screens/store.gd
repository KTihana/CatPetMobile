extends Screen
## Real-money shop: one unlock and six theme packs. Nothing random, nothing that runs out.
var list: Control
func setup() -> void:
	var q := Data.quad(16, 16, Data.surface("wall_lilac"))
	q.position.z = -2
	add_child(q)
	header("Plus & packs")
	Sfx.music("shop")
	State.purchased.connect(func(_i): fill())
	fill()
func fill() -> void:
	if list: list.queue_free()
	var col := UI.column([], 26)
	var cats_row := UI.row([UI.image("cat_1", 150), UI.image("cat_0", 190), UI.image("cat_2", 150)], 0)
	var plus := UI.column([cats_row, UI.label("Cat Pet Plus", 64, UI.ROSE), UI.wrap(UI.label("Room for two more cats at home, together with the one you have. Pay once, keep it.", 40), 840), _buy("plus", State.s.plus, "plus")], 14)
	col.add_child(UI.panel(plus))
	for t in Data.THEMES:
		var ids := State.pack_items(t)
		var r := UI.row([], 6)
		for i in mini(6, ids.size()): r.add_child(UI.image(ids[i * ids.size() / 6 if ids.size() > 6 else i], 130))
		var own := true
		var worth := 0
		for id in ids:
			if not State.have(id): own = false
			worth += int(Data.items[id].price)
		col.add_child(UI.panel(UI.column([r, UI.label(Data.THEMES[t], 54, UI.ROSE), UI.wrap(UI.label("All %d things of this theme at once. Or save up %d coins." % [ids.size(), worth], 36), 840), _buy(t, own or State.s.packs.has(t), "pack")], 12)))
	col.add_child(UI.wrap(UI.label("No adverts, no coins for sale, and nothing random costs real money. Everything in the packs can also be earned by playing.", 34, UI.INK), 840))
	var b := UI.button("Restore purchases", func(): Main.me.toast("Nothing to restore in this test version"), UI.LILAC, 38)
	col.add_child(b)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_top = 170 + UI.safe().y
	sc.offset_left = 50
	sc.offset_right = -50
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(col)
	for n in col.find_children("*", "Control", true, false): if n.mouse_filter == Control.MOUSE_FILTER_STOP: n.mouse_filter = Control.MOUSE_FILTER_PASS
	ui.add_child(sc)
	list = sc
func _buy(id: String, own: bool, price: String) -> Control:
	var b := UI.button("Yours" if own else State.PRICES[price], func(): gate(id, price), UI.MINT, 54)
	b.disabled = own
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b
## A grown-up check before any price, as the family rules in both stores expect.
func gate(id: String, price: String) -> void:
	var a := randi_range(6, 9)
	var b := randi_range(6, 9)
	var col := Main.me.sheet("Ask a grown-up")
	col.add_child(UI.label("What is %d × %d?" % [a, b], 60))
	var e := LineEdit.new()
	e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.max_length = 3
	col.add_child(e)
	col.add_child(UI.button("Next", func():
		if e.text.strip_edges().to_int() != a * b:
			e.text = ""
			Sfx.play("no")
			return
		Main.me.close_sheet()
		confirm(id, price), UI.MINT))
func confirm(id: String, price: String) -> void:
	if not State.store_ready():
		Main.me.toast("The shop opens soon")
		return
	Main.me.ask("Test purchase", "This version takes no money. It unlocks %s as a real %s purchase would." % [Data.THEMES.get(id, "Cat Pet Plus"), State.PRICES[price]], "Unlock", func():
		if State.purchase(id):
			Sfx.play("gift")
			Main.me.toast("Thank you! It's yours", "ic_love", 3))
