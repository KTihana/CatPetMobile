class_name Cat3D
extends Node3D
## One living cat: skeleton, coat, face and clothes. Faces +Z.
## Faces. eye: 0 open 1 happy 2 asleep 3 ><   pk (pupil): 0 cat 1 star 2 sparkles 3 pinpoint 4 spiral   m: mouth, see cat.gdshader   keys: head shape
const FACES := {
	"neutral": {},
	"cool_sassy": {"lid": 0.40, "slant": 0.10, "pk": 1, "m": 1, "look": Vector2(0.65, 0.05), "brow": Vector4(1, -0.10, -0.25, 0)},
	"starry_awe": {"pk": 2, "m": 3, "big": 1.10, "keys": {"ear_perk": 1.0}, "blush": 0.5},
	"grumpy_glare": {"lid": 0.22, "slant": 0.95, "pupil": 0.72, "m": 2, "brow": Vector4(1, -0.13, -1.0, 0), "keys": {"ear_back": 1.0, "cheek_puff": 0.7}},
	"ecstatic": {"eye": 3, "m": 7, "blush": 1.0, "keys": {"ear_perk": 0.6, "squash_wide": 0.5}},
	"shocked_comic": {"pk": 3, "m": 4, "big": 1.12, "brow": Vector4(1, 0.12, 0.3, 0), "keys": {"ear_perk": 1.0}},
	"teary_pout": {"slant": -0.75, "pupil": 1.15, "m": 2, "tear": 1.0, "look": Vector2(0, 0.35), "brow": Vector4(1, 0.02, 1.1, 0), "keys": {"ear_droop": 1.0}},
	"shy_hiding": {"lid": 0.16, "m": 0, "blush": 1.0, "look": Vector2(-0.95, -0.35), "low": 0.25, "brow": Vector4(0.9, 0.0, 0.7, 0), "keys": {"ear_back": 0.55, "ear_droop": 0.35}},
	"smug_mischief": {"lid": 0.36, "m": 6, "low": 0.35, "look": Vector2(0.45, 0.0), "brow": Vector4(1, -0.08, -0.35, 1), "keys": {"cheek_puff": 0.4}},
	"sleepy_drowsy": {"lid": 0.62, "m": 8, "slant": -0.2, "keys": {"ear_droop": 0.55}},
	"asleep": {"eye": 2, "m": 0, "keys": {"ear_droop": 0.25}},
	"dizzy_woozy": {"pk": 4, "m": 5, "big": 1.06, "keys": {"ear_droop": 0.45, "squash_wide": 0.4}},
	"focused_hunt": {"pupil": 1.42, "lid": 0.08, "m": 0, "keys": {"ear_perk": 0.8}},
	"purr_bliss": {"eye": 1, "m": 0, "blush": 1.0, "keys": {"cheek_puff": 0.5}}}
const OLD_MOODS := {"open": "neutral", "happy": "purr_bliss", "angry": "grumpy_glare", "sad": "teary_pout", "sleepy": "sleepy_drowsy", "wide": "focused_hunt", "sleep": "asleep"}
const COATS := ["mindi", "mochi", "otto", "patches", "spooks", "luna", "cosmo", "commet"]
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
var mood := "neutral": set = set_mood
var face: Dictionary = {}
var _next_face := ""
var _keys := {}
var rig := {}
var _rest := {}
var _rest_pose: Poses.Pose
var _grest: Array[Transform3D] = []
var _of := PackedInt32Array()
var bone_at := {}
var clothes: Array[MeshInstance3D] = []
var _look_want := Vector2.ZERO
var _eyes := Vector2.ZERO
var _head_t := 0.0
var snug := false
var dressed := false               # something on the body: neckwear and bags sit outside it
var _sway := Vector2.ZERO          # loose ends: angle, speed
var _was := Vector3.INF
var _flap := 0.0
var mouth := 0.0                  # 0 shut .. 1 open
var _mouth := 0.0
var _tongue := false
var mouth_curve := 1.0            # kept for older callers
var look_at_point := Vector3.INF
var _look := Vector2.ZERO
var _blink := 2.0
var _bt := -1.0
var _slow := false
var squash := 1.0
var hop := 0.0
var finished := false
signal anim_done
var emotes := {}
const EMOTES := ["sparkle", "sweat", "anger", "heart", "note", "zzz", "!", "?"]
const FACE_EMOTE := {"starry_awe": "sparkle", "grumpy_glare": "anger", "ecstatic": "heart", "shocked_comic": "!", "teary_pout": "sweat", "dizzy_woozy": "?", "asleep": "zzz", "purr_bliss": "heart"}
var auto_emote := true            # big faces bring their own comic mark

