extends Screen
## Three walk-in shops, each run by a cat. Things stand on real shelves; tap one there or in the row below, and the
## camera glides over to it. Clover lets you try on as much as you like before you buy.
const NAMES := ["Bruno's Furniture", "Clover's Boutique", "Pepper's Snacks"]
const KEEP := [[4, {"head": "pencil_ear"}, "apron_bruno"], [1, {"head": "beret", "face": "glasses", "neck": "scarf"}, ""], [3, {"head": "toque", "neck": "bow_red"}, "apron_pepper"]]
const TB := [[["Beds", ["bed"]], ["Furniture", ["furn"]], ["Trinkets", ["trinket"]], ["Rugs", ["rug"]], ["Plants", ["plant", "hang"]], ["Wall art", ["poster", "shelf"]], ["Curtains", ["curtain"]], ["Lights", ["lights"]], ["Wallpaper", ["wall"]], ["Floors", ["floor"]]], [["Outfits", ["body"]], ["Head", ["head"]], ["Face", ["face"]], ["Neck", ["neck"]], ["Back", ["back"]]], [["Food", ["food"]], ["Bowls", ["bowl"]], ["Toys", ["toy"]]]]
const HELLO := [["Mind the sawdust. Welcome!", "Sat on it myself. Very solid.", "Take a seat. Take a nap."], ["Darling! Let's find your look.", "Oh, those ears deserve something.", "Try it all on. I insist."], ["Hi hi! It's all fresh today!", "Smell that? That's the good tuna.", "One for now, one for later?"]]
const SOLD := [["Good pick. It'll outlive the sofa.", "I'll wrap it in paper. You get the paper."], ["Stunning! The street will stare.", "Oh, that is SO you."], ["Yay! Enjoy every crumb!", "You have excellent taste!"]]
const POOR := ["No rush. It isn't going anywhere.", "I'll keep it warm for you, darling.", "Aw! Win a game and come back!"]
const LINES := {"y2k": "Shiny! Straight from the year 2000.", "goth_grunge": "Moody. I like it.", "skater": "Kick, push, nap.", "cutesy": "Too sweet. I nearly fainted.", "comfy": "Cosy as a sunny windowsill.", "racing": "Fast. Even when you sit still.", "seasonal": "Smells like snow and biscuits.", "plants": "Please don't chew it. Much.",
	"bed": "Tested by me. For nine hours.", "food": "Fresh this morning!", "toy": "It fights back. Barely.", "wall": "Hold it up to the light. Nice, hm?", "floor": "Good for sliding in socks."}
const LOOK := [["shop_wall_a", "floor_wood", Color("9db494"), "bunt_a", "lamp_a"], ["shop_wall_b", "shop_floor_b", Color("fff3ec"), "bunt_b", "lamp_b"], ["shop_wall_c", "shop_floor_c", Color("7fbfae"), "bunt_c", "lamp_c"]]
const BZ := -2.6                  # back wall
const HX := 2.6                   # side walls
const POSES := ["sit", "happy", "stand", "wave", "stretch", "loaf"]
const REST := [Vector3(-0.78, 0, 0.85), Vector3(0.30, 0.185, 0.75), Vector3(-0.70, 0.02, 0.75)]     # your cat, looking round
const WATCH := [Vector3(-1.12, 0, 0.95), Vector3(0.30, 0.185, 0.75), Vector3(-0.95, 0.02, 0.55)]   # and next to something it likes
var w := 0
var tab := 0
var sel := ""
var keeper: Cat3D
var c: Cat3D
var show: Node3D
var stand_in: Node3D              # the display wall, only out when it is needed
var slots: Array = []             # {p, size, hang, node, id}
var spots: Array = []             # shelf places for the open drawer of goods
var trial := {}
var panel: Control
var card: Control
var bubble: Control
var bubble_l: Label
var bub_t := 0.0
var moved := 0.0
var cheer := 0.0
var wave := 0.0
var pose_i := 0
var spin := 0.0
var at := Vector3.ZERO            # camera now
var eye := Vector3.ZERO
var at_to := Vector3.ZERO
var eye_to := Vector3.ZERO
var special := ""
var star := []                    # the special and its sign; Bruno clears the turntable when he shows you something
var scroll_x := 0

func setup() -> void:
	w = arg if arg is int else 0
	State.light_mood(State.MOODS.afternoon)
	_room()
	[_bruno, _clover, _pepper][w].call()
	_people()
	special = today_special(w)
	header(NAMES[w])
	_bubble_ui()
	fill()
	home_view()
	at = at_to + Vector3(0, 0.25, 0)
	eye = eye_to + Vector3(0, 0.3, 1.9)
	Sfx.music("shop")
	Sfx.play("bell")
	wave = 2.0
	say(HELLO[w][randi() % 3], 4.5)
func leave() -> void: pass
func back() -> void:
	if sel != "": unpick()
	else: Main.me.go("town")

# ------------------------------------------------------------------ the room
func put(id: String, p: Vector3, ry := 0.0, sc := 1.0, tint := Color.WHITE) -> Node3D:
	if not Data.has_mesh(id): return null
	var n := Data.prop(id, sc)
	if tint != Color.WHITE and n.material_override:
		n.material_override = n.material_override.duplicate()
		n.material_override.set_shader_parameter("tint", tint)
	n.position = p
	n.rotation.y = ry
	add_child(n)
	return n
