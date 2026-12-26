extends "res://tests/qa_wear.gd"
## How clothes fit, in numbers and pictures:  --test=qa_fit --only=neckroom
## Many pictures in one start of the game:  --only=tour --plan=build/fit/plan.txt   each line:  mode key=value key=value
var _set := {}
func opt(n: String, d: String) -> String: return _set[n] if _set.has(n) else super.opt(n, d)
func tour() -> void:
	for l in FileAccess.get_file_as_string("res://" + super.opt("plan", "build/fit/plan.txt")).split("\n", false):
		var w := l.strip_edges().split(" ", false)
		_set = {}
		for x in w.slice(1): _set[x.get_slice("=", 0)] = x.get_slice("=", 1)
		var t := Time.get_ticks_msec()
		await call(w[0])
		print("TOUR %s %.0f s" % [l.strip_edges(), (Time.get_ticks_msec() - t) / 1000.0])
	_set = {}
const POSES := ["stand", "sit", "walk", "run", "loaf", "sleep", "eat", "chew", "crouch", "stretch", "roll", "groom", "lick", "knead", "bat", "yawn"]
## Skinned vertices of a mesh, in skeleton space.
func posed(c: Cat3D, n: MeshInstance3D, every := 1) -> PackedVector3Array:
	var a := (n.mesh as ArrayMesh).surface_get_arrays(0)
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var M: Array[Transform3D] = []
	for i in n.skin.get_bind_count():
		var b := n.skin.get_bind_bone(i)
		if b < 0: b = c.skel.find_bone(n.skin.get_bind_name(i))
		M.append(c.skel.get_bone_global_pose(b) * n.skin.get_bind_pose(i))
	var o := PackedVector3Array()
	for i in range(0, P.size(), every):
		var q := Vector3.ZERO
		for k in 4: if W[i * 4 + k] > 0.0: q += W[i * 4 + k] * (M[B[i * 4 + k]] * P[i])
		o.append(q)
	return o
func headness(c: Cat3D, every := 1) -> PackedFloat32Array:
	var a := (c.body.mesh as ArrayMesh).surface_get_arrays(0)
	var q: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var o := PackedFloat32Array()
	for i in range(0, q.size() / 4, every): o.append(q[i * 4 + 3])
	return o
## Room the neck needs where a ring goes: radius of the fur in eight directions, front first.
func neckroom() -> void:
	for st in 3:
		for k in [0, 4]:
			var c := Cat3D.make(k, st)
			add_child(c)
			c.set_process(false)
			var hd := headness(c)
			print(Data.STAGES[st], " ", Data.cats[k].id, " verts ", hd.size())
			for n in POSES:
				var p := Poses.at(n, c.S, 0.3)
				c._apply(p)
				var D := Rig.moves(c.S, p, c._rest_pose, c._rest)
				var h: float = c.S.head
				var nb: Vector3 = D.Chest * Rig.g(c._rest_pose.sp[3] + Vector3(0.02, 0, 0.04))
				var nt: Vector3 = D.Head * Rig.g(c._rest_pose.head + Vector3(-0.08 * h, 0, -0.55 * h))
				var ax: Vector3 = (nt - nb).normalized()
				var fr: Vector3 = (D.Neck.basis * Rig.g(Vector3(1, 0, 0)))
				fr = (fr - ax * fr.dot(ax)).normalized()
				var sd: Vector3 = ax.cross(fr)
				var o := nb + ax * 0.02
				var R := PackedFloat32Array()
				R.resize(8)
				var V := posed(c, c.body)
				for i in V.size():
					if hd[i] > 0.5: continue
					var q: Vector3 = V[i] - o
					if absf(q.dot(ax)) > 0.022: continue
					var a := fposmod(atan2(q.dot(sd), q.dot(fr)) + PI / 8, TAU)
					var j := int(a / (PI / 4)) % 8
					R[j] = maxf(R[j], (q - ax * q.dot(ax)).length())
				print("  %-8s L %.3f tilt %4.0f  " % [n, (nt - nb).length(), rad_to_deg(acos(ax.y))], Array(R).map(func(x): return snappedf(x, 0.01)), " y %.2f" % o.y)
			c.free()
## How much of each vertex belongs to legs, tail and head (nothing a collar goes round).
func limbness(c: Cat3D) -> PackedFloat32Array:
	var a := (c.body.mesh as ArrayMesh).surface_get_arrays(0)
	var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var far := {}
	for i in c.body.skin.get_bind_count():
		var nm := String(c.body.skin.get_bind_name(i)) if c.body.skin.get_bind_bone(i) < 0 else c.skel.get_bone_name(c.body.skin.get_bind_bone(i))
		far[i] = not (nm in ["Pelvis", "Spine_01", "Spine_02", "Chest", "Neck", "Shoulder_L", "Shoulder_R"])
	var o := PackedFloat32Array()
	for i in B.size() / 4:
		var s := 0.0
		for k in 4: if far[B[i * 4 + k]]: s += W[i * 4 + k]
		o.append(s)
	return o
