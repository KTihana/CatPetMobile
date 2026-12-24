extends Node
## Shared tables, colours and 3D models. Models are built on first use from assets/meshes.bin.
var d: Dictionary
var items := {}            # id -> item
var by_cat := {}           # category -> [ids]
var ramps := {}            # name -> [light, base, dark] Colors
var cats: Array
var stages := {}
var _index: Dictionary
var _bin: PackedByteArray
var _mesh := {}
var _cat_mesh := {}
var prop_mat: ShaderMaterial
var line_mat: ShaderMaterial
var cat_line: ShaderMaterial
const STAGES := ["kitten", "teen", "adult"]
const SLOTS := ["head", "face", "neck", "back", "body"]
const THEMES := {"space": "Starlight Pack", "spooky": "Moonlit Spooky Pack", "cutesy": "Sweetheart Pack", "comfy": "Cosy Pack", "plants": "Garden Pack", "fancy": "Fancy Pack"}

func _init() -> void:
	d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data.json"))
	_index = JSON.parse_string(FileAccess.get_file_as_string("res://assets/meshes.json"))
	_bin = FileAccess.get_file_as_bytes("res://assets/meshes.bin")
	cats = d.cats
	stages = d.stages
	for k in d.ramps:
		ramps[k] = [Color(d.ramps[k][0]), Color(d.ramps[k][1]), Color(d.ramps[k][2])]
	for it in d.items:
		items[it.id] = it
		if not by_cat.has(it.cat): by_cat[it.cat] = []
		by_cat[it.cat].append(it.id)
	var img := Image.create(d.order.size(), 3, false, Image.FORMAT_RGBF)
	for i in d.order.size():
		for s in 3:
			img.set_pixel(i, s, ramps[d.order[i]][s])
	line_mat = ShaderMaterial.new()
	line_mat.shader = load("res://shaders/outline.gdshader")
	cat_line = line_mat.duplicate()
	cat_line.set_shader_parameter("smooth_custom", false)
	prop_mat = ShaderMaterial.new()
	prop_mat.shader = load("res://shaders/prop.gdshader")
	prop_mat.set_shader_parameter("ramps", ImageTexture.create_from_image(img))
	prop_mat.next_pass = line_mat

func col(n: String, s := 1) -> Color: return ramps[n][s]
func lin(n: String, s := 1) -> Vector3:
	var c: Color = ramps[n][s]
	return Vector3(c.r, c.g, c.b)
func ramp3(n: String) -> PackedVector3Array: return PackedVector3Array([lin(n, 0), lin(n, 1), lin(n, 2)])
func item_name(id: String) -> String: return items[id].name if items.has(id) else id
func has_mesh(id: String) -> bool: return _index.has(id)
func bounds(id: String) -> AABB:
	var m: Dictionary = _index[id]
	var lo := Vector3(m.lo[0], m.lo[1], m.lo[2])
	return AABB(lo, Vector3(m.hi[0], m.hi[1], m.hi[2]) - lo)

func _v3(o: int, n: int) -> PackedVector3Array: return _bin.slice(o, o + n * 12).to_vector3_array()
func _f(o: int, n: int) -> PackedFloat32Array: return _bin.slice(o, o + n * 4).to_float32_array()
func _i(o: int, n: int) -> PackedInt32Array: return _bin.slice(o, o + n * 4).to_int32_array()

func mesh(id: String) -> ArrayMesh:
	if _mesh.has(id): return _mesh[id]
	var m: Dictionary = _index[id]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v3(m.pos, m.n)
	a[Mesh.ARRAY_NORMAL] = _v3(m.nrm, m.n)
	a[Mesh.ARRAY_TEX_UV] = _bin.slice(m.uv, m.uv + int(m.n) * 8).to_vector2_array()
	a[Mesh.ARRAY_CUSTOM0] = _f(m.sn, int(m.n) * 3)
	a[Mesh.ARRAY_INDEX] = _i(m.idx, m.i)
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	r.surface_set_material(0, prop_mat)
	_mesh[id] = r
	return r

