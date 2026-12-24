class_name Cat3D
extends Node3D
## One living cat: skeleton, coat, face and clothes. Faces +Z.
const NB := 9
const NL := 7
const NT := 11
var kind := 0
var stage := 2
var wear := {}
var S: Dictionary
var skel: Skeleton3D
var body: MeshInstance3D
var mat: ShaderMaterial
var gear := {}                    # slot -> node
var shadow: MeshInstance3D
var anim := "sit"
var phase := 0.0
var speed := 1.0
var free_phase := true            # false: walking and running follow the ground covered
var pose: Poses.Pose
var _from: Poses.Pose
var _blend := 1.0
var _blend_t := 0.22
var air_k := -1.0                 # 0..5 while jumping
var mood := "open"                # open happy angry sad wide sleep
var mouth := 0.0                  # 0 shut .. 1 open
var _mouth := 0.0
var mouth_curve := 1.0
var look_at_point := Vector3.INF
var _look := Vector2.ZERO
var _blink := 2.0
var _bt := -1.0
var _slow := false
var squash := 1.0
var hop := 0.0
var finished := false
signal anim_done

static func make(k: int, st: int, w := {}) -> Cat3D:
	var c := Cat3D.new()
	c.kind = k
	c.stage = st
	c.wear = w.duplicate()
	c._build()
	return c
static func from_state(c: Dictionary) -> Cat3D: return make(int(c.kind), State.stage_of(c), c.wear)

func _build() -> void:
	S = Data.stages[Data.STAGES[stage]]
	var info: Dictionary = Data.cats[kind]
	var m := Data.cat_mesh(Data.STAGES[stage], info["var"])
	shadow = Data.blob_shadow(0.42 if stage else 0.32)
	shadow.position.y = 0.012
	add_child(shadow)
	skel = Skeleton3D.new()
	add_child(skel)
	for i in m.bones: skel.add_bone("b%d" % i)
	body = MeshInstance3D.new()
	body.mesh = m.mesh
	body.skin = m.skin
	body.extra_cull_margin = 3.0
	skel.add_child(body)
	body.skeleton = NodePath("..")
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/cat.gdshader")
	mat.next_pass = Data.cat_line
	body.material_override = mat
	var z: Array = info.zones.duplicate()
	z.append(info.stripe if info.stripe else "white")
	z.append(info.star if info.star else "white")
	for s in 3:
		var a := PackedVector3Array()
		for n in z: a.append(Data.lin(n, s))
		mat.set_shader_parameter(["zl", "zb", "zd"][s], a)
	mat.set_shader_parameter("has_stripe", info.stripe != null)
	mat.set_shader_parameter("has_star", info.star != null)
	mat.set_shader_parameter("plain_face", info["var"] == "fluff")
	var eye := Data.ramp3(info.eye)
	mat.set_shader_parameter("iris", PackedVector3Array([eye[2], eye[1], eye[0]]))
	mat.set_shader_parameter("nose", Data.ramp3(info.nose))
	mat.set_shader_parameter("eye_scale", S.eye)
	mat.set_shader_parameter("glow", 0.35 if info.id == "luna" else 0.0)
	dress(wear)
	phase = randf()
	pose = Poses.at(anim, S, phase)
	_apply(pose)

func dress(w: Dictionary) -> void:
	wear = w.duplicate()
	for g in gear.values(): g.queue_free()
	gear.clear()
	for sl in ["head", "face", "neck", "back"]:
		var id: Variant = wear.get(sl)
		if id and Data.has_mesh(id):
			var n := Data.prop(id)
			skel.add_child(n)
			gear[sl] = n
	var b: Variant = wear.get("body")
	mat.set_shader_parameter("outfit", b != null)
	if b:
		var o: Array = Data.items[b].outfit
		mat.set_shader_parameter("oa", Data.ramp3(o[0]))
		mat.set_shader_parameter("ob", Data.ramp3(o[1]))
		mat.set_shader_parameter("sleeves", o[2] != null)
		if o[2]: mat.set_shader_parameter("oc", Data.ramp3(o[2]))
	if pose: _apply(pose)

func play(a: String, blend := 0.22, sp := 1.0) -> void:
	speed = sp
	if a == anim and air_k < 0 and not finished: return
	_from = pose.copy() if pose else null
	_blend = 0.0 if _from and blend > 0 else 1.0
	_blend_t = maxf(blend, 0.001)
	anim = a
	finished = false
	air_k = -1.0
	if a in Poses.ONCE: phase = 0.0

## Jump pose: k runs 0 (crouch) to 5 (reaching for the ground).
func jump_pose(k: float) -> void:
	if air_k < 0:
		_from = pose.copy()
		_blend = 0.0
		_blend_t = 0.09
	air_k = k
	anim = "air"

## Move the legs by distance covered, so paws never slide.
func step(dist: float) -> void:
	phase = fposmod(phase + dist / (Poses.run_stride(S) if anim == "run" else Poses.walk_stride(S)), 1.0)

func meow(k := "hi", pitch := 1.0) -> void:
	Sfx.meow(kind, stage, k, pitch)
	mouth = 1.0
	get_tree().create_timer(0.32).timeout.connect(func(): mouth = 0.0)

