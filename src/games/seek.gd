extends Game
## Lost and Found: you stand in the middle of a round room. Turn the phone or drag to look, tap what's wanted.
var ring: Node3D
var things := []               # {n, id, a, y}
var wanted := {}
var yaw := 0.0
var pitch_ := 0.0
var spin := 0.0
var left := 60.0
var clock: Label
var card: Control
var from := Vector2.ZERO
var gone := 0.0
var c: Cat3D
var bt := 0.0
const R := 7.0
const ROW := [-2.35, -0.55, 1.25]
const N := 14
func build() -> void:
	gid = "seek"
	tune = "town"
	how = "Look around by tilting or dragging. Find the thing at the top and tap it!"
	how_icon = "ic_tilt"
	per_coin = 14
	show_lives = false
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	ring = Node3D.new()
	add_child(ring)
	for i in 24:                                    # walls, shelves
		var an := TAU * i / 24.0
		var q := Data.quad(2.35, 9, Data.surface("wall_lilac" if i % 2 else "wall_ging"))
		q.position = Vector3(sin(an), 0, -cos(an)) * 8.8 + Vector3(0, 1.0, 0)
		q.rotation.y = -an
		ring.add_child(q)
		for r in ROW:
			var s := Data.solid("box", "wood", Vector3(2.12, 0.12, 1.0))
			s.position = Vector3(sin(an), 0, -cos(an)) * (R + 0.35) + Vector3(0, r - 0.06, 0)
			s.rotation.y = -an
			ring.add_child(s)
	var f := Data.quad(24, 24, Data.surface("floor_wood"))
	f.rotation.x = -PI / 2
	f.position.y = -3.5
	ring.add_child(f)
	var pool_ := []
	for id in Data.items: if Data.items[id].cat in ["food", "toy", "plant", "decor", "head", "fish", "back", "neck"] or id.begins_with("plush"): pool_.append(id)
	for id in ["duck", "globe", "teapot", "boombox", "crown", "trophy", "lavalamp", "snowglobe", "toaster", "mug", "camera", "telly", "typewriter", "gift", "dino", "bust", "amphora", "printer", "mixer", "moonrock", "pumpkin", "strawberry", "headphones", "vase", "jack", "plush_bear", "plush_bun", "plush_frog", "plush_alien", "plush_bat", "pl_cactus", "pl_tulip", "pl_sunflower", "food_cake", "food_sushi", "toy_yarn", "toy_ufo", "toy_mouse", "fish_koi", "santa", "tophat", "witch", "astro", "chef"]: if Data.has_mesh(id) and not id in pool_: pool_.append(id)
	pool_ = pool_.filter(func(i): return Data.has_mesh(i) and UI.icon(i) != null)
	pool_.shuffle()
	for r in 3: for i in N:
		var id: String = pool_[(r * N + i) % pool_.size()]
		var a := TAU * (i + r * 0.33) / N
		var n := fit(id, 1.15)
		var hh := Data.bounds(id)
		n.position = Vector3(sin(a), 0, -cos(a)) * R + Vector3(0, ROW[r] + hh.size.y * 0.575 / maxf(hh.size.x, maxf(hh.size.y, hh.size.z)), 0)
		n.rotation.y = -a
		ring.add_child(n)
		things.append({"n": n, "id": id, "a": a})
	c = my_cat(0.6)
	c.position = Vector3(0, -2.25, -4.6)
	clock = clock_label()
	pick()
func pick() -> void:
	var o: Dictionary = things.pick_random()
	while o == wanted or absf(angle_difference(o.a, yaw)) < 0.7: o = things.pick_random()
	wanted = o
	gone = 0
	if card: card.queue_free()
	var p := UI.panel(UI.row([UI.image(o.id, 150), UI.label("Find me!", 48)]))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card = CenterContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	card.offset_top = 225 + UI.safe().y
	card.add_child(p)
	ui.add_child(card)
	UI.pop(p)
func down(_i: int, p: Vector2) -> void:
	from = p
	spin = 0
func move(_i: int, _p: Vector2, r: Vector2) -> void:
	yaw -= r.x * 0.0021
	pitch_ = clampf(pitch_ + r.y * 0.0014, -0.28, 0.24)
	spin = -r.x * 0.0021 / maxf(get_process_delta_time(), 0.008)
func up(_i: int, p: Vector2) -> void:
	if p.distance_to(from) > 26: return
	spin = 0
	var best: Variant = null
	var bd := 110.0
	for q in things:
		if absf(angle_difference(q.a, yaw)) > 1.2: continue
		var d := cam.unproject_position(q.n.global_position).distance_to(p)
		if d < bd:
			bd = d
			best = q
	if best != null: tap(best)
func tap(q: Dictionary) -> void:
	var pp: Vector3 = q.n.global_position * 0.9
	if q == wanted:
		hit_combo()
		var n := 10 + maxi(0, int(10 - gone * 1.5)) + mini(combo, 10)
		add(n, pp)
		left = minf(left + 2, 75)
		Sfx.play("coin", 1 + minf(combo, 12) * 0.04)
		Sfx.buzz(45)
		fx.burst(pp, ["ic_star", "ic_love"], 9, 2, 2, 0.28)
		c.meow("chirp")
		c.mood = "happy"
		var tw := create_tween()
		tw.tween_property(q.n, "scale", Vector3.ONE * 1.35, 0.1)
		tw.tween_property(q.n, "scale", Vector3.ONE, 0.2)
		pick()
	else:
		no_combo()
		left -= 2
		c.mood = "sad"
		Sfx.play("no")
		fx.word(pp, "-2 seconds", UI.ROSE, 80)
func play(dt: float) -> void:
	left -= dt
	gone += dt
	clock.text = str(int(ceil(left)))
	if left <= 0: over("Time's up!"); return
	if fingers.is_empty():
		var t := Phone.tilt.x
		yaw += (spin + (signf(t) * maxf(0, absf(t) - 0.12) * 2.4)) * dt
		pitch_ = clampf(pitch_ - (signf(Phone.tilt.y) * maxf(0, absf(Phone.tilt.y) - 0.2)) * dt * 0.7, -0.28, 0.24)
		spin *= exp(-dt * 3)
func idle(_dt: float) -> void:
	cam.fov = 68
	cam_base = Transform3D(Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, pitch_ - 0.02), Vector3(0, -0.2, 0))
	c.position = Vector3(sin(yaw), 0, -cos(yaw)) * 4.4 + Vector3(0, -2.55, 0)
	c.rotation.y = -yaw
func bot(dt: float) -> void:
	bt -= dt
	var d := angle_difference(yaw, wanted.a)
	yaw += clampf(d, -2.2 * dt, 2.2 * dt)
	if absf(d) < 0.1 and bt <= 0:
		bt = 0.4
		tap(wanted)
