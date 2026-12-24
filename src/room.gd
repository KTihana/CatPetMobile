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
var bulbs: Array[MeshInstance3D] = []
var t := 0.0

static func hung(id: String) -> bool: return Data.items[id].cat in ["poster", "shelf", "hang"]
func build(r: Dictionary) -> Room:
	data = r
	for c in get_children(): c.queue_free()
	things.clear()
	bulbs.clear()
	parts = Node3D.new()
	add_child(parts)
	var back := Data.quad(W, H, Data.surface(r.wall))
	back.position = Vector3(0, H / 2, -D / 2)
	parts.add_child(back)
	for s in [-1, 1]:
		var w := Data.quad(D + 4.0, H, Data.surface(r.wall, 0.86))
		w.position = Vector3(s * W / 2, H / 2, 2.0)
		w.rotation.y = -s * PI / 2
		parts.add_child(w)
	var fl := Data.quad(W, D + 4.0, Data.surface(r.floor))
	fl.rotation.x = -PI / 2
	fl.position = Vector3(0, 0, 2.0)
	parts.add_child(fl)
	for b in [[Vector3(W, 0.16, 0.06), Vector3(0, 0.08, -D / 2 + 0.03), 0.0], [Vector3(D + 2, 0.16, 0.06), Vector3(-W / 2 + 0.03, 0.08, 1.0), PI / 2], [Vector3(D + 2, 0.16, 0.06), Vector3(W / 2 - 0.03, 0.08, 1.0), PI / 2]]:
		var s := Data.solid("box", "white", b[0])
		s.position = b[1]
		s.rotation.y = b[2]
		parts.add_child(s)
	_window(r)
	if r.get("lights", "") != "": _lights(r.lights)
	for d in r.things: add_thing(d)
	return self

func _window(r: Dictionary) -> void:
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/sky.gdshader")
	sky.set_shader_parameter("aspect", WIN.size.x / WIN.size.y)
	sky.set_shader_parameter("horizon", 0.14)
	var q := Data.quad(WIN.size.x, WIN.size.y, sky, false)
	var c := Vector3(WIN.position.x + WIN.size.x / 2, WIN.position.y + WIN.size.y / 2, -D / 2 + 0.02)
	q.position = c
	parts.add_child(q)
	var w := WIN.size.x; var h := WIN.size.y
	for b in [[Vector3(w + 0.22, 0.11, 0.12), Vector3(0, h / 2 + 0.05, 0)], [Vector3(w + 0.36, 0.12, 0.26), Vector3(0, -h / 2 - 0.05, 0.05)], [Vector3(0.11, h + 0.1, 0.12), Vector3(-w / 2 - 0.05, 0, 0)], [Vector3(0.11, h + 0.1, 0.12), Vector3(w / 2 + 0.05, 0, 0)], [Vector3(0.05, h, 0.07), Vector3.ZERO], [Vector3(w, 0.05, 0.07), Vector3(0, 0.12, 0)]]:
		var s := Data.solid("box", "white", b[0])
		s.position = c + b[1] + Vector3(0, 0, 0.05)
		parts.add_child(s)
	var cu: String = r.get("curtain", "")
	if cu != "":
		var rp: String = {"cur_pink": "pink", "cur_mint": "mint", "cur_navy": "navy", "cur_red": "red", "cur_plum": "plum"}[cu]
		var rod := Data.solid("cyl", "gold", Vector3(0.05, w + 1.0, 0.05))
		rod.rotation.z = PI / 2
		rod.position = c + Vector3(0, h / 2 + 0.24, 0.17)
		parts.add_child(rod)
		for s in [-1, 1]:
			for i in 4:
				var f := Data.solid("cyl", rp, Vector3(0.17, h + 0.42 - i * 0.02, 0.15))
				f.position = c + Vector3(s * (w / 2 + 0.30 - i * 0.12), 0.02, 0.17 + 0.03 * (i % 2))
				f.set_meta("sway", s * (0.02 + 0.006 * i))
				parts.add_child(f)
			var tie := Data.solid("cyl", "gold", Vector3(0.56, 0.05, 0.22))
			tie.position = c + Vector3(s * (w / 2 + 0.12), -0.25, 0.18)
			parts.add_child(tie)

