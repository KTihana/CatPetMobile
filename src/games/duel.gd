extends Game
## Paw Duel, first to seven. Tap to slap, hold to pull your paw back.
## Alone against a rival, two people at one phone (arg "friends" or {"two": screen to go back to}), or over Wi-Fi (arg {"net": peer id}).
var two := false
var peer := ""                   # who we play over Wi-Fi
var P := []                      # two players: {pts, st, t, n, cat, home, s, hide}
var ai_t := 1.2
var ai_hold := 0.0
var lb := []
var press_t := [9.0, 9.0]
var held := [false, false]
var fin := [-1, -1]
var other := 0
var pal := {}                    # the friend's postcard
var silent := 0.0
var beat := 0.0
var gone := false
var rematch_me := false
var rematch_you := false
var answered := 0.0
var age := 0.0                   # seconds since this round began
const COAT := ["f0a35c", "e9cda0", "6b6675", "f3ece0", "5a5470", "b9a2e6", "566398", "f29a5a"]
const WIND := 0.20
const REACH := 0.16
const REC := 0.42
const HIDE_MAX := 1.0
const HOME := 1.18
const SEAT := 2.95
const MSG := {"swipe": 0, "hide": 1, "out": 2, "hurt": 3, "miss": 4, "ready": 5, "beat": 6, "quit": 7}
## Ask who is playing. Play and the town open the duel through this.
static func choose(back: String) -> void:
	var c: VBoxContainer = Main.me.sheet("Paw Duel")
	c.add_child(UI.wrap(UI.label("Who are you playing with?", 44), 800))
	for k in [["Just me", UI.GOLD, "game:duel", back], ["Two players, one phone", UI.MINT, "game:duel", {"two": back}], ["Friend on the same Wi-Fi", UI.SKY, "meet", null]]:
		var b: Button = UI.button(k[0], func():
			Main.me.close_sheet()
			Main.me.go(k[2], k[3]), k[1], 52)
		b.custom_minimum_size = Vector2(760, 130)
		c.add_child(b)
func build() -> void:
	gid = "duel"
	tune = "duel"
	two = arg is String and arg == "friends" or arg is Dictionary and arg.has("two")
	peer = str(arg.net) if arg is Dictionary and arg.has("net") else ""
	show_lives = false
	per_coin = 1
	how = "Tap your half to slap. Hold it to pull your paw back! First to seven. One player at each end." if two else "Tap to slap. Hold to pull your paw back! First to seven."
	lab.visible = false
	if peer != "":
		pal = Net.peers[peer].card if Net.peers.has(peer) else {}
		Net.duel.connect(heard)
		Net.peer_left.connect(func(id): if id == peer: friend_left())
	var f := Data.tiled("floor_wood", Rect2(-10, -12, 20, 24))
	f.rotation.x = -PI / 2
	f.position.y = -0.99
	add_child(f)
	var rug := Data.prop("rug_round")
	rug.scale = Vector3(5.2, 0.6, 5.2)
	rug.position.y = -0.985
	add_child(rug)
	if not two:
		var w := Data.tiled("wall_damask", Rect2(-10, -0.99, 20, 11))
		w.position.z = -6.2
		add_child(w)
		var sk := Data.solid("box", "cream", Vector3(20, 0.4, 0.12))
		sk.position = Vector3(0, -0.8, -6.12)
		add_child(sk)
		for x in [-2.6, 2.6]:
			var ln := Data.prop("lo_lantern", 1.7)
			ln.position = Vector3(x, 4.3, -5.0)
			add_child(ln)
	var tb := Data.prop("du_table")
	add_child(tb)
	add_child(Data.prop("du_mat"))
	var mine := int(State.cat().kind)
	other = int(pal.get("kind", (mine + 3) % 7))
	for i in 2:
		var s := 1 if i == 0 else -1
		var k := mine if i == 0 else other
		var hold := Node3D.new()
		var parts := []
		for id in ["du_paw", "du_arm", "du_band"]:
			var m := Data.prop_tinted(id)
			(m.material_override as ShaderMaterial).set_shader_parameter("tint", (Color("e2684f") if i else Color("3f8f8a")) if id == "du_band" else Color(COAT[k % 8]))
			hold.add_child(m)
			parts.append(m)
		parts[1].position.z = 0.56
		parts[2].position.z = 0.56
		hold.rotation.y = 0.0 if i == 0 else PI
		add_child(hold)
		var c := Cat3D.from_state(State.cat()) if i == 0 else Cat3D.make(other, int(pal.get("grown", 2)), pal.get("wear", {"neck": Data.cats[other].neck} if Data.cats[other].neck else {}))
		add_child(c)
		c.scale = Vector3.ONE * 1.5
		c.position = Vector3(-0.66 * s, -0.62, s * SEAT)
		c.rotation.y = (PI if i == 0 else 0.0)
		c.play("sit", 0)
		P.append({"pts": 0, "st": "idle", "t": 0.0, "n": hold, "arm": parts[1], "cat": c, "home": s * HOME, "s": s, "hide": 0.0, "z": s * HOME, "joy": 0.0})
	if two:
		var h := 7.4 * maxf(1.0, 0.5625 / (size().x / size().y))
		aim(Vector3(0, h, 0), Vector3(0, 0, -0.001), 60)
		cam_base = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, h, 0))
	else:
		P[0].cat.visible = false                # you look out over your own paw
		var w := maxf(1.0, 0.5625 / (size().x / size().y))
		aim(Vector3(0, 3.1 + w * 0.7, 3.2 + w * 1.0), Vector3(0, 0.25, -0.75), 54)
	for i in 2:
		var l := UI.label("0", 150, Color.WHITE, 34)
		l.size = Vector2(200, 180)
		l.pivot_offset = l.size / 2
		l.position = Vector2(50, size().y - 460 if i == 0 else 230.0)
		if two and i == 1:
			l.rotation = PI
			l.position.x = size().x - 250
		ui.add_child(l)
		lb.append(l)
	if peer != "" and pal.has("name"):
		var nm := UI.label(str(pal.name), 52, UI.GOLD, 18)
		nm.position = Vector2(60, 180 + UI.safe().y)
		ui.add_child(nm)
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
func tell(what: String) -> void: if peer != "": Net.send_duel(peer, MSG[what], P[0].pts, P[1].pts)
func begin() -> void: tell("ready")
func swipe(k: int) -> void:
	var q: Dictionary = P[k]
	if q.st in ["idle", "hide"]:
		q.st = "wind"
		q.t = 0.0
		Sfx.play("swipe", 0.8 if k else 1.1)
		if k == 0: tell("swipe")
