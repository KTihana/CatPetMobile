extends Node3D
## A poured stream. It is worked out afresh every frame from the very point it leaves, so it can never start beside the spout,
## and it is thrown just so that it lands inside the bowl.
const N := 16
const M := 9
const G := 9.0
var from := Vector3.ZERO          # the lip, in the world
var land := Vector3.ZERO          # where it meets the water
var full := 0.0                   # how thick, 0..1
var down := 0.0                   # how far the first drop has fallen, 0..1
var secs := 0.3
var t := 0.0
var skin: MeshInstance3D
var ink: MeshInstance3D
var rings: Array[MeshInstance3D] = []
func _init() -> void:
	skin = _part()
	ink = _part()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.albedo_color = Color("0e0a14")
	ink.material_override = m
	for i in 3:                                     # ripples where it lands
		var r := MeshInstance3D.new()
		var q := TorusMesh.new()
		q.inner_radius = 0.90
		q.outer_radius = 1.0
		q.rings = 28
		q.ring_segments = 5
		r.mesh = q
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
		rings.append(r)
func _part() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = ImmediateMesh.new()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 2.0
	add_child(n)
	return n
func colours(col: Color, hi: Color, low: Color) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pour.gdshader")
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("hi", hi)
	m.set_shader_parameter("low", low)
	skin.material_override = m
	var w := StandardMaterial3D.new()
	w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	w.albedo_color = hi
	for r in rings: r.material_override = w
## The path: point k (0..1) of the fall.
func at(k: float) -> Vector3:
	var s := secs * k
	var h := from.y - land.y
	var v0 := 0.35
	return Vector3(lerpf(from.x, land.x, k), from.y - (v0 * s + 0.5 * _g(h, v0) * s * s), lerpf(from.z, land.z, k))
func _g(h: float, v0: float) -> float: return 2.0 * (h - v0 * secs) / (secs * secs)
func wide(k: float) -> float: return 0.034 * full * lerpf(1.0, 0.62, sqrt(k)) * (1.0 + 0.10 * sin(k * 9.0 - t * 30.0) * k)
## on: water is leaving the lip. c is the middle of the water in the bowl, r how far from it the stream may land.
func pour(dt: float, on: bool, lip: Vector3, c: Vector3, r: float, push: Vector3) -> void:
	t += dt
	from = lip
	full = move_toward(full, 1.0 if on else 0.0, dt * (5.0 if on else 7.0))
	visible = full > 0.02 and from.y > c.y + 0.04
	if not visible:
		down = 0.0
		return
	var h := from.y - c.y
	secs = (sqrt(0.35 * 0.35 + 2.0 * G * h) - 0.35) / G
	down = minf(1.0, down + dt / secs)
	var off := (lip + push - c) * Vector3(1, 0, 1)            # it wants to fall a hand's breadth ahead of the lip
	land = c + off.limit_length(r)
	land.y = c.y
	_tube(skin, 0.0)
	_tube(ink, 0.0095)
	for i in 3:
		var k := fposmod(t * 1.5 + i / 3.0, 1.0)
		rings[i].visible = down >= 1.0
		var e := r * 1.5 - (land - c).length()                # ripples stop at the side of the bowl
		rings[i].position = land + Vector3(0, 0.004 + 0.001 * i, 0)
		var z := lerpf(0.035, maxf(0.05, minf(0.15, e)), k)
		rings[i].scale = Vector3(z, 0.05 * (1.0 - k) + 0.003, z)
func _tube(n: MeshInstance3D, fat: float) -> void:
	var im: ImmediateMesh = n.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var P: Array[Vector3] = []
	var R: Array[float] = []
	var cap := []
	for i in N + 1:
		var k := down * i / N
		P.append(at(k))
		R.append((wide(k) + fat * minf(1.0, full * 2.0)) * (1.0 if down >= 1.0 else sqrt(clampf((N - i) / 3.0, 0.0, 1.0)) * 0.9 + 0.1))
	var up := (P[0] - P[1]).normalized()              # a round top, tucked into the spout
	for j in M:
		var x := up.cross(Vector3.BACK).normalized()
		var z := x.cross(up)
		var a0 := TAU * j / M
		var a1 := TAU * (j + 1) / M
		for v in [[P[0] + up * R[0] * 0.6, up], [P[0] + (x * cos(a1) - z * sin(a1)) * R[0], x * cos(a1) - z * sin(a1)], [P[0] + (x * cos(a0) - z * sin(a0)) * R[0], x * cos(a0) - z * sin(a0)]]:
			cap.append(v)
	for i in N:
		var d0 := (P[mini(i + 1, N)] - P[maxi(i - 1, 0)]).normalized()
		var d1 := (P[mini(i + 2, N)] - P[i]).normalized()
		for j in M:
			var q := []
			for w in [[i, j, d0], [i, j + 1, d0], [i + 1, j + 1, d1], [i + 1, j, d1]]:
				var x := (w[2] as Vector3).cross(Vector3.BACK).normalized()
				var z := x.cross(w[2])
				var a: float = TAU * w[1] / M
				var u: Vector3 = x * cos(a) + z * sin(a)
				q.append([P[w[0]] + u * R[w[0]], u, Vector2(float(w[1]) / M, P[0].y - P[w[0]].y)])
			for o in [0, 1, 2, 0, 2, 3]:
				im.surface_set_normal(q[o][1])
				im.surface_set_uv(q[o][2])
				im.surface_add_vertex(q[o][0])
	for v in cap:
		im.surface_set_normal(v[1])
		im.surface_set_uv(Vector2.ZERO)
		im.surface_add_vertex(v[0])
	im.surface_end()