func slow_blink() -> void:
	_bt = 0.0
	_slow = true
func set_flash(v: float) -> void: mat.set_shader_parameter("flash", v)
func set_dirt(v: float) -> void: mat.set_shader_parameter("dirt", v)
func head_pos() -> Vector3: return skel.global_transform * _g(pose.head)
func height() -> float: return pose.head.z + S.head

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	var target: Poses.Pose
	if air_k >= 0: target = Poses.air(S, air_k)
	else:
		if free_phase or not (anim in ["walk", "run"]):
			var np: float = phase + dt * speed / Poses.PERIOD.get(anim, 1.5)
			if anim in Poses.ONCE:
				if np >= 1.0:
					np = 1.0
					if not finished:
						finished = true
						anim_done.emit()
				phase = np
			else: phase = fposmod(np, 1.0)
		target = Poses.at(anim, S, phase)
	if _blend < 1.0:
		_blend = minf(1.0, _blend + dt / _blend_t)
		target = Poses.mix(_from, target, Poses.sm(_blend))
	pose = target
	# eyes follow a point, and the head follows the eyes
	var want := Vector2.ZERO
	if look_at_point != Vector3.INF and not (anim in ["sleep", "groom", "tumble", "roll", "eat"]):
		var l := global_transform.affine_inverse() * look_at_point - _g(pose.head)
		want = Vector2(atan2(l.x, maxf(l.z, 0.05) if l.z > -0.4 else 0.05), atan2(l.y, Vector2(l.x, l.z).length())).clamp(Vector2(-0.95, -0.55), Vector2(0.95, 0.75))
	_look = _look.lerp(want, 1.0 - exp(-dt * 7.0))
	pose.hr += Vector3(_look.x * 0.8, _look.y * 0.75, _look.x * -0.06)
	mat.set_shader_parameter("look", (_look * Vector2(1.6, 1.8)).limit_length(1.0))
	_apply(pose)
	_face(dt)
	skel.position.y = hop
	skel.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))
	squash = lerpf(squash, 1.0, 1.0 - exp(-dt * 11.0))
	var up := clampf(global_position.y + hop, 0, 9) if shadow.top_level == false else 0.0
	shadow.scale = Vector3.ONE * clampf(1.0 - up * 0.0, 0.3, 1.0)

func _face(dt: float) -> void:
	_blink -= dt
	if _blink <= 0:
		_blink = randf_range(2.5, 6.0) if randf() > 0.15 else 0.28
		_bt = 0.0
		_slow = false
	var lid := 0.0
	if _bt >= 0:
		_bt += dt
		var a := 0.10 if not _slow else 0.35
		var hold := 0.08 if not _slow else 0.45
		lid = clampf(_bt / a, 0, 1) if _bt < a + hold else clampf(1.0 - (_bt - a - hold) / a, 0, 1)
		if _bt > a * 2 + hold: _bt = -1.0
	if mood == "sleep" or anim == "sleep": lid = 1.0
	elif mood == "sleepy": lid = maxf(lid, 0.5)
	mat.set_shader_parameter("lid", lid)
	mat.set_shader_parameter("happy", 1.0 if mood == "happy" else 0.0)
	mat.set_shader_parameter("slant", 1.0 if mood == "angry" else -1.0 if mood == "sad" else 0.0)
	mat.set_shader_parameter("pupil", 0.72 if mood == "wide" else 1.0)
	mat.set_shader_parameter("blush", 1.0 if mood == "happy" else 0.0)
	_mouth = lerpf(_mouth, mouth, 1.0 - exp(-dt * 22.0))
	mat.set_shader_parameter("mouth_open", _mouth)
	mat.set_shader_parameter("mouth_curve", -1.0 if mood == "sad" or mood == "angry" else mouth_curve)

static func _g(v: Vector3) -> Vector3: return Vector3(v.y, v.z, v.x)
static func _rot(yaw: float, pitch: float, roll: float) -> Basis:
	return Basis(Vector3(0, 0, 1), yaw) * Basis(Vector3(0, 1, 0), -pitch) * Basis(Vector3(1, 0, 0), roll)