static func make(k: int, st: int, w := {}) -> Cat3D:
	var c := Cat3D.new()
	c.kind = k
	c.stage = st
	c.wear = w.duplicate()
	c._build()
	return c
static func from_state(c: Dictionary) -> Cat3D: return make(int(c.kind), State.stage_of(c), c.wear)

func _build() -> void:
	var info: Dictionary = Data.cats[kind]
	S = Data.stages[Data.STAGES[stage]].duplicate()
	S.fluff = info["var"] == "fluff"
	S.tr = float(S.tr) * (2.75 if info["var"] in ["fluff", "flame"] else 1.35)      # poses lay the tail down by its real thickness
	var id := "cat_%s_%s" % [Data.STAGES[stage], info["var"]]
	if not Data.has_model(id): id = "cat_adult_%s" % ("fluff" if info["var"] == "fluff" else "std")
	rig = Data.model(id)
	shadow = Data.blob_shadow(0.42 if stage else 0.32)
	shadow.position.y = 0.012
	add_child(shadow)
	skel = Skeleton3D.new()
	add_child(skel)
	for i in rig.bones.size():
		skel.add_bone(rig.bones[i])
		skel.set_bone_parent(i, rig.parents[i])
		skel.set_bone_rest(i, rig.rest[i])
		_grest.append(rig.rest[i] if rig.parents[i] < 0 else _grest[rig.parents[i]] * rig.rest[i])
		bone_at[rig.bones[i]] = i
	_rest_pose = Poses.stand(S)
	_rest = Rig.joints(S, _rest_pose)
	body = MeshInstance3D.new()
	body.mesh = rig.mesh
	body.skin = rig.skin
	body.extra_cull_margin = 3.0
	skel.add_child(body)
	body.skeleton = NodePath("..")
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/cat.gdshader")
	mat.set_shader_parameter("paint", load("res://assets/models/coat_%s_%s.png" % [id.trim_prefix("cat_"), COATS[kind]]) if ResourceLoader.exists("res://assets/models/coat_%s_%s.png" % [id.trim_prefix("cat_"), COATS[kind]]) else null)
	mat.next_pass = Data.ink(true, 0.0046)
	body.material_override = mat
	var eye: Array = [["e4f58a", "84cc50", "3a9a50"], ["c4f0ff", "62b4e8", "2c6cb4"], ["fff0a0", "f0b83c", "b06a1e"], ["d8f08a", "7cbf4e", "2f7a45"], ["f4ffa0", "b8dc48", "5e9430"], ["ecd4ff", "a87ce8", "6240b0"], ["fff0a0", "f6bc48", "bc6c22"], ["fff2a0", "f8b83c", "c45a1c"]][kind]
	var ir := PackedVector3Array()
	for e in eye:
		var q := Color(e).srgb_to_linear()
		ir.append(Vector3(q.r, q.g, q.b))
	mat.set_shader_parameter("iris", ir)
	mat.set_shader_parameter("nose_c", [Color("e0707a"), Color("e58a84"), Color("e87f8e"), Color("e87f86"), Color("a87296"), Color("d88cc4"), Color("f0b85c"), Color("8a4c84")][kind])
	mat.set_shader_parameter("glow", 0.12 if info.id == "luna" else 0.0)
	_show_face("neutral")
	dress(wear)
	phase = randf()
	pose = Poses.at(anim, S, phase)
	_apply(pose)