## Things up in the air throw no shadow: it would only smear the wallpaper.
func air(n: Node3D) -> void: if n is GeometryInstance3D: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func surf(id: String, q: Rect2) -> MeshInstance3D: return Data.tiled(id, q) if Data.has_tile(id) else Data.quad(q.size.x, q.size.y, Data.surface(id if Data.SURF.has(id) else "wall_stripe" if id.begins_with("wall") else "floor_wood"))
func _room() -> void:
	var hole := Rect2(-2.15, 2.62, 1.35, 1.65) if w != 1 else Rect2(-1.85, 2.72, 1.35, 1.65)
	var H := 7.4
	for q in [Rect2(-HX, 0, HX * 2, hole.position.y), Rect2(-HX, hole.end.y, HX * 2, H - hole.end.y), Rect2(-HX, hole.position.y, hole.position.x + HX, hole.size.y), Rect2(hole.end.x, hole.position.y, HX - hole.end.x, hole.size.y)]:
		var m := surf(LOOK[w][0], q)
		m.position.z = BZ
		add_child(m)
	for s in [-1, 1]:
		var m := surf(LOOK[w][0], Rect2(-4.5, 0, 9, H))
		m.position = Vector3(s * HX, 0, BZ + 4.5)
		m.rotation.y = -s * PI / 2
		add_child(m)
	var f := surf(LOOK[w][1], Rect2(-HX, -4.5, HX * 2, 9))
	f.rotation.x = -PI / 2
	f.position.z = BZ + 4.5
	add_child(f)
	for i in 4: put("show_wains", Vector3(-HX + 0.65 + i * 1.3, 0, BZ), 0, 1, LOOK[w][2])
	for s in [-1, 1]:
		for i in 5: put("show_wains", Vector3(s * HX, 0, BZ + 0.65 + i * 1.3), -s * PI / 2, 1, LOOK[w][2])
	# daylight and a real street outside the glass
	var sky := ShaderMaterial.new()
	sky.shader = load("res://shaders/sky.gdshader")
	sky.set_shader_parameter("aspect", 1.0)
	sky.set_shader_parameter("horizon", 0.24)
	sky_now(sky)
	var c0 := Vector3(hole.get_center().x, hole.get_center().y, BZ)
	var sq := Data.quad(2.4, 2.6, sky, false)
	sq.position = c0 + Vector3(0, 0, -0.5)
	add_child(sq)
	air(put("window", c0))
	var cu := ["cur_plaid", "cur_lace", "cur_pink"][w] as String
	if Data.has_model(cu): air(put(cu, c0))
	air(put(LOOK[w][3], Vector3(0, 5.35, BZ + 0.10), 0, 1.32))
	air(put(LOOK[w][3], Vector3(0, 6.15, BZ + 1.6), 0, 1.40))
	for i in 3: air(put(LOOK[w][4], Vector3([-1.35, 0.15, 1.5][i], [6.0, 5.75, 6.1][i], [-1.0, -0.6, -1.1][i]), 0, 1.15))
	put("doorbell", Vector3(-HX, 3.4, 0.4), PI / 2, 1.3)
func shelf(x: float, y: float, sc := 1.0, n := 3) -> void:
	put("show_shelf", Vector3(x, y, BZ), 0, 1.15 * sc)
	for i in n: spots.append({"p": Vector3(x + (i - (n - 1) * 0.5) * (1.62 / n) * sc, y + 0.032 * sc, BZ + 0.23 * sc), "size": Vector2(1.44 / n, 0.58)})
func _bruno() -> void:
	put("counter_wood", Vector3(-0.95, 0, -0.95))
	put("register", Vector3(-1.55, 0.86, -0.95), 0.25)
	shelf(1.35, 2.02)
	shelf(1.35, 2.98)
	shelf(1.35, 3.94)
	put("chalk_a", Vector3(HX, 2.4, -0.7), -PI / 2, 1.25)
	put("show_tools", Vector3(0.02, 3.3, BZ), 0, 0.64)
	put("show_wood", Vector3(2.0, 0, -2.05), -0.4, 1.15)
	put("post_moon", Vector3(0.02, 2.22, BZ), 0, 1.4)
	put("show_tools", Vector3(-HX, 2.2, -0.9), PI / 2, 1.1)
	put("pl_monstera", Vector3(-2.05, 0, 0.55), 0.4, 1.35)
	put("rug_street", Vector3(-1.25, 0.0, 0.95), 0.12, 0.85)
	put("show_turn", Vector3(0.62, 0, 0.75))
	spots.append({"p": Vector3(0.62, 0.15, 0.75), "size": Vector2(1.45, 1.30), "special": true})
	stand_in = Node3D.new()
	add_child(stand_in)
	stand_in.position = Vector3(0.62, 0.0, -0.12)
	var fr := Data.prop("show_wall")
	stand_in.add_child(fr)
	stand_in.visible = false