## Close-ups of one blink, frame by frame. Row 1: six moments of a quick blink, row 2: the slow one.
func close_eye(c: Cat3D) -> void:
	var h := c.head_pos()
	var f := c.skel.global_transform.basis * (c.skel.get_bone_global_pose(c.bone_at.Head).basis * c._grest[c.bone_at.Head].basis.inverse()).z.normalized()
	look(h + f * 2.6 + Vector3(0, 0.02, 0), h + Vector3(0, -0.03, 0), float(opt("fov", "17")))
func still(c: Cat3D) -> void:
	c.set_process(false)
	c.auto_emote = false
	c._apply(Poses.sit(c.S))
func at_blink(c: Cat3D, t: float, slow := false) -> void:
	c._bt = maxf(0.0001, t)
	c._slow = slow
	c._blink = 9.0
	c._face(0.0)
func blink() -> void:
	begin()
	var t := []
	var c := Cat3D.make(int(opt("cat", "0")), int(opt("age", "2")))
	stage3.add_child(c)
	still(c)
	for i in 12: c._face(0.05)
	for slow in [false, true]:                # by how far the lid is down, not by the clock, so the last bend is seen in small steps
		for x in [0.0, 0.25, 0.5, 0.7, 0.8, 0.9, 1.0, 0.6, 0.2]:
			at_blink(c, 0.0, slow)
			var T: Array = Cat3D.SLOW if slow else Cat3D.QUICK
			var back: bool = t.size() % 9 > 6
			var lo: float = T[0] + T[1] if back else 0.0
			var hi: float = lo + (T[2] if back else T[0])
			for i in 14:                        # the moment at which the lid is x of the way down
				var m := (lo + hi) / 2
				at_blink(c, m, slow)
				if (float(c.mat.get_shader_parameter("shut")) < x) != back: lo = m
				else: hi = m
			at_blink(c, (lo + hi) / 2 if x > 0.0 else 0.0, slow)
			close_eye(c)
			await get_tree().process_frame
			t.append(await snap())
	save(t, 9, opt("out", "qa_v3_blink"))
## Every face at five steps of closing: nothing may jump.
func blinkfaces() -> void:
	begin()
	var t := []
	for f in opt("faces", ",".join(Cat3D.FACES.keys())).split(","):
		var c := Cat3D.make(int(opt("cat", "0")), 2)
		stage3.add_child(c)
		still(c)
		c._blink = 9.0
		c._show_face(f)
		for i in 12: c._face(0.05)
		for x in [0.0, 0.03, 0.05, 0.065, 0.09]:
			at_blink(c, x)
			close_eye(c)
			await get_tree().process_frame
			t.append(await snap())
		c.free()
	save(t, 10, "qa_v3_blink_faces")
## ---- the same sums as shaders/cat_body.gdshaderinc and cinch.gdshaderinc, so the numbers are about what is drawn
func cinched(c: Cat3D, v: Vector3, k := 1.0) -> Vector3:
	var R: float = c.mat.get_shader_parameter("ring_r")
	if R <= 0.0: return v
	var p := c.ring_at.affine_inverse() * v
	var rho := Vector2(p.x, p.z).length()
	var over := rho - R - maxf(absf(p.y) - 0.03, 0.0) * 1.3
	if over <= 0.0: return v
	var pull := over * (1.0 - smoothstep(0.12, 0.26, rho - R)) * k
	return v + c.ring_at.basis * (Vector3(p.x, 0, p.z) * (-pull / rho))
