extends Screen
const NAMES := ["Head", "Face", "Neck", "Back", "Outfit"]
## Style filters, in the order they are offered. Anything else counts as cosy.
const STYLES := {"magic": "Magic", "cutesy": "Cutesy", "goth_grunge": "Goth", "y2k": "Y2K", "skater": "Skater", "steampunk": "Steampunk", "racing": "Racing", "comfy": "Cosy", "seasonal": "Holiday"}
## Things that can not simply be bought say where they come from.
const FROM := {"rain": "Rainy day", "night": "Night find", "gacha": "Capsule", "trophy": "Trophy", "badge": "Badge"}
const MANY := 8                    # more pieces than this in a drawer: offer the filters
var tab := 0
var style := ""                    # "" shows every style
var c: Cat3D
var panel: Control
var list: ScrollContainer
func setup() -> void:
	stage_room("wall_heart", "floor_wood")
	aim(Vector3(0, 1.7, 6.4), Vector3(0, 0.38, 0), 42)
	var r := Data.prop("rack", 1.5)
	r.position = Vector3(-1.5, 0, -1.2)
	add_child(r)
	var m := Data.prop("mirror", 1.9)
	m.position = Vector3(1.45, 0, -1.1)
	add_child(m)
	var d := Data.prop("pouf")
	d.scale = Vector3(2.1, 2.0, 1.8)
	add_child(d)
	c = Cat3D.from_state(State.cat())
	c.position.y = 0.12
	add_child(c)
	header("Dress up")
	Sfx.music("shop")
	fill()
static func style_of(id: String) -> String:
	var t: String = Data.items.get(id, {}).get("theme", "comfy")
	return t if STYLES.has(t) else "comfy"
## What this cat owns for one place on the body, newest collections last, as in the shop.
static func owned(slot: String) -> Array: return Data.by_cat.get(slot, []).filter(func(id): return State.have(id) > 0)
func fill() -> void:
	var at := list.scroll_vertical if is_instance_valid(list) else 0
	if panel: panel.queue_free()
	var slot: String = Data.SLOTS[tab]
	var mine := owned(slot)
	var found := {}
	for id in mine: found[style_of(id)] = found.get(style_of(id), 0) + 1
	var filters := mine.size() > MANY and found.size() > 1
	if not filters or not found.has(style): style = ""
	var on: String = State.cat().wear.get(slot, "") if State.cat().wear.get(slot) else ""
	var ids := [""] + mine.filter(func(id): return style == "" or style_of(id) == style)
	var body: Control
	if mine.is_empty(): body = UI.column([UI.wrap(UI.label("Nothing here yet.", 44), 900), UI.button("Visit Clothing", func(): Main.me.go("shop", 1), UI.MINT, 46, "ic_town")], 20)
	else:
		list = grid(ids, put, 460 if not filters else 400, on, caption)
		body = list
	var parts := [tabs(NAMES, tab, func(i):
		if i == tab: return
		tab = i
		list = null
		turn()
		fill())]
	if filters: parts.append(chips(found, mine.size()))
	parts.append(body)
	panel = bottom(UI.panel(UI.column(parts, 12)), 0)
	if at > 0 and is_instance_valid(list):            # putting something on does not lose your place in the drawer
		var l := list
		await get_tree().process_frame
		if is_instance_valid(l): l.scroll_vertical = at
func caption(id: String) -> Control:
	var n := UI.wrap(UI.label(Data.item_name(id) if id != "" else "Nothing", 26, UI.DIM), 170)
	var from: String = Data.items.get(id, {}).get("only", "") if id != "" else ""
	if not FROM.has(from): return n
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", UI.box(UI.GOLD if from in ["trophy", "badge"] else UI.SKY, 14, 4, 0, 12, 3))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(UI.label(FROM[from], 24))
	return UI.column([n, tag], 4)
func chips(found: Dictionary, total: int) -> Control:
	var r := []
	for s in [""] + STYLES.keys().filter(func(k): return found.has(k)):
		var b := UI.button("%s %d" % ["All" if s == "" else STYLES[s], total if s == "" else found[s]], func():
			style = s
			list = null
			fill(), UI.GOLD if s == style else UI.PAPER, 32)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		r.append(b)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size = Vector2(1000, 88)
	sc.add_child(UI.row(r, 10))
	var k := (["" ] + STYLES.keys().filter(func(q): return found.has(q))).find(style)
	if k > 3: show_chip(sc, r[k])
	return sc
func show_chip(sc: ScrollContainer, b: Control) -> void:
	for i in 2: await get_tree().process_frame        # the row must be laid out first
	if is_instance_valid(sc) and is_instance_valid(b): sc.ensure_control_visible(b)
func turn() -> void:
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(c, "rotation:y", [0.0, 0.0, 0.0, 2.4, 1.0][tab], 0.35)
	c.play("stand" if tab > 2 else "sit")
func put(id: String) -> void:
	var slot: String = Data.SLOTS[tab]
	if id == String(State.cat().wear.get(slot, "") if State.cat().wear.get(slot) else ""): id = ""       # a second tap takes it off
	if id == "": State.cat().wear.erase(slot)
	else: State.cat().wear[slot] = id
	c.dress(State.cat().wear)
	State.touch()
	if id != "":
		State.note("dressed", id)
		c.meow("chirp")
		c.mood = "happy"
		c.squash = 0.86
		Sfx.play("soft")
		fx.burst(c.head_pos() + Vector3(0, 0.3, 0.3), ["ic_star", "ic_love"], 7, 1.4, 1.0, 0.2)
	fill()
func drag(_i: int, _p: Vector2, rel: Vector2) -> void: c.rotation.y += rel.x * 0.01
func press(_i: int, p: Vector2) -> void:
	if p.distance_to(cam.unproject_position(c.head_pos())) < 160:
		c.meow("chirp")
		c.slow_blink()