func tick(dt: float) -> void:
	super.tick(dt)
	if state == 0:
		for q in P: show_paw(q, 0.0, dt)
	if peer != "" and state != 0 and not gone: keep_in_touch(dt)
## Runs between rounds too, so a lost last hit or a lost "ready" is put right within a second.
func keep_in_touch(dt: float) -> void:
	silent += dt
	age += dt
	beat -= dt
	if beat <= 0:
		beat = 1.0
		tell("beat")
		if rematch_me: tell("ready")
	if silent > 8.0: friend_left()
func play(dt: float) -> void:
	for k in 2:
		if held[k]: press_t[k] += dt
		var q: Dictionary = P[k]
		q.t += dt
		var ext := 0.0
		match q.st:
			"idle":
				if held[k] and press_t[k] >= 0.17 and q.hide <= 0:
					q.st = "hide"
					q.t = 0
					if k == 0: tell("hide")
			"hide":
				ext = -1.0
				if not held[k] or (q.t > HIDE_MAX and not (k == 1 and peer != "")):
					q.st = "idle"
					q.hide = 0.45 if q.t > HIDE_MAX else 0.12
					if k == 0: tell("out")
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
				ext = -0.25 + 0.12 * sin(q.t * 50) * (1 - q.t / 0.6)
				if q.t > 0.6: q.st = "idle"
		q.hide = maxf(0, q.hide - dt)
		show_paw(q, ext, dt)
		q.joy = maxf(0, q.joy - dt)
		react(q, P[1 - k])
	if peer == "" and not two: think(dt)
	for k in 2: lb[k].text = str(P[k].pts)
	if state == 1: score = P[0].pts
## The paw flies out over the rival's and comes down on top; the arm stretches back to the shoulder.
func show_paw(q: Dictionary, ext: float, dt: float) -> void:
	var z: float = q.home - q.s * ext * (1.95 if ext > 0 else 0.75)
	var y := 0.03
	if q.st == "wind": y = 0.75
	elif q.st == "hit": y = 0.42 + 0.35 * maxf(0, 1 - q.t / 0.09)
	var n: Node3D = q.n
	n.position = n.position.lerp(Vector3((0.10 if q.st == "hit" else 0.0) * q.s, y, z), 1 - exp(-dt * (34 if q.st == "hit" else 16)))
	n.rotation.x = lerp_angle(n.rotation.x, 0.55 if q.st == "wind" else -0.12 if q.st == "hit" else 0.0, 1 - exp(-dt * 24))
	# from the wristband to the shoulder, sloping under the chin
	var a := n.to_global(Vector3(0, 0.27, 0.54))
	var b := Vector3(-0.42 * q.s, -0.02, q.s * (SEAT - 0.10)) if q.cat.visible else Vector3(0.2, 0.2, SEAT + 1.4)
	var d := b - a
	var x := Vector3.UP.cross(d.normalized()).normalized()
	var u := d.normalized().cross(x)
	q.arm.global_transform = Transform3D(Basis(x, u, d), a - u * 0.27)
func react(q: Dictionary, o: Dictionary) -> void:
	var c: Cat3D = q.cat
	c.mood = "dizzy_woozy" if q.st == "hurt" and q.pts < o.pts - 2 else "shocked_comic" if q.st == "hurt" else "smug_mischief" if q.joy > 0 else "grumpy_glare" if q.st == "wind" else "focused_hunt" if q.st == "hit" else "shy_hiding" if q.st == "hide" else "teary_pout" if o.pts >= 6 and q.pts < 5 else "focused_hunt"
	c.play("scared" if q.st == "hurt" else "crouch" if q.st == "hide" else "happy" if q.joy > 0 else "sit", 0.12)
