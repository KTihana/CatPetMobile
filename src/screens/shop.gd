extends Screen
## Three walk-in shops, each run by a cat. Things stand on real shelves; tap one there or in the row below, and the
## camera glides over to it. In Clothing you try on as much as you like before you buy. The cats only meow and show
## pictures; prices, specials and hints are plain interface text.
const NAMES := ["Furniture", "Clothing", "Snacks & Toys"]
const KEEP := [[4, {"head": "pencil_ear"}, "apron_bruno"], [1, {"head": "beret", "face": "glasses", "neck": "scarf"}, ""], [3, {"head": "toque", "neck": "bow_red"}, "apron_pepper"]]
## The drawers of each shop: name, and the kinds of things in it. "@" words are special drawers, see drawers_of().
const TB := [[["Beds", ["bed"]], ["Furniture", ["furn"]], ["Desks & tech", ["@tech"]], ["Shelves", ["@shelves"]], ["Lamps", ["@lamps"]], ["Trinkets", ["trinket"]], ["Steampunk", ["@steampunk"]], ["Rugs", ["rug"]], ["Plants", ["plant", "hang"]], ["Wall art", ["poster"]], ["Wallpaper", ["wall"]], ["Floors", ["floor"]], ["Curtains", ["curtain"]], ["String lights", ["lights"]]],
	[["Outfits", ["body"]], ["Hats", ["head"]], ["Glasses", ["face"]], ["Collars & scarves", ["neck"]], ["Wings & bags", ["back"]], ["Wizards", ["@magic"]], ["Steampunk", ["@steampunk"]]],
	[["Food", ["food"]], ["Bowls", ["bowl"]], ["Toys", ["toy"]], ["Cars", ["@cars"]]]]
## What the shopkeepers "say": pictures only.
const HELLO := [[["ic_love"], ["ic_room", "ic_love"], ["ic_sleep"]], [["ic_wear", "ic_love"], ["ic_star"], ["ic_love"]], [["ic_treat", "ic_love"], ["ic_food"], ["ic_play", "ic_star"]]]
const SOLD := ["ic_love", "ic_star"]
const POOR := ["ic_coin", "ic_heartbroken"]
const THINK := {"bed": ["ic_sleep", "ic_love"], "food": ["ic_food", "ic_love"], "toy": ["ic_play", "ic_star"], "bowl": ["ic_food"], "furn": ["ic_room", "ic_star"], "plant": ["ic_water", "ic_love"], "lights": ["ic_star"], "curtain": ["ic_sleep"], "card": ["ic_star", "ic_star"]}
const THEME := {"y2k": "Y2K", "goth_grunge": "Goth / Grunge", "skater": "Skater", "cutesy": "Cutesy", "comfy": "Cosy", "racing": "Racing", "seasonal": "Seasonal", "plants": "Garden", "steampunk": "Steampunk", "magic": "Wizard school"}
const SEASON := {"rain": ["Rainy day special", "ic_water", "show_rain", "gar_rain", "corner_rain"], "night": ["Night special", "ic_sleep", "show_night", "gar_night", "corner_night"]}
const LOOK := [["shop_wall_a", "floor_wood", Color("9db494"), "bunt_a", "lamp_a"], ["shop_wall_b", "shop_floor_b", Color("fff3ec"), "bunt_b", "lamp_b"], ["shop_wall_c", "shop_floor_c", Color("7fbfae"), "bunt_c", "lamp_c"]]
const BZ := -2.6                  # back wall
const HX := 2.6                   # side walls
const PEGS := Vector3(0.0, 3.55, BZ)    # the board with the card packs
const PEG_S := 0.84
const TABLE := 0.50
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
var bubble: Bubble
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
var today := ""                   # the special of the day
var season := ""                  # rain or night, when this shop has something extra for it
var star := []                    # the special and its sign; the turntable is cleared when you look at something else
var plate: Node3D
var turn: Node3D                  # the turntable; it grows a little under big furniture
var chips: ScrollContainer
var strip: Control                # the row of goods: only the tiles you can see exist
var tiles := {}
var stock: Array = []
var scroll_x := 0
var chip_x := 0

func setup() -> void:
	w = arg if arg is int else 0
	back_z = BZ
	State.light_mood(State.MOODS.afternoon)
	today = today_special(w)
	season = _season()
	special = extras(season)[0] if season != "" else today
	_room()
	[_carpenter, _tailor, _baker][w].call()
	_dress_corner()
	_people()
	header(NAMES[w])
	_notes()
	fill()
	home_view()
	at = at_to + Vector3(0, 0.25, 0)
	eye = eye_to + Vector3(0, 0.3, 1.9)
	Sfx.music("shop")
	Sfx.play("bell")
	wave = 2.0
	say(HELLO[w][randi() % 3], 4.5)
	State.note("visit", w)
