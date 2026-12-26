class_name Room
extends Node3D
## One of the cats' three rooms, built from a saved layout. Furniture stands anywhere.
## room: the first room.  den: the hobby room, wood panels and a wide window.  nook: the balcony, open to the sky.
const W := 5.0
const D := 3.2
const H := 6.4
const HL := 4.15                  # where string lights and hanging pots start
const FS := 1.4                   # furniture is scaled to suit a big, close cat
const WINS := {"room": Rect2(-1.75, 1.45, 1.35, 1.65), "den": Rect2(-1.95, 1.90, 1.90, 1.20), "nook": Rect2(-0.75, 1.25, 2.9, 2.6)}
const KINDS := ["room", "den", "nook"]
const NAMES := {"room": "Bedroom", "den": "Hobby den", "nook": "Balcony"}
const PRICE := {"room": 0, "den": 600, "nook": 900}
const NOOK_WALL := -0.98          # on the balcony the house wall ends here; the rest is railing and sky
const PANEL := 1.42               # how high the den's panelling goes
static var WIN: Rect2 = WINS.room # the window of the room on screen (on the balcony: the view)
var kind := "room"
var sky: ShaderMaterial
var parts: Node3D
var things: Array[Node3D] = []
var data: Dictionary
var halos: MeshInstance3D
var pane: MeshInstance3D
var t := 0.0

static func hung(id: String) -> bool: return Data.items[id].cat in ["poster", "shelf", "hang"]
## Does this saved thing hang on the wall? Card packs can do both.
static func on_wall(d: Dictionary) -> bool: return hung(d.id) or (Data.items[d.id].cat == "card" and int(d.get("wall", 0)) == 1)
func build(r: Dictionary, which := "") -> Room:
	data = r
	kind = which
	if kind == "":
		kind = "room"
		for k in ["den", "nook"]: if is_same(r, State.s.get("rooms", {}).get(k)): kind = k
	WIN = WINS[kind]
	for c in get_children(): c.queue_free()
	things.clear()
	lamps.clear()
	halos = null
	pane = null
	fall = null
	beam = null
	glowing.clear()
	parts = Node3D.new()
	add_child(parts)
	var fl := _surface(r.floor, Rect2(-W / 2, -D / 2 - 2.0, W, D + 4.0))
	fl.rotation.x = -PI / 2
	fl.position = Vector3(0, 0, 2.0)
	parts.add_child(fl)
	if kind == "nook": _balcony(r)
	else: _walls(r)
	if r.get("lights", "") != "": _lights(r.lights)
	for d in r.things: add_thing(d)
	settle(false)                                           # a table may have come after what stands on it
	lit = self
	_sent = [null]
	_shine(0.0, true)
	return self

func _walls(r: Dictionary) -> void:
	var hole := WIN
	for q in [Rect2(-W / 2, 0, W, hole.position.y), Rect2(-W / 2, hole.end.y, W, H - hole.end.y), Rect2(-W / 2, hole.position.y, hole.position.x + W / 2, hole.size.y), Rect2(hole.end.x, hole.position.y, W / 2 - hole.end.x, hole.size.y)]:
		var w := _surface(r.wall, q)
		w.position.z = -D / 2
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		parts.add_child(w)
	for s in [-1, 1]: _side(r.wall, s)
	if kind == "den" and Data.has_model("den_panel"):
		for x in [-1.25, 1.25]: _piece("den_panel", Vector3(x, 0, -D / 2))
		for s in [-1, 1]: for z in [-0.35, 2.15]: _piece("den_panel", Vector3(s * W / 2, 0, z), -s * PI / 2)
	else: for b in [[Vector3(W, 0.16, 0.06), Vector3(0, 0.08, -D / 2 + 0.03), 0.0], [Vector3(D + 2, 0.16, 0.06), Vector3(-W / 2 + 0.03, 0.08, 1.0), PI / 2], [Vector3(D + 2, 0.16, 0.06), Vector3(W / 2 - 0.03, 0.08, 1.0), PI / 2]]:
		var s := Data.solid("box", "white", b[0])
		s.position = b[1]
		s.rotation.y = b[2]
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
func _side(id: String, s: int) -> void:
	var w := _surface(id, Rect2(-D / 2 - 2.0, 0, D + 4.0, H), 0.86)
	w.position = Vector3(s * W / 2, 0, 2.0)
	w.rotation.y = -s * PI / 2
	parts.add_child(w)
## A fixed part of the building itself.
func _piece(id: String, at: Vector3, yaw := 0.0, sc := Vector3.ONE, shadow := true) -> MeshInstance3D:
	if not Data.has_model(id): return null
	var n := Data.prop(id)
	n.position = at
	n.rotation.y = yaw
	n.scale = sc
	if not shadow: Data.no_shadow(n)
	parts.add_child(n)
	return n
