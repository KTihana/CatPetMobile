extends Screen
var c: Cat3D
var done := false
func setup() -> void:
	show_coins = false
	State.light_mood(State.MOODS.sunset)
	aim(Vector3(0, 1.25, 5.6), Vector3(0, 0.95, 0), 40)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/twilight.gdshader")
	var q := Data.quad(10, 10, m, false)
	q.position = Vector3(0, 1.25, -6)
	add_child(q)
	add_child(Data.prop("lo_deck"))
	for i in 3:
		var r := Data.prop("lo_rail")
		r.position = Vector3((i - 1) * 2.0, 0, -1.75)
		add_child(r)
	for x in [-1.05, 1.05]:
		var l := Data.prop("lo_lantern", 0.9)
		l.position = Vector3(x, 2.75, -1.0)
		add_child(l)
	c = Cat3D.from_state(State.cat()) if State.has_cat() else Cat3D.make(0, 0, {"neck": "bandana_green"})
	add_child(c)
	c.mood = "starry_awe"
	c.scale = Vector3.ONE * 0.01
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(c, "scale", Vector3.ONE * (1.35 if c.stage == 0 else 1.1), 0.5)
	var v := UI.column([UI.label("Cat Pet", 170, UI.PINK, 34), UI.label("by KittyCo", 56, Color.WHITE, 16)], 0)
	bottom(v, 130)
	Sfx.play("bell")
	await get_tree().create_timer(0.7).timeout
	if done: return
	c.meow("chirp")
	c.slow_blink()
	await get_tree().create_timer(1.5).timeout
	next()
func press(_i: int, _p: Vector2) -> void:
	if time > 0.5: next()
func back() -> void: get_tree().quit()
func next() -> void:
	if done: return
	done = true
	Main.me.go("home" if State.has_cat() else "hatch")