func leave() -> void: RenderingServer.global_shader_parameter_set("lamp_n", 0)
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
## Things flat on a wall or the floor: no shadow of their own (it would only flicker against the surface), and rugs lie a hair above the boards.
func flat(id: String, p: Vector3, ry := 0.0, sc := 1.0, tint := Color.WHITE) -> Node3D:
	var n := put(id, p + (Vector3(0, 0.004, 0) if Data.items.has(id) and Data.items[id].cat == "rug" else Vector3.ZERO), ry, sc, tint)
	air(n)
	return n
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
	for i in 4: flat("show_wains", Vector3(-HX + 0.65 + i * 1.3, 0, BZ), 0, 1, LOOK[w][2])
	for s in [-1, 1]:
		for i in 5: flat("show_wains", Vector3(s * HX, 0, BZ + 0.65 + i * 1.3), -s * PI / 2, 1, LOOK[w][2])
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
	var bunt: String = SEASON[season][3] if season != "" and Data.has_model(SEASON[season][3]) else LOOK[w][3]
	air(put(bunt, Vector3(0, 5.35 if season == "" else 5.0, BZ + 0.10), 0, 1.32))
	air(put(LOOK[w][3], Vector3(0, 6.15, BZ + 1.6), 0, 1.40))
	for i in 3: air(put(LOOK[w][4], Vector3([-1.35, 0.15, 1.5][i], [6.0, 5.75, 6.1][i], [-1.0, -0.6, -1.1][i]), 0, 1.15))
	flat("doorbell", Vector3(-HX, 3.4, 0.4), PI / 2, 1.3)
func shelf(x: float, y: float, sc := 1.0, n := 3) -> void:
	put("show_shelf", Vector3(x, y, BZ), 0, 1.15 * sc)
	for i in n: spots.append({"p": Vector3(x + (i - (n - 1) * 0.5) * (1.62 / n) * sc, y + 0.032 * sc, BZ + 0.23 * sc), "size": Vector2(1.44 / n, 0.58)})
func _carpenter() -> void:
	put("counter_wood", Vector3(-0.95, 0, -0.95))
	put("register", Vector3(-1.55, 0.86, -0.95), 0.25)
	shelf(1.35, 2.02)
	shelf(1.35, 2.98)
	shelf(1.35, 3.94)
	flat("chalk_a", Vector3(HX, 2.4, -0.7), -PI / 2, 1.25)
	flat("show_tools", Vector3(0.02, 3.3, BZ), 0, 0.64)
	if season == "": put("show_wood", Vector3(2.0, 0, -2.05), -0.4, 1.15)
	flat("post_moon", Vector3(0.02, 2.22, BZ), 0, 1.4)
	flat("show_tools", Vector3(-HX, 2.2, -0.9), PI / 2, 1.1)
	put("pl_monstera", Vector3(-2.05, 0, 0.55), 0.4, 1.35)
	flat("rug_round", Vector3(-1.25, 0.0, 0.95), 0.12, 0.85)
	turn = put("show_turn", Vector3(0.62, 0, 0.75))
	spots.append({"p": Vector3(0.62, 0.15, 0.75), "size": Vector2(1.45, 1.30), "special": true})
	stand_in = Node3D.new()
	add_child(stand_in)
	stand_in.position = Vector3(0.62, 0.0, -0.12)
	var fr := Data.prop("show_wall")
	stand_in.add_child(fr)
	stand_in.visible = false
func _tailor() -> void:
	put("counter_bout", Vector3(-1.30, 0, -1.05))
	put("register", Vector3(-1.78, 0.835, -1.00), 0.35, 0.80)
	put("show_rail", Vector3(1.30, 0, -2.05), 0, 1.12)
	for i in 3: spots.append({"p": Vector3(0.72 + i * 0.56, 1.66, -2.05), "size": Vector2(0.60, 0.80), "hang": true})
	shelf(1.30, 2.36, 1.0, 2)
	shelf(1.30, 3.28, 1.0, 2)
	shelf(1.30, 4.20)
	put("show_podium", Vector3(0.30, 0, 0.75))
	put("show_mirror", Vector3(1.66, 0, -0.55), -0.60, 1.18)
	flat("chalk_b", Vector3(HX, 2.5, -0.9), -PI / 2, 1.25)
	flat("post_cat", Vector3(0.0, 3.02, BZ), 0, 1.12)
	flat("post_star", Vector3(0.0, 3.92, BZ), 0, 1.12)
	flat("post_cat", Vector3(-HX, 2.4, -1.0), PI / 2, 1.4)
	put("pl_tulip", Vector3(-2.1, 0, 0.35), 0, 1.6)
	flat("rug_heart", Vector3(-1.2, 0.0, 0.95), 0.2, 0.9)
	spots.append({"p": Vector3(-0.80, 0.835, -0.95), "size": Vector2(0.40, 0.40), "special": true})