var fall: MeshInstance3D                      # rain or snow in front of the roofs
var glowing: Array[ShaderMaterial] = []        # windows across the street: lit when it is dark
## Open air: a piece of house wall on the left, a railing, a beam to hang things from, and the town beyond.
func _balcony(r: Dictionary) -> void:
	var w := _surface(r.wall, Rect2(-W / 2, 0, NOOK_WALL + W / 2, H))
	w.position.z = -D / 2
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parts.add_child(w)
	_side(r.wall, -1)
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/sky.gdshader")
	sky.set_shader_parameter("aspect", 46.0 / 27.0)
	sky.set_shader_parameter("horizon", 0.37)
	sky.set_shader_parameter("sun_at", 0.075)
	sky.set_shader_parameter("sun_size", 0.62)
	sky.set_shader_parameter("falling", false)
	var q := Data.quad(46, 27, sky, false)
	q.position = Vector3(2, 2.5, -15)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.add_child(q)
	fall = Data.quad(5.6, 6.4, ShaderMaterial.new(), false)
	fall.material_override.shader = load("res://shaders/fall.gdshader")
	fall.material_override.set_shader_parameter("dim", Vector2(5.6, 6.4))
	fall.position = Vector3(NOOK_WALL + 2.8, 3.0, -D / 2 - 0.25)
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall.visible = false
	parts.add_child(fall)
	_piece("nook_post", Vector3(NOOK_WALL, 2.1, -D / 2))
	_piece("nook_post", Vector3(W / 2 - 0.06, 2.1, -D / 2))
	_piece("nook_beam", Vector3(0, HL + 0.02, -D / 2 - 0.02), 0.0, Vector3.ONE, false)
	for i in 2: _piece("nook_rail", Vector3(lerpf(NOOK_WALL + 0.09, W / 2 - 0.15, 0.25 + 0.5 * i), 0, -D / 2 - 0.02), 0.0, Vector3((W / 2 - 0.15 - NOOK_WALL - 0.09) / 3.2, 1, 1))
	for i in 3: _piece("nook_rail", Vector3(W / 2 - 0.05, 0, -D / 2 + 0.95 + 1.6 * i), -PI / 2)
	# rooftops, near ones first: [model, place, size, haze]
	for h in [["nook_roof_a", Vector3(-1.1, -2.7, -6.0), 1.05, 0.0], ["nook_roof_b", Vector3(1.75, -2.9, -6.6), 1.05, 0.0], ["nook_roof_c", Vector3(4.6, -2.7, -6.2), 1.05, 0.0], ["nook_roof_b", Vector3(7.4, -2.8, -6.4), 1.0, 0.0], ["nook_roof_c", Vector3(-3.8, -2.7, -6.6), 1.0, 0.0],
			["nook_roof_c", Vector3(0.2, -2.3, -9.6), 1.15, 0.16], ["nook_roof_a", Vector3(3.6, -2.2, -10.0), 1.15, 0.16], ["nook_roof_b", Vector3(-3.0, -2.1, -10.0), 1.15, 0.16], ["nook_roof_a", Vector3(7.4, -2.2, -9.8), 1.15, 0.16], ["nook_roof_c", Vector3(10.8, -2.2, -9.8), 1.2, 0.16]]:
		var n := _piece(h[0], h[1] + Vector3(0, 2.9 * h[2], 0), 0.0, Vector3.ONE * h[2], false)
		if n == null: continue
		n.lod_bias = 0.30                                   # far away: a coarser mesh will do
		n.material_override = n.material_override.duplicate()
		n.material_override.set_shader_parameter("flash", h[3])
		glowing.append(n.material_override)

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
	var own := kind == "den" and Data.has_model("den_window")
	_piece("den_window" if own else "window", c, 0.0, Vector3.ONE if own else Vector3(w / 1.35, h / 1.65, 1))
	# the sun (or moon) outside: real light through real panes
	beam = SpotLight3D.new()
	beam.shadow_enabled = true
	beam.shadow_bias = 0.05
	beam.shadow_normal_bias = 1.0
	beam.shadow_blur = 0.8
	beam.light_cull_mask = 1                        # what stands inside a shelf (layer 2) is not reached by it
	beam.spot_range = 11.0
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
		var y1 := h / 2 - 0.08 - 0.21 * h * i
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
	pane.material_override.set_shader_parameter("dim", Vector2(w - 0.10, h - 0.10))
	pane.position = c + Vector3(0, 0, -0.165)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.add_child(pane)
	var cu: String = r.get("curtain", "")
	if cu != "" and Data.has_model(cu):
		var cl := Data.prop(cu)
		cl.position = c + Vector3(0, 0, 0.11)          # clear of the window sill
		cl.scale = Vector3(w / 1.35, h / 1.65, 1)
		parts.add_child(cl)

