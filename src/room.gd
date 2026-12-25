class_name Room
extends Node3D
## The cat's room, built from a saved layout. Furniture stands anywhere.
const W := 5.0
const D := 3.2
const H := 6.4
const HL := 4.15                  # where string lights and hanging pots start
const FS := 1.4                   # furniture is scaled to suit a big, close cat
const WIN := Rect2(-1.75, 1.45, 1.35, 1.65)
var sky: ShaderMaterial
var parts: Node3D
var things: Array[Node3D] = []
var data: Dictionary
var halos: MeshInstance3D
var pane: MeshInstance3D
var t := 0.0

static func hung(id: String) -> bool: return Data.items[id].cat in ["poster", "shelf", "hang"]
func build(r: Dictionary) -> Room:
	data = r
	for c in get_children(): c.queue_free()
	things.clear()
	halos = null
	parts = Node3D.new()
	add_child(parts)
	var hole := WIN
	for q in [Rect2(-W / 2, 0, W, hole.position.y), Rect2(-W / 2, hole.end.y, W, H - hole.end.y), Rect2(-W / 2, hole.position.y, hole.position.x + W / 2, hole.size.y), Rect2(hole.end.x, hole.position.y, W / 2 - hole.end.x, hole.size.y)]:
		var w := _surface(r.wall, q)
		w.position.z = -D / 2
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		parts.add_child(w)
	for s in [-1, 1]:
		var w := _surface(r.wall, Rect2(-D / 2 - 2.0, 0, D + 4.0, H), 0.86)
		w.position = Vector3(s * W / 2, 0, 2.0)
		w.rotation.y = -s * PI / 2
		parts.add_child(w)
	var fl := _surface(r.floor, Rect2(-W / 2, -D / 2 - 2.0, W, D + 4.0))
	fl.rotation.x = -PI / 2
	fl.position = Vector3(0, 0, 2.0)
	parts.add_child(fl)
	for b in [[Vector3(W, 0.16, 0.06), Vector3(0, 0.08, -D / 2 + 0.03), 0.0], [Vector3(D + 2, 0.16, 0.06), Vector3(-W / 2 + 0.03, 0.08, 1.0), PI / 2], [Vector3(D + 2, 0.16, 0.06), Vector3(W / 2 - 0.03, 0.08, 1.0), PI / 2]]:
		var s := Data.solid("box", "white", b[0])
		s.position = b[1]
		s.rotation.y = b[2]
		parts.add_child(s)
		for y in [0.075, -0.076]:                       # a pen line along its top, and one where it meets the floor
			var l := MeshInstance3D.new()
			l.mesh = BoxMesh.new()
			l.mesh.size = Vector3(b[0].x, 0.013, b[0].z + 0.008)
			l.material_override = _pen_mat()
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			l.position = b[1] + Vector3(0, y, 0)
			l.rotation.y = b[2]
			parts.add_child(l)
	_window(r)
	if r.get("lights", "") != "": _lights(r.lights)
	for d in r.things: add_thing(d)
	for o in things: if Data.items[o.get_meta("id")].cat == "trinket": place(o)      # its table may have come later
	return self

func _surface(id: String, q: Rect2, shade := 1.0) -> MeshInstance3D:
	if Data.has_tile(id): return Data.tiled(id, q)
	var m := Data.quad(q.size.x, q.size.y, Data.surface(id, shade))
	var off := q.get_center()
	var n := MeshInstance3D.new()
	var a := (m.mesh as ArrayMesh).surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in vs.size():
		vs[i] += Vector3(off.x, off.y, 0)
		uv[i] = Vector2(vs[i].x + 10, 10 - vs[i].y)
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_TEX_UV] = uv
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	n.mesh = am
	n.material_override = m.material_override
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.free()
	return n
