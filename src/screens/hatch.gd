extends Screen
## Questions from the stars, a falling comet, and the cat inside it. arg "again": wave goodbye first. arg "more": another cat joins.
const QZ := [["It's raining! What now?", ["Snack time", "Warm nap", "Jump in puddles"], [0, 1, 2]], ["You find a box.", ["Peek inside", "Hide in it", "Knock it over"], [3, 3, 4]], ["Pick a midnight wish.", ["A big feast", "More pillows", "A tiny haunting"], [0, 1, 4]], ["A friend is sad.", ["Hug them", "Tell a joke", "Share your fish"], [3, 2, 0]], ["Best sound?", ["Purring", "Crinkly bags", "Spooky wind"], [1, 2, 4]], ["Choose a hat!", ["Chef hat", "Top hat", "Witch hat"], [0, 2, 4]], ["Sunday plans?", ["See everyone", "Do nothing", "Read a mystery"], [0, 1, 3]], ["What's in your bag?", ["Fish crackers", "A soft blanket", "A bouncy ball"], [0, 1, 2]]]
var step := 0
var t := 0.0
var q := 0
var pts := [0, 0, 0, 0, 0]
var order := range(8)
var kind := 0
var box: Control
var comet: Node3D
var rock: Node3D
var ribbons := []                # [node, colours, phase]
var path := []                   # where the comet has been, newest first
var cracks := 0
var bursts := []                 # [node, material, seconds, seconds in all]
var clouds := []
var grass := []
var lamps := []
var c: Cat3D
var rays: Node3D
var stars_row: HBoxContainer
var hint: Label
var force := -1
var sky: ShaderMaterial
var nudge := 0.0
const LAND := Vector3(0, 0.74, 0.1)
const FROM := Vector3(2.6, 7.4, -9.0)
const VIEW := [Vector3(0, 1.75, 8.4), Vector3(0, 1.75, 0)]

func setup() -> void:
	show_coins = false
	State.light_mood(State.MOODS.sunset)
	lookout()
	order.shuffle()
	hint = UI.label("", 54, Color.WHITE, 16)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -260
	hint.offset_bottom = -160
	ui.add_child(hint)
	Sfx.music("theme")
	if arg is String and arg == "again" and State.has_cat(): goodbye()
	else: intro()

## The rooftop lookout at twilight.
func lookout() -> void:
	aim(VIEW[0], VIEW[1], 40)
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/twilight.gdshader")
	sky.set_shader_parameter("aspect", 1.0)
	var sk := Data.quad(13.6, 13.6, sky, false)
	sk.position = Vector3(0, 1.95, -9)
	add_child(sk)
	for i in 5:
		var cl := Data.prop("lo_cloud%d" % (1 + i % 2), [1.0, 0.8, 1.15, 0.7, 0.85][i])
		cl.position = Vector3([-2.9, 2.7, 0.3, -1.2, 3.6][i], [3.15, 3.7, 2.75, 4.7, 5.3][i], -7.4 + i * 0.25)
		add_child(cl)
		clouds.append(cl)
	var d := Data.prop("lo_deck")
	add_child(d)
	for i in 3:
		var r := Data.prop("lo_rail")
		r.position = Vector3((i - 1) * 2.0, 0, -1.75)
		add_child(r)
	for x in [-1, 1]:
		var r := Data.prop("lo_rail")
		r.position = Vector3(x * 3.0, 0, -0.72)
		r.rotation.y = PI / 2
		add_child(r)
		var po := Data.solid("box", "dkwood", Vector3(0.14, 4.0, 0.14))
		po.position = Vector3(x * 2.05, 2.0, -1.72)
		add_child(po)
	# a string of lanterns between the posts
	var pts_ := []
	for i in 13:
		var u := i / 12.0 * 2 - 1
		pts_.append(Vector3(u * 2.05, 3.42 + u * u * 0.5, -1.72))
	for i in 12:
		var a: Vector3 = pts_[i]
		var b: Vector3 = pts_[i + 1]
		var w := Data.solid("cyl", "ink", Vector3(0.022, a.distance_to(b) + 0.01, 0.022))
		w.position = (a + b) / 2
		w.rotation.z = (b - a).angle_to(Vector3.UP) * -signf(1.0)
		add_child(w)
	for i in [1, 4, 8, 11]:
		var l := Data.prop("lo_lantern", 0.92)
		l.position = pts_[i]
		add_child(l)
		lamps.append(l)
	var hill := Data.prop_tinted("pk_ground", 1.7)
	(hill.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.50, 0.56, 0.78))
	hill.position = Vector3(0, -0.66, 5.2)
	hill.rotation = Vector3(0.16, PI, 0)
	add_child(hill)
	for i in 9:                          # grass on the hill in front of the deck, and round its sides
		var g := Data.prop("lo_grass", randf_range(0.95, 1.4))
		g.position = [Vector3(-1.35, -0.52, 3.1), Vector3(-0.8, -0.62, 3.5), Vector3(-0.1, -0.58, 3.3), Vector3(0.65, -0.62, 3.5), Vector3(1.3, -0.52, 3.1), Vector3(-1.9, -0.4, 2.3), Vector3(1.95, -0.4, 2.3), Vector3(-1.15, -0.44, 2.4), Vector3(1.05, -0.44, 2.4)][i]
		add_child(g)
		grass.append(g)