func _lights(id: String) -> void:
	if not Data.has_model(id): return
	var l := Data.prop(id)
	l.position = Vector3(0, HL, -D / 2 + (0.005 if kind != "nook" else 0.09))
	Data.no_shadow(l)
	parts.add_child(l)
	for g in [l] + l.find_children("*", "GeometryInstance3D", true, false): if g is GeometryInstance3D: g.lod_bias = 4.0      # small round bulbs go angular in the coarser mesh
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
	if kind == "nook": m.set_shader_parameter("right", NOOK_WALL)
	halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halos.position = Vector3(0, HL, l.position.z - 0.002)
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

# ------------------------------------------------------------------ things
func add_thing(d: Dictionary) -> Node3D:
	var id: String = d.id
	var n := Data.prop(id, FS)
	n.set_meta("d", d)
	n.set_meta("id", id)
	add_child(n)
	things.append(n)
	if Data.items[id].cat in ["rug", "poster", "card"] or id == "case_glass": Data.no_shadow(n)        # flat or glassy: only ragged edges
	n.set_meta("cast", n.cast_shadow)
	if lamp_of(id).size(): _wire(n)
	place(n)
	return n
## Puts a thing where its saved entry says. Small things stand on whatever is under them.
func place(n: Node3D) -> void:
	var d: Dictionary = n.get_meta("d")
	var id: String = d.id
	var b := Data.bounds(id)
	n.rotation = Vector3.ZERO
	n.set_meta("sup", null)
	if on_wall(d):
		if Data.items[id].cat == "card": n.scale = Vector3.ONE * FS
		n.position = Vector3(d.x, d.get("y", 3.45 if Data.items[id].cat == "hang" else 2.7), -D / 2 + 0.004)       # their backs are flat on the wall
		if kind == "nook" and Data.items[id].cat == "hang": n.position = Vector3(d.x, HL - 0.04 - b.end.y * FS, -D / 2 + 0.075)        # pots hang from the beam
	else:
		n.rotation.y = d.get("r", 0.0)
		n.position = Vector3(d.x, 0, d.z)
		if small(id):
			var s := support(d.x, d.z, d.get("y"), n)
			n.set_meta("sup", s.node)
			n.position.y = s.y
			_depth(n, s.node != null and s.gap < 5.0)
			if Data.items[id].cat == "card":                  # made to hang: standing, its lower edge is on the board
				n.scale = Vector3.ONE * FS * (clampf((float(s.gap) - 0.008) / b.size.y, 0.70, 1.0) if s.node else 1.0)      # and draws in a little under a low board
				n.position.y -= b.position.y * n.scale.y
		elif Data.items[id].cat != "rug": n.position.y = floor_y(d.x, d.z) * 0.4
		else: n.position.y = 0.0015 * (1 + things.find(n) % 6)        # two rugs may overlap without flicker
