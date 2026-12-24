extends Screen
## Three shops, three keepers. Tap a thing to look at it (or try it on), then buy.
const KP := ["kp_bear", "kp_bun", "kp_fox"]
const HI := ["Welcome! I'm Bruno.", "Hello, darling! I'm Clover.", "Hi hi! Pepper here!"]
const TB := [[["Walls", ["wall"]], ["Floors", ["floor"]], ["Rugs", ["rug"]], ["Windows", ["curtain", "lights"]], ["On walls", ["poster", "shelf"]], ["Beds", ["bed"]], ["Furniture", ["furn", "trinket"]], ["Plants", ["plant", "hang"]]], [["Hats", ["head"]], ["Face", ["face"]], ["Neck", ["neck"]], ["Back", ["back"]], ["Outfits", ["body"]]], [["Food", ["food"]], ["Bowls", ["bowl"]], ["Toys", ["toy"]], ["Sell fish", ["fish"]]]]
var w := 0
var tab := 0
var sel := ""
var keeper: Node3D
var show: Node3D
var c: Cat3D
var panel: Control
var info: Control
var bob := 0.0
var spin: MeshInstance3D
func setup() -> void:
	w = arg if arg is int else 0
	stage_room(["wall_leaf", "wall_lilac", "wall_ging"][w], ["floor_dark", "floor_check", "floor_tile"][w])
	aim(Vector3(0, 1.75, 7.6 if w != 1 else 8.0), Vector3(0, 0.45 if w != 1 else 0.05, 0), 42)
	for p in [[["bookcase", -1.65, 0, -1.2], ["pl_monstera", 1.6, 0, -1.0], ["post_flower", 1.5, 2.6, -1.7], ["post_moon", 0.65, 2.9, -1.7]], [["rack", -1.55, 0, -1.2], ["rack", 1.55, 0, -1.2], ["post_art", 0.0, 3.0, -1.7]], [["shelf_games", -1.2, 2.5, -1.6], ["shelf_potion", 1.2, 2.7, -1.6], ["plush_bear", -1.6, 0, -1.1], ["pl_tulip", 1.7, 0, -1.0]]][w]:
		var n := Data.prop(p[0], 1.5)
		n.position = Vector3(p[1], p[2], p[3])
		add_child(n)
	keeper = Data.prop(KP[w], 1.45)
	keeper.position = Vector3(0, 0, -0.9)
	add_child(keeper)
	if w != 1:
		var ct := Data.prop("counter", 1.15)
		ct.position = Vector3(0, 0, 0.1)
		add_child(ct)
	else:
		keeper.position = Vector3(-1.0, 0, -0.8)
		var dais := Data.solid("cyl", "pink", Vector3(1.9, 0.12, 1.5))
		dais.position = Vector3(0.25, 0.06, 0.5)
		add_child(dais)
		c = Cat3D.from_state(State.cat())
		c.position = Vector3(0.25, 0.12, 0.5)
		add_child(c)
	header(["Bruno's Furniture", "Clover's Boutique", "Pepper's Snacks"][w])
	Sfx.music("shop")
	Sfx.play("bell")
	Main.me.toast(HI[w], KP[w], 2.2)
	fill()
func back() -> void: Main.me.go("town")
func selling() -> bool: return w == 2 and tab == 3
func single(id: String) -> bool: return not (Data.items[id].cat in ["food", "fish", "plant", "poster", "trinket", "hang", "furn"])
func list() -> Array:
	var o := []
	for k in TB[w][tab][1]:
		for id in Data.by_cat[k]:
			if selling():
				if State.have(id): o.append(id)
			elif int(Data.items[id].price) > 0: o.append(id)
	return o
func fill() -> void:
	if panel: panel.queue_free()
	var ids := list()
	if not (sel in ids): sel = ""
	var names := []
	for t in TB[w]: names.append(t[0])
	info = UI.row([])
	info.custom_minimum_size.y = 118
	_info()
	var cap := func(id: String) -> Control:
		if not selling() and State.have(id) and single(id): return UI.label("owned", 30, UI.DIM)
		return UI.row([UI.image("ic_coin", 36), UI.label(str(int(Data.items[id].price)), 34, UI.INK if State.s.coins >= Data.items[id].price or selling() else UI.ROSE)], 4)
	var body: Control = grid(ids, pick, 500, sel, cap)
	if ids.is_empty(): body = UI.wrap(UI.label("No fish yet. Try the pier!", 44), 900)
	panel = bottom(UI.panel(UI.column([tabs(names, tab, func(i):
		tab = i
		sel = ""
		_show()
		fill()), info, body], 12)), 0)
