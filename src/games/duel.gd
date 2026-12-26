extends Game
## Paw Duel: Red Hands for cats. One attacks, one keeps a paw on the pad.
## Attacker: tap = strike, hold and let go = a fake. Defender: tap when the flash comes, to pull back.
## Hit: +1 and strike again. Miss: swap. Flinch at nothing: +1 for the attacker. First to seven.
## Alone (arg: screen to go back to, or {"solo": it, "level": 0..2}), two people at one phone ("friends" or {"two": back}), or over Wi-Fi ({"net": peer id}).
const Sketch := preload("res://src/games/sketch.gd")

## The rules, without any pictures. Player 0 is near, 1 is far.
class Hands extends RefCounted:
	enum {READY, WIND, AFTER, OVER}
	const KINDS := ["hit", "dodge", "flinch", "slow"]
	const GOAL := 7
	const GRACE := 0.05                          # a tap this late still counts, for slow screens
	const HOLD := 0.17                           # a finger down longer than this is a fake
	const COOL := 0.5                            # paws need a moment after a useless tap
	const SHOT := 6.0                            # seconds to strike before the turn is lost
	const REST := {"hit": 1.15, "dodge": 1.35, "flinch": 1.35, "slow": 1.2, "": 0.0}
	var pts := [0, 0]
	var atk := 0
	var was := 0                                 # who attacked in the exchange that just ended
	var last := ""
	var turn := 0
	var ph := READY
	var t := 0.0
	var strikes := 0
	var ease := 0.0                              # more or less time than usual
	var clock := SHOT
	var slack := 0.0                             # the other phone's strike may still be on its way
	var holding := -1.0                          # how long the attacker's finger has been down
	var feint := 9.0                             # since the last fake
	var pulled := -1.0                           # when the defender tapped during this strike
	var cool := 0.0
	var judge := true                            # false: the defender's phone decides what happened
	var stretch := 0.0                           # and its answer takes this long
	var ev := []
	## From flash to impact. Tightens slowly as the match goes on.
	func window() -> float: return lerpf(0.57, 0.40, clampf(strikes / 20.0, 0, 1)) + ease
	func press(k: int) -> void:
		if k == atk:
			if ph == READY or ph == AFTER: holding = 0.0
		else: pull()
	func release(k: int) -> void:
		if k != atk or holding < 0: return
		var h := holding
		holding = -1.0
		if ph != READY: return
		if h < HOLD: strike()
		else: fake()
	func strike() -> void:
		if ph != READY: return
		holding = -1.0
		ph = WIND
		t = 0.0
		pulled = -1.0
		ev.append(["wind", atk])
	func fake() -> void:
		if ph != READY or feint < 0.35: return
		holding = -1.0
		feint = 0.0
		ev.append(["feint", atk])
	func pull() -> void:
		match ph:
			AFTER: cool = COOL
			READY:
				if t < 0.25 or cool > 0: cool = maxf(cool, 0.2) if t < 0.25 else cool
				elif judge: resolve("flinch")
			WIND: if judge and pulled < 0 and cool <= 0:
				pulled = t
				ev.append(["pull", 1 - atk])
	func resolve(kind: String) -> void:
		if ph == OVER: return
		was = atk
		last = kind
		if kind in ["hit", "flinch"]: pts[atk] += 1
		else: atk = 1 - atk
		if kind in ["hit", "dodge"]: strikes += 1
		turn += 1
		holding = -1.0
		feint = 9.0
		t = 0.0
		ph = OVER if pts[was] >= GOAL else AFTER
		ev.append([kind, was])
	func step(dt: float) -> void:
		t += dt
		feint += dt
		cool = maxf(0, cool - dt)
		if holding >= 0 and ph == READY: holding += dt
		match ph:
			READY:
				clock -= dt
				if clock <= -slack and judge: resolve("slow")
			WIND:
				if judge:
					if pulled >= 0 and t >= window(): resolve("dodge")
					elif t >= window() + GRACE: resolve("hit")
			AFTER:
				if t >= REST[last]: ready()
	func ready() -> void:
		ph = READY
		t = 0.0
		clock = SHOT
		ev.append(["ready", atk])

## A cat that plays: it waits, fakes, gets fooled, reads a steady rhythm, and sometimes simply looks out of the window.
class Mind extends RefCounted:
	const LEVELS := [
		{"ease": 0.05, "mean": 0.52, "sd": 0.15, "jumpy": 0.36, "doze": 0.12, "wait": [1.0, 2.8], "fake": 0.20, "idle": 0.07},
		{"ease": 0.03, "mean": 0.46, "sd": 0.115, "jumpy": 0.28, "doze": 0.05, "wait": [0.7, 2.6], "fake": 0.40, "idle": 0.03},
		{"ease": 0.0, "mean": 0.435, "sd": 0.10, "jumpy": 0.22, "doze": 0.02, "wait": [0.45, 2.6], "fake": 0.55, "idle": 0.01}]
	var k := 1
	var lv: Dictionary
	var seen := -1                               # the turn we have thought about
	var plan := []                               # [seconds from now, what]
	var beat := [9.0, 9.0]                       # how long the other one waited, last time and before
	var bored := false
	func _init(who: int, level: Dictionary) -> void:
		k = who
		lv = level
	func hear(H: Hands, e: Array) -> void:
		if e[1] == k or H.atk == k: return
		if e[0] == "wind":
			var r: float = randfn(lv.mean, lv.sd)
			if H.feint < 1.1: r += 0.07                                            # still busy with the fake
			if absf(H.SHOT - H.clock - beat[0]) < 0.25 and absf(beat[0] - beat[1]) < 0.25: r -= 0.08      # always the same rhythm
			beat = [H.SHOT - H.clock, beat[0]]
			if randf() < lv.doze: r += 1.0
			plan.append([maxf(r, 0.16), "pull"])
		elif e[0] == "feint" and randf() < lv.jumpy: plan.append([randf_range(0.18, 0.36), "pull"])
	func step(H: Hands, dt: float) -> void:
		if H.ph != H.READY and H.ph != H.WIND:
			plan.clear()
			return
		if H.ph == H.READY and seen != H.turn:
			seen = H.turn
			plan.clear()
			bored = false
			if H.atk == k:
				var at := randf_range(lv.wait[0], lv.wait[1])
				bored = randf() < lv.idle
				if bored: at = 30.0
				elif randf() < lv.fake:
					plan.append([at, "lift"])
					plan.append([at + randf_range(0.22, 0.6), "fake"])
					at += randf_range(0.75, 1.7)
				plan.append([at, "strike"])
		for q in plan.duplicate():
			q[0] -= dt
			if q[0] > 0: continue
			plan.erase(q)
			match q[1]:
				"lift": if H.atk == k: H.press(k)
				"fake": if H.atk == k: H.fake()
				"strike": if H.atk == k: H.strike()
				"pull": if H.atk != k: H.pull()