static func _spline(P: Array, n: int) -> PackedVector3Array:
	var q := [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
	var m := q.size() - 3
	var o := PackedVector3Array()
	for j in n:
		var t := float(j) * m / (n - 1)
		var i := mini(int(t), m - 1)
		o.append((q[i + 1] as Vector3).cubic_interpolate(q[i + 2], q[i], q[i + 3], t - i))
	return o
func _chain(C: PackedVector3Array, up: Vector3, b0: int, fat := 1.0) -> void:
	var n := C.size()
	var u := up
	for i in n:
		var T := (C[mini(i + 1, n - 1)] - C[maxi(i - 1, 0)]).normalized()
		var s := u.cross(T)
		s = s.normalized() if s.length() > 1e-4 else Vector3(0, 1, 0)
		var w := T.cross(s)
		u = (u + w).normalized()
		skel.set_bone_global_pose(b0 + i, Transform3D(Basis(_g(-s) * fat, _g(T), _g(w) * fat), _g(C[i])))
static func _bend(a: Vector3, b: Vector3, l1: float, l2: float, d: Vector3) -> Vector3:
	var ab := b - a
	var L := ab.length()
	var L2 := minf(L, (l1 + l2) * 0.999)
	var x := (l1 * l1 - l2 * l2 + L2 * L2) / (2 * L2 + 1e-9)
	var h := sqrt(maxf(l1 * l1 - x * x, 0))
	var t := ab / (L + 1e-9)
	d = (d - t * d.dot(t)).normalized()
	return a + t * x + d * h

func _apply(p: Poses.Pose) -> void:
	var r: float = S.r; var lr: float = S.lr; var l: float = S.leg; var h: float = S.head
	_chain(_spline(p.sp, NB), Vector3(0, 0, 1), 0, p.fat)
	var hip: Vector3 = p.sp[0]; var ch: Vector3 = p.sp[3]
	var b := NB
	for i in 4:
		var sgn := 1.0 if i % 2 == 0 else -1.0
		var hind := i > 1
		var o := (hip if hind else ch) + p.side * sgn * r * 0.60 * (1.05 if hind else 0.82) + Vector3(0, 0, -r * 0.30)
		var paw: Vector3 = p.paw[i]
		var ank := paw + Vector3(0, 0, 0.05) - p.fw * (0.06 if hind else 0.03)
		var kn := _bend(o, ank, l * 0.62, l * 0.66, p.fw + p.side * sgn * 0.25) if hind else _bend(o, ank, l * 0.60, l * 0.60, -p.fw + Vector3(0, 0, -0.2))
		_chain(_spline([o, kn, ank, paw], NL), Vector3(0, 0, 1), b)
		b += NL
		var R := _rot(atan2(p.fw.y, p.fw.x) + p.pyaw * sgn, p.pp[i], 0)
		skel.set_bone_global_pose(b, Transform3D(Basis(_g(R.x), _g(R.y), _g(R.z)), _g(paw + p.fw * lr * 0.35)))
		b += 1
	var d: Vector3 = p.tail[0] - hip
	var tc := PackedVector3Array([hip + d * 0.15])
	tc.append_array(_spline(p.tail, NT - 1))
	_chain(tc, Vector3(0.1, 0.9, 0.3), b)
	b += NT
	var M := _rot(p.hr.x, p.hr.y, p.hr.z)
	var HB := Basis(_g(M.y), _g(M.z), _g(M.x))
	var ho := _g(p.head)
	skel.set_bone_global_pose(b, Transform3D(HB, ho))
	b += 1
	for s in 2:
		var sgn := 1.0 if s == 0 else -1.0
		var ea: float = p.ears[s]
		var hatted: bool = gear.has("head") and wear.get("head") in ["helm_senna", "helm_schumi", "helm_max", "helm_charles", "helm_kimi", "astro", "frog"]
		var R := M * _rot(0, ea * 0.8 - 0.04, 0) * _rot(sgn * 0.30 + ea * 0.3, 0, -sgn * 0.36 + ea * sgn * -0.25)
		var sc := 0.001 if hatted else 1.0
		skel.set_bone_global_pose(b, Transform3D(Basis(_g(R.y), _g(R.z), _g(R.x)).scaled_local(Vector3.ONE * sc), _g(M * Vector3(-0.02 * h, sgn * 0.60 * h, 0.60 * h) + p.head)))
		b += 1
	# clothes
	var ht := Transform3D(HB.scaled_local(Vector3.ONE * h), ho)
	if gear.has("head"): gear.head.transform = ht
	if gear.has("face"): gear.face.transform = ht
	if gear.has("neck"):
		var np := (M * (Vector3(0.35, 0, -0.86) * h) + p.head + ch + Vector3(0, 0, r * 0.45) + p.fw * r * 0.55) * 0.5
		var up := (p.head - ch).normalized().lerp(Vector3(0, 0, 1), 0.6).normalized()
		var f := (p.fw + (M.x as Vector3)).normalized()
		f = (f - up * f.dot(up)).normalized()
		var B := Basis(_g(up.cross(f)), _g(up), _g(f))
		gear.neck.transform = Transform3D(B.scaled_local(Vector3.ONE * h), _g(np) - B * Vector3(0, -0.80, 0.42) * h)
	if gear.has("back"):
		var C := _spline(p.sp, 21)
		var T := (C[14] - C[10]).normalized()
		var nrm := (Vector3(0, 0, 1) - p.fw * 0.75)
		nrm = (nrm - T * nrm.dot(T)).normalized()
		var wing: bool = String(wear.back).begins_with("wings")
		var up := T if not wing else (Vector3(0, 0, 1) + T * 0.25 - p.fw * 0.25).normalized()
		var bk := nrm if not wing else -p.fw
		bk = (bk - up * bk.dot(up)).normalized()
		var B := Basis(_g(up.cross(-bk)), _g(up), _g(-bk))
		gear.back.transform = Transform3D(B.scaled_local(Vector3.ONE * h), _g(C[12] + nrm * r * p.fat * (0.72 if wing else 0.55)))
