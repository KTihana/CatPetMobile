extends Game
## Watch the cup with the fish cracker. Cups swap faster every round.
var cups := []
var home := []
var win := 0
var ph := "show"
var fish: Node3D
var c: Cat3D
var rnd := 0
var bt := 0.0
func build() -> void:
	gid = "cups"
	tune = "cups"
	how = "Watch the treat, then tap its cup!"
	per_coin = 1.1
	lives = 3
	var a := maxf(1.0, 0.5625 / (size().x / size().y))
	aim(Vector3(0, 5.0 * a, 9.6 * a), Vector3(0, 0.7, 0), 42)
	var w := Data.quad(20, 16, Data.surface("wall_lilac"))
	w.position = Vector3(0, 4, -4)
	add_child(w)
	var t := Data.solid("box", "wood", Vector3(20, 0.5, 9.2))
	t.position = Vector3(0, -0.25, 3.2)
	add_child(t)
	var cl := Data.solid("box", "rose", Vector3(4.9, 0.03, 3.0))
	cl.position = Vector3(0, 0.0, 1.0)
	add_child(cl)
	c = my_cat(1.15)
	c.position = Vector3(0, 0.55, -1.2)
	fish = Data.prop("treat_fish", 1.9)
	add_child(fish)
func begin() -> void: deal()
func cup() -> Node3D:
	var n := Node3D.new()
	var b := Data.solid("cyl", "sky", Vector3(0.95, 1.05, 0.95))
	b.position.y = 0.55
	n.add_child(b)
	for q in [[0.10, "blue"], [0.85, "white"], [1.08, "blue"]]:
		var r := Data.solid("cyl", q[1], Vector3(1.04, 0.12, 1.04))
		r.position.y = q[0]
		n.add_child(r)
	add_child(n)
	return n
func deal() -> void:
	ph = "show"
	rnd += 1
	var n := 3 if rnd < 5 else 4 if rnd < 11 else 5
	if cups.size() != n:
		for q in cups: q.queue_free()
		cups.clear()
		home.clear()
		for i in n:
			cups.append(cup())
			home.append(Vector3((i - (n - 1) / 2.0) * (4.3 / n), 0, 1.0))
			cups[i].scale = Vector3.ONE * (1.0 if n == 3 else 0.86 if n == 4 else 0.74)
	for i in cups.size(): cups[i].position = home[i]
	win = randi() % cups.size()
	fish.position = home[win] + Vector3(0, 0.05, 0.1)
	fish.visible = true
	com.text = "Watch..."
	await lift(win)
	fish.visible = false
	com.text = ""
	var swaps := 3 + rnd
	var d := maxf(0.16, 0.52 - rnd * 0.028)
	for s in mini(swaps, 14):
		while paused: await get_tree().process_frame
		if state != 1: return
		var i := randi() % cups.size()
		var j := (i + 1 + randi() % (cups.size() - 1)) % cups.size()
		await swap(i, j, d)
	ph = "pick"
	com.text = "Which cup?"
	c.mood = "wide"
	c.meow("ask")
func lift(i: int) -> void:
	var tw := create_tween()
	tw.tween_property(cups[i], "position:y", 1.15, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.65)
	tw.tween_property(cups[i], "position:y", 0.0, 0.22)
	await tw.finished
	Sfx.play("wood", 1.2, -6)
func swap(i: int, j: int, d: float) -> void:
	Sfx.play("whoosh", 1.4, -12)
	var A: Vector3 = cups[i].position
	var B: Vector3 = cups[j].position
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var a := k * PI
		var m := (A + B) / 2
		var h := (A - B) / 2
		cups[i].position = m + Vector3(h.x * cos(a), 0, 0.75 * sin(a))
		cups[j].position = m - Vector3(h.x * cos(a), 0, 0.75 * sin(a)), 0.0, 1.0, d)
	await tw.finished
	cups[i].position = Vector3(B.x, 0, 1.0)
	cups[j].position = Vector3(A.x, 0, 1.0)
	c.look_at_point = cups[win].global_position if randf() < 0.5 else Vector3(0, 0.5, 2)
func down(_i: int, p: Vector2) -> void:
	if ph != "pick": return
	var b := -1
	var bd := 260.0
	for i in cups.size():
		var d := p.distance_to(cam.unproject_position(cups[i].global_position + Vector3(0, 0.55, 0)))
		if d < bd:
			bd = d
			b = i
	if b >= 0: pick(b)
func pick(i: int) -> void:
	ph = "open"
	fish.position = cups[win].position + Vector3(0, 0.05, 0.1)
	fish.visible = true
	if i == win:
		hit_combo()
		add(cups.size() - 2 + mini(combo / 3, 3), cups[i].position + Vector3(0, 2.4, 0))
		Sfx.play("combo")
		Sfx.buzz(60)
		c.mood = "happy"
		c.play("happy")
		c.meow("happy")
		fx.burst(cups[i].position + Vector3(0, 0.6, 0.3), ["ic_star", "ic_love"], 12, 2.2, 2, 0.22)
		await lift(i)
	else:
		c.mood = "sad"
		c.meow("sad")
		lift(i)
		lose_life(0.5)
		await lift(win)
	c.play("sit")
	if state == 1: deal()
func bot(dt: float) -> void:
	bt -= dt
	if ph == "pick" and bt <= 0:
		bt = 0.5
		pick(win)
