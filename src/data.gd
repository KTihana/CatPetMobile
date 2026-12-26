extends Node
## Shared tables, colours and 3D models. Models live in assets/models and load on first use.
var d: Dictionary
var items := {}            # id -> item
var by_cat := {}           # category -> [ids]
var gone := {}             # id -> price of things no longer in the game
var ramps := {}            # name -> [light, base, dark] Colors
var cats: Array
var stages := {}
var _mesh := {}
var pending: Array = []      # ids still waiting for a model; empty in a finished game
var prop_mat: ShaderMaterial
var line_mat: ShaderMaterial
const STAGES := ["kitten", "teen", "adult"]
const SLOTS := ["head", "face", "neck", "back", "body"]
const THEMES := {"space": "Starlight Pack", "spooky": "Moonlit Spooky Pack", "cutesy": "Sweetheart Pack", "comfy": "Cosy Pack", "plants": "Garden Pack", "fancy": "Fancy Pack"}

func _init() -> void:
	d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data.json"))
	cats = d.cats
	gone = d.get("gone", {})
	stages = d.stages
	if FileAccess.file_exists("res://assets/models/looks.json"): looks = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/looks.json"))
	for k in d.ramps:
		ramps[k] = [Color(d.ramps[k][0]), Color(d.ramps[k][1]), Color(d.ramps[k][2])]
	for it in d.items:
		items[it.id] = it
		if not by_cat.has(it.cat): by_cat[it.cat] = []
		if not finished(it.id):                     # planned, but its model is not built yet: kept out of shops and shelves
			pending.append(it.id)
			continue
		by_cat[it.cat].append(it.id)
	var img := Image.create(d.order.size(), 3, false, Image.FORMAT_RGBF)
	for i in d.order.size():
		for s in 3:
			img.set_pixel(i, s, ramps[d.order[i]][s])
	line_mat = ShaderMaterial.new()
	line_mat.shader = load("res://shaders/outline.gdshader")
	prop_mat = ShaderMaterial.new()
	prop_mat.shader = load("res://shaders/prop.gdshader")
	prop_mat.set_shader_parameter("ramps", ImageTexture.create_from_image(img))
	prop_mat.next_pass = line_mat

## Painted models from Blender: assets/models/<id>.glb with paint_<id>.png.
var _models := {}
func finished(id: String) -> bool:
	var it: Dictionary = items[id]
	if it.cat in ["wall", "floor"]: return has_tile(id) or SURF.has(id)
	if has_model(mesh_of(id)): return ResourceLoader.exists("res://assets/models/paint_%s.png" % id)          # a model without its paint would be a black shape
	return has_model(id + "_adult_std") or (it.cat in ["food", "fish", "toy", "bowl", "lights", "curtain"] and not it.has("only"))
## Colour variants share a model: item field "mesh" names it, paint_<own id>.png is the new coat of paint.
func mesh_of(id: String) -> String: return items[id].mesh if items.has(id) and items[id].has("mesh") else id
func has_model(id: String) -> bool: return ResourceLoader.exists("res://assets/models/%s.glb" % twin(id))
## Clothes cut to size share models as well: robe_slyth_teen_std is robe_gryff_teen_std in another paint.
func twin(id: String) -> String:
	var at := id.rfind("_", id.rfind("_") - 1)
	if at < 1: return id
	var it: Dictionary = items.get(id.left(at), {})
	return String(it.mesh) + id.substr(at) if it.has("mesh") and it.has("fits") else id
func model(id: String) -> Dictionary:             # {mesh, skin, rest: bone -> Transform3D, bones, parents}
	id = twin(id)
	if _models.has(id): return _models[id]
	var s: Node = (load("res://assets/models/%s.glb" % id) as PackedScene).instantiate()
	var mi: MeshInstance3D = s if s is MeshInstance3D else s.find_children("*", "MeshInstance3D", true, false)[0]
	var o := {"mesh": mi.mesh, "skin": mi.skin}
	var sk := s.find_children("*", "Skeleton3D", true, false)
	if sk.size():
		var k: Skeleton3D = sk[0]
		o.bones = []
		o.parents = []
		o.rest = []
		for i in k.get_bone_count():
			o.bones.append(k.get_bone_name(i))
			o.parents.append(k.get_bone_parent(i))
			o.rest.append(k.get_bone_rest(i))
	s.free()
	_models[id] = o
	return o