func _baker() -> void:
	put("counter_case", Vector3(0.10, 0, -0.75))
	put("register", Vector3(-0.78, 1.015, -0.78), 0.3, 0.88)
	for i in 4: spots.append({"p": Vector3(-0.72 + i * 0.55, 0.516, -0.68), "size": Vector2(0.42, 0.20)})
	for i in 4: spots.append({"p": Vector3(-0.72 + i * 0.55, 0.748, -0.80), "size": Vector2(0.38, 0.21)})
	put("show_shelf", Vector3(1.35, 2.35, BZ), 0, 1.15)
	put("show_shelf", Vector3(1.35, 3.25, BZ), 0, 1.15)
	put("show_shelf", Vector3(1.35, 4.15, BZ), 0, 1.15)
	for i in 3: put(["jar_a", "jar_b", "jar_c"][i], Vector3(0.78 + i * 0.56, 4.18, BZ + 0.24), i * 0.5, 1.45)
	for i in 6: spots.append({"p": Vector3(0.80 + (i % 3) * 0.55, [2.385, 3.285][i / 3], BZ + 0.24), "size": Vector2(0.50, 0.55)})
	flat("chalk_c", Vector3(HX, 2.5, -0.7), -PI / 2, 1.25)
	if Data.has_model("show_pegs"): flat("show_pegs", PEGS, 0, PEG_S)
	for i in 6: spots.append({"p": PEGS + Vector3(-0.40 + (i % 3) * 0.40, 0.44 - (i / 3) * 0.51, 0.10) * PEG_S, "size": Vector2(0.36, 0.42) * PEG_S, "card": true})
	flat("post_ghost", Vector3(-HX, 2.4, -1.0), PI / 2, 1.4)
	if season == "": put("crate_fish", Vector3(-1.95, 0, -0.35), 0.5, 1.2)
	put("pl_snake", Vector3(2.08, 0, -1.75), 0, 1.4)
	flat("rug_round", Vector3(-0.75, 0.0, 1.0), 0, 0.95)
	plate = put("show_plate", Vector3(0.42, 1.015, -0.72), 0, 0.74)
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
## Rain and night bring their own little corner.
func _dress_corner() -> void:
	if season == "" or not Data.has_model(SEASON[season][4]): return
	put(SEASON[season][4], [Vector3(1.55, 0, -1.70), Vector3(-1.62, 0, -0.30), Vector3(-1.52, 0, -0.35)][w], [-0.25, 0.35, 0.35][w], [1.25, 0.95, 1.1][w])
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
		if Data.has_model(gid): keeper.add_piece(gid, k[2])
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
func single(id: String) -> bool: return not (Data.items[id].cat in ["food", "plant", "poster", "trinket", "hang", "furn", "shelf", "card", "bed", "rug"])
## Which shop sells it: 0 furniture, 1 clothing, 2 snacks and toys, -1 nobody.
static func shop_of(id: String) -> int:
	var it: Dictionary = Data.items[id]
	if int(it.price) <= 0 or it.get("only", "") in ["gacha", "trophy", "badge"]: return -1
	if it.cat == "card" or it.get("set", "") == "cars" or it.cat in ["food", "bowl", "toy"]: return 2
	return 1 if it.cat in Data.SLOTS else 0
## The drawers it lies in: its own, and the steampunk or wizard drawer as well.
static func drawers_of(id: String) -> Array:
	var it: Dictionary = Data.items[id]
	var st: String = it.get("set", "")
	var o := []
	if st == "cars" or it.cat == "card": o.append("@cars")
	elif st == "lamps" or id in ["lavalamp", "candelabra"]: o.append("@lamps")
	elif st in ["desks", "computers"] or id in ["desk_study", "polybius"]: o.append("@tech")
	elif it.cat == "shelf" or st == "empty" or id == "bookcase": o.append("@shelves")
	else: o.append(it.cat)
	if it.theme in ["steampunk", "magic"]: o.append("@" + it.theme)
	return o
