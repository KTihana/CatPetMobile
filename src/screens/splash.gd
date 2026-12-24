extends Screen
var c: Cat3D
var done := false
func setup() -> void:
	show_coins = false
	aim(Vector3(0, 0.9, 5.2), Vector3(0, 0.62, 0), 40)
	var q := Data.quad(9, 14, Data.surface("wall_lilac"))
	q.position.z = -2
	add_child(q)
	c = Cat3D.from_state(State.cat()) if State.has_cat() else Cat3D.make(0, 0, {"neck": "bandana_green"})
	add_child(c)
	c.mood = "happy"
	c.scale = Vector3.ONE * 0.01
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(c, "scale", Vector3.ONE * (1.35 if c.stage == 0 else 1.1), 0.5)
	var v := UI.column([UI.label("Cat Pet", 170, UI.PINK, 34), UI.label("by KittyCo", 56, Color.WHITE, 16)], 0)
	bottom(v, 260)
	Sfx.play("bell")
	await get_tree().create_timer(0.7).timeout
	if done: return
	c.meow("chirp")
	c.play("happy")
	await get_tree().create_timer(1.5).timeout
	next()
func press(_i: int, _p: Vector2) -> void:
	if time > 0.5: next()
func back() -> void: get_tree().quit()
func next() -> void:
	if done: return
	done = true
	Main.me.go("home" if State.has_cat() else "hatch")
