extends RefCounted
## Moving parts that belong to a prop wherever it is shown: the wax in the lava lamp, the snow in the globe.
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
static func add(n: Node3D, id: String) -> void:
	match id:
		"lavalamp": _add(n, _glass(), mat("lava"))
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
