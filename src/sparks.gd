class_name Sparks
extends Node3D
## Little bursts: hearts, stars, crumbs, bubbles, floating words.
var list := []
func burst(p: Vector3, kinds: Array, n := 8, sp := 1.6, grav := 3.0, sz := 0.16, life := 0.9) -> void:
	for i in n:
		if list.size() > 170: return
		var k: String = kinds.pick_random()
		var nd: Node3D
		if k.contains(":"):
			var b := k.split(":")
			nd = Data.solid(b[0], b[1], Vector3.ONE * sz * randf_range(0.6, 1.1))
			nd.rotation = Vector3(randf(), randf(), randf()) * TAU
		else: nd = sprite(k, sz * randf_range(0.8, 1.2))
		add_child(nd)
		nd.global_position = p
		var a := randf() * TAU
		var v := Vector3(cos(a), sin(a) * 0.9 + 0.5, randf_range(-0.3, 0.7)) * sp * randf_range(0.5, 1.1)
		list.append([nd, v, grav, life * randf_range(0.7, 1.1), nd.scale, Vector3(randf(), randf(), randf()) * 8.0 if k.contains(":") else Vector3.ZERO, 0.0])
func rise(p: Vector3, k: String, sz := 0.22, life := 1.2) -> void:
	var nd := sprite(k, sz)
	add_child(nd)
	nd.global_position = p
	list.append([nd, Vector3(randf_range(-0.12, 0.12), 0.55, 0), 0.0, life, nd.scale, Vector3.ZERO, 0.0])
func sprite(k: String, sz: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = UI.icon(k)
	s.pixel_size = sz / 192.0
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.no_depth_test = true
	s.render_priority = 5
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	return s
func word(p: Vector3, t: String, c := Color.WHITE, size := 96, life := 0.9, up := 0.7) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = UI.font
	l.font_size = size
	l.outline_size = 28
	l.outline_modulate = UI.INK
	l.modulate = c
	l.pixel_size = 0.0028
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 8
	l.outline_render_priority = 7
	add_child(l)
	l.global_position = p
	list.append([l, Vector3(0, up, 0), 0.0, life, l.scale, Vector3.ZERO, 0.0])
	return l
func _process(dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var q: Array = list[i]
		q[6] += dt
		if q[6] >= q[3] or not is_instance_valid(q[0]):
			if is_instance_valid(q[0]): q[0].queue_free()
			list.remove_at(i)
			continue
		var n: Node3D = q[0]
		q[1] += Vector3.DOWN * q[2] * dt
		n.global_position += q[1] * dt
		n.rotation += q[5] * dt
		var k: float = q[6] / q[3]
		n.scale = q[4] * (minf(1, k * 9) if k < 0.7 else (1.0 - k) / 0.3 + 0.001)