func strike(k: int) -> void:
	# over Wi-Fi each phone decides for its own paw, so nobody is hit after pulling back in time
	if peer != "" and k == 0: return
	var o: Dictionary = P[1 - k]
	if o.st == "hide":
		missed(k)
		if peer != "": tell("miss")
	elif o.st == "hurt": pass
	else:
		scored(k)
		if peer != "": tell("hurt")
func missed(k: int) -> void:
	Sfx.play("whoosh")
	Sfx.play("wood", 1.2, -6)
	shake = 0.25
	P[1 - k].joy = 0.8
	fx.word(Vector3(0, 1.0, P[1 - k].home * 0.7), "Miss!", Color.WHITE, 110, 0.8, 0.4)
func scored(k: int) -> void:
	var o: Dictionary = P[1 - k]
	P[k].pts += 1
	P[k].joy = 0.9
	o.st = "hurt"
	o.t = 0
	Sfx.play("hit")
	Sfx.buzz(110, 1)
	shake = 0.8
	o.cat.meow("angry")
	o.cat.squash = 0.75
	var pos := Vector3(0, 0.75, o.home)
	fx.burst(pos, ["ic_star"], 11, 2.6, 3, 0.28)
	fx.word(pos + Vector3(0, 0.5, 0), ["Bap!", "Boop!", "Whap!", "Slap!"].pick_random(), UI.GOLD, 150, 0.7, 0.5)
	UI.pop(lb[k])
	if P[k].pts >= 7: finish(k)
func finish(k: int) -> void:
	P[k].cat.meow("happy")
	P[k].cat.play("happy")
	P[k].cat.mood = "ecstatic"
	P[1 - k].cat.mood = "teary_pout"
	for i in 2: lb[i].text = str(P[i].pts)
	fx.burst(Vector3(0, 1, P[k].home), ["ic_star", "ic_love"], 26, 3, 2, 0.3)
	if two or peer != "":
		state = 2
		State.care(3, 16)
		State.touch()
		Sfx.play("win" if two or k == 0 else "lose")
		await get_tree().create_timer(1.2).timeout
		if gone: return
		var c := Main.me.sheet(("Near side wins!" if k == 0 else "Far side wins!") if two else "You win!" if k == 0 else "%s wins!" % pal.get("name", "Your friend"), quit)
		c.add_child(UI.row([UI.button("Leave", quit, UI.LILAC, 50), UI.button("Rematch!", again, UI.MINT, 56)], 24))
		return
	score = P[0].pts * 2 - P[1].pts + (6 if k == 0 else 0)
	over("You win!" if k == 0 else "So close!")
func again() -> void:
	Main.me.close_sheet()
	if peer == "": return Main.me.go("game:duel", arg)
	rematch_me = true
	tell("ready")
	if not rematch_you: Main.me.toast("Waiting for %s..." % pal.get("name", "your friend"))
	reset_if_ready()
func reset_if_ready() -> void:
	if not (rematch_me and rematch_you): return
	rematch_me = false
	rematch_you = false
	age = 0.0
	answered = 0.0
	for q in P: q.merge({"pts": 0, "st": "idle", "t": 0.0, "hide": 0.0, "joy": 0.0}, true)
	state = 1
## A message from the other phone. Net has already checked who sent it and that the numbers are in range.
func heard(id: String, what: int, _mine: int, _yours: int) -> void:
	if id != peer: return
	silent = 0.0
	if state == 0 and what != MSG.beat and what != MSG.quit: start()
	match what:
		0: if state == 1:
			held[1] = false
			P[1].st = "wind"
			P[1].t = 0.0
			Sfx.play("swipe", 0.8)
		1: if state == 1:
			held[1] = true
			P[1].st = "hide"
			P[1].t = 0.0
		2: held[1] = false
		3: if state == 1 and P[0].st == "hit": scored(0)
		4: if state == 1 and P[0].st == "hit": missed(0)
		5:
			if state == 1 and age < 6.0:           # we began already, but they missed our answer
				if age > answered + 0.8:
					answered = age
					tell("ready")
			else:                                  # they may be ready before we hear of the last hit
				rematch_you = true
				reset_if_ready()
		6: if state == 1 and _yours > P[0].pts and (age > 3.0 or _yours < 3):        # a lost message: they know best when they were hit
			P[0].pts = _yours
			if _yours >= 7: finish(0)
		7: friend_left()
func friend_left() -> void:
	if gone or peer == "": return
	gone = true
	state = 2
	Main.me.close_sheet()
	Main.me.toast("%s left the duel" % pal.get("name", "Your friend"))
	Main.me.go("friends")
func quit() -> void:
	if peer != "" and not gone:
		tell("quit")
		gone = true
		Main.me.close_sheet()
		Main.me.go("friends")
	elif arg is Dictionary and arg.has("two"):
		Main.me.close_sheet()
		Main.me.go(arg.two)
	else: super.quit()
func leave() -> void: if peer != "": Net.stop()
## The rival gets quicker as you score, and hides when it reads you.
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