static func after_dark() -> bool: return State.daylight() < 0.4
## Without real weather (switched off, or no signal) every fourth day counts as rainy, so nobody misses the rain things.
static func wet() -> bool:
	var w := State.weather()
	return w in [2, 5] or (w == 6 and State.today() % 4 == 1)
## Rain things are sold in rain and storms, night things after dark.
static func on_sale(id: String) -> bool:
	match String(Data.items[id].get("only", "")):
		"": return true
		"rain": return wet()
		"night": return after_dark()
	return false
static var _drawers := {}
static func _index() -> void:
	if _drawers.size(): return
	for k in Data.by_cat: for id in Data.by_cat[k]:
		if shop_of(id) < 0: continue
		for q in drawers_of(id):
			var key := "%d%s" % [shop_of(id), q]
			if not _drawers.has(key): _drawers[key] = []
			_drawers[key].append(id)
func list(t := -1) -> Array:
	_index()
	var o := []
	for k in TB[w][tab if t < 0 else t][1]: o += _drawers.get("%d%s" % [w, k], []).filter(on_sale)
	var first := o.filter(func(id): return Data.items[id].has("only"))          # what is only here now comes first
	return first + o.filter(func(id): return not Data.items[id].has("only"))
## Everything this shop has only now, for rain or for the night.
func extras(why: String) -> Array:
	var o := []
	for k in Data.by_cat: for id in Data.by_cat[k]: if Data.items[id].get("only", "") == why and shop_of(id) == w and on_sale(id): o.append(id)
	return o
func _season() -> String:
	for k in ["rain", "night"]: if extras(k).size(): return k
	return ""
## One thing a day, the same for everyone, with a little star on it.
static func today_special(shop: int) -> String:
	var o := []
	for id in Data.items:
		if Data.items[id].has("only") or shop_of(id) != shop or int(Data.items[id].price) < 20 or not Data.finished(id): continue
		if not (Data.items[id].cat in ["wall", "floor", "curtain", "lights", "rug", "hang", "poster", "shelf", "card"]): o.append(id)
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
	var packs := []                         # card packs hang on their hooks and nowhere else
	if w == 2: packs = list(3).filter(func(id): return Data.items[id].cat == "card")
	ids = ids.filter(func(id): return Data.items[id].cat != "card")
	var free := spots.filter(func(s): return not s.has("special") and not s.has("hang") and not s.has("card"))
	var more := []                          # a short drawer is topped up from the next ones, so no shelf is bare
	for t in range(1, TB[w].size()):
		var u: int = (tab + t) % TB[w].size()
		if not (TB[w][u][1][0] in ["wall", "floor", "rug", "curtain", "lights"]): more += list(u).filter(func(id): return not (id in ids or id in more) and Data.items[id].cat != "card")
	if ids.size() < free.size(): ids += more.slice(0, free.size() - ids.size())
	var i := 0
	var hi := 0
	for s in spots:
		var id := ""
		if s.has("special"): id = special
		elif s.has("card"): id = packs.pop_front() if packs.size() else ""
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
		var hang: bool = s.has("hang") or s.has("card")
		var k: float
		if hang:
			k = minf(s.size.x / maxf(z.x, z.z), (s.size.y if s.has("card") else 0.55) / z.y)
			for q in n.get_children(): q.position.y -= z.y
		else: k = minf(s.size.x / maxf(z.x, z.z * 0.8), s.size.y / z.y)
		if s.has("special") and w == 0: k = minf(k, Room.FS * 1.9)          # a snow globe is not a wardrobe
		n.scale = Vector3.ONE * k * 0.96
		n.position = s.p
		if not hang and z.z < 0.2 * z.x: n.rotation.x = -0.10
		elif not hang: n.rotation.y = 0.85 if Data.items[id].cat == "body" else 0.35
		if z.y < 0.12 * z.x:                              # rugs stand up, rolled forward a little, so you see them
			n.rotation = Vector3(PI / 2 - 0.12, 0, 0)
			n.scale = Vector3.ONE * minf(s.size.x / z.x, s.size.y / z.z)
			n.position += Vector3(0, z.z * n.scale.x / 2, -0.06)
		var fine := clampf(n.scale.x / Room.FS * 1.25, 0.30, 1.0) if Data.items[id].cat != "poster" else 0.35      # a miniature needs a finer pen, or its outlines fill it with black
		if fine < 0.95: for q in n.find_children("*", "MeshInstance3D", true, false): _pen(q, fine)
		if s.has("card"): for q in n.get_children(): air(q)
		add_child(n)
		light_up(n, id, not s.has("special"))
		slots.append({"id": id, "node": n, "p": s.p + Vector3(0, (z.y * k * 0.5) * (-1.0 if hang else 1.0), 0)})
		if s.has("special"):
			var sg: String = SEASON[season][2] if season != "" and Data.has_model(SEASON[season][2]) else "show_special"
			var e := Data.prop(sg, 0.9) if Data.has_model(sg) else null
			if e:
				e.position = s.p + ([Vector3(-0.55, 0, 0.72), Vector3(0.02, 0, 0.27), Vector3(0.0, -0.20, 0.27)][w] as Vector3)
				if w > 0: e.scale = Vector3.ONE * [1, 0.5, 0.62][w]
				n.set_meta("sign", e)
				star = [n, e]
				slots.append({"id": id, "node": e, "p": e.position})
				add_child(e)