## Collars: is the ring round, is fur over it, does it float? For every age, build and pose.
func ringfit() -> void:
	var bad := 0
	for body in ["", "knit"]:
		for st in 3:
			for k in [0, 4]:
				var c := Cat3D.make(k, st, {"neck": "collar_red_bell", "body": body} if body else {"neck": "collar_red_bell"})
				add_child(c)
				c.set_process(false)
				var hd := limbness(c)
				var line := ""
				for n in POSES:
					var worst := 0.0
					var gap := 0.0
					var below := 9.0
					var squeeze := 0.0
					for ph in 3:
						c._apply(Poses.at(n, c.S, 0.1 + ph * 0.3))
						if not c.ring: continue
						var inv := c.ring_at.affine_inverse()
						var R: float = c.mat.get_shader_parameter("ring_r")
						var far := PackedFloat32Array()
						far.resize(12)
						var V := posed(c, c.body)
						for i in V.size():
							if hd[i] > 0.35: continue
							var p := inv * V[i]
							if absf(p.y) > 0.024: continue
							squeeze = maxf(squeeze, minf(Vector2(p.x, p.z).length() - R, 0.26))
							var q := inv * cinched(c, V[i])
							var rho := Vector2(q.x, q.z).length()
							worst = maxf(worst, rho - R)
							var j := int(fposmod(atan2(q.x, q.z) + PI / 12, TAU) / (PI / 6)) % 12
							far[j] = maxf(far[j], rho)
						for j in [0, 1, 2, 10, 11]: if far[j] > 0.0: gap = maxf(gap, R - far[j] - (Cat3D.OVER if body else 0.0))
						for j in 24: below = minf(below, (c.ring_at * (Vector3(sin(j * TAU / 24), 0, cos(j * TAU / 24)) * (R + 0.024))).y)
					if worst > 0.012 or gap > 0.06 or below < 0.0: bad += 1
					line += " %s %d/%d/%d/%d" % [n, roundi(worst * 1000), roundi(gap * 1000), roundi(squeeze * 1000), roundi(below * 100)]
				print(Data.STAGES[st], " ", Data.cats[k].id, " ", body, line)
				c.free()
	print("RING (mm of fur over the ring / mm of air at the front / mm pinched / cm above floor): ", "%d poses out of bounds" % bad if bad else "passed")