func goodbye() -> void:
	step = 0
	c = Cat3D.from_state(State.cat())
	c.mood = "sad"
	add_child(c)
	var l := title("Bye-bye, %s!" % State.cat().name)
	c.meow("sad")
	await wait(2.2)
	c.mood = "happy"
	c.play("wave")
	await wait(2.4)
	c.play("walk")
	c.rotation.y = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(c, "rotation:y", PI * 0.86, 0.5)
	tw.tween_property(c, "position", Vector3(1.6, 2.6, -6.4), 4.2).set_delay(0.4)
	tw.tween_property(c, "scale", Vector3.ONE * 0.3, 4.2).set_delay(0.4)
	for i in 9:
		fx.burst(c.global_position, ["ic_star"], 2, 0.6, 0.4, 0.18)
		await wait(0.46)
	if Main.me.busy: return                            # you went back home with it at the last moment
	c.queue_free()
	c = null
	l.queue_free()
	State.s.cats.remove_at(int(State.s.active))
	State.s.active = 0
	State.save_now()
	intro()

func title(s: String, y := 0.10, sz := 92) -> Label:
	var l := UI.wrap(UI.label(s, sz, UI.GOLD, 26))
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.anchor_top = y
	l.anchor_bottom = y
	l.offset_left = 40
	l.offset_right = -40
	l.offset_bottom = 200
	ui.add_child(l)
	return l
func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func intro() -> void:
	step = 1
	t = 0
	var l := title("The stars have a few questions...", 0.34)
	l.modulate.a = 0
	create_tween().tween_property(l, "modulate:a", 1.0, 0.6)
	await wait(2.4)
	l.queue_free()
	ask()

func ask() -> void:
	step = 2
	if box: box.queue_free()
	var Q: Array = QZ[order[q]]
	stars_row = UI.row([], 18)
	for i in 4:
		var im := UI.image("ic_star", 74)
		im.modulate = Color.WHITE if i <= q else Color(1, 1, 1, 0.28)
		stars_row.add_child(im)
	var col := UI.column([stars_row, UI.panel(UI.wrap(UI.label(Q[0], 66), 780))], 44)
	for i in 3:
		var b := UI.button(Q[1][i], answer.bind(Q[2][i]), [UI.PINK, UI.LILAC, UI.MINT][i], 60)
		b.custom_minimum_size = Vector2(840, 170)
		col.add_child(b)
	box = UI.full(CenterContainer.new())
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)
	ui.add_child(box)
	box.modulate.a = 0
	create_tween().tween_property(box, "modulate:a", 1.0, 0.25)

func answer(k: int) -> void:
	if step != 2: return
	pts[k] += 2
	q += 1
	if q < 4: return ask()
	var b := 0
	for i in range(1, 5):
		if pts[i] > pts[b] or (pts[i] == pts[b] and randi() % 2): b = i
	kind = force if force >= 0 else State.hatch_kind(b)
	box.queue_free()
	box = null
	fall()