var beam: SpotLight3D
var shafts: Array[MeshInstance3D] = []
const SUN_WAY := Vector3(0.50, -0.70, 0.66)
func _window(r: Dictionary) -> void:
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/sky.gdshader")
	var w := WIN.size.x; var h := WIN.size.y
	sky.set_shader_parameter("aspect", (w + 0.8) / (h + 0.8))
	sky.set_shader_parameter("horizon", 0.24)
	var q := Data.quad(w + 0.8, h + 0.8, sky, false)
	var c := Vector3(WIN.position.x + w / 2, WIN.position.y + h / 2, -D / 2)
	q.position = c + Vector3(0, 0, -0.42)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.add_child(q)
	var fr := Data.prop("window")
	fr.position = c
	parts.add_child(fr)
	# the sun (or moon) outside: real light through real panes
	beam = SpotLight3D.new()
	beam.shadow_enabled = true
	beam.shadow_bias = 0.04
	beam.shadow_normal_bias = 0.6
	beam.spot_range = 60.0
	beam.spot_attenuation = 0.01
	beam.spot_angle = 16.0
	beam.spot_angle_attenuation = 0.01
	beam.light_specular = 0.0
	beam.transform = Transform3D(Basis.looking_at(SUN_WAY), c - SUN_WAY.normalized() * 5.0)
	parts.add_child(beam)
	shafts.clear()
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/shaft.gdshader")
	for i in 3:                                # soft sheets of light, one behind each column of glass
		var n := MeshInstance3D.new()
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var x0 := -w / 2 + 0.08 + w * 0.31 * i
		var x1 := x0 + w * 0.27
		var len_ := (c.y - h / 2) / 0.70 * 1.02
		var way := SUN_WAY * len_
		var y1 := h / 2 - 0.08 - 0.35 * i
		var y0 := -h / 2 + 0.08
		var P := [Vector3(x0, y0, 0), Vector3(x1, y1, 0), Vector3(x1, y1, 0) + SUN_WAY * ((c.y + y1) / 0.70), Vector3(x0, y0, 0) + SUN_WAY * ((c.y + y0) / 0.70)]
		var U := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for j in [0, 1, 2, 0, 2, 3]:
			im.surface_set_uv(U[j])
			im.surface_add_vertex(P[j])
		im.surface_end()
		n.mesh = im
		n.material_override = bm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.position = c
		parts.add_child(n)
		shafts.append(n)
	pane = Data.quad(w - 0.10, h - 0.10, ShaderMaterial.new(), false)     # the glass itself, just behind the bars
	pane.material_override.shader = load("res://shaders/pane.gdshader")
	pane.position = c + Vector3(0, 0, -0.165)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.add_child(pane)
	var cu: String = r.get("curtain", "")
	if cu != "" and Data.has_model(cu):
		var cl := Data.prop(cu)
		cl.position = c + Vector3(0, 0, 0.11)          # clear of the window sill
		parts.add_child(cl)

func _lights(id: String) -> void:
	if not Data.has_model(id): return
	var l := Data.prop(id)
	l.position = Vector3(0, HL, -D / 2 + 0.005)
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.add_child(l)
	var spots := bulb_spots(id)
	halos = Data.quad(W, 2.6, ShaderMaterial.new(), false)
	var m: ShaderMaterial = halos.material_override
	m.shader = load("res://shaders/halo.gdshader")
	var at: Array[Vector4] = []
	var cs: Array[Vector3] = []
	for q in spots:                             # [place, width, colour]
		at.append(Vector4(q[0].x, q[0].y, q[1] * 0.5, 0))
		cs.append(Vector3(q[2].r, q[2].g, q[2].b))
	at.resize(20)
	cs.resize(20)
	m.set_shader_parameter("spots", at)
	m.set_shader_parameter("tints", cs)
	m.set_shader_parameter("count", spots.size())
	halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halos.position = Vector3(0, HL, -D / 2 + 0.003)
	parts.add_child(halos)
## Where each bulb of a set of lights hangs: [place under the hook line, how wide its glow is, colour].
static func bulb_spots(id: String) -> Array:
	var r := []
	match id:
		"light_warm", "light_star", "light_violet":
			var nx := [-2.38, -0.80, 0.80, 2.38]
			var cs: Array = {"light_warm": ["ffb45a"], "light_star": ["ffd15c", "ff9ac8", "7fd0ff"], "light_violet": ["a070ff", "8a63f0", "d070ff"]}[id]
			for j in 12:
				var i := 3 + j * 6
				var k := (i % 24) / 24.0
				r.append([Vector2(lerpf(nx[i / 24], nx[i / 24 + 1], k), -0.13 - 0.34 * (1.0 - pow(2.0 * k - 1.0, 2.0))), 0.78, Color(cs[j % cs.size()])])
		"light_cage": for q in [[-1.35, -0.36], [0.05, -0.46], [1.4, -0.32]]: r.append([Vector2(q[0], q[1]), 1.7, Color("ffa03c")])
		"light_neon":
			r.append([Vector2(0.82, -0.22), 1.9, Color("3fc0ff")])
			for x in [-2.0, -1.3, -0.6, 0.0, 1.8]: r.append([Vector2(x, -0.18), 0.9, Color("ff4fb0")])
		"light_ribbon": for a in 4: for i in range(1, 6):
			var k := i / 6.0
			r.append([Vector2(-2.35 + 1.175 * (a + k), -0.12 - 0.42 * (1.0 - pow(2.0 * k - 1.0, 2.0))), 0.55, Color("ffc7a0")])
	return r

func add_thing(d: Dictionary) -> Node3D:
	var id: String = d.id
	var n := Data.prop(id, FS)
	n.set_meta("d", d)
	n.set_meta("id", id)
	add_child(n)
	things.append(n)
	place(n)
	return n