func _pen(q: MeshInstance3D, fine: float) -> void:
	var m := q.material_override as ShaderMaterial
	if m == null or not (m.next_pass is ShaderMaterial): return
	var w0: Variant = m.next_pass.get_shader_parameter("width")
	if not (w0 is float): return
	m = m.duplicate()
	m.next_pass = m.next_pass.duplicate()
	m.next_pass.set_shader_parameter("width", float(w0) * fine)
	q.material_override = m

## Lamps in the shop are lit: a halo round the bulb and a pool of light on what is near. Picking one dims the shop a little.
var lit: Array = []               # [node, [colour, reach, bulb]]
var dim := 0.0
func light_up(n: Node3D, id: String, on_shelf := false) -> void:
	var L := Room.lamp_of(id)
	if L.is_empty() or n.get_child_count() == 0: return
	var on: Node3D = n.get_child(0)
	var h := Data.quad(1, 1, ShaderMaterial.new(), false)
	h.material_override.shader = load("res://shaders/glow.gdshader")
	h.material_override.set_shader_parameter("tint", L[0])
	h.material_override.set_shader_parameter("size", (0.42 + 0.26 * float(L[1])) * clampf(n.scale.x / Room.FS, 0.2, 1.0))
	h.material_override.set_shader_parameter("power", 0.12 if on_shelf else 0.52)
	h.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	air(h)
	on.add_child(h)
	h.position = L[2]
	lit.append([on, L, on_shelf])
func _shine() -> void:
	lit = lit.filter(func(q): return is_instance_valid(q[0]) and not q[0].is_queued_for_deletion())
	var k := 0
	var near := lit.duplicate()
	near.reverse()                             # the one you are looking at was added last and comes first
	for q in near:
		if k >= 8 or not q[0].is_visible_in_tree(): continue
		var g: Transform3D = q[0].global_transform
		var p: Vector3 = g * (q[1][2] as Vector3)
		var c0: Color = (q[1][0] as Color).srgb_to_linear()
		var s := clampf(g.basis.get_scale().x / Room.FS, 0.1, 1.0)
		RenderingServer.global_shader_parameter_set("lamp_p%d" % k, Vector4(p.x, p.y, p.z, float(q[1][1]) * s))
		RenderingServer.global_shader_parameter_set("lamp_c%d" % k, Vector4(c0.r, c0.g, c0.b, 0.10 * (1.0 - dim * 0.7) if q[2] else 1.0))
		k += 1
	RenderingServer.global_shader_parameter_set("lamp_n", k)
func _mood(dt: float) -> void:
	var want := 1.0 if sel != "" and w == 0 and Room.lamp_of(sel).size() else 0.0
	if dim == want: return
	dim = move_toward(dim, want, dt * 2.0)
	var o := []
	for i in 4: o.append((State.MOODS.afternoon[i] as Vector3).lerp((State.MOODS.night[i] as Vector3).lerp(State.MOODS.sunset[i], 0.45), dim * 0.75))
	State.light_mood(o)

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

## Lifts and backs the camera until the shopkeeper's face is clear of the header.
func _face() -> void:
	var p := keeper.position + Vector3(0, 0.98 * keeper.scale.y, 0.2)
	for i in 14:
		var b := Basis.looking_at(at_to - eye_to)
		var v := b.inverse() * (p - eye_to)
		if v.y / maxf(-v.z, 0.1) / tan(deg_to_rad(21.0)) < 0.62: return
		at_to.y += 0.035
		eye_to += (eye_to - at_to).normalized() * 0.09

