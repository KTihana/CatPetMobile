extends Game
## Meow Choir: sing or hum and your cat floats up and down with your voice. No microphone? Drag instead.
var c: Cat3D
var notes := []                # {n, x, y, w, got}
var y := 0.0
var want := 0.0
var t := 0.0
var length := 48.0
var made := 2.0
var mid := 0.0                 # the singer's own middle note, learned as they sing
var hold := false
var voice := false
var last := 0
var got := 0.0
var total := 0.0
var part := 0.0
const X := -1.5
const STEP := [0, 2, 4, 7, 9, 12]
var stars_ := 0
func build() -> void:
	gid = "choir"
	tune = ""
	how = "Sing or hum high and low to float through the notes." if State.s.set.mic else "Drag up and down to float through the notes."
	how_icon = "ic_mic"
	per_coin = 60
	show_lives = false
	field()
	var sk := sky_quad(half.x * 2 + 6, half.y * 2 + 5, -6, 0)
	space(sk.material_override)
	for i in 6:
		var l := Data.quad(half.x * 2, 0.03, flat(Color(Data.col("lilac", 1))))
		l.position = Vector3(0, ny(i), -1)
		add_child(l)
	var ln := Data.quad(0.06, 6.4, flat(UI.GOLD))
	ln.position = Vector3(X, 0.1, -0.9)
	add_child(ln)
	c = my_cat(0.62)
	c.shadow.visible = false
	c.rotation.y = 0.7
	for i in 3:                                   # the backing choir
		var k := Cat3D.make([4, 5, 2][i], 2)
		k.scale = Vector3.ONE * 0.75
		add_child(k)
		k.position = Vector3(-1.6 + i * 1.6, -half.y + 0.1, 0.5)
		k.set_meta("choir", i)
func ny(i: int) -> float: return -2.4 + i * 1.0
func begin() -> void: voice = Phone.listen(true)
func down(_i: int, q: Vector2) -> void:
	hold = true
	want = at(q).y
func move(_i: int, q: Vector2, _r: Vector2) -> void: want = at(q).y
func up(_i: int, _q: Vector2) -> void: hold = false
func play(dt: float) -> void:
	t += dt
	if voice and not hold and Phone.pitch > 0:
		var s := 12.0 * log(Phone.pitch / 220.0) / log(2.0)
		if mid == 0.0: mid = s
		mid = lerpf(mid, s, 1 - exp(-dt * 0.12))
		want = 0.1 + (s - mid) * 0.36                       # a comfortable half-octave each way covers the screen
	var ax := Input.get_axis("ui_down", "ui_up")
	if ax: want = y + ax * 0.9
	want = clampf(want, -2.7, 2.9)
	y = lerpf(y, want, 1 - exp(-dt * 9))
	while made < t + 6 and made < length - 1:
		var w: float = [1.0, 1.4, 2.0].pick_random()
		last = clampi(last + [-2, -1, -1, 1, 1, 2].pick_random(), 0, 5)
		var n := Node3D.new()
		var b := Data.solid("box", ["rose", "orange", "yellow", "mint", "sky", "lilac"][last], Vector3(w * 1.5, 0.52, 0.3))
		n.add_child(b)
		var i := fx.sprite("ic_note", 0.5)
		i.position = Vector3(-w * 0.75 + 0.3, 0, 0.3)
		n.add_child(i)
		add_child(n)
		notes.append({"n": n, "b": b, "s": made, "w": w, "i": last, "got": 0.0})
		total += w
		made += w + randf_range(0.35, 0.8)
	var on := false
	for k in range(notes.size() - 1, -1, -1):
		var q: Dictionary = notes[k]
		q.n.position = Vector3(X + (q.s - t) * 1.5 + q.w * 0.75, ny(q.i), 0)
		if t >= q.s and t <= q.s + q.w and absf(y - ny(q.i)) < 0.5:
			on = true
			q.got += dt
			got += dt
			part += dt * 60
			if q.got > q.w * 0.75 and not q.has("ok"):
				q.ok = true
				hit_combo()
				add(20 + mini(combo, 10) * 3, Vector3(X + 0.5, y + 0.9, 1))
				fx.burst(Vector3(X, y, 0.5), ["ic_star", "ic_note"], 7, 2, 2, 0.24)
				c.meow("chirp", pow(2, STEP[q.i] / 12.0) * 0.9)
				for m in get_children(): if m is Cat3D and m != c: m.squash = 1.15; m.mood = "happy"
			if fmod(time, 0.12) < dt:
				fx.rise(Vector3(X + 0.3, y + 0.5, 0.5), "ic_star", 0.2, 0.5)
				Sfx.play("bell", 0.5 * pow(2, STEP[q.i] / 12.0), -15)
				Sfx.buzz(10, 0.2)
		if t > q.s + q.w + 1.5:
			if not q.has("ok"): no_combo()
			q.n.queue_free()
			notes.remove_at(k)
	score += int(part)
	part -= int(part)
	c.position = Vector3(X, y - 0.45, 0.2)
	c.mouth = 1.0 if on or (voice and Phone.pitch > 0) else 0.0
	c.mood = "happy" if on else "open"
	if t > length: over("%d%% in tune!" % int(100 * got / maxf(1, total)))
func idle(_dt: float) -> void:
	for m in get_children(): if m is Cat3D and m != c: m.position.y = -half.y + 0.1 + absf(sin(time * 3 + int(m.get_meta("choir")))) * 0.12
	if state != 1: c.position = Vector3(X, sin(time * 2) * 0.2, 0.2)
func bot(_dt: float) -> void:
	hold = true
	for q in notes: if t > q.s - 0.4 and t < q.s + q.w: want = ny(q.i)