func place(n: Node3D) -> void:
	var d: Dictionary = n.get_meta("d")
	var id: String = d.id
	n.rotation = Vector3.ZERO
	match Data.items[id].cat:
		"poster", "shelf": n.position = Vector3(d.x, d.get("y", 2.7), -D / 2 + 0.004)       # their backs are flat on the wall
		"hang": n.position = Vector3(d.x, d.get("y", 3.45), -D / 2 + 0.004)
		_:
			n.rotation.y = d.get("r", 0.0)
			n.position = Vector3(d.x, 0, d.z)
			if Data.items[id].cat == "trinket":           # small things sit on whatever is under them
				n.position.y = top_at(d.x, d.z, n)
			elif Data.items[id].cat != "rug" and on_rug(d.x, d.z): n.position.y = 0.02
func top_at(x: float, z: float, skip: Node3D = null) -> float:
	for o in things:
		if o == skip or not is_instance_valid(o): continue
		var it: Dictionary = Data.items[o.get_meta("id")]
		if it.cat == "furn" and float(it.get("top", 0)) > 0:
			var b := Data.bounds(o.get_meta("id"))
			var l := o.global_transform.affine_inverse() * (global_transform * Vector3(x, 0, z)) if o.is_inside_tree() else o.transform.affine_inverse() * Vector3(x, 0, z)
			if l.x > b.position.x and l.x < b.end.x and l.z > b.position.z - 0.05 and l.z < b.end.z + 0.05: return float(it.top) * FS
	return 0.02 if on_rug(x, z) else 0.0
func on_rug(x: float, z: float) -> bool:
	for o in things:
		if not is_instance_valid(o) or Data.items[o.get_meta("id")].cat != "rug": continue
		var b := Data.bounds(o.get_meta("id"))
		var l := o.transform.affine_inverse() * Vector3(x, 0, z)
		if l.x > b.position.x and l.x < b.end.x and l.z > b.position.z and l.z < b.end.z: return true
	return false
func find(cat: String) -> Node3D:
	for o in things:
		if Data.items[o.get_meta("id")].cat == cat: return o
	return null
func _process(dt: float) -> void:
	t += dt
	Screen.sky_now(sky)
	var day := State.daylight()
	if halos: halos.material_override.set_shader_parameter("power", lerpf(0.30, 0.06, day))
	if pane:
		var w := State.weather()
		var g: ShaderMaterial = pane.material_override
		g.set_shader_parameter("rain", 1.0 if w == 2 or w == 5 else 0.0)
		g.set_shader_parameter("frost", 1.0 if w == 3 else 0.0)
		g.set_shader_parameter("day", day)
	for o in things:
		var c: String = Data.items[o.get_meta("id")].cat
		if c == "plant" and is_instance_valid(o): o.rotation.z = 0.016 * sin(t * 1.1 + o.position.x * 4.0)

## Where a cat lies in each bed: room metres from the bed's own middle, before its turn, already at furniture scale.
## World place = bed.position + Basis(Vector3.UP, bed.rotation.y) * pos
const BEDS := {"bed_basket": [Vector3(0, 0.205, 0), 0.46, "curl"], "bed_donut": [Vector3(0, 0.165, 0), 0.36, "curl"], "bed_canopy": [Vector3(0, 0.312, 0.05), 0.52, "curl"], "bed_goth": [Vector3(0.05, 0.322, 0.06), 0.40, "loaf"], "bed_bubble": [Vector3(0, 0.225, 0.08), 0.36, "curl"], "bed_futon": [Vector3(0.10, 0.318, 0), 0.38, "loaf"]}
static func bed_spot(id: String) -> Dictionary:
	var b: Array = BEDS.get(id, BEDS.bed_basket)
	return {"pos": b[0] * FS, "r": b[1] * FS, "pose": b[2]}
## Seats a cat may climb to, lowest first, same frame as bed_spot: [{pos, r}]. Empty when nothing can be climbed.
const PERCH := {"cattree": [[Vector3(0.24, 0.672, 0.04), 0.17], [Vector3(-0.22, 1.162, -0.12), 0.19]], "bookcase": [[Vector3(0, 1.231, 0), 0.20]], "dresser_pink": [[Vector3(0.12, 0.615, 0.08), 0.20]], "desk_study": [[Vector3(0.05, 0.622, 0.02), 0.26]]}
static func perch(id: String) -> Array:
	return PERCH.get(id, []).map(func(q): return {"pos": q[0] * FS, "r": q[1] * FS})

static var _pen: StandardMaterial3D
static func _pen_mat() -> StandardMaterial3D:
	if not _pen:
		_pen = StandardMaterial3D.new()
		_pen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pen.albedo_color = Color("1d1526")
	return _pen