func _clover() -> void:
	put("counter_bout", Vector3(-1.30, 0, -1.05))
	put("register", Vector3(-1.78, 0.835, -1.00), 0.35, 0.80)
	put("show_rail", Vector3(1.30, 0, -2.05), 0, 1.12)
	for i in 3: spots.append({"p": Vector3(0.72 + i * 0.56, 1.66, -2.05), "size": Vector2(0.60, 0.80), "hang": true})
	shelf(1.30, 2.36, 1.0, 2)
	shelf(1.30, 3.28, 1.0, 2)
	shelf(1.30, 4.20)
	put("show_podium", Vector3(0.30, 0, 0.75))
	put("show_mirror", Vector3(1.66, 0, -0.55), -0.60, 1.18)
	put("chalk_b", Vector3(HX, 2.5, -0.9), -PI / 2, 1.25)
	put("post_cat", Vector3(-0.12, 3.05, BZ), 0, 1.4)
	put("post_star", Vector3(-0.12, 4.05, BZ), 0, 1.4)
	put("post_cat", Vector3(-HX, 2.4, -1.0), PI / 2, 1.4)
	put("pl_tulip", Vector3(-2.1, 0, 0.35), 0, 1.6)
	put("rug_heart", Vector3(-1.2, 0.0, 0.95), 0.2, 0.9)
	spots.append({"p": Vector3(-0.80, 0.835, -0.95), "size": Vector2(0.40, 0.40), "special": true})
func _pepper() -> void:
	put("counter_case", Vector3(0.10, 0, -0.75))
	put("register", Vector3(-0.78, 1.015, -0.78), 0.3, 0.88)
	for i in 4: spots.append({"p": Vector3(-0.72 + i * 0.55, 0.516, -0.68), "size": Vector2(0.42, 0.20)})
	for i in 4: spots.append({"p": Vector3(-0.72 + i * 0.55, 0.748, -0.80), "size": Vector2(0.38, 0.21)})
	put("show_shelf", Vector3(1.35, 2.35, BZ), 0, 1.15)
	put("show_shelf", Vector3(1.35, 3.25, BZ), 0, 1.15)
	put("show_shelf", Vector3(1.35, 4.15, BZ), 0, 1.15)
	for i in 6: put(["jar_a", "jar_b", "jar_c"][(i * 2 + i / 3) % 3], Vector3(0.78 + (i % 3) * 0.56, [3.28, 4.18][i / 3], BZ + 0.24), i * 0.5, 1.45)
	for i in 3: spots.append({"p": Vector3(0.80 + i * 0.55, 2.385, BZ + 0.24), "size": Vector2(0.48, 0.55)})
	put("chalk_c", Vector3(HX, 2.5, -0.7), -PI / 2, 1.25)
	put("chalk_c", Vector3(0.02, 3.35, BZ), 0, 0.80)
	put("post_ghost", Vector3(-HX, 2.4, -1.0), PI / 2, 1.4)
	put("crate_fish", Vector3(-1.95, 0, -0.35), 0.5, 1.2)
	put("pl_snake", Vector3(2.08, 0, -1.75), 0, 1.4)
	put("rug_round", Vector3(-0.75, 0.0, 1.0), 0, 0.95)
	put("show_plate", Vector3(0.42, 1.015, -0.72), 0, 0.74)
	spots.append({"p": Vector3(1.00, 1.215, -0.76), "size": Vector2(0.42, 0.36), "special": true})
	put("show_cake", Vector3(1.00, 1.015, -0.76), 0, 0.95)
	var g := ShaderMaterial.new()
	g.shader = Shader.new()
	g.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;\nvoid fragment(){float s=UV.x*4.6+UV.y*1.1;float k=step(abs(fract(s)-0.30),0.045)+step(abs(fract(s)-0.42),0.014);ALBEDO=mix(vec3(0.78,0.93,0.95),vec3(1.0),k);ALPHA=0.10+0.34*k;}"
	var q := Data.quad(2.2, 0.47, g, false)
	q.position = Vector3(0.10, 0.75, -0.43)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	for s in [-1, 1]:
		var e := Data.quad(0.64, 0.47, g, false)
		e.position = Vector3(0.10 + s * 1.11, 0.75, -0.76)
		e.rotation.y = PI / 2
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(e)
func _people() -> void:
	var k: Array = KEEP[w]
	var wear := {}
	for sl in k[1]: if Data.has_mesh(k[1][sl]) or Data.has_model(k[1][sl] + "_adult_std"): wear[sl] = k[1][sl]
	keeper = Cat3D.make(k[0], 2, wear)
	keeper.scale = Vector3.ONE * [1.14, 1.0, 1.02][w]
	keeper.position = [Vector3(-0.88, 0.56, -1.80), Vector3(-1.24, 0.54, -1.80), Vector3(-0.20, 0.74, -1.62)][w]
	keeper.rotation.y = [0.12, 0.18, 0.05][w]
	add_child(keeper)
	if k[2] != "":
		var gid := "%s_adult_%s" % [k[2], "fluff" if Data.cats[k[0]]["var"] == "fluff" else "std"]
		if Data.has_model(gid): keeper.put_on(gid, k[2])
	var st := Data.solid("cyl", "wood", Vector3(0.9, keeper.position.y, 0.9))
	st.position = keeper.position - Vector3(0, keeper.position.y / 2 , 0)
	add_child(st)
	keeper.play("sit", 0)
	c = Cat3D.from_state(State.cat())
	trial = State.cat().wear.duplicate()
	c.position = REST[w]
	c.rotation.y = [0.75, 0.25, 0.9][w]
	add_child(c)
	c.play("sit", 0)