const COAT := ["f0a35c", "e9cda0", "6b6675", "f3ece0", "5a5470", "b9a2e6", "566398", "f29a5a"]
const SEAT := 2.95
const NAMES := ["Sleepy", "Playful", "Fierce"]
const MSG := {"beat": 0, "strike": 1, "lift": 2, "feint": 3, "result": 4, "ping": 5, "pong": 6, "quit": 7}
var H := Hands.new()
var ai: Mind
var me_ai: Mind                  # plays our side in tests
var level := 1
var two := false
var P := []                      # two players: {n, arm, cat, s, face, face_t, pop}
var other := 0
var arrows := []                 # chevrons on the mat, from attacker to defender
var plates := []
var marks: Control
var marks_l := []                # {k, p, t, who}
var flash := 9.0
var fin := [-1, -1]
var seen_ph := 0
# over Wi-Fi
var peer := ""
var pal := {}                    # the friend's postcard
var game_n := 0                  # which match in a row
var me_ready := false
var you_ready := -1              # the last match they were ready for
var owed := []                   # results they haven't confirmed: {g, n, r}
var silent := 0.0
var beat := 0.0
var again_t := 0.0
var rtt := 0.05
var gone := false

## Ask who is playing. Play and the town open the duel through this.
static func choose(back: String) -> void:
	var c: VBoxContainer = Main.me.sheet("Paw Duel")
	var go := func(to: String, a: Variant):
		Main.me.close_sheet()
		Main.me.go(to, a)
	var r := []
	for i in 3:
		var b: Button = UI.button(NAMES[i], func(): go.call("game:duel", {"solo": back, "level": i}), [UI.MINT, UI.GOLD, UI.PINK][i], 48)
		b.custom_minimum_size = Vector2(246, 130)
		r.append(b)
	c.add_child(UI.label("Just me, against a cat who is...", 42))
	c.add_child(UI.row(r, 12))
	c.add_child(UI.label("With a friend", 42))
	for k in [["Two players, one phone", UI.SKY, "game:duel", {"two": back}], ["Same Wi-Fi, two phones", UI.LILAC, "meet", null]]:
		var b: Button = UI.button(k[0], func(): go.call(k[2], k[3]), k[1], 50)
		b.custom_minimum_size = Vector2(762, 126)
		c.add_child(b)

func build() -> void:
	gid = "duel"
	tune = "duel"
	two = arg is String and arg == "friends" or arg is Dictionary and arg.has("two")
	peer = str(arg.net) if arg is Dictionary and arg.has("net") else ""
	level = clampi(int(arg.get("level", 1)) if arg is Dictionary else int(State.s.set.get("duel_level", 1)), 0, 2)
	if arg is Dictionary and arg.has("level"): State.s.set.duel_level = level
	show_lives = false
	per_coin = 1
	how = "First to seven wins!"
	lab.visible = false
	if peer != "":
		pal = Net.peers[peer].card if Net.peers.has(peer) else {}
		Net.duel.connect(heard)
		Net.peer_left.connect(func(id): if id == peer: friend_left())
	stage()
	var mine := int(State.cat().kind)
	var others := range(8).filter(func(i): return i != mine)
	other = int(pal.get("kind", others.pick_random()))
	for i in 2: sit_down(i, mine if i == 0 else other)
	if two:
		var h := 7.4 * maxf(1.0, 0.5625 / (size().x / size().y))
		aim(Vector3(0, h, 0), Vector3(0, 0, -0.001), 60)
		cam_base = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, h, 0))
		sun.basis = Basis.looking_at(Vector3(0.42, -1.0, 0.0))      # from the side, so neither cat throws its shadow over a paw
	else:
		P[0].cat.visible = false                # you look out over your own paw
		var w := maxf(1.0, 0.5625 / (size().x / size().y))
		aim(Vector3(0, 3.1 + w * 0.7, 3.2 + w * 1.0), Vector3(0, 0.25, -0.75), 54)
	marks = Sketch.make(size(), draw_marks)
	ui.add_child(marks)
	for i in 2:
		var pl: Control = Sketch.make(Vector2(640, 250), draw_plate.bind(i))
		ui.add_child(pl)
		pl.pivot_offset = pl.size / 2
		if i == 0: pl.position = Vector2((size().x - 640) / 2, size().y - 262 - UI.safe().w)
		elif two:
			pl.position = Vector2((size().x - 640) / 2 - 90, 12 + UI.safe().y)
			pl.rotation = PI
		else: pl.position = Vector2(12 + UI.safe().x, 14 + UI.safe().y)
		plates.append(pl)
	fresh_match()