func dress(w: Dictionary) -> void:
	wear = w.duplicate()
	snug = Data.items.get(wear.get("head"), {}).has("ears")
	var way: Array = {"y2k": [1.35, 1.9], "goth_grunge": [0.6, 1.25], "skater": [2.4, 1.15], "cutesy": [1.7, 1.3]}.get(State.persona({"wear": wear}).main, [1.0, 1.0])
	S.bob = way[0]                          # skaters bounce, Y2K cats strut, goths prowl
	S.strut = way[1]
	for g in gear.values(): g.queue_free()
	gear.clear()
	var vr := "%s_%s" % [Data.STAGES[stage], "fluff" if Data.cats[kind]["var"] == "fluff" else "std"]
	for sl in ["head", "face", "neck", "back"]:
		var id: Variant = wear.get(sl)
		if sl == "neck" and id and Data.has_model("%s_%s" % [id, vr]): continue      # grown on, below
		if id and Data.has_mesh(id):
			var n := Data.prop(id)
			skel.add_child(n)
			gear[sl] = n
	for c in clothes: c.queue_free()
	clothes.clear()
	for sl in ["body", "neck"]:
		var gid := "%s_%s" % [wear.get(sl), vr]
		if wear.get(sl) and Data.has_model(gid): put_on(gid, wear[sl], sl != "body")
	dressed = wear.get("body") and not clothes.is_empty()
	var it: Dictionary = Data.items.get(wear.get("back"), {})
	var sg := "%s_%s" % ["sling" if wear.get("back") == "bag_sling" else "straps", vr]
	if it.has("straps") and Data.has_model(sg):
		put_on(sg, sg, true)
		var m: ShaderMaterial = clothes[-1].material_override.duplicate()      # every bag has its own strap colour
		m.set_shader_parameter("tint", Color(String(it.straps)) * 1.1)
		clothes[-1].material_override = m
		clothes[-1].set_meta("strap", true)
	if pose: _apply(pose)

## A garment grown on this very skeleton.
func put_on(gid: String, tex: String, over := false) -> ShaderMaterial:
	var m := Data.model(gid)
	var n := MeshInstance3D.new()
	n.mesh = m.mesh
	n.skin = m.skin
	n.extra_cull_margin = 3.0
	n.material_override = Data.paint(gid, tex if ResourceLoader.exists("res://assets/models/paint_%s.png" % tex) else gid, true)
	skel.add_child(n)
	n.skeleton = NodePath("..")
	n.set_meta("over", over)
	if over:
		var pm := n.material_override as ShaderMaterial
		pm.set_shader_parameter("drape", 1.0)
		(pm.next_pass as ShaderMaterial).set_shader_parameter("drape", 1.0)
	clothes.append(n)
	return n.material_override

func set_mood(m: String) -> void:
	m = OLD_MOODS.get(m, m)
	if m == mood and _next_face == "": return
	mood = m
	if not mat: return
	if auto_emote and is_inside_tree() and FACE_EMOTE.has(m): emote(FACE_EMOTE[m])
	_next_face = m                    # faces change behind a quick blink
	if _bt < 0:
		_bt = 0.0
		_slow = false
