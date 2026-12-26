extends Control
## A photo print with an inked frame and stickers. Always 860 by 1060 units; scale the node to fit.
const SIZE := Vector2(860, 1060)
const WIN := Rect2(50, 50, 760, 812)
const FRAMES := {"plain": "White", "blush": "Hearts", "mint": "Gingham", "sunny": "Sunny", "night": "Night", "ribbon": "Ribbon", "ice": "Ice", "stars": "Star pupil", "film": "Film"}
const EARNED := ["ribbon", "ice", "stars", "film"]
const INKY := Color("0e0a14")
var photo: Texture2D
var frame := "plain"
var words := ""
var stickers: Array = []          # {id, p, a, s}
func _init() -> void:
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
static func open(id: String) -> bool: return not id in EARNED or id in State.s.get("frames", []) or Badges.LIST.any(func(b): return b[5].get("frame", "") == id and Badges.has(b[0]))
## A pen line that is never quite straight or quite even.
func pen(a: Vector2, b: Vector2, w := 7.0, c := INKY, sd := 0) -> void:
	var n := maxi(2, int(a.distance_to(b) / 26.0))
	var s := (b - a).normalized().orthogonal()
	var L := PackedVector2Array()
	var R := PackedVector2Array()
	for i in n + 1:
		var k := float(i) / n
		var q := a.lerp(b, k) + s * (sin(k * 9.0 + sd * 1.7) * 1.6 + sin(k * 23.0 + sd) * 0.8)
		var h := w * 0.5 * (0.82 + 0.25 * sin(k * 13.0 + sd * 2.3))
		L.append(q + s * h)
		R.append(q - s * h)
	R.reverse()
	draw_colored_polygon(L + R, c)
	draw_circle(a, w * 0.45, c, true, -1, true)
	draw_circle(b, w * 0.45, c, true, -1, true)
func edge(r: Rect2, w := 8.0, c := INKY, sd := 0) -> void:
	var q := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
	for i in 4: pen(q[i], q[(i + 1) % 4], w, c, sd + i)
## Places along the border, where a pattern can be seen.
func ring(gap: float, inset := 27.0) -> Array:
	var o := []
	var w := SIZE.x - inset * 2
	var h := SIZE.y - inset * 2
	for i in int(w / gap) + 1:
		var x := inset + w * i / int(w / gap)
		o.append(Vector2(x, inset))
		o.append(Vector2(x, SIZE.y - inset))
	for i in range(1, int(h / gap)):
		var y := inset + h * i / int(h / gap)
		o.append(Vector2(inset, y))
		o.append(Vector2(SIZE.x - inset, y))
	return o
func heart(p: Vector2, s: float, c: Color, a := 0.0) -> void:
	var o := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		o.append(p + (Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * s / 16.0).rotated(a))
	draw_colored_polygon(o, c)
func star(p: Vector2, s: float, c: Color, a := 0.0, n := 5, k := 0.48) -> void:
	var o := PackedVector2Array()
	for i in n * 2: o.append(p + Vector2.from_angle(-PI / 2 + a + PI * i / n) * s * (1.0 if i % 2 == 0 else k))
	draw_colored_polygon(o, c)
func pic(id: String, p: Vector2, s: float, a := 0.0) -> void:
	var t := UI.icon(id)
	if not t: return
	draw_set_transform(p, a)
	draw_texture_rect(t, Rect2(-Vector2(s, s) / 2, Vector2(s, s)), false)
	draw_set_transform(Vector2.ZERO)
## Dabs of the brush, so no colour is ever flat.
func wash(c: Color, sd: int, n := 60) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = sd
	for i in n:
		var p := Vector2(g.randf() * SIZE.x, g.randf() * SIZE.y)
		var d := Vector2.from_angle(0.5 + g.randf() * 0.4) * (40 + g.randf() * 90)
		p = p.clamp(Vector2(10, 10) + d.abs(), SIZE - Vector2(10, 10) - d.abs())
		draw_line(p - d, p + d, Color(c, 0.10 + 0.12 * g.randf()), 16 + g.randf() * 22, true)