func stage() -> void:
	var f := Data.tiled("floor_wood", Rect2(-10, -12, 20, 24))
	f.rotation.x = -PI / 2
	f.position.y = -0.99
	add_child(f)
	if two:                                      # from the other seat only a torn-looking sliver of it would show
		var rug := Data.prop("rug_round")
		rug.scale = Vector3(5.2, 0.6, 5.2)
		rug.position.y = -0.985
		rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rug)
	else:
		var w := Data.tiled("wall_damask", Rect2(-10, -0.99, 20, 11))
		w.position.z = -6.2
		add_child(w)
		var sk := Data.solid("box", "cream", Vector3(20, 0.4, 0.12))
		sk.position = Vector3(0, -0.8, -6.12)
		add_child(sk)
	add_child(Data.prop("du_table"))
	var mat := Data.prop("du_mat")
	mat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mat)
	# three fat arrows on each edge of the mat
	for x in [-0.98, 0.98]:
		for i in 3:
			var n := Node3D.new()
			for layer in 2:
				var g: float = 0.045 if layer == 0 else 0.0
				var v := PackedVector3Array()
				var q := [Vector2(-0.24 - g, 0.12 + g * 1.6), Vector2(0, -0.12 - g * 1.4), Vector2(0.24 + g, 0.12 + g * 1.6), Vector2(0.24 + g, -0.04 - g * 0.6), Vector2(0, -0.28 - g * 1.4), Vector2(-0.24 - g, -0.04 - g * 0.6)]
				for k in [0, 1, 5, 5, 1, 4, 1, 2, 4, 4, 2, 3]: v.append(Vector3(q[k].x, 0.004 * layer, q[k].y))
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = v
				var am := ArrayMesh.new()
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				var m := MeshInstance3D.new()
				m.mesh = am
				var fm := flat(Sketch.INK if layer == 0 else Sketch.GOLD)
				fm.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.material_override = fm
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(m)
			add_child(n)
			arrows.append([n, x, i])
func sit_down(i: int, k: int) -> void:
	var s := 1 if i == 0 else -1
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
	hold.position = Vector3(0, 0.05, s * 1.3)
	add_child(hold)
	var c := Cat3D.from_state(State.cat()) if i == 0 else Cat3D.make(other, int(pal.get("grown", 2)), pal.get("wear", {"neck": Data.cats[other].neck} if Data.cats[other].neck else {}))
	add_child(c)
	c.scale = Vector3.ONE * 1.5
	c.position = Vector3(-0.66 * s, -0.62, s * SEAT)
	c.rotation.y = (PI if i == 0 else 0.0)
	c.play("sit", 0)
	P.append({"n": hold, "arm": parts[1], "cat": c, "s": s, "face": "focused_hunt", "act": "sit", "face_t": 0.0, "pop": 0.0, "flat": 0.0})

# --- the picture before the match
func how_picture() -> Control:
	if State.s.set.get("duel_known", false): return null
	return Sketch.make(Vector2(900, 1170), draw_how)
func more(col: VBoxContainer) -> void:
	var known: bool = State.s.set.get("duel_known", false)
	if known:
		var b: Button = UI.button("How to play", func():
			var c: VBoxContainer = Main.me.sheet("", Callable(), 960)
			c.add_child(Sketch.make(Vector2(900, 1170), draw_how))
			c.add_child(UI.button("Got it", func(): (Main.me.dialogs.get_child(-1).get_meta("cancel") as Callable).call(), UI.MINT, 54)), UI.SKY, 44)
		col.add_child(b)
	elif int(State.s.plays.get("duel", 0)) > 0 or two:
		var b: Button = UI.button("I know this, skip it next time", func(): pass, UI.LILAC, 38)
		b.pressed.connect(func():
			State.s.set.duel_known = not State.s.set.get("duel_known", false)
			State.touch()
			b.text = "Skipped next time" if State.s.set.duel_known else "I know this, skip it next time")
		col.add_child(b)