func _show_face(m: String) -> void:
	face = FACES.get(m, {})
	mat.set_shader_parameter("eye_kind", face.get("eye", 0))
	mat.set_shader_parameter("pupil_kind", face.get("pk", 0))
	mat.set_shader_parameter("pupil", face.get("pupil", 1.0))
	mat.set_shader_parameter("slant", face.get("slant", 0.0))
	mat.set_shader_parameter("low_lid", face.get("low", 0.0))
	mat.set_shader_parameter("mouth_kind", face.get("m", 0))
	mat.set_shader_parameter("brow", face.get("brow", Vector4.ZERO))
	mat.set_shader_parameter("eye_scale", float(S.eye) * face.get("big", 1.0))
	_next_face = ""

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
## A comic mark pops up beside the head: sparkle sweat anger heart note zzz ! ?
func emote(what: String, secs := 1.5) -> void:
	var i := EMOTES.find(what)
	if i < 0 or not is_inside_tree(): return
	if emotes.has(i) and is_instance_valid(emotes[i]): return
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/emote.gdshader")
	m.set_shader_parameter("kind", i)
	m.render_priority = 20
	var q := Data.quad(0.34, 0.34, m, false)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	emotes[i] = q
	q.set_meta("side", -1.0 if i in [1, 5] else 1.0)
	q.scale = Vector3.ONE * 0.01
	var t := q.create_tween()
	t.tween_property(q, "scale", Vector3.ONE * 1.15, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(q, "scale", Vector3.ONE, 0.10)
	t.tween_interval(secs)
	t.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, 0.25)
	t.tween_callback(func(): emotes.erase(i); q.queue_free())
func _emotes() -> void:
	var c := get_viewport().get_camera_3d()
	if emotes.is_empty() or not c: return
	var s := scale.x * float(S.head) * skel.scale.x
	for i in emotes:
		var q: MeshInstance3D = emotes[i]
		if not is_instance_valid(q): continue
		var up: float = 0.62 if anim in ["sleep", "roll"] else 1.02
		q.global_position = head_pos() + (c.global_basis.x * float(q.get_meta("side")) * 1.42 + c.global_basis.y * (up + 0.05 * sin(Time.get_ticks_msec() * 0.004 + i)) + c.global_basis.z * 1.0) * s
		if not c.is_position_behind(q.global_position):          # always whole on the screen
			var at := c.unproject_position(q.global_position)
			var half := at.distance_to(c.unproject_position(q.global_position + c.global_basis.x * 0.19 * q.scale.x * scale.x)) + 6.0
			var z := get_viewport().get_visible_rect().size
			var in_ := Vector2(clampf(at.x, half, maxf(half, z.x - half)), clampf(at.y, half, maxf(half, z.y - half)))
			if in_ != at and absf(in_.x - at.x) < half * 2.5: q.global_position = c.project_position(in_, -(c.global_transform.affine_inverse() * q.global_position).z)
		(q.material_override as ShaderMaterial).set_shader_parameter("clock", Time.get_ticks_msec() * 0.001)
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
	_loose(dt)
	_ears(dt)
	# eyes go first; the head only follows when the eyes are not enough, then settles and stays still
	var want := Vector2.ZERO
	if look_at_point != Vector3.INF and not (anim in ["sleep", "groom", "tumble", "roll", "flop", "eat", "chew", "shake", "yawn", "twirl"]):
		var l := global_transform.affine_inverse() * look_at_point - Rig.g(pose.head)
		want = Vector2(atan2(l.x, maxf(l.z, 0.05) if l.z > -0.4 else 0.05), atan2(l.y, Vector2(l.x, l.z).length())).clamp(Vector2(-0.95, -0.55), Vector2(0.95, 0.75))
	_head_t += dt
	if (want - _look_want).length() > 0.34 and _head_t > 0.22: 
		_look_want = want * 0.85
		_head_t = 0.0
	elif want == Vector2.ZERO and _head_t > 0.8: _look_want = Vector2.ZERO
	_look = _look.lerp(_look_want, 1.0 - exp(-dt * 4.0))
	_eyes = _eyes.lerp((want - _look) * Vector2(1.9, 2.0) + Vector2(face.get("look", Vector2.ZERO)), 1.0 - exp(-dt * 16.0))
	pose.hr += Vector3(_look.x * 0.8, _look.y * 0.75, _look.x * -0.06)
	mat.set_shader_parameter("look", _eyes.limit_length(1.0))
	_apply(pose)
	_face(dt)
	_emotes()
	skel.position.y = hop
	skel.rotation.y = TAU * Poses.sm(phase) if anim == "twirl" and air_k < 0 else 0.0
	skel.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))
	squash = lerpf(squash, 1.0, 1.0 - exp(-dt * 11.0))
	shadow.scale = Vector3.ONE * clampf(1.0 - maxf(hop, 0.0) * 0.55, 0.35, 1.0)

