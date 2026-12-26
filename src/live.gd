extends RefCounted
## Moving parts that belong to a prop wherever it is shown: wax, snow, glowing screens, cogs, planets.
## Nothing here casts a shadow. Places are in the prop's own space, the same numbers as in tools/blender/props_tech.py.
## Turns slowly for ever. step > 0 ticks round in jerks, like clockwork.
class Spin extends MeshInstance3D:
	var axis := Vector3.BACK
	var speed := 0.4
	var turn := 0.0
	var rest := Basis.IDENTITY
	func _process(dt: float) -> void:
		turn = fposmod(turn + dt * speed, TAU)
		basis = Basis(axis, turn) * rest
## Clock hands that tell the real time.
class Hands extends Node3D:
	var h: Node3D
	var m: Node3D
	var left := 0.0
	func _process(dt: float) -> void:
		left -= dt
		if left > 0.0: return
		left = 1.0
		var t := Time.get_time_dict_from_system()
		var k: float = t.minute + t.second / 60.0
		m.rotation.z = -TAU * k / 60.0
		h.rotation.z = -TAU * (t.hour % 12 + k / 60.0) / 12.0
static var _mat := {}
static func mat(shader: String) -> ShaderMaterial:
	if not _mat.has(shader):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % shader)
		_mat[shader] = m
	return _mat[shader]