func draw_how(s: Control) -> void:
	var mine := Color(COAT[int(State.cat().kind) % 8])
	var them := Color(COAT[other % 8])
	var k: float = fposmod(s.clock, 2.4) / 2.4
	# attacker
	s.card(Rect2(4, 4, 892, 366), Color("ffd2c4"), 40, 9)
	s.inside = Rect2(4, 4, 892, 366)
	badge(s, Vector2(94, 86), 62, true, 1.0)
	s.words("Attacker", Vector2(318, 60), 62, Sketch.HIT, 0)
	s.words("your paw is up", Vector2(318, 118), 38, UI.INK, 0)
	var hop := clampf(sin(k * TAU * 2.0), 0, 1)
	s.arrow(Vector2(214, 330), Vector2(214, 196), Sketch.GOLD, 40, 7)
	s.paw(Vector2(126, 254 - hop * 30), Vector2(56, 420), mine, 50, 8)
	s.words("Tap", Vector2(350, 226), 60, UI.INK, 0)
	s.words("strike!", Vector2(350, 286), 48, Sketch.HIT, 0)
	s.draw_line(Vector2(480, 170), Vector2(480, 346), Color(UI.INK, 0.35), 6)
	for i in 3: s.draw_arc(Vector2(568, 262), 60.0 + i * 16.0, -2.5, -0.6, 16, Color(UI.INK, 0.25 + 0.6 * float(int(k * 4) > i)), 7, true)
	s.paw(Vector2(572, 256), Vector2(514, 420), mine, 50, 8)
	s.words("Hold, let go", Vector2(765, 226), 46, UI.INK, 0, UI.INK, 235)
	s.words("just a fake", Vector2(765, 286), 44, Sketch.HIT, 0, UI.INK, 235)
	# defender
	s.card(Rect2(4, 392, 892, 380), Color("cdeafb"), 40, 9)
	s.inside = Rect2(4, 392, 892, 380)
	badge(s, Vector2(94, 474), 62, false, 1.0)
	s.words("Defender", Vector2(318, 448), 62, Color("2f86bd"), 0)
	s.words("your paw is on the pad", Vector2(360, 506), 38, UI.INK, 0)
	var fl := k > 0.45
	s.paw(Vector2(730, 520 + (54 if k > 0.75 else 0)), Vector2(826, 340), them, 50, 8, Color("e0703a"))
	if fl and k < 0.78: s.shape(Sketch.star(Vector2(690, 500), 74 + 12 * sin(k * 60), 4, 0.24, -PI / 2 + 0.2), Color("fffbe0"), 7, false)
	s.disc(Vector2(700, 640), 62, Color("fff0cc"), 7)
	var away := smoothstep(0.55, 0.68, k) if k < 0.95 else 0.0
	s.paw(Vector2(690 - away * 74, 646 + away * 24), Vector2(560 - away * 40, 830), mine, 50, 8)
	s.words("Wait for the flash...", Vector2(290, 586), 46, UI.INK, 0, UI.INK, 480)
	s.words("then tap!", Vector2(290, 654), 66, Color("2f86bd"), 0)
	s.words("You pull your paw back", Vector2(290, 716), 38, UI.INK, 0, UI.INK, 480)
	# what happens
	var y := 794.0
	for i in 3:
		var r := Rect2(4 + i * 304, y, 284, 282)
		s.card(r, [Color("ffe9b0"), Color("d3f0e2"), Color("e8dafb")][i], 34, 8)
		var c := r.position + Vector2(142, 84)
		mark(s, ["hit", "dodge", "flinch"][i], c - Vector2(0, 14 if i == 0 else 4), 0.27 if i == 0 else 0.42, 0.0)
		if i == 1:
			s.bend(c + Vector2(0, 104), 34, PI * 1.08, PI * 1.78, Sketch.GOLD, 17, 6)
			s.bend(c + Vector2(0, 104), 34, PI * 0.08, PI * 0.78, Sketch.GOLD, 17, 6)
		else: s.words("+1", c + Vector2(0, 104), 74, Sketch.HIT, 0)
		s.words(["and strike again", "swap places", "for the attacker"][i], c + Vector2(0, 166), 34, UI.INK, 0, UI.INK, 256)
	for i in 7: s.pic("ic_paw", Rect2(216 + i * 68, 1094, 58, 58))

# --- fingers and keys
func half_of(p: Vector2) -> int: return 0 if not two or p.y > size().y / 2 else 1
func down(i: int, p: Vector2) -> void:
	var k := half_of(p)
	if fin[k] >= 0 and fin[k] != i and fingers.has(fin[k]): return      # one finger each; one lifted while paused no longer counts
	fin[k] = i
	H.press(k)
	told_lift = false
func up(i: int, _p: Vector2) -> void:
	for k in 2: if fin[k] == i:
		fin[k] = -1
		H.release(k)
func _unhandled_key_input(e: InputEvent) -> void:       # PC: Space for the near side, W for the far side
	if state != 1 or e.echo or paused: return
	for q in [[KEY_SPACE, 0], [KEY_W, 1]]:
		if e.keycode == q[0] and (q[1] == 0 or two):
			if e.pressed: H.press(q[1])
			else: H.release(q[1])

# --- the match
func fresh_match() -> void:
	H = Hands.new()
	owed.clear()
	marks_l.clear()
	fin = [-1, -1]
	if peer != "":
		var first := str(int(State.s.id)).naturalnocasecmp_to(peer) < 0
		H.atk = 0 if first == (game_n % 2 == 0) else 1
		H.slack = 0.8
	elif not two:
		H.ease = Mind.LEVELS[level].ease
		ai = Mind.new(1, Mind.LEVELS[level])
	me_ai = Mind.new(0, {"ease": 0, "mean": 0.45, "sd": 0.10, "jumpy": 0.24, "doze": 0.03, "wait": [0.5, 2.2], "fake": 0.35, "idle": 0.0})
func begin() -> void: H.ready()
func start() -> void:
	if peer == "": return super.start()
	if gone or me_ready: return
	me_ready = true
	tell("beat")
	if ready_box:
		var l: Array = ready_box.find_children("*", "Label", true, false)
		l[-1].text = "Waiting for %s..." % pal.get("name", "your friend")
	try_start()
func try_start() -> void:
	if not me_ready or you_ready != game_n or state == 1 or gone: return
	if ready_box: super.start()
	else:
		Main.me.close_sheet()
		fresh_match()
		state = 1
		begin()
	tell("beat")
func tick(dt: float) -> void:
	if state == 1 and not paused: H.stretch = clampf(rtt, 0.0, 0.25)
	super.tick(dt)
	if peer != "" and not gone: keep_in_touch(dt)
	if gone and not Main.me.busy and Main.me.scr == self: Main.me.go("friends")      # it ended while the screen was still changing
	flash += dt
	for m in marks_l: m.t += dt
	marks_l = marks_l.filter(func(m): return m.t < 1.15)
	for k in 2:
		P[k].pop = maxf(0, P[k].pop - dt * 3.0)
		show_paw(k, dt)
		react(k, dt)
	if two: far_marks()
	show_arrows(dt)