# ------------------------------------------------------------------ choosing
func _drop() -> void:
	if show: show.queue_free()
	show = null
	if turn: turn.scale = Vector3.ONE
	if plate: plate.visible = true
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
		for t in TB[w].size():
			if id in list(t):
				tab = t
				break
		fill()
	var ix: int = stock.find(id)            # bring its tile into view
	if ix >= 0 and (ix * STEP < scroll_x or (ix + 1) * STEP > scroll_x + 1000): scroll_x = maxi(0, ix * STEP - 400)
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
	say(THINK.get(it.cat, ["ic_love"] if randf() < 0.5 else ["ic_star"]), 2.8)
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
## Furniture: everything at the size it will be at home, next to your cat.
func _show_home(id: String, it: Dictionary) -> void:
	var tc := Vector3(0.62, 0.15, 0.75)
	if it.cat in ["bed", "furn", "plant", "trinket", "rug"]:
		var g := goods(id)
		g.scale = Vector3.ONE * Room.FS
		var z: Vector3 = g.get_meta("size") * Room.FS
		light_up(g, id)
		show = Node3D.new()
		show.position = tc
		if it.cat == "trinket" and Data.has_model("show_table"):      # small things and computers are shown on a table
			show.add_child(Data.prop("show_table"))
			g.position.y = TABLE
			z.y += TABLE
		elif it.cat == "rug":
			g.position.y = 0.004
			for q in g.get_children(): air(q)
		show.add_child(g)
		add_child(show)
		_pop(show)
		show.set_meta("turns", true)
		var wide := Vector2(z.x, z.z).length()          # it turns, so its longest side counts
		var big := clampf((wide - 1.35) / 1.3, 0.0, 1.0)
		if turn: turn.scale = Vector3(1, 1, 1) + Vector3(0.42, 0, 0.42) * big
		show.position = tc + Vector3(0.10, 0, 0.35) * big
		if it.cat == "trinket": frame(tc + Vector3(-0.16, maxf(z.y, 1.1) * 0.62, 0), Vector3(1.55, clampf(z.y, 1.1, 1.5), 1.0), Vector3(0.0, 0.42, 1.0))
		else: frame(show.position + Vector3(-0.42 + 0.26 * big, maxf(z.y, 1.35) * 0.5, 0), Vector3(maxf(2.35, wide + 0.45), maxf(z.y, 1.5), 1.2), Vector3(0.05 - 0.22 * big, 0.42, 1.0))
		_face()
		c.look_at_point = tc + Vector3(0, z.y * 0.6, 0)
		return
	stand_in.visible = true
	var add := func(n: Node3D, p: Vector3, s := 1.0) -> void:
		n.position = p
		n.scale = Vector3.ONE * s
		n.set_meta("try", true)
		stand_in.add_child(n)
	var paper: String = id if it.cat == "wall" else String(State.here().wall)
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
			if Data.has_mesh(id):
				var b := Data.bounds(id)
				var s := minf(Room.FS, minf(2.1 / b.size.x, 2.0 / b.size.y))
				var g := Node3D.new()
				g.add_child(Data.prop(id))
				light_up(g, id)
				add.call(g, Vector3(-b.get_center().x * s, 1.32 - b.get_center().y * s, 0.03), s)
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
## Food on a plate on the counter, bowls, toys and cars on a little stand, card packs on their board.
func _show_snack(id: String) -> void:
	var it: Dictionary = Data.items[id]
	show = goods(id)
	var z: Vector3 = show.get_meta("size")
	if it.cat == "card":
		var s := 0.95 / maxf(z.x, z.y)
		show.scale = Vector3.ONE * s
		show.position = PEGS + Vector3(0, -z.y * s * 0.5, 0.26)
		add_child(show)
		for q in show.get_children(): air(q)
		_pop(show)
		frame(PEGS + Vector3(0, 0, 0.2), Vector3(1.15, 1.25, 0.3), Vector3(0.10, 0.10, 1.0))
		c.look_at_point = show.position
		c.mood = "starry_awe"
		return
	var k := minf(0.46 / maxf(z.x, z.z), 0.52 / z.y)
	if it.get("set", "") == "cars": k = 0.66 / maxf(z.x, z.z)
	show.scale = Vector3.ONE * k
	show.position = Vector3(0.42, 1.035, -0.72)
	if it.cat != "food" and Data.has_model("show_table"):
		plate.visible = false
		var st := Data.prop("show_table", 0.62)
		st.position = Vector3(0.42, 1.015, -0.72)
		st.scale = Vector3(0.62, 0.30, 0.62)
		var both := Node3D.new()                 # the stand stays still while the thing turns
		add_child(both)
		both.add_child(st)
		show.tree_exiting.connect(both.queue_free)
		show.position.y = 1.015 + 0.5 * 0.30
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
	if is_instance_valid(chips): chip_x = chips.scroll_horizontal
	var r := []
	for i in names.size():
		if list(i).is_empty(): continue                 # a drawer that is still empty is not shown
		var b := UI.button(names[i], func():
			tab = i
			scroll_x = 0
			unpick()
			fill(), UI.PINK if i == tab else UI.PAPER, 34)
		UI.tint_button(b, UI.PINK if i == tab else UI.PAPER, 22, 20, 8)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		if i == tab: b.name = "on"
		r.append(b)
	chips = ScrollContainer.new()
	chips.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chips.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	chips.custom_minimum_size = Vector2(1000, 88)
	chips.add_child(UI.row(r, 10))
	var row := ScrollContainer.new()
	row.name = "goods"
	row.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	row.custom_minimum_size = Vector2(1000, 214)
	strip = Control.new()
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(strip)
	tiles = {}
	stock = list()
	row.get_h_scroll_bar().value_changed.connect(func(_v): if is_instance_valid(row): _see(row))
	panel = bottom(UI.panel(UI.column([chips, row], 8)), 0)
	panel.add_theme_constant_override("margin_left", 0)
	panel.add_theme_constant_override("margin_right", 0)
	(panel.get_child(0) as PanelContainer).add_theme_stylebox_override("panel", UI.box(UI.PAPER, 40, 6, 0, 26, 16))
	_restock()
	_row()
	_card()
	var mine := chips
	await get_tree().process_frame
	if not is_instance_valid(mine): return
	mine.scroll_horizontal = chip_x
	var on := mine.find_child("on", true, false) as Control
	if on: mine.ensure_control_visible(on)