# ------------------------------------------------------------------ goods
func single(id: String) -> bool: return not (Data.items[id].cat in ["food", "plant", "poster", "trinket", "hang", "furn"])
func list(t := -1) -> Array:
	var o := []
	for k in TB[w][tab if t < 0 else t][1]:
		for id in Data.by_cat.get(k, []):
			if int(Data.items[id].price) > 0: o.append(id)
	return o
## One thing a day, the same for everyone, with a little star on it.
static func today_special(shop: int) -> String:
	var o := []
	for t in TB[shop]:
		for k in t[1]:
			for id in Data.by_cat.get(k, []):
				if int(Data.items[id].price) >= 20 and not (k in ["wall", "floor", "curtain", "lights", "rug", "hang", "poster", "shelf"]): o.append(id)
	return o[(State.today() * 7 + shop * 13) % o.size()] if o.size() else ""
## A thing to stand on a surface: its foot is at 0, its middle at x = z = 0. meta "size" tells how big it is.
func goods(id: String) -> Node3D:
	var h := Node3D.new()
	var k: String = Data.items[id].cat
	var n: MeshInstance3D
	var b := AABB(Vector3(-0.5, 0, -0.02), Vector3(1, 1, 0.04))
	if k in ["wall", "floor"]:
		n = surf(id, Rect2(-0.5, 0, 1, 1))
		if not Data.has_tile(id): n.position.y = 0.5
		var rim := Data.solid("box", "wood", Vector3(1.08, 1.08, 0.05))
		rim.position = Vector3(0, 0.5, -0.03)
		h.add_child(rim)
		b = AABB(Vector3(-0.54, -0.04, -0.06), Vector3(1.08, 1.08, 0.07))
	elif Data.has_mesh(id) and not Data.has_model(id + "_adult_std"):
		n = Data.prop(id)
		b = Data.bounds(id)
	elif Data.has_model(id + "_adult_std"):
		var gid := id + "_adult_std"
		n = MeshInstance3D.new()
		n.mesh = Data.model(gid).mesh
		n.material_override = Data.paint(gid, "", true)
		b = n.mesh.get_aabb()
		if k == "body" and Data.has_model("show_form"):
			h.add_child(Data.prop("show_form"))
			b = b.merge(Data.bounds("show_form"))
	else:
		var t: Node3D = fx.sprite(id if UI.icon(id) else "ic_gift", 1.0)
		t.position.y = 0.5
		h.add_child(t)
		h.set_meta("size", Vector3.ONE)
		h.set_meta("flat", true)
		return h
	h.add_child(n)
	var off := Vector3(-b.get_center().x, -b.position.y, -b.get_center().z)
	for q in h.get_children(): q.position += off
	h.set_meta("size", b.size)
	return h
func _restock() -> void:
	star = []
	for s in slots: if is_instance_valid(s.node): s.node.queue_free()
	slots.clear()
	var ids := list()
	var hung := []                          # the rail always carries wings, bags and neckwear, the shelves this drawer
	if w == 1: hung = (list() if tab >= 3 else []) + list(4) + list(3)
	var free := spots.filter(func(s): return not s.has("special") and not s.has("hang"))
	var more := []                          # a short drawer is topped up from the next ones, so no shelf is bare
	for t in range(1, TB[w].size()):
		var u: int = (tab + t) % TB[w].size()
		if not (TB[w][u][1][0] in ["wall", "floor", "rug", "curtain", "lights"]): more += list(u)
	if ids.size() < free.size(): ids += more.slice(0, free.size() - ids.size())
	var i := 0
	var hi := 0
	for s in spots:
		var id := ""
		if s.has("special"): id = special
		elif s.has("hang"):
			while hi < hung.size() and not Data.has_mesh(hung[hi]): hi += 1
			if hi < hung.size(): id = hung[hi]
			hi += 1
		else:
			if i >= ids.size(): continue
			var step := maxf(1.0, float(ids.size()) / free.size())
			var j := int(i * step)
			if j >= ids.size(): continue
			id = ids[j]
			i += 1
		if id == "": continue
		var n := goods(id)
		var z: Vector3 = n.get_meta("size")
		var hang: bool = s.has("hang")
		var k: float
		if hang:
			k = minf(s.size.x / maxf(z.x, z.z), 0.55 / z.y)
			for q in n.get_children(): q.position.y -= z.y
		else: k = minf(s.size.x / maxf(z.x, z.z * 0.8), s.size.y / z.y)
		n.scale = Vector3.ONE * k * 0.96
		n.position = s.p
		if not hang and z.z < 0.2 * z.x: n.rotation.x = -0.10
		elif not hang: n.rotation.y = 0.85 if Data.items[id].cat == "body" else 0.35
		if z.y < 0.12 * z.x:                              # rugs stand up, rolled forward a little, so you see them
			n.rotation = Vector3(PI / 2 - 0.12, 0, 0)
			n.scale = Vector3.ONE * minf(s.size.x / z.x, s.size.y / z.z)
			n.position += Vector3(0, z.z * n.scale.x / 2, -0.06)
		if Data.items[id].cat == "poster":                # a miniature needs a finer pen, or its outline covers the picture
			for q in n.get_children():
				if q is MeshInstance3D and q.material_override:
					q.material_override = q.material_override.duplicate()
					var pen := q.material_override.next_pass.duplicate() as ShaderMaterial if q.material_override.next_pass else null
					if pen: pen.set_shader_parameter("width", 0.0009)
					q.material_override.next_pass = pen
		add_child(n)
		slots.append({"id": id, "node": n, "p": s.p + Vector3(0, (z.y * k * 0.5) * (-1.0 if hang else 1.0), 0)})
		if s.has("special"):
			var e := Data.prop("show_special", 0.9) if Data.has_model("show_special") else null
			if e:
				e.position = s.p + ([Vector3(-0.55, 0, 0.72), Vector3(0.02, 0, 0.27), Vector3(0.0, -0.20, 0.27)][w] as Vector3)
				if w > 0: e.scale = Vector3.ONE * [1, 0.5, 0.62][w]
				n.set_meta("sign", e)
				star = [n, e]
				slots.append({"id": id, "node": e, "p": e.position})
				add_child(e)