func play(dt: float) -> void:
	if peer != "": H.judge = H.atk == 1             # your own reaction is measured on your own phone
	if ai: ai.step(H, dt)
	H.step(dt)
	if peer != "" and H.atk == 0 and H.holding > 0.10 and not told_lift:
		told_lift = true
		tell("lift")
	while H.ev.size(): happened(H.ev.pop_front())
	if state == 1: score = H.pts[0]
var told_lift := false
func happened(e: Array) -> void:
	if ai: ai.hear(H, e)
	if auto: me_ai.hear(H, e)
	var k: int = e[1]                            # the attacker, except for a pull
	match e[0]:
		"ready":
			P[H.atk].pop = 1.0
			P[1 - H.atk].pop = 0.6
			if H.last in ["dodge", "slow"]: Sfx.play("pop", 1.1, -6)
		"wind":
			flash = 0.0
			Sfx.play("bell", 1.5, -2)
			Sfx.play("swipe", 0.8 if k else 1.1)
			if k == 1 or two: Sfx.buzz(30, 0.8)
			if peer != "" and k == 0:
				again_t = 0.1
				tell("strike")
		"feint":
			Sfx.play("swipe", 1.4, -7)
			if peer != "" and k == 0: tell("feint")
		"pull": Sfx.play("whoosh", 1.3, -5)
		_: ended_turn(e[0], k)
func ended_turn(kind: String, k: int) -> void:
	var o := 1 - k
	if peer != "" and k == 1:                    # we judged this one: tell them until they know
		owed.append({"mt": game_n, "n": H.turn - 1, "r": Hands.KINDS.find(kind)})
		again_t = 0.0
	if kind != "slow": marks_l.append({"k": kind, "t": 0.0, "who": k})
	match kind:
		"hit":
			feel(k, "smug_mischief", "happy", 1.1)
			feel(o, "shocked_comic", "sit", 1.0)
			P[o].flat = 1.0
			P[o].cat.squash = 0.8
			P[o].cat.meow("angry")
			Sfx.play("hit")
			Sfx.buzz(110, 1)
			shake = 0.9
			fx.burst(Vector3(0, 0.6, 0), ["ic_star"], 9, 2.8, 3, 0.24)
		"dodge":
			feel(k, "grumpy_glare", "sit", 1.1)
			feel(o, "smug_mischief", "happy", 1.2)
			Sfx.play("wood", 1.1, -3)
			Sfx.play("whoosh", 1.0, -4)
			shake = 0.35
			fx.burst(Vector3(0, 0.2, 0), ["puff"], 7, 1.8, 2, 0.16, 0.5)
		"flinch":
			feel(k, "smug_mischief", "happy", 1.2)
			feel(o, "shy_hiding", "crouch", 1.2)
			P[o].cat.meow("sad")
			Sfx.play("duck")
		"slow":
			feel(k, "sleepy_drowsy", "yawn", 1.2)
			feel(o, "smug_mischief", "sit", 1.0)
			Sfx.play("no", 1.0, -6)
	if kind in ["hit", "flinch"]:
		P[k].pop = 1.0
		Sfx.play("coin", 1.0 + H.pts[k] * 0.05, -4)
	if H.ph == Hands.OVER: finish(k)
func feel(k: int, mood: String, act: String, secs: float) -> void: P[k].merge({"face": mood, "act": act, "face_t": secs}, true)
## Shared phone: the far cat's comic marks turn to face the far player, on the table side of its head like the near cat's.
func far_marks() -> void:
	var c: Cat3D = P[1].cat
	for i in c.emotes.keys():
		var q: MeshInstance3D = c.emotes[i]
		c.emotes.erase(i)
		if is_instance_valid(far_mark): far_mark.queue_free()
		far_mark = q
		var a: Array = q.mesh.surface_get_arrays(0)
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([uv[2], uv[3], uv[0], uv[1]])
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		q.mesh = m
	if not is_instance_valid(far_mark): return
	var b := cam.global_basis
	far_mark.global_position = c.head_pos() + (b.z - b.x * 1.42 - b.y * 1.02) * c.scale.x * float(c.S.head) * c.skel.scale.x
	(far_mark.material_override as ShaderMaterial).set_shader_parameter("clock", time)
var far_mark: MeshInstance3D
func react(k: int, dt: float) -> void:
	var q: Dictionary = P[k]
	var c: Cat3D = q.cat
	if state == 2 and H.ph == Hands.OVER: return
	q.face_t -= dt
	if q.face_t > 0:
		c.mood = q.face
		c.play(q.act, 0.12)
		return
	var bored: bool = k == 1 and ai != null and ai.bored and H.atk == 1 and H.t > 2.0
	c.mood = "sleepy_drowsy" if bored else "teary_pout" if H.pts[1 - k] == 6 and H.pts[k] < 4 else "focused_hunt"
	c.play("sit", 0.15)
	if P[1 - k].n: c.look_at_point = Vector3.INF if bored else (P[1 - k].n as Node3D).global_position