const STEP := 170
func _row() -> void:
	var sc: ScrollContainer = panel.find_child("goods", true, false)
	stock = list()
	for id in tiles:
		strip.remove_child(tiles[id])
		tiles[id].queue_free()
	tiles = {}
	strip.custom_minimum_size = Vector2(stock.size() * STEP, 206)
	_see(sc, scroll_x)
	await get_tree().process_frame
	if is_instance_valid(sc): sc.scroll_horizontal = scroll_x
## Makes the tiles that are in view, and lets go of those far away.
func _see(sc: ScrollContainer, at_x := -1) -> void:
	if at_x < 0:
		at_x = sc.scroll_horizontal
		scroll_x = at_x
	var a := at_x / STEP - 2
	var b := (at_x + int(maxf(1000.0, sc.size.x))) / STEP + 2
	for id in tiles.keys():
		var i: int = tiles[id].get_meta("i")
		if i < a - 3 or i > b + 3:
			tiles[id].queue_free()
			tiles.erase(id)
	for i in range(maxi(0, a), mini(stock.size(), b + 1)):
		if tiles.has(stock[i]): continue
		var v := _tile(stock[i])
		v.set_meta("i", i)
		v.position = Vector2(i * STEP, 0)
		strip.add_child(v)
		tiles[stock[i]] = v
func _tile(id: String) -> Control:
	var own: bool = State.have(id) > 0 and single(id)
	var v := UI.pic(id if UI.icon(id) else "ic_gift", func(): (unpick if id == sel else pick.bind(id)).call(), UI.PINK if id == sel else UI.MINT if w == 1 and trial.get(Data.items[id].cat) == id else Color.WHITE, 158, "", "×%d" % State.have(id) if State.have(id) > 1 else "")
	var mark: String = SEASON[Data.items[id].only][1] if SEASON.has(Data.items[id].get("only", "")) else "ic_star" if id == today else ""
	if mark != "":
		var st := UI.image(mark, 50)
		st.position = Vector2(-4, -8)
		v.get_node("b").add_child(st)
	v.add_child(UI.label("yours", 28, UI.DIM) if own else UI.row([UI.image("ic_coin", 32), UI.label(str(int(Data.items[id].price)), 31, UI.INK if State.s.coins >= Data.items[id].price else UI.ROSE)], 4))
	(v.get_node("b") as Button).mouse_filter = Control.MOUSE_FILTER_PASS
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	return v
## Small notes under the shop's name: what is special today, and what is only here now. Tap to see it.
func _notes() -> void:
	var o := []
	if today != "": o.append(_note("Today: " + Data.item_name(today), "ic_star", UI.GOLD, today))
	if season != "": o.append(_note(SEASON[season][0], SEASON[season][1], UI.SKY if season == "rain" else UI.LILAC, special))
	var v := UI.column(o, 8)
	v.position = Vector2(26 + UI.safe().x, 146 + UI.safe().y)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(v)
