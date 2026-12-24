extends Game
## Three drums, one song. Tap when a note reaches its drum; two fingers for double notes.
const PAT := ["x...x...x...x...", "x...x.x.x...x...", "x.x.x...x.x.x...", "x...x.x.x.x.x...", "x.x.x.x.x...x.x.", "x..x..x.x..x..x.", "x.xxx.x.x.xxx.x."]
const LX := [-1.7, 0.0, 1.7]
const COL := ["pink", "yellow", "sky"]
const PADY := -2.0
const TRAVEL := 1.5
var notes := []                 # {t, l, n, done}
var pads := []
var c: Cat3D
var clock := 0.0
var length := 60.0
var hits := 0
var total := 0
var on := false
func build() -> void:
	gid = "beat"
	tune = ""
	how = "Tap a drum when its note lands!"
	per_coin = 130
	show_lives = false
	field()
	var sk := sky_quad(half.x * 2 + 6, half.y * 2 + 5, -6, 0)
	space(sk.material_override)
	for i in 3:
		var tr := Data.solid("box", "plum", Vector3(1.25, half.y * 2 + 3, 0.06))
		tr.position = Vector3(LX[i], 1.5, -0.7)
		add_child(tr)
		var p := Node3D.new()
		var d := Data.solid("cyl", COL[i], Vector3(1.5, 0.75, 1.5))
		p.add_child(d)
		var s := Data.solid("cyl", "white", Vector3(1.38, 0.08, 1.38))
		s.position.y = 0.38
		p.add_child(s)
		p.position = Vector3(LX[i], PADY, 0)
		p.rotation.x = 0.75
		add_child(p)
		pads.append(p)
	c = my_cat(1.05)
	c.position = Vector3(0, -half.y + 0.35, 1.2)
	var g := Data.solid("box", "purple", Vector3(half.x * 2 + 4, 0.6, 3))
	g.position = Vector3(0, -half.y - 0.25, 0)
	add_child(g)
func begin() -> void:
	Sfx.music("beat")
	var beats := 0.0
	var t := 3.0
	length = 62.0
	var bar_ := 0
	while t < length - 2:
		var lv := clampi(int((t - 3.0) / 8.0), 0, PAT.size() - 1)
		var p: String = PAT[clampi(lv - (randi() % 2 if lv > 1 else 0), 0, 6)]
		var l := randi() % 3
		for i in 16:
			if p[i] != "x": continue
			if randf() < 0.75: l = (l + [1, 2].pick_random()) % 3
			mk(t + i * 0.125, l)
			if bar_ > 9 and i % 8 == 0 and randf() < 0.45: mk(t + i * 0.125, (l + 1) % 3)
		t += 2.0
		bar_ += 1
	total = notes.size()
	clock = -0.4
	on = false
func mk(t: float, l: int) -> void: notes.append({"t": t, "l": l, "n": null})
func down(_i: int, p: Vector2) -> void:
	var x := at(p).x
	tap(0 if x < -0.85 else 2 if x > 0.85 else 1)
func _unhandled_key_input(e: InputEvent) -> void:
	if state == 1 and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT, KEY_A: tap(0)
			KEY_DOWN, KEY_S, KEY_SPACE: tap(1)
			KEY_RIGHT, KEY_D: tap(2)
func tap(l: int) -> void:
	pads[l].scale = Vector3.ONE * 0.88
	var best: Variant = null
	for q in notes:
		if q.l == l and absf(q.t - clock) < 0.16 and (best == null or absf(q.t - clock) < absf(best.t - clock)): best = q
	c.look_at_point = pads[l].global_position
	c.squash = 0.88
	if best == null:
		Sfx.play("move", 0.7, -8)
		no_combo()
		return
	var e: float = absf(best.t - clock)
	if best.n: best.n.queue_free()
	notes.erase(best)
	hit_combo()
	hits += 1
	var good := e < 0.065
	add((20 if good else 10) * (1 + mini(combo, 40) / 10))
	fx.word(Vector3(LX[l], PADY + 1.2, 0.8), "Purrfect!" if good else "Nice!", UI.GOLD if good else Color.WHITE, 76, 0.5, 1.0)
	fx.burst(Vector3(LX[l], PADY + 0.3, 0.6), ["ic_star", "ic_note"] if good else ["ic_note"], 5, 2.2, 3, 0.24, 0.5)
	Sfx.play(["soft", "pop", "bell"][l], 1.0, -7)
	Sfx.buzz(30, 0.6)
	c.mood = "happy"
	if combo % 16 == 0: c.meow("chirp")
func play(dt: float) -> void:
	clock += dt
	if clock >= 0 and not on:
		on = true
		Sfx.mus.stop()
		Sfx.song = "beat"
		Sfx.mus.stream = load("res://assets/music/beat.ogg")
		Sfx.mus.volume_db = -5
		Sfx.mus.play()
		clock = 0
	elif on and Sfx.mus.playing:                      # stay with the music, not the screen
		var len: float = Sfx.mus.stream.get_length()
		var real := Sfx.song_time()
		var diff := fposmod(real - fposmod(clock, len) + len / 2, len) - len / 2
		if absf(diff) < 0.3: clock += diff * minf(1, dt * 4)
	for i in range(notes.size() - 1, -1, -1):
		var q: Dictionary = notes[i]
		var k: float = (q.t - clock) / TRAVEL
		if k > 1.05: continue
		if q.n == null:
			q.n = Node3D.new()
			q.n.add_child(Data.solid("ball", COL[q.l], Vector3(1.0, 0.8, 0.6)))
			var s := fx.sprite("ic_note", 0.55)
			s.position.z = 0.4
			q.n.add_child(s)
			add_child(q.n)
		q.n.position = Vector3(LX[q.l], PADY + 0.35 + k * (half.y + 3.0), 0.2)
		if q.t - clock < -0.17:
			q.n.queue_free()
			notes.remove_at(i)
			no_combo()
			c.mood = "open"
			fx.word(Vector3(LX[q.l], PADY + 1.0, 0.8), "Miss", UI.GREY, 60, 0.4, 0.6)
	if clock > length: over("%d%% hit!" % int(100.0 * hits / maxi(1, total)))
func idle(dt: float) -> void:
	for p in pads: p.scale = p.scale.lerp(Vector3.ONE, 1 - exp(-dt * 14))
	if state == 1 and on: c.hop = absf(sin(clock * PI * 2)) * 0.12
	c.play("knead" if state == 1 else "sit")
func bot(_dt: float) -> void:
	for q in notes.duplicate():
		if q.t - clock < 0.02 + randf() * 0.03: tap(q.l)