# ------------------------------------------------------------------ camera
func home_view() -> void:
	at_to = [Vector3(0.0, 1.55, -0.6), Vector3(-0.05, 1.55, -0.6), Vector3(0.05, 1.60, -0.6)][w]
	eye_to = [Vector3(0.15, 2.6, 7.9), Vector3(0.05, 2.55, 7.8), Vector3(0.1, 2.65, 7.8)][w]
## Frame something of a given size, leaving the lower part of the screen to the row of goods.
func frame(p: Vector3, s: Vector3, from := Vector3(0.12, 0.30, 1.0)) -> void:
	var a := size().x / maxf(1.0, size().y)
	var d := maxf(s.y / 0.42, maxf(s.x, s.z) / (0.62 * a)) * 1.02 + 0.9
	at_to = p - Vector3(0, d * 0.105, 0)
	eye_to = p + from.normalized() * clampf(d, 2.0, 8.2)
	eye_to.x = clampf(eye_to.x, -2.3, 2.3)

# ------------------------------------------------------------------ choosing
func _drop() -> void:
	if show: show.queue_free()
	show = null
	if stand_in:
		stand_in.visible = false
		for n in stand_in.get_children(): if n.has_meta("try"): n.queue_free()
func unpick() -> void:
	sel = ""
	_drop()
	if w == 1: dress_try()
	_to(REST[w])
	home_view()
	_row()
	_card()
func pick(id: String) -> void:
	if not (id in list()):                 # tapped the special from another drawer
		for t in TB[w].size(): if id in list(t): tab = t
		fill()
	sel = id
	spin = 0.0
	_drop()
	var it: Dictionary = Data.items[id]
	Sfx.play("soft")
	if w == 1:
		trial[it.cat] = id
		dress_try()
		c.squash = 0.88
		c.play("happy" if not (it.cat in ["back", "body"]) else "stand")
		var up := c.head_pos().y - c.position.y          # a kitten needs a closer look than a grown cat
		var hp := c.position + Vector3(0, up + 0.08, 0.1)
		var gr := clampf(up / 1.07, 0.55, 1.1)
		match String(it.cat):
			"head", "face": frame(hp + Vector3(0, 0.08, 0), Vector3(1.0, 1.05, 0.9) * gr)
			"neck": frame(hp - Vector3(0, 0.22 * gr, 0), Vector3(1.0, 1.05, 0.9) * gr)
			_: frame(c.position + Vector3(0.26 * gr, 0.80 * gr, 0), Vector3(1.95, 1.9, 1.2) * maxf(gr, 0.8))
		_turn({"back": 2.45, "body": 0.95}.get(it.cat, 0.12))
		fx.burst(c.head_pos() + Vector3(0, 0.2, 0.3), ["ic_star", "ic_love"], 5, 1.2, 0.8, 0.16)
	elif w == 0: _show_home(id, it)
	else: _show_snack(id)
	var theirs: String = LINES.get(it.theme, "Good eye!") if w < 2 else ["Good eye!", "Ooh, my favourite!", "Everyone asks for that one."].pick_random()
	say(LINES[it.cat] if LINES.has(it.cat) and randf() < 0.6 else theirs, 3.6)
	_to(WATCH[w])
	keeper.look_at_point = c.head_pos() if w == 1 else (show.position if show else c.head_pos())
	keeper.mood = "neutral"
	_row()
	_card()
