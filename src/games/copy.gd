extends Game
## Four cats sing a little tune. Tap them in the same order.
var cats := []
var seq := []
var pos := 0
var turn := false
var glow := []
var bt := 0.0
const PIT := [0.80, 1.0, 1.2, 1.5]
const KEYS := ["pink", "yellow", "mint", "sky"]
func build() -> void:
	gid = "copy"
	tune = ""
	how = "Listen, then repeat the meows!"
	per_coin = 1.1
	lives = 2
	field()
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, Data.surface("wall_night"))
	w.position.z = -3
	add_child(w)
	var ks := range(8)
	ks.erase(int(State.cat().kind))
	ks.shuffle()
	ks = [int(State.cat().kind)] + ks
	for i in 4:
		var p := Vector3(-1.35 + 2.7 * (i % 2), 0.55 - 3.4 * (i / 2), 0)
		var d := Data.solid("cyl", KEYS[i], Vector3(2.4, 0.3, 2.0))
		d.position = p + Vector3(0, -0.16, 0)
		add_child(d)
		var c := Cat3D.from_state(State.cat()) if i == 0 else Cat3D.make(ks[i], 2, {"neck": Data.cats[ks[i]].neck} if Data.cats[ks[i]].neck else {})
		c.position = p
		c.scale = Vector3.ONE * 1.2
		c.rotation.y = 0.2 if i % 2 == 0 else -0.2
		add_child(c)
		cats.append(c)
		var g := Data.solid("cyl", "glow", Vector3(2.7, 0.12, 2.3))
		g.position = d.position - Vector3(0, 0.1, 0)
		g.visible = false
		add_child(g)
		glow.append(g)
func begin() -> void: next()
func sing(i: int, slow := true) -> void:
	var c: Cat3D = cats[i]
	c.meow("hi", PIT[i] / Sfx.PITCH[c.stage])
	c.squash = 1.18
	c.mood = "happy"
	glow[i].visible = true
	Sfx.buzz(25)
	fx.rise(c.head_pos() + Vector3(0.3, 0.6, 0.3), "ic_note", 0.34)
	get_tree().create_timer(0.32 if slow else 0.2).timeout.connect(func(): if is_instance_valid(c):
		glow[i].visible = false
		c.mood = "open")
func next() -> void:
	turn = false
	seq.append(randi() % 4)
	if seq.size() == 1: seq.append(randi() % 4)
	com.text = "Listen..."
	await get_tree().create_timer(0.8).timeout
	await show_seq()
func show_seq() -> void:
	turn = false
	var gap := maxf(0.26, 0.58 - seq.size() * 0.022)
	for i in seq:
		while paused: await get_tree().process_frame
		if state != 1: return
		sing(i)
		await get_tree().create_timer(gap + 0.08).timeout
	pos = 0
	turn = true
	com.text = "Your turn!"
func down(_i: int, p: Vector2) -> void:
	if not turn: return
	var q := at(p)
	tap((0 if q.x < 0 else 1) + (0 if q.y > -1.35 else 2))
func tap(i: int) -> void:
	sing(i, false)
	if seq[pos] == i:
		pos += 1
		if pos >= seq.size():
			turn = false
			add(seq.size() - 1)
			Sfx.play("combo", 1, -4)
			for c in cats: c.play("happy")
			await get_tree().create_timer(0.7).timeout
			for c in cats: c.play("sit")
			if state == 1: next()
	else:
		turn = false
		cats[i].mood = "sad"
		lose_life(0.6)
		if state != 1: return
		com.text = "Once more..."
		await get_tree().create_timer(1.1).timeout
		show_seq()
func bot(dt: float) -> void:
	bt -= dt
	if turn and bt <= 0:
		bt = 0.25
		tap(seq[pos])