## Writes how every bone sits in every pose, for the sums in tools/fit_check.py:  --only=dump
func dump() -> void:
	var o := {}
	var flat := func(t: Transform3D) -> Array: return [t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z]
	for st in 3:
		for k in [0, 4]:
			var c := Cat3D.make(k, st)
			add_child(c)
			c.set_process(false)
			var key := "%s_%s" % [Data.STAGES[st], "fluff" if k == 4 else "std"]
			o[key] = {}
			for n in POSES:
				for ph in [0.1, 0.6]:
					var p := Poses.at(n, c.S, ph)
					c._apply(p)
					var q := {"fat": p.fat, "ring": flat.call(c.neck_frame(Rig.moves(c.S, p, c._rest_pose, c._rest)))}
					for b in c.bone_at: q[b] = flat.call(c.skel.get_bone_global_pose(c.bone_at[b]) * c._grest[c.bone_at[b]].affine_inverse())
					o[key]["%s %.1f" % [n, ph]] = q
			c.free()
	var f := FileAccess.open("res://build/fit/bones.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(o))
	print("DUMP ", o.size())
## Fur seen through cloth, counted on real pictures: skin that is under the garment is drawn red, cloth green, the rest blue.
## --only=seen --ids=knit,...   --mask=0 counts it without body masking.   Red pixels per 1000 green ones.
func seen() -> void:
	begin(Color.BLACK)
	var sh := Shader.new()
	var code: String = load("res://shaders/cat.gdshader").code
	code = code.replace("ambient_light_disabled, cull_back, specular_disabled", "unshaded, cull_back").replace("if (hid > 0.20) discard;", "if (hid * %.1f > %.2f) discard;" % [float(opt("mask", "1")), float(opt("cut", "0.20"))])
	var e := code.find("void light()")
	code = code.substr(0, e)
	e = code.rfind("}")
	code = code.substr(0, e) + "	ALBEDO = hid > 0.10 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0); EMISSION = vec3(0.0);\n}\n"
	sh.code = code
	var green := StandardMaterial3D.new()
	green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	green.albedo_color = Color(0, 1, 0)
	var worst := []
	var thru := []
	var tiles := []
	for id in opt("ids", ",".join(Data.items.values().filter(func(i): return i.cat == "body" and Data.finished(i.id)).map(func(i): return i.id))).split(","):
		var mine := []
		for st in 3:
			for k in [0, 4]:
				if not Data.has_model("%s_%s_%s" % [id, Data.STAGES[st], "fluff" if k == 4 else "std"]): continue
				var c := Cat3D.make(k, st, {"body": id})
				stage3.add_child(c)
				c.set_process(false)
				c.shadow.visible = false
				c.mat.shader = sh
				c.mat.next_pass = null
				if opt("mask", "1") == "0": c.mat.set_shader_parameter("cover", (c.mat.get_shader_parameter("cover") as Vector4) * Vector4(1, 1, 1, 0.001))
				c.clothes[0].material_override = green
				for n in opt("poses", "stand,walk,run,sit,loaf,sleep,eat,crouch,stretch,groom").split(","):
					c._apply(Poses.at(n, c.S, 0.3))
					var r := 0
					var g := 0
					var on := 0
					for v in [0.6, 2.4, 4.4]:
						c.rotation.y = v
						look(Vector3(0, 1.5, 5.4), Vector3(0, 0.5, 0), 20)
						var im := await snap()
						im.convert(Image.FORMAT_RGBA8)
						var b := im.get_data()
						var red := PackedInt32Array()
						for i in range(0, b.size(), 4):
							if b[i] > 140 and b[i + 1] < 90: red.append(i)
							elif b[i + 1] > 140 and b[i] < 90: g += 1
						r += red.size()
						if red.size() > 3:                     # the garment by itself: is there cloth behind the red (fur through it), or nothing (a leg past the hem)?
							c.body.layers = 0
							var im2 := await snap()
							im2.convert(Image.FORMAT_RGBA8)
							var b2 := im2.get_data()
							c.body.layers = 1
							for i in red: if b2[i + 1] > 140 and b2[i] < 90: on += 1
						if r > 0.02 * g and tiles.size() < 36: tiles.append(im)
					var q := 1000.0 * r / maxf(1.0, g)
					var t := 1000.0 * on / maxf(1.0, g)
					worst.append(q)
					thru.append(t)
					mine.append([t, q, "%s/%s/%s" % [Data.STAGES[st], "fluff" if k == 4 else "std", n]])
				c.free()
		for f in ["kitten/std", "kitten/fluff", "teen/std", "teen/fluff", "adult/std", "adult/fluff"]:
			var m := mine.filter(func(a): return a[2].begins_with(f))
			if m.is_empty(): continue
			m.sort_custom(func(a, d): return a[0] > d[0])
			print("seen %s %s through: mean %.1f worst %.1f (%s)  past the hem: mean %.1f" % [id, f, m.reduce(func(x, a): return x + a[0], 0.0) / m.size(), m[0][0], m[0][2].get_slice("/", 2), m.reduce(func(x, a): return x + a[1] - a[0], 0.0) / m.size()])
	worst.sort()
	thru.sort()
	print("THROUGH the cloth: median %.1f  95%% under %.1f  worst %.1f (per 1000 of cloth)" % [thru[thru.size() / 2], thru[int(thru.size() * 0.95)], thru[-1]])
	print("SEEN pictures %d  median %.1f  95%% under %.1f  worst %.1f (red per 1000 of cloth)" % [worst.size(), worst[worst.size() / 2], worst[int(worst.size() * 0.95)], worst[-1]])
	if tiles: save(tiles, 6, opt("out", "qa_v3_fit_seen"))
## Things worn, seen close: --only=show --ids=a+b,c --cats=4:2,0:2 --poses=sit,eat --turn=0.5,2.6 --near=neck|back|head|all
func show() -> void:
	begin()
	var t := []
	for id in opt("ids", "collar_red_bell").split(","):
		var w := {}
		for x in id.split("+"): if Data.items.has(x): w[Data.items[x].cat] = x
		for q in opt("cats", "4:2").split(","):
			var c := Cat3D.make(int(q.split(":")[0]), int(q.split(":")[1]), w)
			stage3.add_child(c)
			c.set_process(false)
			c.auto_emote = false
			c._face(0.0)
			for n in opt("poses", "sit").split(","):
				for v in opt("turn", "0.5").split(","):
					c.rotation.y = float(v)
					c._apply(Poses.at(n, c.S, float(opt("t", "0.3"))))
					for i in 2: c._face(0.05)
					var W := c.skel.global_transform
					match opt("near", "neck"):
						"neck":
							var at: Vector3 = W * c.ring_at.origin if c.ring else W * Rig.g(c.pose.sp[3])
							look(at + Vector3(0, 0.55, 3.4), at + Vector3(0, -0.02, 0), 17)
						"tail": look(Vector3(0, 0.7, 3.6), Vector3(0, 0.28, 0), 16)
						"head": look(c.head_pos() + Vector3(0, 0.5, 3.6), c.head_pos() + Vector3(0, 0.06, 0), 21)
						"back":
							var at: Vector3 = W * Rig.g(c.pose.sp[2]) + Vector3(0, 0.25, 0)
							look(at + Vector3(0, 0.9, 4.6), at, 24)
						_: look(Vector3(0, 1.3, 5.6), Vector3(0, 0.66 if c.stage else 0.52, 0), 21)
					await get_tree().process_frame
					t.append(await snap())
			c.free()
	save(t, int(opt("cols", "6")), opt("out", "qa_v3_fit_show"))
## What a long necklace costs per frame:  --only=cost
func cost() -> void:
	for id in ["", "collar_red_bell", "pearls"]:
		var c := Cat3D.make(4, 2, {"neck": id} if id else {})
		add_child(c)
		c.set_process(false)
		var p := Poses.at("walk", c.S, 0.3)
		var t := Time.get_ticks_usec()
		for i in 200:
			c._dt = 0.016
			c._apply(p)
		print("COST ", id if id else "nothing", " %.2f ms a frame" % ((Time.get_ticks_usec() - t) / 200000.0))
		c.free()
