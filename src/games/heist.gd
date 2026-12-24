extends Game
## Treat Heist: shake the jar while the guard sleeps. Stop the moment an ear twitches!
var guard: Cat3D
var c: Cat3D
var jar: Node3D
var st := "sleep"             # sleep stir look
var tm := 3.0
var left := 45.0
var clock: Label
var treats := []
var rub := 0.0
var jolt := 0.0
var z_t := 0.0
var grace := 0.0
var bang: Label
func build() -> void:
	gid = "heist"
	tune = "lofi"
	how = "Shake your phone to rattle treats out. Freeze when the guard stirs! No shaking? Rub the jar."
	how_icon = "ic_shake"
	per_coin = 18
	var z := maxf(1.0, 0.5625 / (size().x / size().y))
	aim(Vector3(0, 3.6, 11.6 * z), Vector3(0, 1.7, 0), 42)
	var w := Data.quad(24, 20, Data.surface("wall_night"))
	w.position = Vector3(0, 6, -3)
	add_child(w)
	var f := Data.quad(20, 16, Data.surface("floor_wood", 0.7))
	f.rotation.x = -PI / 2
	add_child(f)
	var ct := Data.solid("box", "dkwood", Vector3(3.6, 1.5, 1.3))
	ct.position = Vector3(-0.9, 0.75, -1.2)
	add_child(ct)
	jar = Node3D.new()
	var g := Data.solid("cyl", "sky", Vector3(1.15, 0.62, 1.15))
	g.position.y = 0.63
	jar.add_child(g)
	var l := Data.solid("cyl", "rose", Vector3(1.22, 0.11, 1.22))
	l.position.y = 1.32
	jar.add_child(l)
	var p := fit("treat_fish", 0.7)
	p.position = Vector3(0, 0.66, 0.62)
	jar.add_child(p)
	jar.position = Vector3(-0.9, 1.5, -1.0)
	add_child(jar)
	var bed := Data.prop("bed_basket", 2.2)
	bed.position = Vector3(1.45, 0, 0.5)
	add_child(bed)
	guard = Cat3D.make((int(State.cat().kind) + 3) % 5, 2)
	guard.scale = Vector3.ONE * 1.25
	guard.position = Vector3(1.45, 0.3, 0.5)
	guard.rotation.y = -0.5
	add_child(guard)
	c = my_cat(0.95)
	c.position = Vector3(-1.5, 0, 1.3)
	c.rotation.y = 0.4
	clock = clock_label()
	clock.position.y += 80
	bang = UI.label("", 90, UI.GOLD, 24)
	bang.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bang.offset_top = 330
	bang.offset_left = -400
	bang.offset_right = 400
	ui.add_child(bang)
	Phone.shaken.connect(func(s): shook(0.5 + s))
	snooze()
func snooze() -> void:
	st = "sleep"
	tm = randf_range(2.2, 5.5) * lerpf(0.7, 1.0, left / 45.0)
	guard.play("sleep")
	guard.mood = "sleep"
	guard.look_at_point = Vector3.INF
	bang.text = ""
func move(_i: int, _p: Vector2, r: Vector2) -> void:
	rub += r.length()
	if rub > 260:
		rub = 0
		shook(0.6)
func shook(s: float) -> void:
	if state != 1 or paused: return
	jolt = 1
	Sfx.play("rattle", randf_range(0.9, 1.2), -4)
	Sfx.buzz(40, 0.7)
	if st == "look" and grace <= 0:
		guard.meow("angry")
		guard.mood = "angry"
		c.mood = "wide"
		c.play("scared")
		bang.text = "Caught!"
		grace = 1.4
		tm = 1.4
		var drop := mini(score, 5)
		score -= drop
		lose_life(1)
		return
	if st == "look": return
	for i in 1 + int(s * 2):
		var n := fit("treat_fish", 0.5)
		n.position = jar.position + Vector3(randf_range(-0.3, 0.3), 1.5, 0.3)
		add_child(n)
		treats.append({"n": n, "v": Vector3(randf_range(-1.6, 0.6), randf_range(2, 4), randf_range(1.6, 3.0))})
		hit_combo()
		add(1 + mini(combo / 15, 3))
	c.mood = "happy"
	c.look_at_point = jar.position
	if st == "sleep": tm -= 0.10                    # noise wakes the guard sooner
func play(dt: float) -> void:
	left -= dt
	clock.text = str(int(ceil(left)))
	if left <= 0: over("What a haul!"); return
	tm -= dt
	grace -= dt
	match st:
		"sleep":
			z_t -= dt
			if z_t <= 0:
				z_t = 0.8
				fx.word(guard.head_pos() + Vector3(0.3, 0.5, 0.3), "z", Color.WHITE, 90, 1.2, 0.8)
			if tm <= 0:
				st = "stir"
				tm = lerpf(0.45, 0.75, left / 45.0)
				bang.text = "?"
				UI.pop(bang)
				guard.squash = 1.2
				guard.play("loaf")
				Sfx.play("bubble", 1.6)
				Sfx.buzz(60, 0.6)
		"stir":
			if tm <= 0:
				st = "look"
				tm = randf_range(0.9, 2.2)
				guard.play("sit")
				guard.mood = "wide"
				guard.look_at_point = jar.position + Vector3(0, 0.6, 0.6)
				guard.meow("ask")
				bang.text = "Freeze!"
				if grace > 0: grace = 0
				c.play("loaf")
				c.mood = "open"
		"look":
			if tm <= 0:
				snooze()
				c.play("sit")
func idle(dt: float) -> void:
	jolt = maxf(0, jolt - dt * 4)
	jar.rotation.z = sin(time * 50) * 0.12 * jolt
	for i in range(treats.size() - 1, -1, -1):
		var q: Dictionary = treats[i]
		q.v.y -= 9 * dt
		q.n.position += q.v * dt
		q.n.rotation.z += dt * 6
		if q.n.position.y < 0.2:
			fx.burst(q.n.position, ["ic_star"], 2, 1, 2, 0.16, 0.4)
			q.n.queue_free()
			treats.remove_at(i)
var bt := 0.0
func bot(dt: float) -> void:
	bt -= dt
	if st == "sleep" and bt <= 0:
		bt = 0.4
		shook(0.5)
