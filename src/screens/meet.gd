extends Screen
## The park. arg = a postcard: that cat visits. No arg: live meet-up with phones on the same Wi-Fi.
var me: Pet
var guests := {}
var tip: Label
var card: Dictionary
var met := {}
var t_meet := 0.0
const EMO := ["ic_love", "ic_star", "ic_treat", "ic_note"]
func setup() -> void:
	card = arg if arg is Dictionary else {}
	aim(Vector3(0, 2.7, 9.2), Vector3(0, 1.0, 0), 42)
	var sk := sky_quad(22, 15, -8, 5.4)
	(sk.material_override as ShaderMaterial).set_shader_parameter("horizon", 0.36)
	var g := Data.solid("box", "lime", Vector3(24, 0.2, 16))
	g.position.y = -0.1
	add_child(g)
	for i in 8:
		var t := Data.prop(["tree1", "tree2", "bush", "fence"][i % 4], 1.7)
		t.position = Vector3(-4.2 + i * 1.2, 0, -3.0 + (i % 3) * 0.4)
		add_child(t)
	var b := Data.prop("bench", 1.6)
	b.position = Vector3(1.5, 0, -1.6)
	add_child(b)
	me = Pet.make(State.cat(), null, fx)
	me.auto = false
	add_child(me)
	me.position = Vector3(-0.8, 0, 1.2)
	me.turn_to = 0.4
	header("The park")
	show_coins = false
	tip = UI.wrap(UI.label("", 44, Color.WHITE, 14))
	tip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tip.offset_top = 190 + UI.safe().y
	tip.offset_left = 40
	tip.offset_right = -40
	ui.add_child(tip)
	var r := []
	for i in 4: r.append(UI.pic(EMO[i], func(): send(i), UI.PAPER, 170))
	if card.is_empty():
		var row2 := UI.row([UI.button("Join by code", ask_code, UI.LILAC, 40)])
		bottom(UI.column([UI.row(r), row2], 16), 40)
		if Net.start():
			Net.peer_joined.connect(func(id): add_guest(id, Net.peers[id].card))
			Net.peer_left.connect(gone)
			Net.emote.connect(func(id, k): if guests.has(id): emote(guests[id], k))
			tip.text = "Looking for friends on this Wi-Fi...\nYour code: %s" % (Net.code if Net.code != "" else "no Wi-Fi")
		else: tip.text = "Couldn't open the meet-up. Try again in a moment"
	else:
		bottom(UI.row(r), 40)
		add_guest(card.from, card)
	Sfx.music("theme")
	State.set_tint(State.tint().lerp(Color.WHITE, 0.4))
func leave() -> void: Net.stop()
func back() -> void: Main.me.go("friends")
func ask_code() -> void:
	var col := Main.me.sheet("Join by code")
	col.add_child(UI.wrap(UI.label("Type the code on your friend's screen. Both phones must be on the same Wi-Fi.", 38), 800))
	var e := LineEdit.new()
	e.placeholder_text = "1-23"
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(e)
	col.add_child(UI.button("Join", func():
		if Net.join(e.text): Main.me.close_sheet()
		else:
			Sfx.play("no")
			e.text = "", UI.MINT))
func add_guest(id: String, c: Dictionary) -> void:
	if guests.has(id): return
	var p := Pet.make(c, null, fx)
	p.visitor = true
	p.auto = not card.is_empty()
	add_child(p)
	guests[id] = p
	p.position = Vector3(3.6, 0, 0.6)
	p.walk_to(Vector3(0.75 + (guests.size() - 1) * 0.5, 0, 1.2 - (guests.size() - 1) * 0.6), func():
		p.turn_to = -0.5
		hello(id, c))
	var l := fx.word(p.top(), c.name, UI.GOLD, 90, 4.0, 0.0)
	fx.list.pop_back()
	l.reparent(p)
	l.position = Vector3(0, 1.75, 0)
	tip.text = ""
func hello(id: String, c: Dictionary) -> void:
	if met.has(id): return
	met[id] = true
	var p: Pet = guests[id]
	p.talk("hi")
	await get_tree().create_timer(0.7).timeout
	me.talk("hi", 1.1)
	fx.burst(Vector3(0, 1.4, 1.2), ["ic_love"], 9, 1.2, 0, 0.26, 1.3)
	var f: Dictionary = State.s.friends.get(id, {})
	var first_today: bool = f.is_empty() or int(f.last) / 86400 != State.today()
	State.befriend(c, 8 if first_today else 1)
	State.care(3, 15)
	State.care(4, 8)
	if first_today:
		await get_tree().create_timer(1.2).timeout
		var g: Array = load("res://src/screens/home.gd").roll_gift()
		Sfx.play("gift")
		Main.me.toast("%s brought you a gift: %s" % [c.name, g[0]], g[1], 3.4)
func gone(id: String) -> void:
	if not guests.has(id): return
	var p: Pet = guests[id]
	guests.erase(id)
	p.walk_to(Vector3(4.5, 0, 0.5), p.queue_free)
	if guests.is_empty(): tip.text = "Looking for friends on this Wi-Fi...\nYour code: %s" % Net.code
func send(k: int) -> void:
	emote(me, k)
	if Net.on: Net.send_emote(k)
	elif guests.size():
		await get_tree().create_timer(0.8).timeout
		for p in guests.values(): if is_instance_valid(p): emote(p, [k, 0, 1].pick_random())
func emote(p: Pet, k: int) -> void:
	if p != me and not met.has(guests.find_key(p)):          # still walking up: don't interrupt the hello
		p.say(EMO[k], 1.6)
		return
	p.stop()
	p.do(["happy", "bat", "pounce", "wave"][k], ["happy", "wide", "wide", "happy"][k], 2.5)
	p.talk(["happy", "chirp", "ask", "hi"][k])
	p.say(EMO[k], 1.6)
	Sfx.buzz(20)
func press(_i: int, p: Vector2) -> void:
	for g in guests.values():
		if p.distance_to(cam.unproject_position(g.a.head_pos())) < 130: return emote(g, 0)
	var q := on_plane(p)
	if q.z > -1.2 and q.z < 3.0: me.walk_to(Vector3(clampf(q.x, -1.7, 1.7), 0, clampf(q.z, -0.8, 2.2)))
func tick(dt: float) -> void:
	me.tick(dt)
	Net.pos = Vector2(me.position.x, me.position.z)
	for id in guests:
		var p: Pet = guests[id]
		p.tick(dt)
		if p.auto or not Net.peers.has(id): continue
		var q := Vector3(-Net.peers[id].x, 0, Net.peers[id].z)      # mirrored, so you face each other
		if met.has(id) and not p.moving and p.position.distance_to(q) > 0.35: p.walk_to(q)