func fall() -> void:
	step = 3
	t = 0
	Sfx.music("")
	Sfx.play("whoosh")
	comet = Node3D.new()
	rock = Data.prop_tinted("cm_comet", 1.0)
	(rock.material_override as ShaderMaterial).set_shader_parameter("tint", Color(1.22, 1.22, 1.30))
	comet.add_child(rock)
	add_child(comet)
	comet.position = FROM
	path = [FROM]
	for i in 3:
		var n := MeshInstance3D.new()
		n.mesh = ArrayMesh.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ribbon.gdshader")
		if i == 1:
			m.set_shader_parameter("col_a", Color("aef1ff"))
			m.set_shader_parameter("col_b", Color("6fb4f0"))
		if i == 2:
			m.set_shader_parameter("col_a", Color("ffc2df"))
			m.set_shader_parameter("col_b", Color("d98bea"))
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		ribbons.append(n)
## Three ribbons follow the comet's path, each waving its own way.
func draw_ribbons(size_: float) -> void:
	for r in ribbons.size():
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var ix := PackedInt32Array()
		var n := path.size()
		if n < 3: return
		for i in n:
			var k := i / float(n - 1)
			var p: Vector3 = path[i]
			var d: Vector3 = (path[maxi(0, i - 1)] - path[mini(n - 1, i + 1)])
			if d.length() < 0.0001: d = (LAND - FROM)
			var side := d.cross(cam.position - p).normalized()
			var sway := sin(k * 9.0 - t * 9.0 + r * 2.1) * k * 0.55 + (r - 1) * (0.10 + k * 0.75)
			var w := size_ * (0.62 if r == 0 else 0.34) * (1.0 - k * 0.75)
			var m := p + side * sway * size_ + (cam.position - p).normalized() * (0.02 * r - 0.5 * size_)
			v.append_array([m + side * w * 0.5, m - side * w * 0.5])
			uv.append_array([Vector2(k, 0), Vector2(k, 1)])
			if i < n - 1: ix.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = ix
		var am: ArrayMesh = ribbons[r].mesh
		am.clear_surfaces()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
## A comic burst (0) facing us, or a ring of dust along the ground (1).
func pow_(p: Vector3, sz: float, kind_ := 0, secs := 0.5, col := Color("ffe27a")) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pow.gdshader")
	m.set_shader_parameter("kind", kind_)
	m.set_shader_parameter("turn", randf() * TAU)
	m.set_shader_parameter("col", col)
	m.render_priority = 4 if kind_ == 0 else 1
	var n := Data.quad(sz, sz, m, false)
	n.position = p
	if kind_ == 1: n.rotation.x = -PI / 2
	add_child(n)
	bursts.append([n, m, 0.0, secs])

## The phone's keyboard must not cover the name.
var name_bar: Control
func _keyboard() -> void:
	if name_bar == null or not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): return
	var kb := DisplayServer.virtual_keyboard_get_height() * size().y / maxf(1.0, float(DisplayServer.window_get_size().y))
	var m := int(maxf(110.0 + UI.safe().w, kb + 24.0))
	if name_bar.get_theme_constant("margin_bottom") != m: name_bar.add_theme_constant_override("margin_bottom", m)
func tick(dt: float) -> void:
	t += dt
	_keyboard()
	for i in clouds.size():
		clouds[i].position.x += dt * (0.05 + 0.015 * i)
		if clouds[i].position.x > 6.5: clouds[i].position.x = -6.5
	for i in grass.size(): grass[i].rotation = Vector3(sin(time * 1.3 + i) * 0.05, 0, sin(time * 1.7 + i * 1.3) * 0.09)
	for i in lamps.size(): lamps[i].rotation.z = sin(time * 1.1 + i * 1.7) * 0.07
	for i in range(bursts.size() - 1, -1, -1):
		var b: Array = bursts[i]
		b[2] += dt
		b[1].set_shader_parameter("k", clampf(b[2] / b[3], 0, 1))
		if b[2] >= b[3]:
			b[0].queue_free()
			bursts.remove_at(i)
	if step == 3 and comet: falling(dt)
	if step >= 4 and rock:
		nudge = lerpf(nudge, 0, 1 - exp(-dt * 12))
		comet.position = LAND + Vector3(nudge, 0, 0)
		comet.rotation.z = nudge * 0.8 + (sin(time * 34) * 0.012 * cracks)
	if rays:
		rays.rotation.z += dt * 0.25
	if c and step >= 6: c.hop = maxf(0, sin(clampf(t / 0.7, 0, 1) * PI) * (0.9 if step == 6 else 0.28))
func where(k: float) -> Vector3: return FROM.lerp(LAND, k * k * (0.35 + 0.65 * k)) + Vector3(-sin(k * PI) * 1.5, 0, 0)
func falling(dt: float) -> void:
	if t - dt < 2.6 and t >= 2.6: Sfx.play("whoosh", 0.7, 3)
	var k := clampf(t / 3.6, 0, 1)
	var e := k * k * (0.35 + 0.65 * k)
	comet.position = where(k)
	comet.scale = Vector3.ONE * lerpf(0.42, 0.95, e)
	comet.rotation = Vector3(t * 1.7, t * 2.3, 0) * (1 - e)
	path.clear()
	for i in 30: path.append(where(maxf(0, k - i * i * 0.00022 - i * 0.0045)))
	draw_ribbons(lerpf(0.55, 1.5, e))
	if randf() < dt * 40: fx.burst(comet.position, ["ic_star"], 1, 0.8, 0.6, 0.20, 0.8)
	shake = maxf(shake, e * 0.5)
	if k < 1: return
	step = 4
	t = 0
	landed()
