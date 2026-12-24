extends Screen
const NAMES := ["Head", "Face", "Neck", "Back", "Outfit"]
var tab := 0
var c: Cat3D
var panel: Control
func setup() -> void:
	stage_room("wall_heart", "floor_carpet")
	aim(Vector3(0, 1.7, 6.4), Vector3(0, 0.38, 0), 42)
	var r := Data.prop("rack", 1.5)
	r.position = Vector3(-1.5, 0, -1.2)
	add_child(r)
	var m := Data.prop("mirror", 1.9)
	m.position = Vector3(1.45, 0, -1.1)
	add_child(m)
	var d := Data.solid("cyl", "pink", Vector3(2.0, 0.12, 1.7))
	d.position.y = 0.06
	add_child(d)
	c = Cat3D.from_state(State.cat())
	c.position.y = 0.12
	add_child(c)
	header("Dress up")
	Sfx.music("shop")
	fill()
func fill() -> void:
	if panel: panel.queue_free()
	var slot: String = Data.SLOTS[tab]
	var ids := [""]
	for id in Data.by_cat[slot]:
		if State.have(id): ids.append(id)
	var body: Control = grid(ids, put, 460, State.cat().wear.get(slot, "") if State.cat().wear.get(slot) else "", func(id): return UI.wrap(UI.label(Data.item_name(id) if id != "" else "Nothing", 26, UI.DIM), 170))
	if ids.size() == 1: body = UI.column([UI.wrap(UI.label("Nothing here yet.", 44), 900), UI.button("Visit the Boutique", func(): Main.me.go("shop", 1), UI.MINT, 46, "ic_town")], 20)
	panel = bottom(UI.panel(UI.column([tabs(NAMES, tab, func(i):
		tab = i
		turn()
		fill()), body], 14)), 0)
func turn() -> void:
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(c, "rotation:y", [0.0, 0.0, 0.0, 2.4, 1.0][tab], 0.35)
	c.play("stand" if tab > 2 else "sit")
func put(id: String) -> void:
	var slot: String = Data.SLOTS[tab]
	if id == "": State.cat().wear.erase(slot)
	else: State.cat().wear[slot] = id
	c.dress(State.cat().wear)
	State.touch()
	if id != "":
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