## What stands inside a shelf needs no shadow of its own and is not reached by the window's light: that halves its cost.
func _depth(n: Node3D, inside: bool) -> void:
	(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if inside else n.get_meta("cast")
	n.layers = 2 if inside else 1
	for c in n.get_children(): if c is VisualInstance3D: c.layers = n.layers

# ------------------------------------------------------------------ levels: desks, shelves, cases
## Things that may stand on furniture: trinkets, card packs, and plants in small pots.
static func small(id: String) -> bool:
	var c: String = Data.items[id].cat
	if c != "plant": return c in ["trinket", "card"]
	var b := Data.bounds(id)
	return b.size.y < 0.62 and maxf(b.size.x, b.size.z) < 0.50
static var _levels := {}
## The flat places of an item, lowest first, in model units: [{y, x0, x1, z0, z1, gap}]. gap: room up to the next board.
static func levels(id: String) -> Array:
	if _levels.has(id): return _levels[id]
	var it: Dictionary = Data.items[id]
	var r := []
	if it.get("tiers", []) is Array and not it.get("tiers", []).is_empty():
		for q in it.tiers: r.append({"y": float(q[0]), "x0": float(q[1]), "x1": float(q[2]), "z0": float(q[3]), "z1": float(q[4]), "gap": 9.0})
		r.sort_custom(func(a, b): return a.y < b.y)
		for a in r: for b in r:
			if b.y > a.y + 0.03 and b.x1 > a.x0 + 0.02 and b.x0 < a.x1 - 0.02: a.gap = minf(a.gap, b.y - a.y - 0.03)
	elif float(it.get("top", 0)) > 0 and Data.has_mesh(id):
		var b := Data.bounds(id)
		r.append({"y": float(it.top), "x0": b.position.x, "x1": b.end.x, "z0": b.position.z - 0.03, "z1": b.end.z + 0.03, "gap": 9.0})
	if Data.has_mesh(id): _levels[id] = r
	return r
## A thing's place in the room, whatever pop-in animation its node is playing.
func frame(n: Node3D) -> Transform3D: return Transform3D(Basis(Vector3.UP, n.rotation.y).scaled(Vector3.ONE * FS), n.position)
## What holds something at this spot: {node, lv, y, gap}. node is null for the floor. y0: the height it was put at, null in saves from before there were shelves.
static func held_by(n: Node) -> Node3D: return n.get_meta("sup") if n.has_meta("sup") else null       # what it stands on
func support(x: float, z: float, y0: Variant = null, skip: Node3D = null) -> Dictionary:
	var low: bool = y0 == null or float(y0) < 0.12
	var best := {"node": null, "lv": -1, "y": floor_y(x, z), "gap": 9.0}
	for o in things:
		if o == skip or not is_instance_valid(o): continue
		var id: String = o.get_meta("id")
		var L := levels(id)
		if L.is_empty(): continue
		var tiers: bool = Data.items[id].has("tiers")
		var p := frame(o).affine_inverse() * Vector3(x, 0, z)
		for i in L.size():
			var q: Dictionary = L[i]
			if p.x < q.x0 - 0.02 or p.x > q.x1 + 0.02 or p.z < q.z0 - 0.02 or p.z > q.z1 + 0.02: continue
			var y: float = o.position.y + q.y * FS
			if y <= best.y: continue
			if (low and not tiers) or y <= (0.0 if y0 == null else float(y0)) + 0.10: best = {"node": o, "lv": i, "y": y, "gap": q.gap}
	return best
func top_at(x: float, z: float, skip: Node3D = null) -> float: return support(x, z, null, skip).y
## Things standing on this one.
func riders(n: Node3D) -> Array: return things.filter(func(o): return is_instance_valid(o) and o.has_meta("sup") and is_same(Room.held_by(o), n))
## Moves or turns a piece with everything on it. change: edits its saved entry.
func shift(n: Node3D, change: Callable) -> void:
	var f := frame(n).affine_inverse()
	var R := riders(n).map(func(o): return [o, f * o.position, float(o.get_meta("d").get("r", 0.0)) - n.rotation.y])
	change.call()
	place(n)
	f = frame(n)
	for q in R:
		var d: Dictionary = q[0].get_meta("d")
		var p: Vector3 = f * (q[1] as Vector3)
		d.x = p.x
		d.z = p.z
		d.y = p.y - _foot(q[0]) + 0.005
		d.r = fposmod(q[2] + n.rotation.y, TAU)
		place(q[0])
func _foot(o: Node3D) -> float: return -Data.bounds(o.get_meta("id")).position.y * o.scale.y if Data.items[o.get_meta("id")].cat == "card" else 0.0
## After something was put away or moved: whatever lost its shelf drops to the next one below, or to the floor.
func settle(falling := true) -> void:
	for o in things:
		if not is_instance_valid(o) or not small(o.get_meta("id")) or on_wall(o.get_meta("d")): continue
		var d: Dictionary = o.get_meta("d")
		var was := o.position.y
		place(o)
		var now := o.position.y - _foot(o)
		if Room.held_by(o) == null and was - o.position.y > 0.10 and falling:
			var b := Data.bounds(d.id)
			d.z = maxf(d.z, -D / 2 + 0.10 + b.size.z * FS * 0.5)
			for i in 24:                                  # not inside the chair below
				if not _blocked(d.x, d.z, o): break
				d.z = minf(float(d.z) + 0.12, 1.7)
				if d.z >= 1.7: d.x = clampf(float(d.x) - 0.2 * signf(float(d.x) + 0.01), -2.0, 2.0)
			d.y = 0.0
			place(o)
			now = o.position.y
		if d.has("y") or Room.held_by(o) != null: d.y = now + 0.005 if Room.held_by(o) != null else 0.0
		if falling and was - o.position.y > 0.10 and is_inside_tree():
			var to := o.position.y
			o.position.y = was
			o.create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).tween_property(o, "position:y", to, 0.45)
func _blocked(x: float, z: float, skip: Node3D) -> bool:
	for o in things:
		if o == skip or not is_instance_valid(o) or on_wall(o.get_meta("d")) or Data.items[o.get_meta("id")].cat == "rug" or o.position.y > 0.12: continue
		var b := Data.bounds(o.get_meta("id")).grow(0.06)
		var p := frame(o).affine_inverse() * Vector3(x, 0, z)
		if p.x > b.position.x and p.x < b.end.x and p.z > b.position.z and p.z < b.end.z: return true
	return false