# --- paws
## Where a paw is now. The attacker's hovers behind the line; the defender's rests on the pad in the middle.
func show_paw(k: int, dt: float) -> void:
	var q: Dictionary = P[k]
	var s: float = q.s
	var z := 0.13
	var y := 0.03
	var tilt := 0.0
	var fast := 14.0
	var wob := 0.0
	var a := H.atk == k
	var W := H.window() + (H.stretch if not H.judge else 0.0)
	match H.ph:
		Hands.READY:
			if a:
				z = 1.28
				y = 0.16 + 0.03 * sin(time * 3.0)
				if H.feint < 0.42:                                # up and forward with a jerk, and back again
					z = 1.05
					y = 0.80 if H.feint < 0.20 else 0.30
					tilt = 0.45 if H.feint < 0.20 else 0.0
					fast = 26.0
				elif H.holding > 0.10:
					y = 0.52
					tilt = 0.32
					wob = 0.02
					fast = 20.0
		Hands.WIND:
			if a:
				var land := H.t > W - 0.10
				z = 0.02 if land else 1.42
				y = 0.30 if land else 1.12
				tilt = -0.12 if land else 0.62
				fast = 34.0 if land else 26.0
				wob = 0.0 if land else 0.015
			elif H.pulled >= 0:
				z = 1.42
				y = 0.22
				fast = 26.0
		_:
			var hot := H.t < (0.42 if H.last != "hit" else 0.30)
			if k == H.was:
				z = 0.02 if hot and H.last in ["hit", "dodge"] else 1.28 if a else 0.13
				y = (0.42 if H.last == "hit" else 0.06) if hot and H.last in ["hit", "dodge"] else 0.16 if a else 0.03
				if H.t > 0.30 and H.last == "hit": y = 0.5 - 0.3 * minf(H.t, 1.0)
				fast = 40.0 if hot else 12.0
			else:
				var off := H.last in ["dodge", "flinch"] and H.t < 0.75
				z = 1.45 if off else 1.28 if a else 0.13
				y = 0.22 if off else 0.16 if a else 0.03
				fast = 26.0 if off else 11.0
				if H.last == "hit" and H.t < 0.5: wob = 0.05 * (1.0 - H.t * 2.0)
	var n: Node3D = q.n
	n.position = n.position.lerp(Vector3(0.0, y, z * s), 1 - exp(-dt * fast))
	n.position += Vector3(randf_range(-1, 1), randf_range(0, 1), 0) * wob
	n.rotation.x = lerp_angle(n.rotation.x, tilt, 1 - exp(-dt * 24))
	q.flat = maxf(0, q.flat - dt * 2.6)
	n.scale = Vector3(1.0 + 0.22 * q.flat, 1.0 - 0.45 * q.flat, 1.0 + 0.10 * q.flat)
	# from the wristband to the shoulder, sloping under the chin
	var a_ := n.to_global(Vector3(0, 0.27, 0.54))
	var b := Vector3(-0.42 * s, -0.02, s * (SEAT - 0.10)) if q.cat.visible else Vector3(0.2, 0.2, SEAT + 1.4)
	var d := b - a_
	var x := Vector3.UP.cross(d.normalized()).normalized()
	var u := d.normalized().cross(x)
	q.arm.global_transform = Transform3D(Basis(x * 1.05, u * 1.05, d), a_ - u * 0.2835)
func show_arrows(_dt: float) -> void:
	var on := state == 1 and H.ph in [Hands.READY, Hands.AFTER]
	for q in arrows:
		var n: Node3D = q[0]
		n.visible = on
		if not on: continue
		var g := -1.0 if H.atk == 0 else 1.0             # which way the attack goes
		var u := fposmod(time * 1.1 + q[2] / 3.0, 1.0)
		n.position = Vector3(q[1], 0.045, g * lerpf(-1.05, 1.05, u))
		n.rotation.y = 0.0 if g < 0 else PI
		n.scale = Vector3.ONE * maxf(0.02, sin(u * PI) * 1.15)

# --- what is drawn over the picture
func badge(s: Control, c: Vector2, r: float, attack: bool, glow: float) -> void:
	var col := Sketch.HIT if attack else Sketch.SAFE
	if glow > 0:
		for i in 3: s.draw_circle(c, r * (1.20 + 0.13 * i + 0.06 * sin(s.clock * 4.0)), Color(col.lightened(0.35), 0.30 * glow), true, -1.0, true)
	s.disc(c, r, col, r * 0.12)
	var id := "ic_attack" if attack else "ic_defend"
	if UI.icon(id): s.pic(id, Rect2(c - Vector2.ONE * r * 0.80, Vector2.ONE * r * 1.6))
	elif attack: s.pic("ic_paw", Rect2(c - Vector2.ONE * r * 0.62, Vector2.ONE * r * 1.24))
	else:
		var p := PackedVector2Array()
		for v in [[-0.52, -0.46], [0, -0.60], [0.52, -0.46], [0.48, 0.10], [0.26, 0.44], [0, 0.64], [-0.26, 0.44], [-0.48, 0.10]]: p.append(c + Vector2(v[0], v[1]) * r)
		s.shape(p, Sketch.CREAM, r * 0.10)
