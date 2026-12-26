extends "res://tests/qa_shots.gd"
## Poses, floor clearance and the wardrobe:  --test=qa_wear --only=floor_check,worn,newposes,emotes
func _ready() -> void:
	var only := "floor_check,worn"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.trim_prefix("--only=")
	Main.me.fade.color.a = 0
	State.light_mood(State.MOODS.afternoon)
	for k in only.split(","): await call(k)
	get_tree().quit()
func opt(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.trim_prefix("--%s=" % n)
	return d
## Lowest point of the real, skinned mesh.
func low(c: Cat3D) -> float:
	var a := (c.body.mesh as ArrayMesh).surface_get_arrays(0)
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var sk := c.body.skin
	var M: Array[Transform3D] = []
	for i in sk.get_bind_count():
		var b := sk.get_bind_bone(i)
		if b < 0: b = c.skel.find_bone(sk.get_bind_name(i))
		M.append(c.skel.get_bone_global_pose(b) * sk.get_bind_pose(i))
	var lo := 9.0
	for i in range(0, P.size(), 7):
		var y := 0.0
		for k in 4:
			var w := W[i * 4 + k]
			if w > 0.0: y += w * (M[B[i * 4 + k]] * P[i]).y
		if y < lo:
			lo = y
			who = c.skel.get_bone_name(sk.get_bind_bone(B[i * 4]) if sk.get_bind_bone(B[i * 4]) >= 0 else c.skel.find_bone(sk.get_bind_name(B[i * 4])))
	return lo
var who := ""
func floor_check() -> void:
	var bad := 0
	for st in 3:
		for k in [0, 4]:
			var c := Cat3D.make(k, st)
			add_child(c)
			c.set_process(false)
			var line := ""
			for n in Poses.PERIOD:
				if n in ["tumble", "swim"]: continue
				var lo := 9.0
				var at_ := ""
				for q in 4:
					c._apply(Poses.at(n, c.S, q / 4.0 + 0.05))
					var v := low(c)
					if v < lo:
						lo = v
						at_ = who
				if lo < -0.025:
					bad += 1
					line += " %s %.3f(%s)" % [n, lo, at_]
			print("floor ", Data.STAGES[st], " ", Data.cats[k].id, " below:", line if line else " none")
			c.queue_free()
	print("FLOOR CHECK ", "FAILED %d" % bad if bad else "passed")
func newposes() -> void:
	begin()
	var t := []
	stage3.add_child(Data.solid("box", "ink", Vector3(4, 0.012, 0.012)))
	for a in opt("poses", "wave,headbob,twirl,tippytap,chew,lick,bath,slap,shake,yawn,watch,roll").split(","):
		var c := Cat3D.make(int(opt("cat", "0")), int(opt("age", "2")))
		stage3.add_child(c)
		c.auto_emote = false
		c.free_phase = false
		c.play(a, 0)
		look(Vector3(0, 1.3, 6.2), Vector3(0, 0.60, 0), 22)
		for y in [-0.6, -PI / 2, 2.4]:
			c.rotation.y = y
			c.speed = 0.0
			c.phase = 0.45
			await get_tree().create_timer(0.2).timeout
			t.append(await snap())
		c.queue_free()
	save(t, 6, opt("out", "qa_newposes"))
func emotes() -> void:
	begin()
	var t := []
	for i in 8:
		var c := Cat3D.make([0, 4][i % 2], 2)
		stage3.add_child(c)
		c.emote(Cat3D.EMOTES[i])
		look(Vector3(0.6, 1.4, 5.2), Vector3(0, 0.85, 0), 22)
		await get_tree().create_timer(0.7).timeout
		t.append(await snap())
		c.queue_free()
	save(t, 4, "qa_emotes")
## Things on cats: --only=worn --ids=a,b --views=-0.5,2.6 --cats=0:2,4:1 --at=head|all
func worn() -> void:
	begin()
	var t := []
	var vs := opt("views", "-0.5,2.6").split(",")
	var cs := opt("cats", "0:2").split(",")
	var i := 0
	for id in opt("ids", "santa").split(","):
		var w := {}
		for x in id.split("+"): if Data.items.has(x): w[Data.items[x].cat] = x
		var q: PackedStringArray = cs[i % cs.size()].split(":")
		i += 1
		var c := Cat3D.make(int(q[0]), int(q[1]), w)
		stage3.add_child(c)
		c.auto_emote = false
		c.play(opt("pose", "sit"), 0)
		for v in vs:
			c.rotation.y = float(v)
			await get_tree().create_timer(0.30).timeout
			c._bt = -1.0
			if opt("at", "head") == "head":
				var h := c.head_pos()
				look(h + Vector3(0, 0.45, 3.6), h + Vector3(0, 0.12, 0), 24)
			elif opt("at", "head") == "chest":
				var h2: Vector3 = c.skel.global_transform * Rig.g(c.pose.sp[3])
				look(h2 + Vector3(0, 0.05, 3.2), h2 + Vector3(0, 0.02, 0), 17)
			else: look(Vector3(0, 1.3, 5.6), Vector3(0, 0.70 if c.stage else 0.58, 0), 24)
			await get_tree().process_frame
			await get_tree().process_frame
			t.append(await snap())
		c.queue_free()
	save(t, int(opt("cols", "6")), opt("out", "qa_worn"))

## Four complete looks and two hats, all the way round.
const LOOKS := [[4, {"head": "headphones", "face": "shades", "body": "track", "neck": "choker_chrome", "back": "wings_fly"}], [5, {"head": "clips_pearl", "body": "cardi_goth", "neck": "chains", "back": "wings_bat"}],
	[0, {"head": "cap", "body": "hoodie_skate", "neck": "chain_skate", "back": "pack_board"}], [1, {"head": "bow_head", "body": "cardi_lace", "neck": "pearls", "back": "pack_heart"}],
	[2, {"head": "helm_senna", "body": "puffer"}], [3, {"head": "santa", "body": "knit", "neck": "scarf"}]]
func turnaround() -> void:
	begin()
	var t := []
	for l in LOOKS:
		var c := Cat3D.make(int(opt("cat", str(l[0]))), int(opt("age", "2")), l[1])
		stage3.add_child(c)
		c.auto_emote = false
		c.play(opt("pose", "stand"), 0)
		for v in [0.0, 0.75, PI / 2, PI]:
			c.rotation.y = v
			await get_tree().create_timer(0.35).timeout
			c._bt = -1.0
			look(Vector3(0, 1.3, 5.8), Vector3(0, 0.74, 0), 25)
			await get_tree().process_frame
			await get_tree().process_frame
			t.append(await snap())
		c.queue_free()
	save(t, 4, opt("out", "qa_turnaround"))

## One pose at eight moments: --only=sweep --pose=sit --cat=0 --age=2 [--turn=0.4]
func sweep() -> void:
	begin()
	var t := []
	for v in opt("turn", "0.4").split(","):
		var c := Cat3D.make(int(opt("cat", "0")), int(opt("age", "2")), {})
		stage3.add_child(c)
		c.auto_emote = false
		c.free_phase = false
		c.play(opt("pose", "sit"), 0)
		c.rotation.y = float(v)
		c.speed = 0.0
		c.mood = opt("mood", "neutral")
		for i in 8:
			c.phase = i / 8.0
			await get_tree().create_timer(0.25).timeout
			c._bt = -1.0
			look(Vector3(0, 1.0, 5.6), Vector3(0, 0.62, 0), 22)
			await get_tree().process_frame
			t.append(await snap())
		c.queue_free()
	save(t, 8, opt("out", "qa_sweep"))
## How far worn things dip below the floor, and how they look when a cat rolls over:  --only=dips  or  --only=rolls
func lowest(c: Cat3D, n: MeshInstance3D) -> float:
	var a := (n.mesh as ArrayMesh).surface_get_arrays(0)
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var lo := 9.0
	if n.skin == null:
		for p in P: lo = minf(lo, (n.transform * p).y)
		return lo
	var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var M: Array[Transform3D] = []
	for i in n.skin.get_bind_count():
		var b := n.skin.get_bind_bone(i)
		if b < 0: b = c.skel.find_bone(n.skin.get_bind_name(i))
		M.append(c.skel.get_bone_global_pose(b) * n.skin.get_bind_pose(i))
	for i in range(0, P.size(), 3):
		var y := 0.0
		for k in 4: if W[i * 4 + k] > 0.0: y += W[i * 4 + k] * (M[B[i * 4 + k]] * P[i]).y
		lo = minf(lo, y)
	return lo
## Lowest point of a ring and all that hangs from it. Its bones are its own, in the cat's space.
func ring_low(c: Cat3D) -> float:
	var n: MeshInstance3D = c.ring.get_child(0)
	var a := (n.mesh as ArrayMesh).surface_get_arrays(0)
	var lo := 9.0
	for i in range(0, a[Mesh.ARRAY_VERTEX].size(), 3):
		var y := 0.0
		for k in 4:
			var w: float = a[Mesh.ARRAY_WEIGHTS][i * 4 + k]
			if w <= 0.0: continue
			var j: int = a[Mesh.ARRAY_BONES][i * 4 + k]
			var b := n.skin.get_bind_bone(j)
			if b < 0: b = c.ring.find_bone(n.skin.get_bind_name(j))
			y += w * (c.ring.transform * (c.ring.get_bone_global_pose(b) * (n.skin.get_bind_pose(j) * a[Mesh.ARRAY_VERTEX][i]))).y
		lo = minf(lo, y)
	return lo
func dips() -> void:
	var bad := 0
	var ids: Array = Data.items.values().filter(func(i): return i.cat in ["neck", "body"] and Data.has_model(i.id + "_kitten_std")).map(func(i): return i.id)
	for st in 3:
		var worst := {}
		for k in [0, 4]:
			for id in ids:
				var c := Cat3D.make(k, st, {Data.items[id].cat: id})
				add_child(c)
				c.set_process(false)
				for n in ["sit", "stand", "walk", "run", "loaf", "sleep", "eat", "stretch", "crouch", "groom", "knead", "bat"]:
					for q in 2:
						c._apply(Poses.at(n, c.S, q / 2.0 + 0.1))
						var v := ring_low(c) if c.ring else lowest(c, c.clothes[0])
						if v < -0.02:
							if not worst.has(id): worst[id] = {}
							worst[id][n] = minf(worst[id].get(n, 0.0), snappedf(v, 0.001))
				c.free()
		bad += worst.size()
		print("dips ", Data.STAGES[st], " ", worst)
	print("DIPS: %d pieces reach under the floor before the shader's settle() lays them on it (toon.gdshaderinc)" % bad)
func rolls() -> void:
	var t := []
	for id in ["backpack", "pack_heart", "bag_sling", "bag_chrome", "wings_angel", "wings_bat", "wings_fly", "pack_bat"]:
		for v in [0.35, 1.9]:
			begin()
			var c := Cat3D.make(0, 2, {"back": id})
			stage3.add_child(c)
			c.play("roll", 0)
			c.rotation.y = v
			look(Vector3(0, 1.9, 4.2), Vector3(0, 0.35, 0), 30)
			await get_tree().create_timer(0.5).timeout
			t.append(await snap())
	save(t, 8, "qa_rolls")
## Neckwear on bent-down cats, and a bag slipping off step by step:  --only=bends
func bends() -> void:
	var t := []
	for q in [["bow_velvet", 0], ["pearls", 0], ["chains", 1], ["bow_velvet", 1], ["collar_red_bell", 1], ["pearls", 2], ["chains", 2], ["scarf", 1]]:
		for ps in ["eat", "sit"] if t.size() < 8 else ["crouch"]:
			begin()
			var c := Cat3D.make(0, q[1], {"neck": q[0]})
			stage3.add_child(c)
			c.play(ps, 0)
			c.rotation.y = 0.9
			look(Vector3(0, 0.7, 4.0), Vector3(0, 0.45, 0), 30)
			await get_tree().create_timer(0.4).timeout
			t.append(await snap())
	for i in 4:
		begin()
		var c := Cat3D.make(0, 2, {"back": "backpack"})
		stage3.add_child(c)
		c.set_process(false)
		c.rotation.y = 0.35
		c._apply(Poses.at("flop", c.S, [0.2, 0.4, 0.55, 0.7][i]))
		look(Vector3(0, 1.5, 4.2), Vector3(0, 0.45, 0), 32)
		await get_tree().create_timer(0.3).timeout
		t.append(await snap())
	save(t, 8, "qa_bends")
