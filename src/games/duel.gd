extends Game
## Paw Duel, first to seven. Tap your half to swipe, hold it to hide your paw.
## Alone: your cat is your rival. With a friend: sit face to face, one half of the phone each.
var two := false
var P := []                       # two players: {pts, st, t, paw, cat, col}
var ai_t := 1.2
var ai_hold := 0.0
var lb := []
var press_t := [9.0, 9.0]
var held := [false, false]
var fin := [-1, -1]
var split: Control
const WIND := 0.20
const REACH := 0.16
const REC := 0.42
const HIDE_MAX := 1.0
func build() -> void:
	gid = "duel"
	tune = "duel"
	two = arg is String and arg == "friends"
	show_lives = false
	per_coin = 1
	how = "Tap your half to swipe. Hold it to hide! First to seven. " + ("One player at each end." if two else "")
	lab.visible = false
	var f := Data.quad(20, 24, Data.surface("floor_carpet"))
	f.rotation.x = -PI / 2
	f.position.y = -1.0
	add_child(f)
	var tb := Data.solid("box", "wood", Vector3(4.6, 0.4, 5.4))
	tb.position.y = -0.22
	add_child(tb)
	var mat_ := Data.solid("box", "mint", Vector3(3.6, 0.02, 4.4))
	add_child(mat_)
	var mid := Data.solid("box", "white", Vector3(3.6, 0.03, 0.08))
	add_child(mid)
	var mine := int(State.cat().kind)
	var other := (mine + 2) % 5
	for i in 2:
		var s := 1 if i == 0 else -1
		var kk: Dictionary = Data.cats[mine if i == 0 else other]
		var paw := Data.recolored("paw", {"orange": kk.zones[5], "cream": kk.zones[8] if false else kk.zones[2], "rust": kk.stripe if kk.stripe else kk.zones[5]}, 1.5)
		var hold := Node3D.new()
		hold.add_child(paw)
		paw.rotation.y = -PI / 2
		paw.position.z = 0.6
		hold.rotation.y = PI if i == 0 else 0.0
		add_child(hold)
		var c := Cat3D.from_state(State.cat()) if i == 0 else Cat3D.make(other, 2, {"neck": Data.cats[other].neck} if Data.cats[other].neck else {})
		add_child(c)
		c.position = Vector3(0, -0.55, s * 3.55)
		c.rotation.y = PI if i == 0 else 0.0
		P.append({"pts": 0, "st": "idle", "t": 0.0, "n": hold, "cat": c, "home": s * 2.15, "s": s, "hide": 0.0})
	if two:
		var h := 7.2 * maxf(1.0, 0.5625 / (size().x / size().y))
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = 60
		cam_base = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, h, 0))
	else: aim(Vector3(0, 5.2, 6.6), Vector3(0, -0.2, -0.5), 52)
	for i in 2:
		var l := UI.label("0", 130, Color.WHITE, 30)
		l.size = Vector2(200, 160)
		l.pivot_offset = l.size / 2
		l.position = Vector2(60, size().y - 420 if i == 0 else 230.0)
		if two and i == 1:
			l.rotation = PI
			l.position.x = size().x - 260
		ui.add_child(l)
		lb.append(l)
func half_of(p: Vector2) -> int: return 0 if not two or p.y > size().y / 2 else 1
func down(i: int, p: Vector2) -> void:
	var k := half_of(p)
	held[k] = true
	fin[k] = i
	press_t[k] = 0.0
func up(i: int, _p: Vector2) -> void:
	for k in 2:
		if fin[k] == i:
			if press_t[k] < 0.17: swipe(k)
			held[k] = false
			fin[k] = -1
func _unhandled_key_input(e: InputEvent) -> void:       # PC: Space or Down for one, W or S for the other
	if state != 1 or e.echo: return
	if e.keycode == KEY_SPACE and e.pressed: swipe(0)
	if e.keycode == KEY_DOWN: held[0] = e.pressed; press_t[0] = 0.2
	if two and e.keycode == KEY_W and e.pressed: swipe(1)
	if two and e.keycode == KEY_S: held[1] = e.pressed; press_t[1] = 0.2
func swipe(k: int) -> void:
	var q: Dictionary = P[k]
	if q.st in ["idle", "hide"]:
		q.st = "wind"
		q.t = 0.0
		Sfx.play("swipe", 0.8 if k else 1.1)