var ink_skin: ShaderMaterial
var ink_packed: ShaderMaterial
func ink(skinned: bool, width := 0.0036) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ink.gdshader")
	m.set_shader_parameter("packed", not skinned)
	m.set_shader_parameter("width", width)
	return m
var _paints := {}
## Lets go of models and paintings nobody is showing; they load again when needed.
func trim() -> void:
	_models.clear()
	_paints.clear()
## The paint of a model; gloss and glow come from assets/models/looks.json.
func paint(id: String, tex := "", skinned := false) -> ShaderMaterial:
	var key := "%s|%s|%s" % [id, tex, skinned]
	if _paints.has(key): return _paints[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/painted.gdshader")
	m.set_shader_parameter("paint", load("res://assets/models/paint_%s.png" % (tex if tex != "" else id)))
	var k: Dictionary = looks.get(tex if tex != "" else id, {})
	for q in k: if q != "ink": m.set_shader_parameter(q, k[q])
	m.next_pass = ink(skinned, float(k.get("ink", 0.0034 if skinned else 0.0026)))
	_paints[key] = m
	return m
var looks := {}
func col(n: String, s := 1) -> Color: return ramps[n][s]
func lin(n: String, s := 1) -> Vector3:
	var c: Color = ramps[n][s]
	return Vector3(c.r, c.g, c.b)
func ramp3(n: String) -> PackedVector3Array: return PackedVector3Array([lin(n, 0), lin(n, 1), lin(n, 2)])
func item_name(id: String) -> String: return items[id].name if items.has(id) else id
func has_mesh(id: String) -> bool: return has_model(mesh_of(id))
func bounds(id: String) -> AABB:
	id = mesh_of(id)
	return (model(id).mesh as ArrayMesh).get_aabb() if has_model(id) else AABB()

func prop(id: String, sc := 1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var ms := mesh_of(id)
	if has_model(ms):
		n.mesh = model(ms).mesh
		n.material_override = paint(ms, id)
		preload("res://src/live.gd").add(n, id)
	else: push_error("No model called " + id)
	n.scale = Vector3.ONE * sc
	return n

## Clothes on their own, for shops and presents: cut to size, or in the grown-up fit.
func worn(id: String) -> String: return id if has_model(id) else id + "_adult_std"
## A prop with its own material, for flashes and tints.
func prop_tinted(id: String, sc := 1.0) -> MeshInstance3D:
	var n := prop(id, sc)
	n.material_override = n.material_override.duplicate() if n.material_override else prop_mat.duplicate()
	return n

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

## A painted floor or wall piece: rect in wall metres, so neighbouring pieces line up.
var tiles := {}
func tiled(id: String, r: Rect2) -> MeshInstance3D:
	if tiles.is_empty(): tiles = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/tiles.json"))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var k: float = 1.0 / tiles[id]
	var p := [Vector2(r.position.x, r.end.y), r.end, Vector2(r.end.x, r.position.y), r.position]
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array(p.map(func(v): return Vector3(v.x, v.y, 0)))
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array(p.map(func(v): return Vector2(v.x, -v.y) * k))
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color(1, 0, 0), Color(1, 0, 0), Color(1, 0, 0), Color(1, 0, 0)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var n := MeshInstance3D.new()
	n.mesh = m
	var key := "tile|" + id
	if not _paints.has(key):
		var t := ShaderMaterial.new()
		t.shader = load("res://shaders/painted.gdshader")
		t.set_shader_parameter("paint", load("res://assets/models/tile_%s.png" % id))
		_paints[key] = t
	n.material_override = _paints[key]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
func has_tile(id: String) -> bool: return ResourceLoader.exists("res://assets/models/tile_%s.png" % id)

## This and everything under it throws no shadow: for thin, flat, glassy or glowing things, which only make ragged ones.
func no_shadow(n: Node) -> void:
	if n is GeometryInstance3D: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children(): no_shadow(c)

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
		s.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, skip_vertex_transform;\nvoid vertex(){VERTEX=(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz*0.9975;NORMAL=vec3(0.0,0.0,1.0);}\nvoid fragment(){float l=length(UV-0.5)*2.0;float w=fwidth(l);ALBEDO=vec3(0.18,0.10,0.235);ALPHA=(1.0-smoothstep(1.0-w*1.5,1.0,l))*0.30;}"
		_shadow_mat = ShaderMaterial.new()
		_shadow_mat.shader = s
	var q := quad(r * 2.0, r * 2.0, _shadow_mat, false)
	q.rotation.x = -PI / 2
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