func _draw() -> void:
	var all := Rect2(Vector2(6, 6), SIZE - Vector2(12, 12))
	var g := RandomNumberGenerator.new()
	g.seed = 5
	var ink := UI.INK
	match frame:
		"blush":
			draw_rect(all, Color("ffd9e4"))
			wash(Color("f7a3c4"), 3)
			var H := ring(72.0) + [Vector2(120, 930), Vector2(740, 930), Vector2(200, 985), Vector2(660, 985), Vector2(100, 1000), Vector2(770, 1000)]
			for i in H.size():
				heart(H[i], 25, INKY, 0.3 * sin(i * 3.0))
				heart(H[i], 19, [Color("f27ea4"), Color("fff4f6"), Color("e8618f")][(i / 2) % 3], 0.3 * sin(i * 3.0))
		"mint":
			draw_rect(all, Color("f3fbf2"))
			for i in 12: draw_rect(Rect2(6 + i * 74, 6, 37, all.size.y).intersection(all), Color("7ccfb0", 0.5))
			for i in 15: draw_rect(Rect2(6, 6 + i * 74, all.size.x, 37).intersection(all), Color("7ccfb0", 0.5))
			wash(Color("4fa98c"), 4, 26)
		"sunny":
			draw_rect(all, Color("ffd866"))
			var c := Vector2(SIZE.x / 2, SIZE.y - 96)
			for i in 26:
				var a := TAU * i / 26.0
				var q := PackedVector2Array([c, c + Vector2.from_angle(a) * 1500, c + Vector2.from_angle(a + TAU / 52.0) * 1500])
				for z in Geometry2D.intersect_polygons(q, PackedVector2Array([all.position, Vector2(all.end.x, all.position.y), all.end, Vector2(all.position.x, all.end.y)])): draw_colored_polygon(z, Color("ffb23e", 0.75))
			wash(Color("fff2b0"), 6, 30)
		"night":
			draw_rect(all, Color("3a2f6e"))
			wash(Color("6a4aa8"), 7, 70)
			wash(Color("241a4c"), 9, 40)
			var H := ring(48.0)
			for i in 30: H.append(Vector2(g.randf_range(24, SIZE.x - 24), g.randf_range(885, SIZE.y - 24)))
			for i in H.size():
				var p: Vector2 = H[i] + Vector2(g.randf_range(-9, 9), g.randf_range(-9, 9))
				if words != "" and absf(p.x - SIZE.x / 2) < 250.0 and absf(p.y - 958.0) < 62.0: continue      # a clear sky behind the words
				star(p, g.randf_range(6, 20), [Color("ffe08a"), Color("fff7e0"), Color("b9d8ff")][i % 3], g.randf(), 4 if i % 3 else 5, 0.35)
			ink = Color("fff3d0")
		"ribbon":
			draw_rect(all, Color("f6dfe8"))
			wash(Color("d98aa8"), 12, 40)
			for i in 8: draw_line(Vector2(6, 40 + i * 140), Vector2(SIZE.x - 6, 40 + i * 140), Color("ffffff", 0.65), 26)
			for x in [30.0, SIZE.x - 30.0]:
				draw_line(Vector2(x, 8), Vector2(x, SIZE.y - 8), Color("c33a5e"), 26)
				draw_line(Vector2(x - 6, 8), Vector2(x - 6, SIZE.y - 8), Color("ee7f98"), 6)
				pen(Vector2(x - 14, 8), Vector2(x - 14, SIZE.y - 8), 5, INKY, 3)
				pen(Vector2(x + 14, 8), Vector2(x + 14, SIZE.y - 8), 5, INKY, 8)
		"ice":
			draw_rect(all, Color("cdefff"))
			wash(Color("6fc0ee"), 15, 80)
			wash(Color("ffffff"), 16, 40)
			for i in 14:
				var p := Vector2(g.randf_range(20, SIZE.x - 20), 26.0 if i % 2 else g.randf_range(880, SIZE.y - 24))
				for k in 3: draw_line(p - Vector2.from_angle(k * PI / 3) * 17, p + Vector2.from_angle(k * PI / 3) * 17, Color("ffffff", 0.9), 5, true)
		"stars":
			draw_rect(all, Color("8fc7f2"))
			wash(Color("5b8fd8"), 18, 60)
			var H := ring(92.0)
			for i in H.size():
				star(H[i], 27, INKY, 0.2 * sin(i * 5.0))
				star(H[i], 19, UI.GOLD, 0.2 * sin(i * 5.0))
		"film":
			draw_rect(all, Color("2b2536"))
			wash(Color("4c4260"), 20, 40)
			for i in 15:
				for x in [27.0, SIZE.x - 27.0]:
					var q := Rect2(x - 13, 30 + i * 70, 26, 36)
					draw_rect(q, Color("fff3dc"))
			ink = Color("fff3dc")
		_:
			draw_rect(all, Color("fffaf2"))
			wash(Color("ead9c8"), 2, 34)
	edge(all, 10, INKY, 2)
	if photo:
		var s := photo.get_size()
		var k := maxf(WIN.size.x / s.x, WIN.size.y / s.y)
		var part := WIN.size / k
		draw_texture_rect_region(photo, WIN, Rect2((s - part) * Vector2(0.5, 0.5), part))
	else: draw_rect(WIN, Color("d9cfe4"))
	if frame in ["plain", "mint", "sunny", "blush", "ribbon"]: edge(WIN.grow(9), 5, Color(1, 1, 1, 0.9), 11)
	edge(WIN, 9, INKY, 5)
	if frame == "ribbon": pic("st_bow" if UI.icon("st_bow") else "bow_red", Vector2(SIZE.x / 2, 92), 172)
	if frame == "ice":                                     # icicles
		for i in 11:
			var x := WIN.position.x + 36 + i * 68.8
			var l := 44.0 + 62.0 * absf(sin(i * 2.4))
			var q := PackedVector2Array([Vector2(x - 34, WIN.position.y - 2), Vector2(x + 34, WIN.position.y - 2), Vector2(x + 13, WIN.position.y + l * 0.5), Vector2(x + 2, WIN.position.y + l), Vector2(x - 12, WIN.position.y + l * 0.55)])
			draw_colored_polygon(q, Color("dcf5ff"))
			for e in [[0, 4], [4, 3], [1, 2], [2, 3]]: pen(q[e[0]], q[e[1]], 6, INKY, i)
			draw_line(q[4] + Vector2(6, -14), q[3] + Vector2(-2, -20), Color.WHITE, 5, true)
	if words != "":
		var w := UI.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x
		var fs := int(minf(62.0, 62.0 * 700.0 / maxf(w, 1.0)))
		w = UI.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base := Vector2((SIZE.x - w) / 2, 984)
		if not frame in ["plain", "film", "night"]:             # a paper label, so the words can be read on any pattern
			var tag := Rect2(base.x - 40, 902, w + 80, 112)
			draw_rect(tag, Color("fffaf2"))
			edge(tag, 7, INKY, 21)
		draw_string(UI.font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	for q in stickers:
		var t := UI.icon(q.id)
		if not t: continue
		var s := 210.0 * float(q.s)
		draw_set_transform(q.p, q.a)
		draw_texture_rect(t, Rect2(-Vector2(s, s) / 2, Vector2(s, s)), false)
		draw_set_transform(Vector2.ZERO)
## The finished print as a picture.
func develop(px := 720) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(px, int(px * SIZE.y / SIZE.x))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c: Control = get_script().new()
	c.photo = photo
	c.frame = frame
	c.words = words
	c.stickers = stickers
	c.scale = Vector2.ONE * px / SIZE.x
	vp.add_child(c)
	Main.me.add_child(vp)
	for i in 3: await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	vp.queue_free()
	if im: im.convert(Image.FORMAT_RGB8)
	return im