static func _add(to: Node3D, mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(n)
	return n
## A small painted model that turns: cogs, planets. at is the axle.
static func _spin(to: Node3D, model: String, at: Vector3, sc: float, axis: Vector3, speed: float, start := 0.0) -> void:
	if not Data.has_model(model): return
	var n := Spin.new()
	n.mesh = Data.model(model).mesh
	n.material_override = Data.paint(model)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	n.axis = axis
	n.speed = speed
	n.turn = start
	n.rest = Basis.from_scale(Vector3.ONE * sc)
	n.basis = Basis(axis, start) * n.rest
	to.add_child(n)
## A set of gears that really mesh. first = [model, teeth, place]; the others = [model, teeth, direction from its driver, z, index of its driver].
const COG := 0.00625                          # pitch radius per tooth of cog_a and cog_b
static func _train(to: Node3D, sc: float, speed: float, first: Array, others: Array) -> void:
	_spin(to, first[0], first[2], sc, Vector3.BACK, speed)
	var done := [[first[1] * COG * sc, first[2], 0.0, speed]]       # radius, place, start angle, speed
	var tooth := TAU * COG * sc
	for g in others:
		var d: Array = done[g[4]]
		var r: float = g[1] * COG * sc
		var phi: float = g[2]
		var at: Vector3 = d[1] + Vector3(cos(phi), sin(phi), 0) * (d[0] + r)
		at.z = g[3]
		var start := phi + PI - (fposmod((d[2] - phi) * d[0], tooth) + tooth * 0.5) / r      # a tooth of one falls in a gap of the other
		done.append([r, at, start, -d[3] * d[0] / r])
		_spin(to, g[0], at, sc, Vector3.BACK, done[-1][3], start)
## Lamps with a live bulb go dark and light up again: k from 0 to 1.
static func power(n: Node3D, k: float) -> void:
	for c in n.get_children():
		if not c.has_meta("lit"): continue
		if not c.has_meta("mine"):
			c.material_override = c.material_override.duplicate()
			c.set_meta("mine", true)
		c.material_override.set_shader_parameter("power", k)
## A shape turned on a wheel: [height, radius] from the bottom up.
static func _turned(P: Array, x := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := 28
	for j in P.size():
		var a: Vector2 = P[maxi(j - 1, 0)]
		var b: Vector2 = P[mini(j + 1, P.size() - 1)]
		var s := (b - a).normalized()              # x = height, y = radius
		for i in m + 1:
			var t := TAU * i / m
			st.set_normal(Vector3(sin(t) * s.x, -s.y, cos(t) * s.x).normalized())
			st.add_vertex(Vector3(x + sin(t) * P[j].y, P[j].x, cos(t) * P[j].y))
	for j in P.size() - 1: for i in m:
		var a := j * (m + 1) + i
		for q in [a, a + m + 1, a + 1, a + 1, a + m + 1, a + m + 2]: st.add_index(q)
	return st.commit()
static func _own(shader: String, key: String, set_ := {}) -> ShaderMaterial:
	var k := shader + "|" + key
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % shader)
		for q in set_: m.set_shader_parameter(q, load(set_[q]) if set_[q] is String else set_[q])
		_mat[k] = m
	return _mat[k]
## A flat (or slightly bulging) lit rectangle, w x h, facing its own +z.
static func _screen(to: Node3D, w: float, h: float, at: Transform3D, m: Material, bulge := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 10 if bulge > 0.0 else 1
	for j in k + 1: for i in k + 1:
		var u := float(i) / k
		var v := float(j) / k
		st.set_uv(Vector2(u, v))
		st.set_normal(Vector3.BACK)
		st.add_vertex(Vector3((u - 0.5) * w, (0.5 - v) * h, bulge * (1.0 - pow(2.0 * u - 1.0, 2.0)) * (1.0 - pow(2.0 * v - 1.0, 2.0))))
	for j in k: for i in k:
		var a := j * (k + 1) + i
		for q in [a, a + 1, a + k + 2, a, a + k + 2, a + k + 1]: st.add_index(q)
	var n := _add(to, st.commit(), m)
	n.transform = at
	return n
static func _at(c: Vector3, rx: float, z := 0.0, ry := 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, ry) * Basis(Vector3.RIGHT, rx)
	return Transform3D(b, c + b.z * z)
static func add(n: Node3D, id: String) -> void:
	if id.begins_with("card_"):
		pack(n, id)
		return
	match id:
		"pc_ibm": _screen(n, 0.290, 0.230, _at(Vector3(-0.045, 0.345, 0.0), -0.05, -0.0225), _own("scr_crt", "ibm", {"pic": "res://assets/models/live_ibm.png"}), 0.012)
		"pc_modern":
			_screen(n, 0.672, 0.308, _at(Vector3(-0.09, 0.285, -0.135), -0.04, 0.0153), _own("scr_pic", "desk", {"pic": "res://assets/models/live_desktop.png"}))
			var b := Basis(Vector3.UP, 0.38)
			var o := Vector3(0.385, 0, -0.075)
			_screen(n, 0.156, 0.300, Transform3D(b, o + b * Vector3(0, 0.187, 0.149)), _own("clear", "front", {"dim": Vector2(0.156, 0.300)}))
			_screen(n, 0.300, 0.300, Transform3D(b * Basis(Vector3.UP, -PI / 2), o + b * Vector3(-0.077, 0.187, 0)), _own("clear", "side", {"dim": Vector2(0.300, 0.300)}))
		"pc_x220t":
			var h := _at(Vector3(0, 0.052, -0.150), -0.17, 0.0, -0.40)
			_screen(n, 0.416, 0.242, Transform3D(h.basis, h * Vector3(0, 0.208, 0.0082)), _own("scr_pic", "tablet", {"pic": "res://assets/models/live_tablet.png", "power": 0.94}))
		"polybius":
			_screen(n, 0.446, 0.284, _at(Vector3(0, 1.026, 0.064), -0.3139, -0.0655), _own("scr_poly", "", {}), 0.010)
			_screen(n, 0.542, 0.168, _at(Vector3(0, 1.327, 0.1815), 0.1426, 0.002), _own("scr_pic", "sign", {"pic": "res://assets/models/live_polybius.png", "glass": 0.5, "power": 1.15, "hum": 1.0}))
		"case_glass":                                  # three panes round the empty frame (GL in props_furn3.py)
			_screen(n, 0.80, 1.20, Transform3D(Basis.IDENTITY, Vector3(0, 0.715, 0.186)), _own("clear", "case_f", {"dim": Vector2(0.80, 1.20)}))
			for x in [-1, 1]: _screen(n, 0.35, 1.20, Transform3D(Basis(Vector3.UP, x * PI / 2), Vector3(x * 0.411, 0.715, 0)), _own("clear", "case_s", {"dim": Vector2(0.35, 1.20)}))
		"clock_gear":
			_train(n, 0.80, 0.22, ["cog_a", 16, Vector3(-0.052, 0.045, 0.044)], [["cog_b", 12, -0.35, 0.044, 0], ["cog_b", 12, -1.55, 0.044, 0]])
			_spin(n, "cog_a", Vector3(0.262, -0.226, 0.034), 1.15, Vector3.BACK, 0.16)
			var h := Hands.new()
			h.h = Node3D.new()
			h.m = Node3D.new()
			for q in [[h.h, "clock_hand_h", 0.083], [h.m, "clock_hand_m", 0.091]]:
				h.add_child(q[0])
				q[0].position.z = q[2]
				if Data.has_model(q[1]): _add(q[0], Data.model(q[1]).mesh, Data.paint(q[1]))
			n.add_child(h)
		"wings_steam":                                 # two big gears on each brass arm, on the side the camera sees
			for x in [1.0, -1.0]: _train(n, 2.0, 0.9 * x, ["cog_a", 16, Vector3(0.47 * x, 0.50, -0.535)], [["cog_b", 12, -2.28 if x > 0 else -0.86, -0.520, 0]])
		"orrery":
			_spin(n, "orrery_a", Vector3(0, 0.243, 0), 1.0, Vector3.UP, 0.62, 0.4)
			_spin(n, "orrery_b", Vector3(0, 0.216, 0), 1.0, Vector3.UP, 0.36, 2.6)
			_spin(n, "orrery_c", Vector3(0, 0.166, 0), 1.0, Vector3.UP, 0.20, 5.1)
		"lamp_edison":
			var k := _screen(n, 0.075, 0.109, Transform3D(Basis.IDENTITY, Vector3(0.075, 0.212, 0)), _own("filament", ""))
			k.set_meta("lit", true)
			k.extra_cull_margin = 0.1
			var P := []
			for q in [[0.136, 0.0015], [0.1365, 0.008], [0.141, 0.020], [0.150, 0.031], [0.163, 0.039], [0.180, 0.0435], [0.198, 0.0440], [0.216, 0.0405], [0.234, 0.0335], [0.252, 0.0260], [0.268, 0.0200], [0.278, 0.0180]]: P.append(Vector2(q[0], q[1]))
			var g := _add(n, _turned(P, 0.075), _own("bulb", ""))
			g.set_meta("lit", true)
			g.sorting_offset = 0.05
		"lavalamp": _add(n, _glass(), mat("lava")).set_meta("lit", true)
		"gachapon":                                # the bowl over the capsules
			var b := SphereMesh.new()
			b.radius = 0.5
			b.height = 1.0
			b.radial_segments = 40
			b.rings = 20
			var g := _add(n, b, mat("globe"))
			g.position.y = 1.57
			g.scale = Vector3(1.0, 0.98, 0.92)
		"capsule_top":                              # clear plastic; tint it like the other half
			var c := ShaderMaterial.new()
			c.shader = load("res://shaders/blister.gdshader")
			c.set_shader_parameter("round_", 1.0)
			c.set_shader_parameter("body", 0.34)
			n.material_override = c
		"snowglobe":
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			var s := SphereMesh.new()
			s.radius = 0.0026
			s.height = 0.0052
			s.radial_segments = 6
			s.rings = 3
			mm.mesh = s
			mm.instance_count = 46
			var r := RandomNumberGenerator.new()
			r.seed = 7
			for i in mm.instance_count:
				mm.set_instance_transform(i, Transform3D.IDENTITY)
				mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
			var k := MultiMeshInstance3D.new()
			k.multimesh = mm
			k.custom_aabb = AABB(Vector3(-0.12, 0.05, -0.12), Vector3(0.24, 0.24, 0.24))
			k.material_override = mat("flakes")
			k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(k)
			var b := SphereMesh.new()
			b.radius = 0.112
			b.height = 0.224
			b.radial_segments = 40
			b.rings = 20
			_add(n, b, mat("globe")).position.y = 0.155

## The lamp's glass: the same curve as rad() in lava.gdshader.
static func _glass() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	var m := 32
	for j in n + 1:
		var k := float(j) / n
		var r := lerpf(0.046, 0.040, k) + 0.028 * pow(sin(PI * pow(k, 0.72)), 0.9) if j > 0 and j < n else (0.046 if j == 0 else 0.040)
		for i in m + 1:
			var a := TAU * i / m
			st.set_normal(Vector3(sin(a), 0, cos(a)))
			st.add_vertex(Vector3(sin(a) * r, lerpf(0.112, 0.374, k), cos(a) * r))
	for j in n: for i in m:
		var a := j * (m + 1) + i
		for q in [a, a + m + 1, a + 1, a + 1, a + m + 1, a + m + 2]: st.add_index(q)
	return st.commit()

## A HOT PAWS pack: the very car it is named after, under a moulded clear bubble. Numbers match pack() in tools/blender/props_prizes.py.
static func pack(n: Node3D, id: String) -> void:
	var car := "car_" + id.trim_prefix("card_")
	if Data.has_model(car):
		var c := Data.prop(car, 0.85)
		c.position = Vector3(0, 0.0575, 0.048)
		n.add_child(c)
	if not _mesh.has("bubble"): _mesh["bubble"] = _bubble(Vector2(0.109, 0.046), 0.099)
	var b := _add(n, _mesh["bubble"], mat("blister"))
	b.position = Vector3(0, 0.093, 0.0046)
static var _mesh := {}
## A box without a back, h half its size, corners rounded; UV.y runs from the flange (0) over the wall to the middle of the front (1).
static func _bubble(h: Vector2, deep: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := []
	for i in 4: for k in 7:
		var a := PI / 2 * (i + k / 6.0)
		var c := Vector2([1, -1, -1, 1][i], [1, 1, -1, -1][i]) * (h - Vector2.ONE * 0.018)
		rim.append([c, Vector2(cos(a), sin(a))])
	var rings := [[0.026, 0.0, 0.0], [0.018, 0.0005, 0.12], [0.0175, 0.004, 0.2], [0.015, deep - 0.014, 0.5], [0.0125, deep - 0.005, 0.58], [0.006, deep, 0.66], [-0.012, deep, 0.8]]
	var m := rim.size()
	for r in rings: for i in m:
		var q: Vector2 = rim[i][0] + rim[i][1] * r[0]
		st.set_uv(Vector2(float(i) / m, r[2]))
		st.add_vertex(Vector3(q.x, q.y, r[1]))
	st.set_uv(Vector2(0, 1))
	st.add_vertex(Vector3(0, 0, deep))
	for j in rings.size() - 1: for i in m:
		var a := j * m + i
		var b := j * m + (i + 1) % m
		for q in [a, a + m, b, b, a + m, b + m]: st.add_index(q)
	var o := (rings.size() - 1) * m
	for i in m: for q in [o + i, rings.size() * m, o + (i + 1) % m]: st.add_index(q)
	st.generate_normals()
	return st.commit()