## Ears are mostly quiet: one flick every few seconds. A hunting cat keeps them working.
var _ear_wait := 3.0
var _ear_t := -1.0
var _ear_i := 0
func _ears(dt: float) -> void:
	var hunt := mood == "focused_hunt"
	if _ear_t < 0.0:
		_ear_wait -= dt
		if _ear_wait <= 0.0:
			_ear_t = 0.0
			_ear_i = randi() % 2
	else:
		_ear_t += dt / (0.16 if hunt else 0.24)
		if _ear_t >= 1.0:
			_ear_t = -1.0
			_ear_wait = randf_range(0.25, 0.9) if hunt else 0.12 if randf() < 0.2 else randf_range(4.0, 11.0)
		else: pose.ears[_ear_i] += (0.42 if hunt else 0.55) * sin(PI * _ear_t)

## Loose ends lag behind the chest, overshoot a little and settle.
func _loose(dt: float) -> void:
	_flap += dt * (13.0 if air_k >= 0 or hop > 0.05 else 7.0 if anim in ["run", "twirl", "pounce"] else 1.9)
	var at := skel.global_transform * _g(pose.sp[3])
	var v := Vector3.ZERO if _was == Vector3.INF or dt <= 0.0 else (at - _was) / dt
	_was = at
	var side := v.limit_length(4.0).dot(global_basis.x.normalized())
	var push := -side * 22.0 + (sin(TAU * phase) * 6.0 if anim in ["walk", "run", "shake", "headbob"] else 0.0)
	_sway.y += (push - _sway.x * 120.0 - _sway.y * 9.0) * dt
	_sway.x = clampf(_sway.x + _sway.y * dt, -1.0, 1.0)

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
	if _next_face != "" and (_bt < 0 or lid > 0.9): _show_face(_next_face)
	if anim == "sleep" and mood != "asleep": mood = "asleep"
	mat.set_shader_parameter("lid", maxf(maxf(lid, face.get("lid", 0.0)), 0.96 * sin(PI * clampf(phase * 1.25, 0, 1)) if anim == "yawn" else 0.0))
	mat.set_shader_parameter("clock", Time.get_ticks_msec() * 0.001)
	var jaw := mouth
	if anim == "chew": jaw = 0.10 + 0.55 * maxf(0.0, sin(TAU * phase))
	elif anim == "eat": jaw = 0.5 + 0.5 * sin(TAU * phase * 2.0)
	elif anim == "yawn": jaw = maxf(mouth, sin(PI * clampf(phase * 1.25, 0, 1)))
	if anim == "lick" or _tongue:
		_tongue = anim == "lick"
		mat.set_shader_parameter("mouth_kind", 5 if anim == "lick" and sin(TAU * phase) > -0.35 else face.get("m", 0))
	_mouth = lerpf(_mouth, jaw, 1.0 - exp(-dt * 22.0))
	mat.set_shader_parameter("mouth_open", _mouth)
	for k in ["blush", "tear"]:
		_keys[k] = lerpf(_keys.get(k, 0.0), face.get(k, 0.0), 1.0 - exp(-dt * 8.0))
		mat.set_shader_parameter(k, _keys[k])
	var want: Dictionary = face.get("keys", {})
	for i in body.get_blend_shape_count():
		var n: String = String(body.mesh.get_blend_shape_name(i))
		if n == "belly": continue
		_keys[n] = lerpf(_keys.get(n, 0.0), want.get(n, 0.0) * (0.12 if snug and n.begins_with("ear") else 1.0), 1.0 - exp(-dt * 11.0))
		body.set_blend_shape_value(i, _keys[n])