func prop(id: String, sc := 1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh(id)
	n.scale = Vector3.ONE * sc
	return n

## A prop with its own material, for flashes and tints.
func prop_tinted(id: String, sc := 1.0) -> MeshInstance3D:
	var n := prop(id, sc)
	n.material_override = prop_mat.duplicate()
	return n

## The same model with some palette rows swapped.
func recolored(id: String, swap: Dictionary, sc := 1.0) -> MeshInstance3D:
	var a := mesh(id).surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in uv.size():
		var k: String = d.order[int(uv[i].x + 0.5)] if int(uv[i].x + 0.5) < d.order.size() else ""
		if swap.has(k): uv[i].x = d.order.find(swap[k])
	a[Mesh.ARRAY_TEX_UV] = uv
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	r.surface_set_material(0, prop_mat)
	var n := MeshInstance3D.new()
	n.mesh = r
	n.scale = Vector3.ONE * sc
	return n

func cat_mesh(stage: String, variant: String) -> Dictionary:
	var id := "cat_%s_%s" % [stage, variant]
	if _cat_mesh.has(id): return _cat_mesh[id]
	var m: Dictionary = _index[id]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v3(m.pos, m.n)
	a[Mesh.ARRAY_NORMAL] = _v3(m.nrm, m.n)
	a[Mesh.ARRAY_CUSTOM0] = _f(m.cu, int(m.n) * 4)
	a[Mesh.ARRAY_BONES] = _i(m.bone, int(m.n) * 4)
	a[Mesh.ARRAY_WEIGHTS] = _f(m.wt, int(m.n) * 4)
	a[Mesh.ARRAY_INDEX] = _i(m.idx, m.i)
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var f := _f(m.inv, int(m.bones) * 12)
	var sk := Skin.new()
	for b in int(m.bones):
		var o := b * 12
		sk.add_bind(b, Transform3D(Vector3(f[o], f[o + 1], f[o + 2]), Vector3(f[o + 3], f[o + 4], f[o + 5]), Vector3(f[o + 6], f[o + 7], f[o + 8]), Vector3(f[o + 9], f[o + 10], f[o + 11])))
	_cat_mesh[id] = {"mesh": r, "skin": sk, "bones": int(m.bones)}
	return _cat_mesh[id]

const SURF := {"wall_stripe": [0, "pink", 0, "white", 0, "pink", 1], "wall_heart": [1, "pink", 0, "pink", 1, "white", 0], "wall_night": [2, "navy", 1, "yellow", 1, "gold", 1], "wall_leaf": [3, "mint", 0, "green", 0, "mint", 1], "wall_ging": [4, "sky", 0, "blue", 0, "sky", 1], "wall_bat": [5, "plum", 1, "plum", 0, "plum", 2], "wall_grid": [6, "cream", 0, "sky", 0, "sky", 1], "wall_lilac": [7, "lilac", 0, "white", 0, "lilac", 1], "wall_snow": [8, "red", 1, "white", 0, "red", 0], "wall_brick": [9, "rust", 0, "rust", 1, "cream", 1], "wall_paint": [10, "cream", 0, "cream", 0, "cream", 0],
	"floor_wood": [20, "wood", 0, "wood", 1, "brown", 1], "floor_check": [21, "white", 0, "pink", 0, "pink", 0], "floor_tile": [22, "mint", 1, "mint", 0, "mint", 0], "floor_carpet": [23, "lilac", 1, "lilac", 0, "purple", 0], "floor_stone": [24, "grey", 1, "grey", 0, "grey", 2], "floor_dark": [20, "dkwood", 1, "dkwood", 0, "dkwood", 2], "floor_grass": [25, "green", 1, "lime", 1, "lime", 1], "floor_space": [26, "night", 1, "night", 0, "sky", 0]}
func surface(id: String, shade := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/surface.gdshader")
	var s: Array = SURF[id]
	m.set_shader_parameter("pat", s[0])
	m.set_shader_parameter("a", lin(s[1], s[2]))
	m.set_shader_parameter("b", lin(s[3], s[4]))
	m.set_shader_parameter("k", lin(s[5], s[6]))
	m.set_shader_parameter("shade", shade)
	return m

## Flat rectangle with UVs in room units.
func quad(w: float, h: float, mat: Material, uv_unit := true) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var u := w if uv_unit else 1.0
	var v := h if uv_unit else 1.0
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-w / 2, h / 2, 0), Vector3(w / 2, h / 2, 0), Vector3(w / 2, -h / 2, 0), Vector3(-w / 2, -h / 2, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(u, 0), Vector2(u, v), Vector2(0, v)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	return n

var _shadow_mat: ShaderMaterial
func blob_shadow(r: float) -> MeshInstance3D:
	if not _shadow_mat:
		var s := Shader.new()
		s.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never;\nvoid fragment(){float l=length(UV-0.5)*2.0;float w=fwidth(l);ALBEDO=vec3(0.18,0.10,0.235);ALPHA=(1.0-smoothstep(1.0-w*1.5,1.0,l))*0.30;}"
		_shadow_mat = ShaderMaterial.new()
		_shadow_mat.shader = s
	var q := quad(r * 2.0, r * 2.0, _shadow_mat, false)
	q.rotation.x = -PI / 2
	return q

## Simple solid shapes in palette colours, for things the recipes don't cover.
func solid(kind: String, ramp: String, size: Vector3) -> MeshInstance3D:
	var key := "%s|%s" % [kind, ramp]
	if not _mesh.has(key):
		var p: PrimitiveMesh
		match kind:
			"box": p = BoxMesh.new()
			"ball":
				p = SphereMesh.new()
				p.radial_segments = 24
				p.rings = 14
			"cyl":
				p = CylinderMesh.new()
				p.radial_segments = 28
			"cone":
				p = CylinderMesh.new()
				p.top_radius = 0.0
				p.radial_segments = 24
		var a := p.get_mesh_arrays()
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv := PackedVector2Array()
		var cu := PackedFloat32Array()
		var ri: int = d.order.find(ramp)
		for i in vs.size():
			uv.append(Vector2(ri, 0))
			var n := ns[i] if kind == "ball" else vs[i].normalized() if kind == "box" else (Vector3(vs[i].x, 0, vs[i].z).normalized() + Vector3(0, signf(vs[i].y), 0)).normalized()
			cu.append_array([n.x, n.y, n.z])
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = vs
		b[Mesh.ARRAY_NORMAL] = ns
		b[Mesh.ARRAY_TEX_UV] = uv
		b[Mesh.ARRAY_CUSTOM0] = cu
		b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		var r := ArrayMesh.new()
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		r.surface_set_material(0, prop_mat)
		_mesh[key] = r
	var o := MeshInstance3D.new()
	o.mesh = _mesh[key]
	o.scale = size
	return o