func _lights(id: String) -> void:
	var n := 13
	var last := Vector3.INF
	for i in n:
		var k := float(i) / (n - 1)
		var p := Vector3(lerpf(-W / 2 + 0.1, W / 2 - 0.1, k), HL - 0.28 * absf(sin(k * PI * 3.0)), -D / 2 + 0.14)
		if last != Vector3.INF:
			var l := Data.solid("cyl", "forest" if id == "light_leafy" else "plum", Vector3(0.025, p.distance_to(last), 0.025))
			l.position = (p + last) / 2
			l.rotation.z = atan2(-(p - last).x, (p - last).y)
			parts.add_child(l)
		last = p
		var b: MeshInstance3D
		match id:
			"light_star": b = Data.prop("ic_star", 0.26)
			"light_pump": b = Data.prop("jack", 0.85)
			"light_leafy": b = Data.solid("ball", ["green", "lime", "forest"][i % 3], Vector3(0.26, 0.15, 0.08))
			"light_rain": b = Data.solid("ball", ["rose", "yellow", "lime", "sky", "purple"][i % 5], Vector3.ONE * 0.15)
			_: b = Data.solid("ball", "glow", Vector3.ONE * 0.14)
		b.position = p - Vector3(0, 0.10 if id != "light_pump" else 0.26, -0.02)
		b.set_meta("bulb", i)
		parts.add_child(b)
		bulbs.append(b)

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
		"poster": n.position = Vector3(d.x, d.get("y", 2.9), -D / 2 + 0.06)
		"shelf": n.position = Vector3(d.x, d.get("y", 2.6), -D / 2 + 0.17)
		"hang": n.position = Vector3(d.x, HL + 0.25, clampf(d.get("z", -1.0), -1.3, 0.2))
		_:
			n.rotation.y = d.get("r", 0.0)
			n.position = Vector3(d.x, 0, d.z)
			if Data.items[id].cat == "trinket":           # small things sit on whatever is under them
				n.position.y = top_at(d.x, d.z, n)
func top_at(x: float, z: float, skip: Node3D = null) -> float:
	for o in things:
		if o == skip or not is_instance_valid(o): continue
		var it: Dictionary = Data.items[o.get_meta("id")]
		if it.cat == "furn" and float(it.get("top", 0)) > 0:
			var b := Data.bounds(o.get_meta("id"))
			var l := o.global_transform.affine_inverse() * (global_transform * Vector3(x, 0, z)) if o.is_inside_tree() else o.transform.affine_inverse() * Vector3(x, 0, z)
			if l.x > b.position.x and l.x < b.end.x and l.z > b.position.z - 0.05 and l.z < b.end.z + 0.05: return float(it.top) * FS + 0.02
	return 0.02 if on_rug(x, z) else 0.0
func on_rug(x: float, z: float) -> bool:
	for o in things:
		if Data.items[o.get_meta("id")].cat == "rug" and Vector2(o.position.x - x, o.position.z - z).length() < 1.1: return true
	return false
func find(cat: String) -> Node3D:
	for o in things:
		if Data.items[o.get_meta("id")].cat == cat: return o
	return null
func _process(dt: float) -> void:
	t += dt
	Screen.sky_now(sky)
	for i in bulbs.size():
		var b := bulbs[i]
		b.visible = true
		b.scale = b.scale.lerp(b.scale, 1)
		b.rotation.z = 0.08 * sin(t * 1.3 + i)
	for c in parts.get_children():
		if c.has_meta("sway"): c.rotation.z = c.get_meta("sway") * sin(t * 0.9 + c.position.x * 3.0)
	for o in things:
		var c: String = Data.items[o.get_meta("id")].cat
		if c in ["plant", "hang"] and is_instance_valid(o): o.rotation.z = 0.016 * sin(t * 1.1 + o.position.x * 4.0)