func landed() -> void:
	for r in ribbons: r.queue_free()
	ribbons.clear()
	comet.rotation = Vector3.ZERO
	Sfx.play("boom")
	Sfx.play("thunder")
	Sfx.buzz(500, 1.0)
	shake = 2.6
	pow_(LAND + Vector3(0, 0.1, 1.3), 4.3, 0, 0.5)
	pow_(Vector3(0, 0.03, 0.1), 6.6, 1, 1.0)
	pow_(Vector3(0, 0.05, 0.1), 4.2, 1, 0.7, Color("ffb3d2"))
	fx.burst(LAND, ["ball:yellow", "ball:peach", "ic_star"], 46, 4.6, 5, 0.26, 1.3)
	for i in 5: shard(2.6)
	Main.me.fade.color = Color(1, 0.97, 0.88, 0.85)
	var tw := create_tween()
	tw.tween_property(Main.me.fade, "color:a", 0.0, 0.35)
	tw.tween_callback(func(): Main.me.fade.color = Color(UI.INK, 0))
	await wait(1.1)
	hint.text = "Something's inside! Tap the comet"
	step = 5
	t = 0
func shard(sp: float) -> void:
	var n := Data.prop("cm_shard", randf_range(0.5, 1.0))
	add_child(n)
	n.position = LAND
	var a := randf() * TAU
	fx.list.append([n, Vector3(cos(a) * sp, randf_range(2.2, 4.6), sin(a) * sp * 0.6 + 0.5), 7.0, randf_range(0.9, 1.4), n.scale, Vector3(randf(), randf(), randf()) * 9.0, 0.0])

func press(_i: int, _p: Vector2) -> void:
	if step == 5: crack()
	elif step == 7 and t > 1.8: get_viewport().gui_release_focus()
func crack() -> void:
	if t < 0.12: return
	t = 0
	cracks += 1
	Sfx.play("crack", 0.85 + cracks * 0.12)
	Sfx.play("bell", 0.9 + cracks * 0.15, -6)
	Sfx.buzz(50 + cracks * 40, 0.8)
	shake = 0.6 + cracks * 0.35
	nudge = 0.16 * [-1, 1, -1][mini(cracks - 1, 2)]
	pow_(LAND + Vector3([-0.45, 0.5, 0.0][mini(cracks - 1, 2)], [0.35, -0.05, 0.2][mini(cracks - 1, 2)], 1.35), 1.3 + cracks * 0.55, 0, 0.4, [Color("ffe27a"), Color("9ff0ff"), Color("ffb3d2")][mini(cracks - 1, 2)])
	for i in 3 + cracks: shard(1.8)
	fx.burst(LAND + Vector3(0, 0, 1.0), ["ic_star"], 5 + cracks * 3, 2.8, 5, 0.2)
	if cracks >= 3:
		born()
		return
	leak()
## Zigzag cracks full of light, drawn over the crystal, and beams that slip out through them.
func leak() -> void:
	var im := ArrayMesh.new()
	for layer in 2:
		var v := PackedVector3Array()
		for j in (3 if cracks == 1 else 4):
			var a := cracks * 1.3 + j * TAU / (3 if cracks == 1 else 4) + randf_range(-0.2, 0.2)
			var p := Vector2(cos(a), sin(a)) * 0.05 + Vector2(0.1 * (cracks - 1), 0.1)
			seed(cracks * 31 + j)
			var wide := 0.035 if cracks == 1 else 0.05
			for m in 4:
				var a2 := a + (0.65 if m % 2 else -0.65) * randf_range(0.6, 1.1)
				var p2 := p + Vector2(cos(a2), sin(a2)) * randf_range(0.09, 0.15)
				var n := (p2 - p).orthogonal().normalized()
				var w1 := (wide * (1 - m / 4.0)) + (0.016 if layer == 0 else 0.0)
				var w2 := (wide * (1 - (m + 1) / 4.0)) + (0.016 if layer == 0 else 0.0)
				var ex := (p2 - p).normalized() * (0.02 if layer == 0 else 0.0)
				for w in [p + n * w1 - ex, p - n * w1 - ex, p2 + n * w2 + ex, p - n * w1 - ex, p2 - n * w2 + ex, p2 + n * w2 + ex]: v.append(Vector3(w.x, w.y, 0.012 * layer))
				p = p2
		randomize()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		im.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.albedo_color = Color("0e0a14") if layer == 0 else Color("fff6c8")
		im.surface_set_material(layer, mt)
	var nd := MeshInstance3D.new()
	nd.mesh = im
	nd.position = Vector3(0, 0, 0.98 + 0.02 * cracks)
	nd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	comet.add_child(nd)
	if not rays: make_rays(7, 0.55)
	else:
		rays.queue_free()
		rays = null
		make_rays(10, 0.8)