func _to(p: Vector3) -> void: if c.position.distance_to(p) > 0.02: create_tween().set_trans(Tween.TRANS_SINE).tween_property(c, "position", p, 0.4)
func _turn(y: float) -> void: create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(c, "rotation:y", y, 0.45)
func dress_try() -> void: c.dress(trial)
func _pop(n: Node3D) -> void:
	var s := n.scale
	n.scale = s * 0.7
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n, "scale", s, 0.28)
## Bruno: everything at the size it will be at home, next to your cat.
func _show_home(id: String, it: Dictionary) -> void:
	var tc := Vector3(0.62, 0.15, 0.75)
	if it.cat in ["bed", "furn", "plant", "trinket", "rug"]:
		show = goods(id)
		show.scale = Vector3.ONE * Room.FS
		show.position = tc
		var z: Vector3 = show.get_meta("size") * Room.FS
		add_child(show)
		_pop(show)
		show.set_meta("turns", true)
		frame(tc + Vector3(-0.42, maxf(z.y, 1.35) * 0.5, 0), Vector3(2.35 if it.cat != "trinket" else 1.9, maxf(z.y, 1.5), 1.2), Vector3(0.10, 0.42, 1.0))
		c.look_at_point = tc + Vector3(0, z.y * 0.6, 0)
		return
	stand_in.visible = true
	var add := func(n: Node3D, p: Vector3, s := 1.0) -> void:
		n.position = p
		n.scale = Vector3.ONE * s
		n.set_meta("try", true)
		stand_in.add_child(n)
	var paper: String = id if it.cat == "wall" else String(State.s.room.wall)
	add.call(surf(paper, Rect2(-1.15, 0.11, 2.3, 2.26)) if Data.has_tile(paper) else surf(paper, Rect2(-1.15, -1.13, 2.3, 2.26)), Vector3(0, 0 if Data.has_tile(paper) else 1.24, 0.027))
	match String(it.cat):
		"floor":
			var n := surf(id, Rect2(-0.95, -0.62, 1.9, 1.24))
			n.rotation.x = -PI / 2
			var rim := Data.solid("box", "wood", Vector3(1.98, 0.05, 1.32))
			add.call(rim, Vector3(0, 0.178, 0.87))
			rim.scale = Vector3(1.98, 0.05, 1.32)
			add.call(n, Vector3(0, 0.206, 0.87))
		"poster", "shelf":
			if Data.has_mesh(id): add.call(Data.prop(id), Vector3(0, 1.45, 0.03 + (0.0 if Data.has_model(id) else 0.1)), Room.FS)
		"hang":
			if Data.has_mesh(id): add.call(Data.prop(id), Vector3(0, 2.15, 0.03), Room.FS)
		"lights":
			if Data.has_model(id):
				var b := Data.bounds(id)
				var s := minf(2.2 / b.size.x, 1.8 / b.size.y)
				add.call(Data.prop(id), Vector3(-b.get_center().x * s, 2.2 - b.end.y * s, 0.04 - b.position.z * s), s)
		"curtain":
			var sky := ShaderMaterial.new()
			sky.shader = load("res://shaders/sky.gdshader")
			sky_now(sky)
			add.call(Data.quad(1.15, 1.45, sky, false), Vector3(0, 1.32, 0.045))
			add.call(Data.prop("window"), Vector3(0, 1.32, 0.22), 0.80)
			if Data.has_model(id): add.call(Data.prop(id), Vector3(0, 1.32, 0.22), 0.80)
	stand_in.scale = Vector3.ONE
	_pop(stand_in)
	frame(stand_in.position + Vector3(-0.1, 1.25, 0.1), Vector3(2.5, 2.5, 0.6), Vector3(0.06, 0.16, 1.0))
	c.look_at_point = stand_in.position + Vector3(0, 1.4, 0)
## Pepper: on a plate, on the counter.
func _show_snack(id: String) -> void:
	show = goods(id)
	var z: Vector3 = show.get_meta("size")
	var k := minf(0.46 / maxf(z.x, z.z), 0.52 / z.y)
	show.scale = Vector3.ONE * k
	show.position = Vector3(0.42, 1.035, -0.72)
	add_child(show)
	show.set_meta("turns", true)
	_pop(show)
	frame(show.position + Vector3(-0.12, z.y * k * 0.5 + 0.06, 0), Vector3(0.95, 0.85, 0.5), Vector3(0.05, 0.42, 1.0))
	c.look_at_point = show.position
	c.mood = "starry_awe"

# ------------------------------------------------------------------ the row of goods and the price card
func fill() -> void:
	if panel: panel.queue_free()
	var names := []
	for t in TB[w]: names.append(t[0])
	var chips := tabs(names, tab, func(i):
		tab = i
		scroll_x = 0
		unpick()
		fill())
	chips.custom_minimum_size.y = 88
	for b in chips.find_children("*", "Button", true, false):
		b.add_theme_font_size_override("font_size", 34)
		UI.tint_button(b, UI.PINK if b.text == names[tab] else UI.PAPER, 22, 20, 8)
	var row := ScrollContainer.new()
	row.name = "goods"
	row.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	row.custom_minimum_size = Vector2(1000, 214)
	panel = bottom(UI.panel(UI.column([chips, row], 8)), 0)
	panel.add_theme_constant_override("margin_left", 0)
	panel.add_theme_constant_override("margin_right", 0)
	(panel.get_child(0) as PanelContainer).add_theme_stylebox_override("panel", UI.box(UI.PAPER, 40, 6, 0, 26, 16))
	_restock()
	_row()
	_card()
func _row() -> void:
	var sc: ScrollContainer = panel.find_child("goods", true, false)
	if sc.get_child_count(): scroll_x = sc.scroll_horizontal
	for n in sc.get_children():
		sc.remove_child(n)
		n.queue_free()
	var r := []
	for id in list():
		var own: bool = State.have(id) > 0 and single(id)
		var v := UI.pic(id, func(): (unpick if id == sel else pick.bind(id)).call(), UI.PINK if id == sel else UI.MINT if w == 1 and trial.get(Data.items[id].cat) == id else Color.WHITE, 158, "", "×%d" % State.have(id) if State.have(id) > 1 else "")
		if id == special:
			var st := UI.image("ic_star", 50)
			st.position = Vector2(-4, -8)
			v.get_node("b").add_child(st)
		v.add_child(UI.label("yours", 28, UI.DIM) if own else UI.row([UI.image("ic_coin", 32), UI.label(str(int(Data.items[id].price)), 31, UI.INK if State.s.coins >= Data.items[id].price else UI.ROSE)], 4))
		(v.get_node("b") as Button).mouse_filter = Control.MOUSE_FILTER_PASS
		v.mouse_filter = Control.MOUSE_FILTER_PASS
		r.append(v)
	sc.add_child(UI.row(r, 12))
	await get_tree().process_frame
	if is_instance_valid(sc): sc.scroll_horizontal = scroll_x