## Badge, role, seven paws to fill, and what to do. The attacker's ring runs out in six seconds.
func draw_plate(s: Control, k: int) -> void:
	var a := H.atk == k
	var col := Sketch.HIT if a else Sketch.SAFE
	var pop: float = P[k].pop
	var o := Vector2(0, 66)
	if state == 1 and (k == 0 or two) and H.ph != Hands.OVER: s.words("Tap: strike    Hold: fake" if a else "Tap when it flashes!", Vector2(320, 30), 46, Color.WHITE, 16)
	s.card(Rect2(o + Vector2(64, 18), Vector2(570, 148)), Color("fff6e6").lerp(col, 0.22 + 0.35 * pop), 44, 9)
	var c := o + Vector2(92, 92)
	var r := 74.0 * (1.0 + 0.16 * pop)
	badge(s, c, r, a, 1.0 if state == 1 else 0.4)
	if a and state == 1 and H.ph == Hands.READY:
		var left := clampf(H.clock / Hands.SHOT, 0, 1)
		s.draw_arc(c, r + 13, -PI / 2, -PI / 2 + TAU * left, 48, Sketch.INK, 17, true)
		s.draw_arc(c, r + 13, -PI / 2, -PI / 2 + TAU * left, 48, Sketch.GOLD if left > 0.34 else Color.WHITE, 9, true)
	s.words("Attack" if a else "Defend", o + Vector2(330, 58), 60, col.darkened(0.30), 0)
	if peer != "" and k == 1 and pal.has("name"): s.words(str(pal.name), o + Vector2(330, 196) if not two else Vector2.ZERO, 40, Color.WHITE, 14)
	s.words(str(H.pts[k]), o + Vector2(580, 92), 104, Color.WHITE, 26)
	for i in 7:
		var p := o + Vector2(210 + i * 45, 122)
		if i < H.pts[k]: s.disc(p, 19 * (1.0 + (0.5 * pop if i == H.pts[k] - 1 else 0.0)), Sketch.GOLD, 6)
		else: s.draw_circle(p, 13, Color(Sketch.INK, 0.22), true, -1.0, true)
func draw_marks(s: Control) -> void:
	if flash < 0.30 and H.ph == Hands.WIND:
		var p := cam.unproject_position((P[H.atk].n as Node3D).global_position + Vector3(0, 0.5, 0))
		var k := flash / 0.30
		var z := s.size
		var e := Color(1.0, 0.96, 0.75, 0.55 * (1.0 - k))
		var n := Color(e, 0.0)
		for q in [[Vector2(0, 0), Vector2(z.x, 0), Vector2(z.x, 230), Vector2(0, 230)], [Vector2(0, z.y), Vector2(z.x, z.y), Vector2(z.x, z.y - 230), Vector2(0, z.y - 230)], [Vector2(0, 0), Vector2(0, z.y), Vector2(150, z.y), Vector2(150, 0)], [Vector2(z.x, 0), Vector2(z.x, z.y), Vector2(z.x - 150, z.y), Vector2(z.x - 150, 0)]]:
			s.draw_polygon(PackedVector2Array(q), PackedColorArray([e, e, n, n]))
		var r := 260.0 * (1.0 - pow(1.0 - minf(1, k * 3.0), 3)) * (1.0 - smoothstep(0.55, 1.0, k) * 0.9)
		s.shape(Sketch.star(p, r, 4, 0.22, -PI / 2 + 0.25 + k * 0.4), Color("ffe27a"), 11, false)
		s.draw_colored_polygon(Sketch.star(p, r * 0.66, 4, 0.24, -PI / 2 + 0.25 + k * 0.4), Color.WHITE)
	for m in marks_l:
		var t: float = m.t
		var sc := 1.0 + 0.45 * exp(-t * 14.0) * cos(t * 30.0) if t > 0.04 else 0.55
		sc *= 1.0 - smoothstep(0.92, 1.15, t)
		if sc < 0.03: continue
		var at := cam.unproject_position(Vector3(0, 0.3, 0)) + Vector2(170, 90 - 30.0 * t) * (-1.0 if two and m.who == 1 else 1.0)      # beside the paws, so the hit is seen
		at.x = minf(at.x, s.size.x - 270)
		mark(s, m.k, at, sc * 0.78, PI if two and m.who == 1 else 0.0)
## POW!, Miss! and Flinch!, as a comic would letter them.
func mark(s: Control, kind: String, at: Vector2, k: float, turn: float) -> void:
	s.draw_set_transform(at, turn - 0.10 if kind != "dodge" else turn + 0.05, Vector2.ONE * k)
	match kind:
		"hit":
			s.shape(Sketch.spikes(Vector2(10, 12), Vector2(330, 235), 13, 0.70, 5), Sketch.HIT, 13, false)
			s.shape(Sketch.spikes(Vector2.ZERO, Vector2(270, 188), 12, 0.72, 3), Sketch.GOLD, 11, false)
			s.words("POW!", Vector2(0, 0), 172, Color.WHITE, 40, Sketch.INK)
		"dodge":
			for i in 3:
				var y := -66.0 + i * 66.0
				s.draw_line(Vector2(-330 + i * 26, y), Vector2(-214 + i * 14, y), Sketch.INK, 26, true)
				s.draw_line(Vector2(-326 + i * 26, y), Vector2(-218 + i * 14, y), Color("bfeaff"), 13, true)
			var p := PackedVector2Array()
			for i in 40:
				var a := i * TAU / 40.0
				p.append(Vector2(cos(a) * 235, sin(a) * 120) * (1.0 + 0.09 * absf(sin(a * 5.0))))
			s.shape(p, Color("dff4ff"), 11, false)
			s.words("Blocked!", Vector2(0, 0), 108, Sketch.SAFE, 36, Sketch.INK)
		"flinch":
			var p := PackedVector2Array()
			for i in 44:
				var a := i * TAU / 44.0
				p.append(Vector2(cos(a) * 292, sin(a) * 138) * (1.0 if i % 2 else 1.10))
			s.shape(p, Color("c9a7f2"), 11, false)
			s.words("Flinch!", Vector2(0, 0), 140, Color.WHITE, 36, Sketch.INK)
	s.draw_set_transform(Vector2.ZERO)