## Does it fit there? Tall things need headroom.
static func fits(id: String, q: Dictionary) -> bool: return Data.bounds(id).size.y * (0.72 if Data.items[id].cat == "card" else 1.0) <= float(q.gap) + 0.004
## Where a small thing goes when its foot is dragged to this point of the screen: the nearest level of anything, else {}.
func snap(n: Node3D, p: Vector2, cam: Camera3D, near := 75.0) -> Dictionary:
	var id: String = n.get_meta("id")
	var hw := minf(Data.bounds(id).size.x, Data.bounds(id).size.z) * 0.5
	var best := {}
	var bd := near
	var O := cam.project_ray_origin(p)
	var V := cam.project_ray_normal(p)
	for o in things:
		if o == n or not is_instance_valid(o): continue
		var L := levels(o.get_meta("id"))
		if L.is_empty(): continue
		var f := frame(o)
		var inv := f.affine_inverse()
		var a := inv * O
		var v := inv.basis * V
		for i in L.size():
			var q: Dictionary = L[i]
			if not fits(id, q): continue
			var mx := minf(hw, (q.x1 - q.x0) * 0.5)
			var mz := minf(hw, (q.z1 - q.z0) * 0.5)
			var at := Vector3((q.x0 + q.x1) * 0.5, q.y, (q.z0 + q.z1) * 0.5)
			if v.y < -0.001:                                   # how deep: where the finger's line meets the board
				var h: Vector3 = a + v * ((float(q.y) - a.y) / v.y)
				at.z = clampf(h.z, q.z0 + mz, q.z1 - mz)
			if absf(v.z) > absf(v.x) * 0.4: at.x = (a + v * ((at.z - a.z) / v.z)).x
			at.x = clampf(at.x, q.x0 + mx, q.x1 - mx)
			var w := f * at
			var s := cam.unproject_position(w).distance_to(p)
			if s < bd - 0.5 or (s < bd + 0.5 and best and w.distance_to(O) < best.far):
				bd = s
				best = {"node": o, "lv": i, "x": w.x, "y": w.y, "z": w.z, "far": w.distance_to(O)}
	return best
## Free places on every shelf and case, best first: [x, y, z]. For things taken out of the wardrobe.
func free_level(id: String, near_x := 0.0) -> Array:
	var hw := Data.bounds(id).size.x * 0.5
	var best := []
	var bd := 1e9
	for o in things:
		if not Data.items[o.get_meta("id")].has("tiers"): continue
		var L := levels(o.get_meta("id"))
		var R := riders(o).map(func(x): return [frame(o).affine_inverse() * x.position, Data.bounds(x.get_meta("id")).size.x * 0.5])
		for q in L:
			if not fits(id, q) or q.x1 - q.x0 < hw * 1.5: continue
			var x: float = q.x0 + hw
			while x <= q.x1 - hw + 0.001:
				var ok := true
				for r in R: if absf(r[0].y - q.y) < 0.06 and absf(r[0].x - x) < r[1] + hw + 0.012: ok = false
				if ok:
					var w := frame(o) * Vector3(x, q.y, lerpf(q.z0, q.z1, 0.55))
					var s := absf(w.x - near_x) + absf(w.y - 1.5) * 0.3
					if s < bd:
						bd = s
						best = [w.x, w.y, w.z]
					break
				x += 0.02
	return best
## Where on the wall things may hang, left to right, and how low.
func wall_span(id: String) -> Vector2: return Vector2(-W / 2 + 0.05, W / 2 - 0.05 if kind != "nook" or Data.items[id].cat == "hang" else NOOK_WALL - 0.08)
func wall_low() -> float: return PANEL + 0.06 if kind == "den" else 0.35
static var _hull := {}
## How high the floor is here: a rug has a thickness, and its own outline.
func floor_y(x: float, z: float) -> float:
	var y := 0.0
	for o in things:
		if not is_instance_valid(o) or Data.items[o.get_meta("id")].cat != "rug": continue
		var id := Data.mesh_of(o.get_meta("id"))
		if not _hull.has(id):
			var top := PackedVector2Array()
			for v in (Data.model(id).mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: if v.y > 0.02: top.append(Vector2(v.x, v.z))
			_hull[id] = Geometry2D.convex_hull(top)
		var p := frame(o).affine_inverse() * Vector3(x, 0, z)
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), _hull[id]): y = maxf(y, minf(Data.bounds(id).end.y, 0.045) * FS - 0.004)
	return y
func on_rug(x: float, z: float) -> bool: return floor_y(x, z) > 0.0

# ------------------------------------------------------------------ lamps
## Lamps from before there were lamps: [colour, reach in metres, bulb]
const OLD_LAMPS := {"lavalamp": ["c07cff", 1.35, [0, 0.25, 0.02]], "candelabra": ["ffb04e", 1.7, [0, 0.38, 0.03]]}
const MOST := 8                  # pools of light the shaders know
static var lit: Room             # the room that owns the lamp light just now
var lamps: Array[Node3D] = []
var hush_lamps := 1.0            # home turns this down when everybody sleeps
var _sent := []
## [colour, reach, bulb in model units], or nothing.
static func lamp_of(id: String) -> Array:
	var it: Dictionary = Data.items[id]
	if OLD_LAMPS.has(id): return [Color(OLD_LAMPS[id][0]), OLD_LAMPS[id][1], Vector3(OLD_LAMPS[id][2][0], OLD_LAMPS[id][2][1], OLD_LAMPS[id][2][2])]
	if not it.has("lamp"): return []
	var b := Data.bounds(id)
	var at := b.get_center() + Vector3(0, b.size.y * 0.22, 0) if it.cat != "poster" else b.get_center() + Vector3(0, 0, b.size.z * 0.5)
	if it.get("bulb") is Array and it.bulb.size() == 3: at = Vector3(it.bulb[0], it.bulb[1], it.bulb[2])
	return [Color(it.lamp[0]), float(it.lamp[1]), at]