func _info() -> void:
	for ch in info.get_children(): ch.queue_free()
	if sel == "":
		info.add_child(UI.label("Tap something to look at it", 40, UI.DIM))
		return
	var p := int(Data.items[sel].price)
	var l := UI.wrap(UI.label(Data.item_name(sel), 46), 560)
	info.add_child(l)
	var b: Button
	if selling(): b = UI.button("Sell  %d" % p, buy, UI.MINT, 46, "ic_coin")
	else:
		b = UI.button("%d" % p, buy, UI.MINT, 50, "ic_coin")
		if State.have(sel) and single(sel):
			b.text = "Owned"
			b.disabled = true
	info.add_child(b)
func pick(id: String) -> void:
	var sc: ScrollContainer = panel.find_children("*", "ScrollContainer", true, false)[-1]
	var y := sc.scroll_vertical
	sel = id
	_show()
	fill()
	await get_tree().process_frame
	if is_instance_valid(panel): (panel.find_children("*", "ScrollContainer", true, false)[-1] as ScrollContainer).scroll_vertical = y
func _show() -> void:
	if show: show.queue_free()
	show = null
	if w == 1:
		var wr: Dictionary = State.cat().wear.duplicate()
		if sel != "": wr[Data.items[sel].cat] = sel
		c.dress(wr)
		c.play("happy" if sel == "" or not (Data.items[sel].cat in ["back", "body"]) else "stand")
		c.rotation.y = 0.0 if sel == "" or Data.items[sel].cat in ["head", "face", "neck"] else 1.0 if Data.items[sel].cat == "body" else 2.4
		return
	if sel == "": return
	show = Node3D.new()
	if Data.has_mesh(sel):
		var n := Data.prop(sel)
		var b := Data.bounds(sel)
		var k := 1.25 / maxf(b.size.x, b.size.y)
		n.scale = Vector3.ONE * k
		n.position = -b.get_center() * k
		show.add_child(n)
	else: show.add_child(fx.sprite(sel, 1.3))
	show.position = Vector3(0, 1.55, 1.0)
	add_child(show)
	show.scale = Vector3.ONE * 0.3
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(show, "scale", Vector3.ONE, 0.3)
func buy() -> void:
	if selling():
		State.use(sel)
		State.add_coins(int(Data.items[sel].price))
		Sfx.play("coin")
		bob = 0.6
		fill()
		_show()
		return
	if not State.buy(sel):
		Sfx.play("no")
		Main.me.toast("Not enough coins. Games earn more!", "ic_coin")
		return
	Sfx.play("buy")
	Sfx.buzz(50)
	bob = 1.0
	var it: Dictionary = Data.items[sel]
	fx.burst(Vector3(0, 1.4, 1.2), ["ic_star", "ic_love"], 12, 1.8, 1, 0.2)
	if w == 1:
		State.cat().wear[it.cat] = sel
		c.meow("happy")
		c.mood = "happy"
		Main.me.toast("Wearing it now!", sel)
	elif it.cat == "bowl":
		State.s.bowl = sel
		Main.me.toast("Your new bowl is ready at home", sel)
	elif it.cat in ["food", "toy"]: Main.me.toast("All yours!", sel)
	else: Main.me.toast("Place it in Decorate", sel)
	State.touch()
	fill()
func drag(_i: int, _p: Vector2, rel: Vector2) -> void:
	if c: c.rotation.y += rel.x * 0.01
	if show: show.rotation.y += rel.x * 0.01
func tick(dt: float) -> void:
	bob = maxf(0, bob - dt)
	keeper.position.y = absf(sin(bob * 12)) * 0.16 if bob > 0 else sin(time * 2) * 0.02 + 0.02
	keeper.rotation.y = sin(time * 0.7) * 0.15 + (0.4 if w == 1 else 0.0)
	if show and fingers.is_empty(): show.rotation.y += dt * 0.7