func basket() -> Array:
	var o := []
	if w == 1: for sl in trial: if Data.items.has(trial[sl]) and State.have(trial[sl]) == 0: o.append(trial[sl])
	return o
func total(ids: Array) -> int: return ids.reduce(func(a, id): return a + int(Data.items[id].price), 0)
func _card() -> void:
	if card: card.queue_free()
	card = null
	if sel == "" and basket().is_empty(): return
	var r := []
	var ids := basket()
	if sel != "":
		var p := int(Data.items[sel].price)
		var own: bool = State.have(sel) > 0 and single(sel)
		var nm := UI.label(Data.item_name(sel), 42)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sub := UI.label("Today's Special" if sel == special else {"y2k": "Y2K", "goth_grunge": "Goth / Grunge", "skater": "Skater", "cutesy": "Cutesy", "comfy": "Cosy", "racing": "Racing", "seasonal": "Seasonal", "plants": "Garden"}.get(Data.items[sel].theme, ""), 28, UI.ROSE if sel == special else UI.DIM)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var col := UI.column([UI.wrap(nm, 330 if w == 1 else 480), sub], 0)
		r.append(col)
		if w == 1: r.append(UI.button("Take off" if trial.get(Data.items[sel].cat) == sel else "Try on", toggle, UI.LILAC, 36))
		var b := UI.button("Yours" if own else str(p), buy, UI.MINT, 42, "" if own else "ic_coin")
		b.name = "buy"
		b.disabled = own
		r.append(b)
	if w == 1:
		r.append(UI.button("Pose", pose, UI.GOLD, 34))
		if ids.size() > 1 or sel == "":
			var t := UI.button("Buy look %d" % total(ids), buy_look, UI.PINK, 34)
			t.name = "look"
			if sel == "": r.append(UI.button("Clear", clear_try, UI.LILAC, 34))
			r.append(t)
	var pc: Control
	if w == 1 and sel != "" and ids.size() > 1:
		var last: Control = r.pop_back()
		var po: Control = r.pop_back()
		pc = UI.panel(UI.column([UI.row(r, 14), UI.row([po, last], 14)], 8))
	else: pc = UI.panel(UI.row(r, 16))
	pc.add_theme_stylebox_override("panel", UI.box(UI.PAPER, 34, 6, 6, 26, 14))
	card = MarginContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_constant_override("margin_bottom", int(378 + UI.safe().w))
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(pc)
	ui.add_child(card)
	(func(): if is_instance_valid(pc): UI.pop(pc)).call_deferred()
func toggle() -> void:
	var sl: String = Data.items[sel].cat
	if trial.get(sl) == sel:
		trial.erase(sl)
		var own: Variant = State.cat().wear.get(sl)
		if own and own != sel: trial[sl] = own
	else: trial[sl] = sel
	dress_try()
	c.squash = 0.9
	_row()
	_card()
func clear_try() -> void:
	trial = State.cat().wear.duplicate()
	dress_try()
	unpick()
func pose() -> void:
	pose_i = (pose_i + 1) % POSES.size()
	c.play(POSES[pose_i])
	c.mood = ["cool_sassy", "ecstatic", "smug_mischief", "starry_awe", "purr_bliss", "neutral"][pose_i]
	Sfx.play("shutter")
	fx.burst(c.head_pos() + Vector3(0, 0.2, 0.3), ["ic_star"], 4, 1.2, 0.8, 0.16)
	if randf() < 0.4: say(["Work it!", "Oh yes. Hold that!", "Very now. Very you."][randi() % 3], 2.0)

# ------------------------------------------------------------------ buying
func no_money() -> void:
	Sfx.play("no")
	keeper.mood = "shy_hiding"
	cheer = 0.0
	get_tree().create_timer(2.0).timeout.connect(func(): if is_instance_valid(keeper): keeper.mood = "neutral")
	say(POOR[w], 3.0)
func buy_look() -> void:
	var ids := basket()
	if int(State.s.coins) < total(ids): return no_money()
	for id in ids:
		State.buy(id)
		State.cat().wear[Data.items[id].cat] = id
	_sold("Wearing the whole look now!", ids[0] if ids.size() else "")
func buy() -> void:
	if sel == "" or (State.have(sel) > 0 and single(sel)): return
	if not State.buy(sel): return no_money()
	var it: Dictionary = Data.items[sel]
	if w == 1:
		State.cat().wear[it.cat] = sel
		trial[it.cat] = sel
		dress_try()
		_sold("Wearing it now!", sel)
	elif it.cat == "bowl":
		State.s.bowl = sel
		_sold("Your new bowl is ready at home", sel)
	elif it.cat in ["food", "toy"]: _sold("All yours!", sel)
	else: _sold("Place it in Decorate", sel)
func _sold(t: String, id: String) -> void:
	Sfx.play("buy")
	Sfx.buzz(50)
	cheer = 2.4
	keeper.mood = "ecstatic" if randf() < 0.6 else "starry_awe"
	keeper.play("happy")
	keeper.meow("happy")
	c.mood = "ecstatic"
	c.play("happy")
	fx.burst(keeper.head_pos() + Vector3(0, 0.3, 0.3), ["ic_star", "ic_love"], 10, 1.8, 1, 0.2)
	Main.me.toast(t, id if UI.icon(id) else "ic_ok")
	say(SOLD[w][randi() % 2], 3.2)
	State.touch()
	_row()
	_card()