func _wire(n: Node3D) -> void:
	var L := lamp_of(n.get_meta("id"))
	var m: ShaderMaterial = (n as MeshInstance3D).material_override.duplicate()
	n.material_override = m
	n.set_meta("lamp", L)
	n.set_meta("lv", 1.0 if int(n.get_meta("d").get("on", 1)) else 0.0)
	var h := Data.quad(1, 1, ShaderMaterial.new(), false)
	h.material_override.shader = load("res://shaders/glow.gdshader")
	h.material_override.set_shader_parameter("tint", L[0])
	h.material_override.set_shader_parameter("size", 0.42 + 0.26 * float(L[1]))
	h.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.set_meta("halo", true)
	n.add_child(h)
	h.position = L[2]
	n.set_meta("halo", h)
	lamps.append(n)
func is_lamp(n: Node3D) -> bool: return n != null and n.has_meta("lamp")
## Warm lamps throw honey light: paint keeps its own colour. Cold neon stays as it is.
static func honey(c: Color) -> Color: return c.lerp(Color("ffdcae"), 0.58) if c.r > c.b else c.lerp(Color.WHITE, 0.12)
func lamp_on(n: Node3D) -> bool: return int(n.get_meta("d").get("on", 1)) == 1
func toggle_lamp(n: Node3D) -> void:
	if not is_lamp(n): return
	var on := not lamp_on(n)
	n.get_meta("d").on = 1 if on else 0
	Sfx.play("key", 1.5 if on else 1.15, -3)
	Sfx.buzz(14, 0.3)
	State.note("lamp", on)
	State.touch()
## The lamp under a finger, or null.
func lamp_at(p: Vector2, cam: Camera3D) -> Node3D:
	var best: Node3D = null
	var bd := 1e9
	for n in lamps:
		if not is_instance_valid(n) or n.is_queued_for_deletion(): continue
		var f := frame(n)
		var bulb: Vector3 = f * (n.get_meta("lamp")[2] as Vector3)
		if cam.is_position_behind(bulb): continue
		var q := cam.unproject_position(bulb)
		var r := maxf(q.distance_to(cam.unproject_position(bulb + cam.global_basis.y * 0.26)), 52.0)
		var hit := p.distance_to(q) < r
		if not hit and Data.items[n.get_meta("id")].cat != "furn":        # small ones: anywhere on the lamp
			var b := Data.bounds(n.get_meta("id"))
			var R := Rect2(q, Vector2.ZERO)
			for i in 8: R = R.expand(cam.unproject_position(f * b.get_endpoint(i)))
			hit = R.grow(10).has_point(p)
		var far := p.distance_to(q)
		if hit and far < bd:
			bd = far
			best = n
	return best
## How strongly lamps show: full at night, cosy at sunset, a hint by day.
static func dark() -> float:
	var k := 1.0 - State.daylight()
	var grey := 0.12 if State.weather() in [2, 3, 4, 5] else 0.0
	return clampf(maxf(k, State.dusk() * 0.85) + grey, 0.0, 1.0)
func _shine(dt: float, now := false) -> void:
	if lit == null:                                         # the one that had the light is gone
		lit = self
		_sent = [null]
	if lit != self: return
	var L := []
	var k := dark()
	for i in range(lamps.size() - 1, -1, -1):
		var n := lamps[i]
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			lamps.remove_at(i)
			continue
		var want := 1.0 if lamp_on(n) else 0.0
		var lv: float = want if now else move_toward(n.get_meta("lv"), want, dt * (3.2 if want else 4.5))
		n.set_meta("lv", lv)
		var e := lv * lv * (3.0 - 2.0 * lv) * hush_lamps
		var a: Array = n.get_meta("lamp")
		(n as MeshInstance3D).material_override.set_shader_parameter("glow_up", e)
		preload("res://src/live.gd").power(n, e)          # live bulbs and wax
		var h: MeshInstance3D = n.get_meta("halo")
		h.visible = e > 0.01
		h.material_override.set_shader_parameter("power", e * lerpf(0.08, 0.27, k))
		if e > 0.01: L.append([frame(n) * (a[2] as Vector3), float(a[1]) * lerpf(0.90, 1.80, k), honey(a[0]), e * lerpf(0.16, 1.0, k)])
	L.sort_custom(func(a, b): return a[3] * a[1] > b[3] * b[1] if absf(a[3] * a[1] - b[3] * b[1]) > 0.001 else a[0].x < b[0].x)
	send_lamps(L)