# --- the end
func finish(k: int) -> void:
	P[k].cat.meow("happy")
	P[k].cat.play("happy")
	P[k].cat.mood = "ecstatic"
	P[1 - k].cat.play("sit")
	P[1 - k].cat.mood = "teary_pout"
	fx.burst(Vector3(0, 1, P[k].s * 1.1), ["ic_star", "ic_love"], 26, 3, 2, 0.3)
	score = maxi(0, H.pts[0] * 2 - H.pts[1]) + (6 if k == 0 else 0)
	if not two and peer == "":
		over("You win!" if k == 0 else "So close!")
		return
	state = 2
	me_ready = false
	if paused:                                   # the friend's verdict ended the match behind the pause card
		paused = false
		Main.me.close_sheet()
	if two: State.note("game", {"name": gid, "score": 0})
	else: played(score)
	State.care(3, 16)
	State.touch()
	Sfx.play("win" if two or k == 0 else "lose")
	var n := game_n
	await get_tree().create_timer(1.3).timeout
	if gone or game_n != n or state != 2: return
	var c := Main.me.sheet(("Near side wins!" if k == 0 else "Far side wins!") if two else "You win!" if k == 0 else "%s wins!" % pal.get("name", "Your friend"), quit)
	c.add_child(UI.label("%d : %d" % [H.pts[0], H.pts[1]], 110))
	c.add_child(UI.row([UI.button("Leave", quit, UI.LILAC, 50), UI.button("Rematch!", again, UI.MINT, 56)], 24))
## Waiting for the friend's rematch there is nothing to pause, but there must be a way out.
func pause() -> void:
	if state == 2 and me_ready and not gone:
		if Main.me.dialogs.get_child_count(): return
		var c := Main.me.sheet("Waiting for %s..." % pal.get("name", "your friend"))
		c.add_child(UI.button("Leave", quit, UI.PINK, 50))
		return
	super.pause()
func again() -> void:
	Main.me.close_sheet()
	if peer == "":
		Main.me.go("game:duel", arg)
		return
	if me_ready or gone: return
	game_n += 1
	me_ready = true
	tell("beat")
	if you_ready != game_n: Main.me.toast("Waiting for %s..." % pal.get("name", "your friend"))
	try_start()

# --- two phones. The attacker's phone says when it strikes; the defender's phone times its own player from the moment it shows the flash,
# and its verdict counts for both. Messages can be lost: strikes and verdicts are repeated until the other side has moved on.
func tell(what: String, more_ := {}) -> void:
	if peer == "" or gone: return
	var d := {"m": MSG[what], "mt": game_n, "n": H.turn, "up": int(me_ready or state == 1)}
	d.merge(more_, true)
	Net.send_duel(peer, d)
func keep_in_touch(dt: float) -> void:
	silent += dt
	beat -= dt
	again_t -= dt
	if beat <= 0:
		beat = 1.0 if state == 1 else 0.4
		tell("beat")
		tell("ping", {"t": Time.get_ticks_msec() % 1000000})
	if again_t <= 0:
		again_t = 0.1
		if state == 1 and H.ph == Hands.WIND and H.atk == 0: tell("strike")
		for r in owed: tell("result", {"mt": r.mt, "at": r.n, "r": r.r})
	if silent > 8.0: friend_left()
## Net has already checked who sent it and that every number is in range.
func heard(id: String, d: Dictionary) -> void:
	if id != peer or gone: return
	silent = 0.0
	if d.m == MSG.quit: return friend_left()
	if d.m == MSG.ping: return tell("pong", {"t": d.t})
	if d.m == MSG.pong:
		rtt = lerpf(rtt, clampf(fposmod(Time.get_ticks_msec() % 1000000 - d.t, 1000000.0) / 1000.0, 0.0, 0.4), 0.3)
		return
	if d.m == MSG.result:
		if d.mt == game_n and d.at == H.turn and H.atk == 0 and state == 1:
			H.resolve(Hands.KINDS[d.r])
			while H.ev.size(): happened(H.ev.pop_front())
		if d.mt < game_n or d.at < H.turn: tell("beat")                 # "got it"
		return
	# every other message carries how far they are
	owed = owed.filter(func(r): return not (d.mt > r.mt or (d.mt == r.mt and d.n > r.n)))
	if d.up and d.mt > you_ready:
		you_ready = d.mt
		if d.mt > 0 and not me_ready and state == 2: Main.me.toast("%s wants a rematch!" % pal.get("name", "Your friend"), "ic_paw")
	try_start()
	if state != 1 or d.mt != game_n or d.n != H.turn or H.atk != 1: return
	if d.m in [MSG.strike, MSG.lift, MSG.feint] and H.ph == Hands.AFTER: H.ready()        # their clock runs a moment ahead of ours
	match d.m:
		MSG.strike: H.strike()
		MSG.lift: H.press(1)
		MSG.feint: H.fake()
func friend_left() -> void:
	if gone or peer == "": return
	gone = true
	state = 2
	Main.me.close_sheet()
	Main.me.toast("%s left the duel" % pal.get("name", "Your friend"))
	Main.me.go("friends")
func quit() -> void:
	if peer != "" and not gone:
		for i in 3: tell("quit")
		gone = true
		Main.me.close_sheet()
		Main.me.go("friends")
	elif arg is Dictionary and (arg.has("two") or arg.has("solo")):
		Main.me.close_sheet()
		Main.me.go(arg.get("two", arg.get("solo")))
	else: super.quit()
func leave() -> void: if peer != "": Net.stop()
func bot(dt: float) -> void: me_ai.step(H, dt)