# ------------------------------------------------------------------ what the keeper says
func _bubble_ui() -> void:
	bubble = Control.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_l = UI.wrap(UI.label("", 36), 0)
	var p := UI.panel(bubble_l)
	p.name = "p"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.box(Color.WHITE, 36, 6, 0, 26, 14))
	bubble.add_child(p)
	var tl := Polygon2D.new()
	tl.name = "t"
	tl.color = UI.INK
	tl.polygon = PackedVector2Array([Vector2(-26, -8), Vector2(26, -8), Vector2(-8, 44)])
	bubble.add_child(tl)
	var t2 := Polygon2D.new()
	t2.name = "t2"
	t2.color = Color.WHITE
	t2.polygon = PackedVector2Array([Vector2(-17, -9), Vector2(16, -9), Vector2(-6, 28)])
	bubble.add_child(t2)
	ui.add_child(bubble)
	bubble.visible = false
func say(t: String, secs := 3.0) -> void:
	if t == "": return
	bubble_l.text = t
	bubble_l.custom_minimum_size.x = minf(430, UI.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 8)
	bub_t = secs
	bubble.visible = true
	(bubble.get_node("p") as Control).reset_size()
	keeper.meow("chirp" if randf() < 0.6 else "hi")
func _bubble(dt: float) -> void:
	bub_t -= dt
	bubble.visible = bub_t > 0
	if not bubble.visible: return
	var p: Control = bubble.get_node("p")
	p.reset_size()
	var top := keeper.head_pos() + Vector3(0, 0.62 * keeper.scale.x, 0)
	var q := cam.unproject_position(top) if not cam.is_position_behind(top) else Vector2(size().x * 0.3, 300)
	var x := clampf(q.x - p.size.x * 0.45, 20, size().x - p.size.x - 20)
	var y := clampf(q.y - p.size.y - 40, 150 + UI.safe().y, size().y * 0.60)
	p.position = Vector2(x, y)
	var on := Rect2(Vector2.ZERO, size()).has_point(q) and q.y > y + p.size.y
	for n in ["t", "t2"]:
		bubble.get_node(n).visible = on
		bubble.get_node(n).position = Vector2(clampf(q.x, x + 50, x + p.size.x - 50), y + p.size.y)

# ------------------------------------------------------------------ fingers and time
func press(_i: int, _p: Vector2) -> void: moved = 0
func drag(_i: int, _p: Vector2, rel: Vector2) -> void:
	moved += rel.length()
	if w == 1 and (sel != "" or moved > 40): c.rotation.y += rel.x * 0.01
	elif show and show.has_meta("turns"): show.rotation.y += rel.x * 0.01
	else: eye_to.x = clampf(eye_to.x - rel.x * 0.004, -1.6, 1.8)
func release(_i: int, p: Vector2) -> void:
	if moved > 26: return
	var best := ""
	var bd := 105.0
	for s in slots:
		if cam.is_position_behind(s.p) or not s.node.visible: continue
		var d := cam.unproject_position(s.p).distance_to(p)
		if d < bd:
			bd = d
			best = s.id
	var cd := cam.unproject_position(c.position + Vector3(0, 0.9, 0)).distance_to(p)
	var kd := cam.unproject_position(keeper.head_pos()).distance_to(p)
	if best != "" and bd < minf(cd, kd): pick(best)
	elif kd < 130:
		wave = 1.6
		say(HELLO[w][randi() % 3], 3.0)
	elif cd < 190:
		if w == 1: pose()
		else:
			c.slow_blink()
			c.meow("chirp")
	elif sel != "": unpick()
func tick(dt: float) -> void:
	var k := 1.0 - exp(-dt * 3.4)
	at = at.lerp(at_to, k)
	eye = eye.lerp(eye_to, k)
	aim(eye + Vector3(Phone.tilt.x * 0.10, 0, 0), at, 42)
	cheer = maxf(0, cheer - dt)
	wave = maxf(0, wave - dt)
	if cheer > 0: pass
	elif wave > 0:
		keeper.play("wave")
		keeper.mood = "ecstatic" if wave > 0.7 else "purr_bliss"
	else:
		if keeper.anim in ["wave", "happy"]:
			keeper.play("sit")
			keeper.mood = "neutral"
			if c.mood == "ecstatic": c.mood = "neutral"
		if keeper.anim == "sit" and fposmod(time, 11.0) < dt: keeper.mood = ["neutral", "smug_mischief", "purr_bliss", "cool_sassy"][randi() % 4]
	if sel == "":
		keeper.look_at_point = c.head_pos() if fposmod(time, 9.0) < 6.5 else cam.global_position
		c.look_at_point = keeper.head_pos() if fposmod(time, 7.0) < 3.0 else Vector3.INF
	elif w == 1: c.look_at_point = cam.global_position if fposmod(time, 8.0) > 3.0 else Vector3.INF
	if w == 0: for n in star: if is_instance_valid(n): n.visible = sel == ""
	if show and show.has_meta("turns") and fingers.is_empty(): show.rotation.y += dt * 0.35
	_bubble(dt)