## Hands the shaders their pools: [[place, reach, colour, strength]]. Only when something changed.
func send_lamps(L: Array) -> void:
	L = L.slice(0, MOST)
	if L == _sent: return
	_sent = L
	RenderingServer.global_shader_parameter_set("lamp_n", L.size())
	for i in L.size():
		var c: Color = (L[i][2] as Color).srgb_to_linear()
		RenderingServer.global_shader_parameter_set("lamp_p%d" % i, Vector4(L[i][0].x, L[i][0].y, L[i][0].z, L[i][1]))
		RenderingServer.global_shader_parameter_set("lamp_c%d" % i, Vector4(c.r, c.g, c.b, L[i][3]))
func _exit_tree() -> void:
	if lit == self:
		lit = null
		_sent = []
		RenderingServer.global_shader_parameter_set("lamp_n", 0)

# ------------------------------------------------------------------ opening the other rooms
static func is_open(k: String) -> bool: return k == "room" or bool(State.s.rooms[k].open)
## Pays for a room and furnishes it with a few things to start from. False: not enough coins.
static func unlock(k: String) -> bool:
	if is_open(k): return true
	if int(State.s.coins) < int(PRICE[k]): return false
	State.add_coins(-int(PRICE[k]))
	var r: Dictionary = State.s.rooms[k]
	r.open = true
	var S: Dictionary = STARTER[k]
	for q in ["wall", "floor", "curtain", "lights"]:
		for id in S.get(q, []):
			if Data.items.has(id) and Data.finished(id):
				r[q] = id
				if State.have(id) == 0: State.give(id)
				break
	for q in S.things:
		for id in q[0]:                                        # the first one that exists
			if not Data.items.has(id) or not Data.finished(id): continue
			var d: Dictionary = {"id": id}
			d.merge(q[1])
			State.give(id)
			r.things.append(d)
			break
	State.note("opened", k)
	State.save_now()
	return true
const STARTER := {
	"den": {"wall": ["wall_wood", "wall_brick"], "floor": ["floor_dark"], "curtain": ["cur_plaid"], "lights": ["light_warm"], "things": [
		[["rug_kilim", "rug_round"], {"x": 0.1, "z": 0.75, "r": 0.0}], [["desk_wood", "desk_study"], {"x": -0.95, "z": -1.10, "r": 0.0}],
		[["case_wood", "bookcase"], {"x": 1.55, "z": -1.28, "r": 0.0}], [["lamp_mushroom", "lavalamp"], {"x": -1.35, "z": -1.12, "y": 0.90, "r": 0.0}],
		[["lamp_arch"], {"x": 0.34, "z": -1.20, "r": 0.0}], [["shelf_e_wood"], {"x": 1.45, "y": 2.72}], [["succulent"], {"x": 1.30, "y": 2.74, "z": -1.45, "r": 0.0}], [["pouf_jute"], {"x": 1.75, "z": 0.05, "r": 0.0}]]},
	"nook": {"wall": ["wall_brick"], "floor": ["floor_wood"], "lights": ["light_warm"], "things": [
		[["planter"], {"x": 0.95, "z": -1.22, "r": 0.0}], [["pl_olive", "pl_monstera"], {"x": -1.95, "z": -1.05, "r": 0.0}], [["birdfeeder"], {"x": 1.95, "z": -0.95, "r": 0.0}],
		[["pl_ivy"], {"x": 0.25, "y": 3.45}], [["hammock", "bed_basket"], {"x": -1.30, "z": -0.10, "r": 0.20}]]}}

func find(cat: String) -> Node3D:
	for o in things:
		if Data.items[o.get_meta("id")].cat == cat: return o
	return null
func _process(dt: float) -> void:
	t += dt
	if sky: Screen.sky_now(sky)
	_shine(dt)
	var day := State.daylight()
	if halos: halos.material_override.set_shader_parameter("power", lerpf(0.30, 0.06, day))
	for m in glowing: m.set_shader_parameter("glow_up", dark())
	if fall:
		var now := State.weather()
		fall.visible = now in [2, 3, 5]
		fall.material_override.set_shader_parameter("kind", now)
		fall.material_override.set_shader_parameter("day", day)
	if pane:
		var w := State.weather()
		var g: ShaderMaterial = pane.material_override
		g.set_shader_parameter("rain", 1.0 if w == 2 or w == 5 else 0.0)
		g.set_shader_parameter("frost", 1.0 if w == 3 else 0.0)
		g.set_shader_parameter("day", day)
	for o in things:
		if is_instance_valid(o) and Data.items[o.get_meta("id")].cat == "plant": o.rotation.z = 0.016 * sin(t * 1.1 + o.position.x * 4.0)