func _note(t: String, ic: String, col: Color, id: String) -> Button:
	var b := UI.button(t, pick.bind(id), col, 30, ic)
	b.add_theme_constant_override("icon_max_width", 40)
	UI.tint_button(b, col, 20, 16, 5)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b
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
		var sub := UI.label(SEASON[Data.items[sel].only][0] if SEASON.has(Data.items[sel].get("only", "")) else "Today's special" if sel == today else THEME.get(Data.items[sel].theme, ""), 28, UI.ROSE if sel == today or Data.items[sel].has("only") else UI.DIM)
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
	_pop_soon.call_deferred(pc.get_instance_id())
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
	if randf() < 0.4: say(["ic_photo", "ic_love"], 2.0)

# ------------------------------------------------------------------ buying
func no_money(p := 0) -> void:
	Sfx.play("no")
	keeper.mood = "shy_hiding"
	cheer = 0.0
	get_tree().create_timer(2.0).timeout.connect(func(): if is_instance_valid(keeper): keeper.mood = "neutral")
	say(POOR, 3.0)
	if p > 0: Main.me.toast("You need %d more coins" % (p - int(State.s.coins)), "ic_coin")
var bought := ""                  # the last thing sold here, and when: its button is made anew under your finger, and a double tap must not pay twice
var bought_at := -9.0
func buy_look() -> void:
	var ids := basket()
	if ids.is_empty(): return
	if int(State.s.coins) < total(ids): return no_money(total(ids))
	for id in ids: State.buy(id)
	State.cat().wear = trial.duplicate()               # with what you had already and tried on
	_sold("Wearing the whole look now!", ids[0] if ids.size() else "")
func buy() -> void:
	if sel == "" or (State.have(sel) > 0 and single(sel)) or (sel == bought and time - bought_at < 0.45): return
	if not State.buy(sel): return no_money(int(Data.items[sel].price))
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
	bought = id
	bought_at = time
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
	say(SOLD, 3.2)
	State.touch()
	_row()
	_card()

# ------------------------------------------------------------------ what the keeper means: pictures and meows
func say(pics: Array, secs := 3.0) -> void:
	if is_instance_valid(bubble): bubble.queue_free()
	bubble = Bubble.make("+".join(PackedStringArray(pics)), secs)
	ui.add_child(bubble)
	ui.move_child(bubble, 0)
	keeper.meow("chirp" if randf() < 0.6 else "hi")
func _bubble() -> void:
	if not is_instance_valid(bubble): return
	var top := keeper.head_pos() + Vector3(0, 0.62 * keeper.scale.x, 0)
	var q := cam.unproject_position(top) if not cam.is_position_behind(top) else Vector2(size().x * 0.3, 300)
	bubble.aim_at(q, size())
	bubble.visible = q.y < size().y * 0.62                     # looking up at the packs, the cat is out of the picture
	var low := (236.0 if season == "" else 306.0) + UI.safe().y
	if stand_in and stand_in.visible:                          # in front of the wall's edge, clear of what hangs on it
		bubble.position = Vector2(16, low)
		bubble.tip = Vector2(bubble.box.x * 0.4, low + bubble.box.y + 34)
		return
	if w != 1 and q.y - bubble.box.y - 46 < low - 30:          # no room above the head: beside it, never over the face
		var f := cam.unproject_position(keeper.head_pos())
		var half := f.distance_to(cam.unproject_position(keeper.head_pos() + cam.global_basis.x * 0.50 * keeper.scale.x))
		bubble.position = Vector2(clampf(f.x + half, 16, size().x - bubble.box.x - 16), clampf(f.y - bubble.box.y * 0.8, low, size().y * 0.60))
		bubble.tip = Vector2(f.x + half * 0.92, bubble.position.y + bubble.box.y + 34)
		return
	bubble.position.y = clampf(bubble.position.y, low, size().y * 0.60)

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
	_mood(dt)
	_shine()
	_bubble()
func _pop_soon(id: int) -> void:
	var n := instance_from_id(id) as Control
	if n: UI.pop(n)