func make_rays(n: int, long: float) -> void:
	rays = Node3D.new()
	rays.position = LAND + Vector3(0, 0, -2.5)
	for i in n:
		var a := i * TAU / n
		var am := ArrayMesh.new()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var w := PI / n * 0.62
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(cos(a - w), sin(a - w), 0) * 5.0 * long, Vector3(cos(a + w), sin(a + w), 0) * 5.0 * long])
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(([Color("ffe27a"), Color("b48cff")] if kind >= 5 else [Color("ffd98a"), Color("ffb0c8")])[i % 2], 0.42)
		var r := MeshInstance3D.new()
		r.mesh = am
		r.material_override = m
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rays.add_child(r)
	add_child(rays)

func born() -> void:
	step = 6
	t = 0
	hint.text = ""
	comet.queue_free()
	comet = null
	rock = null
	Sfx.play("boom")
	Sfx.play("gift")
	Sfx.buzz(300, 1.0)
	shake = 1.7
	pow_(LAND + Vector3(0, 0, 1.6), 4.4, 0, 0.5)
	pow_(Vector3(0, 0.03, 0.1), 6.0, 1, 0.9, Color("9ff0ff"))
	fx.burst(LAND + Vector3(0, 0, 0.4), ["ball:yellow", "ball:pink", "ball:sky", "ic_star", "ic_love"], 50, 4.0, 3.2, 0.22, 1.4)
	for i in 9: shard(3.0)
	for i in 2:                          # the two halves roll apart and stay
		var h := Data.prop("cm_half%d" % (i + 1), 0.8)
		add_child(h)
		h.position = LAND
		var s_ := -1 if i == 0 else 1
		var tw := create_tween().set_parallel()
		tw.tween_property(h, "position", Vector3(s_ * 1.42, 0.46, -0.55), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(h, "rotation:z", s_ * -0.9, 0.6)
	if rays: rays.queue_free()
	make_rays(12, 1.0)
	rays.position = Vector3(0, 1.0, -2.4)
	var d := State.hatch(kind)
	c = Cat3D.make(kind, 0, d.wear)
	c.scale = Vector3.ONE * 1.55
	c.position.z = 0.55
	add_child(c)
	c.mood = "starry_awe"
	c.play("pounce", 0)
	aim(Vector3(0, 1.9, 7.7), Vector3(0, 1.06, 0), 40)
	Sfx.music("theme")
	await wait(0.7)
	c.play("sit")
	c.squash = 0.7
	Sfx.play("land")
	c.meow("hi")
	c.mood = "starry_awe"
	await wait(0.9)
	c.slow_blink()
	step = 7
	t = 0
	title(d.name + "!", 0.03, 150)
	if kind >= 5:                              # luna, cosmo or commet
		title("A rare star cat", 0.125, 64)
		Sfx.play("combo", 0.9)
		Sfx.buzz(200, 0.7)
		for s_ in [-1, 1]: fx.burst(Vector3(s_ * 1.35, 0.9, 0.2), ["ic_star"], 8, 1.3, 0.6, 0.22, 1.5)      # beside the cat, never over its face
	var e := LineEdit.new()
	e.text = d.name
	e.max_length = 12
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", 60)
	e.custom_minimum_size = Vector2(560, 130)
	e.text_changed.connect(func(s): d.name = s.strip_edges() if s.strip_edges() != "" else Data.cats[kind].name)
	var col := UI.column([UI.label("Name your cat", 44, Color.WHITE, 14), e, UI.button("Take me home", finish, UI.MINT, 62)], 20)
	name_bar = bottom(col, 110)
	UI.pop(col)
func finish() -> void:
	if step < 7: return
	State.save_now()
	Main.me.go("home")
func back() -> void:
	if State.has_cat() and step <= 2: Main.me.go("home")