func play(dt: float) -> void:
	for k in 2:
		if held[k]: press_t[k] += dt
		var q: Dictionary = P[k]
		q.t += dt
		var ext := 0.0
		match q.st:
			"idle":
				ext = 0.0
				if held[k] and press_t[k] >= 0.17 and q.hide <= 0:
					q.st = "hide"
					q.t = 0
			"hide":
				ext = -1.0
				if not held[k] or q.t > HIDE_MAX:
					q.st = "idle"
					q.hide = 0.45 if q.t > HIDE_MAX else 0.12
			"wind":
				ext = -0.35 * clampf(q.t / WIND, 0, 1)
				if q.t >= WIND:
					q.st = "hit"
					q.t = 0
					strike(k)
			"hit":
				ext = 1.0
				if q.t > REACH + REC:
					q.st = "idle"
					q.t = 0
			"hurt":
				ext = 0.15 * sin(q.t * 50) * (1 - q.t / 0.6)
				if q.t > 0.6: q.st = "idle"
		q.hide = maxf(0, q.hide - dt)
		var z: float = q.home - q.s * (ext * (1.55 if ext > 0 else 1.05))
		q.n.position = q.n.position.lerp(Vector3(0.55 * q.s, 0.32 + (0.5 if q.st == "wind" else 0.0), z), 1 - exp(-dt * (30 if q.st == "hit" else 16)))
		q.cat.mood = "angry" if q.st == "wind" else "wide" if q.st == "hit" else "sad" if q.st == "hurt" else "open"
	if not two: think(dt)
	for k in 2: lb[k].text = str(P[k].pts)
	score = P[0].pts
func strike(k: int) -> void:
	var o: Dictionary = P[1 - k]
	var pos := Vector3(0, 0.6, o.home * 0.75)
	if o.st == "hide":
		Sfx.play("whoosh")
		fx.word(pos, "Miss!", Color.WHITE, 90, 0.8, 0.4)
	elif o.st == "hurt": pass
	else:
		P[k].pts += 1
		o.st = "hurt"
		o.t = 0
		Sfx.play("hit")
		Sfx.buzz(110, 1)
		shake = 0.7
		o.cat.meow("angry")
		o.cat.squash = 0.8
		fx.burst(pos, ["ic_star"], 9, 2.4, 3, 0.26)
		UI.pop(lb[k])
		if P[k].pts >= 7: finish(k)
func finish(k: int) -> void:
	P[k].cat.meow("happy")
	P[k].cat.mood = "happy"
	if two:
		state = 2
		State.care(3, 16)
		State.touch()
		Sfx.play("win")
		fx.burst(Vector3(0, 1, P[k].home), ["ic_star", "ic_love"], 26, 3, 2, 0.3)
		await get_tree().create_timer(1.0).timeout
		var c := Main.me.sheet("Near side wins!" if k == 0 else "Far side wins!", quit)
		c.add_child(UI.row([UI.button("Leave", quit, UI.LILAC, 50), UI.button("Rematch!", func(): Main.me.go("game:duel", arg), UI.MINT, 56)], 24))
		return
	score = P[0].pts * 2 - P[1].pts + (6 if k == 0 else 0)
	over("You win!" if k == 0 else "So close!")
## The rival gets quicker as you score, winds up fakes, and hides when it reads you.
func think(dt: float) -> void:
	var me: Dictionary = P[1]
	var you: Dictionary = P[0]
	var lv := clampf(0.35 + you.pts * 0.09, 0, 0.95)
	ai_t -= dt
	ai_hold -= dt
	if you.st == "wind" and you.t < dt * 1.5 and me.st == "idle" and randf() < 0.22 + lv * 0.42: ai_hold = 0.45
	held[1] = ai_hold > 0
	if held[1]: press_t[1] = 0.3
	if ai_t <= 0 and me.st == "idle":
		ai_t = randf_range(0.7, 1.9) - lv * 0.5
		if you.st == "hide" and randf() < 0.6: ai_t = randf_range(0.15, 0.5)      # waits for you to come out
		else: swipe(1)
func bot(_dt: float) -> void:
	var o: Dictionary = P[1]
	held[0] = o.st == "wind" and o.t > 0.05 or (o.st == "hit" and o.t < 0.05)
	if held[0]: press_t[0] = 0.3
	elif o.st == "hit" and P[0].st == "idle": swipe(0)
	elif randf() < 0.01: swipe(0)
