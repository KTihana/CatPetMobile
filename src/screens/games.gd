extends Screen
## The games, as big cards, plus toys at home.
const G := [["zoomies", "Zoomies", "Dash down the hallway", "card_zoomies"], ["tower", "Icy Tower", "Leap floors for a combo", "card_tower"], ["duel", "Paw Duel", "First to seven", "card_duel"], ["crashy", "Crashy Cats", "Knock it all down", "card_crashy"]]
func setup() -> void:
	State.light_mood(State.MOODS.sunset)
	aim(Vector3(0, 1.75, 8.4), Vector3(0, 1.75, 0), 40)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/twilight.gdshader")
	var q := Data.quad(13.6, 13.6, m, false)
	q.position = Vector3(0, 1.95, -9)
	add_child(q)
	for i in 4:
		var g_ := Data.prop("lo_grass", 1.3)
		g_.position = Vector3(-1.5 + i, -0.75, 2.4 + (i % 2) * 0.3)
		add_child(g_)
	for x in [-1.25, 1.25]:
		var l := Data.prop("lo_lantern", 0.8)
		l.position = Vector3(x, 4.05, 0.6)
		add_child(l)
	header("Play")
	Sfx.music("theme")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 28)
	g.add_theme_constant_override("v_separation", 30)
	for i in G.size():
		var k: Array = G[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(480, 610)
		UI.tint_button(b, [UI.PINK, UI.SKY, UI.GOLD, UI.MINT][i], 48)
		b.pressed.connect(func():
			Sfx.play("ok")
			if State.cat().grump: Main.me.toast("Too grumpy to play. Try a fish cracker", "ic_treat")
			elif k[0] == "duel": load("res://src/games/duel.gd").choose("games")
			else: Main.me.go("game:" + k[0], "games"))
		var v := UI.column([art(k[3]), UI.label(k[1], 58), UI.wrap(UI.label(k[2], 36, Color(UI.INK, 0.8)), 420), UI.label("Best %d" % int(State.s.best.get(k[0], 0)) if State.s.best.get(k[0], 0) else "New!", 40, Color.WHITE, 14)], 4)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(v)
		b.add_child(v)
		g.add_child(b)
	var cc := UI.full(CenterContainer.new()) as Control
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(UI.column([g, UI.button("Toys at home", func(): Main.me.go("home", "play"), UI.LILAC, 54, "toy_yarn")], 40))
	ui.add_child(cc)
func art(id: String) -> TextureRect:
	var t := UI.image(id, 300)
	t.custom_minimum_size = Vector2(440, 330)
	return t