static func _g(v: Vector3) -> Vector3: return Vector3(v.y, v.z, v.x)
static func _spline(P: Array, n: int) -> PackedVector3Array:
	var q := [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
	var m := q.size() - 3
	var o := PackedVector3Array()
	for j in n:
		var t := float(j) * m / (n - 1)
		var i := mini(int(t), m - 1)
		o.append((q[i + 1] as Vector3).cubic_interpolate(q[i + 2], q[i], q[i + 3], t - i))
	return o
func _apply(p: Poses.Pose) -> void:
	if snug: p.ears *= 0.12                 # ears stay up through the openings of a helmet or hat
	Poses.ground(S, p)
	var D := Rig.moves(S, p, _rest_pose, _rest)
	for n: MeshInstance3D in [body] + clothes:
		var k := n.find_blend_shape_by_name("belly")
		if k >= 0: n.set_blend_shape_value(k, (p.fat - 1.0) / 0.2)
		if n == body: continue
		k = n.find_blend_shape_by_name("over")
		if k >= 0: n.set_blend_shape_value(k, 1.0 if dressed and n.get_meta("over") else 0.0)
		k = n.find_blend_shape_by_name("sway")
		if k >= 0: n.set_blend_shape_value(k, clampf(_sway.x, -0.7, 0.7))
	var G: Array[Transform3D] = []
	for i in _grest.size():
		var par: int = rig.parents[i]
		var n: String = rig.bones[i]
		var t: Transform3D = D[n] * _grest[i] if D.has(n) else _grest[i] if par < 0 else G[par] * rig.rest[i]
		G.append(t)
		var l := t if par < 0 else G[par].affine_inverse() * t
		skel.set_bone_pose(i, l)
	var r: float = S.r
	var h: float = S.head
	var ch: Vector3 = p.sp[3]
	var M := Rig.rot(p.hr.x, p.hr.y, p.hr.z)
	var HB := Basis(_g(M.y), _g(M.z), _g(M.x))
	var ho := _g(p.head)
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
		gear.back.transform = Transform3D(B.scaled_local(Vector3.ONE * h * 1.2), _g(C[12] + nrm * (r * p.fat * (0.62 if wing else 0.33) + (0.035 if dressed else 0.0))))
		if wing:                               # slow breathing beats, quick ones in the air
			var b := sin(_flap)
			gear.back.transform = gear.back.transform * Transform3D(Basis.from_scale(Vector3(1.0 - 0.055 * (1.0 - b), 1.0, 1.0 + 0.30 * b)), Vector3.ZERO)
		var over := smoothstep(0.10, 0.60, absf(p.twist) / PI)
		for n in clothes: if n.has_meta("strap"): n.visible = over < 0.35
		if over > 0.0: _slip_off(over, wing, _g(C[12]), r, h * 1.2)
## Belly up: a bag slips off and waits beside the cat, wings spread out flat on the floor. k runs 0 (worn) to 1 (on the floor).
func _slip_off(k: float, wing: bool, mid: Vector3, r: float, sz: float) -> void:
	var g: MeshInstance3D = gear.back
	var box := g.mesh.get_aabb()
	var B: Basis
	if wing: B = Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP) * Basis.from_scale(Vector3(1.0, 1.0, 0.30))
	else: B = Basis(Vector3.UP, PI - 0.35) * Basis(Vector3.RIGHT, 1.25 if wear.back in ["pack_heart", "pack_bat"] else 0.22)
	B = B * Basis.from_scale(Vector3.ONE * sz)
	var q := Transform3D(B, Vector3.ZERO) * box
	var at := Vector3(mid.x, 0.006, mid.z) - Vector3(q.get_center().x, q.position.y, q.get_center().z)
	if not wing: at += Vector3(-(r * 1.15 + 0.07 + q.size.x * 0.5), 0, r * 0.2)
	var w := g.transform
	var o := w.origin.lerp(at, k) + Vector3.UP * sin(PI * k) * (0.0 if wing else 0.55)
	g.transform = Transform3D(Basis(w.basis.x.lerp(B.x, k), w.basis.y.lerp(B.y, k), w.basis.z.lerp(B.z, k)) if wing else Basis(w.basis.get_rotation_quaternion().slerp(B.get_rotation_quaternion(), k)).scaled(Vector3.ONE * sz), o)