## Where a cat lies in each bed: room metres from the bed's own middle, before its turn, already at furniture scale.
## World place = bed.position + Basis(Vector3.UP, bed.rotation.y) * pos
const BEDS := {"bed_basket": [Vector3(0, 0.205, 0), 0.46, "curl"], "bed_donut": [Vector3(0, 0.165, 0), 0.36, "curl"], "bed_canopy": [Vector3(0, 0.312, 0.05), 0.52, "curl"], "bed_goth": [Vector3(0.05, 0.322, 0.06), 0.40, "loaf"], "bed_bubble": [Vector3(0, 0.225, 0.08), 0.36, "curl"], "bed_futon": [Vector3(0.10, 0.318, 0), 0.38, "loaf"], "chair_leather": [Vector3(0, 0.343, 0.08), 0.38, "curl"], "beanbag": [Vector3(0, 0.300, 0.14), 0.36, "curl"], "papasan": [Vector3(0, 0.505, 0.05), 0.42, "curl"], "bed_cyber": [Vector3(0, 0.234, 0.05), 0.40, "curl"], "bed_coffin": [Vector3(0.12, 0.262, -0.02), 0.34, "curl"], "bed_ramp": [Vector3(0.04, 0.166, 0), 0.34, "curl"], "bed_cloud": [Vector3(0, 0.264, 0.06), 0.36, "curl"], "hammock": [Vector3(0.06, 0.345, 0), 0.32, "curl"]}
static func bed_spot(id: String) -> Dictionary:
	var b: Array = BEDS.get(id, BEDS.bed_basket)
	return {"pos": b[0] * FS, "r": b[1] * FS, "pose": b[2]}
## Seats a cat may climb to, lowest first, same frame as bed_spot: [{pos, r}]. Empty when nothing can be climbed.
const PERCH := {"cattree": [[Vector3(0.24, 0.672, 0.04), 0.17], [Vector3(-0.22, 1.162, -0.12), 0.19]], "bookcase": [[Vector3(0, 1.231, 0), 0.20]], "dresser_pink": [[Vector3(0.12, 0.615, 0.08), 0.20]], "desk_study": [[Vector3(0.05, 0.622, 0.02), 0.26]], "desk_wood": [[Vector3(0.44, 0.622, 0.02), 0.26], [Vector3(-0.44, 0.622, 0.02), 0.26]], "desk_goth": [[Vector3(0.44, 0.622, 0.02), 0.26], [Vector3(-0.44, 0.622, 0.02), 0.26]], "desk_skate": [[Vector3(0.44, 0.622, 0.02), 0.26], [Vector3(-0.44, 0.622, 0.02), 0.26]], "desk_cute": [[Vector3(0.44, 0.622, 0.02), 0.26], [Vector3(-0.44, 0.622, 0.02), 0.26]]}
## Is this seat free of things? A cat does not sit down in a computer.
func seat_clear(n: Node3D, i: int) -> bool:
	var P := perch(n.get_meta("id")) if n.has_meta("id") else []
	if i >= P.size(): return true
	var at: Vector3 = n.position + Basis(Vector3.UP, n.rotation.y) * (P[i].pos as Vector3)
	for o in things:
		if o == n or not is_instance_valid(o) or o.position.y < at.y - 0.12 or o.position.y > at.y + 0.5 or not (Data.items[o.get_meta("id")].cat in ["trinket", "card"]): continue
		var b := Data.bounds(o.get_meta("id"))
		var q := Basis(Vector3.UP, -o.rotation.y) * (at - o.position) / FS
		if Vector2(q.x - clampf(q.x, b.position.x, b.end.x), q.z - clampf(q.z, b.position.z, b.end.z)).length() * FS < float(P[i].r) * 0.62: return false
	return true
static func perch(id: String) -> Array:
	return PERCH.get(id, []).map(func(q): return {"pos": q[0] * FS, "r": q[1] * FS})

static var _pen: StandardMaterial3D
static func _pen_mat() -> StandardMaterial3D:
	if not _pen:
		_pen = StandardMaterial3D.new()
		_pen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pen.albedo_color = Color("1d1526")
	return _pen
## A painted picture of the room you are in (square, for backdrops). Drawn once, so it costs nothing afterwards.
static func picture(host: Node, px := 1280) -> Texture2D:
	if DisplayServer.get_name() == "headless": return null
	var v := SubViewport.new()
	v.size = Vector2i(px, px)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.positional_shadow_atlas_size = 1024
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(v)
	var s := Screen.new()
	s.back_z = -D / 2
	v.add_child(s)
	s.ui.get_parent().queue_free()
	s.set_process_unhandled_input(false)
	var r := Room.new()
	s.add_child(r)
	r.build(State.here().duplicate(true), State.s.where)
	s.aim(Vector3(0.0, 1.9, 7.4), Vector3(0.0, 1.75, -0.4), 38)
	for i in 3: await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	if is_instance_valid(v): v.queue_free()
	return ImageTexture.create_from_image(im) if im else null
