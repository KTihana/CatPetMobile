class_name Bubble
extends Control
## What a cat has on its mind: one bold picture in an inked paper bubble. Cats never use our words.
## The three star cats sometimes speak their own: Croatian in Glagolitic letters, in a bubble made of night sky.
const PAPER_TOP := Color("fffdf6")
const PAPER_LOW := Color("f6e4dc")
const NIGHT_TOP := Color("171040")
const NIGHT_LOW := Color("6a3a8c")
const GOLD := Color("ffe08a")
static var words: Array = []
var pics: Array[Texture2D] = []
var star := false
var left := 2.4
var grow := 0.0
var age := 0.0
var tip := Vector2.ZERO             # where the tail points, on screen
var out := false                    # its cat is off the screen: nothing to see until it is back
const EDGE := 40.0                  # ink, shadow, moonlight and the little pop all stay on the screen
var box := Vector2.ZERO
var wob := PackedFloat32Array()
var sky := []                       # [place 0..1, size, twinkle]
const PIC := 118.0
## The picture for a thought. The icons made for bubbles win over the plain ones.
static func art(ic: String) -> Texture2D:
	if ic.begins_with("ic_"):
		var t := UI.icon("ic_think_" + ic.trim_prefix("ic_"))
		if t: return t
	return UI.icon(ic)
## Which word_<n> picture says this Croatian word; -1 when nobody knows it.
static func word(hr: String) -> int:
	if words.is_empty(): words = JSON.parse_string(FileAccess.get_file_as_string("res://assets/words.json"))
	for i in words.size(): if words[i][0] == hr: return i
	return -1
## ic: a picture, or two joined with "+" (salmon+ic_love). word_<n>: a star cat's word.
static func make(ic: String, secs: float) -> Bubble:
	var b := Bubble.new()
	b.star = ic.begins_with("word_")
	for k in ic.split("+", false):
		var t := art(k)
		if t: b.pics.append(t)
	b.left = secs
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 72: b.wob.append(randf_range(-1, 1))
	if b.star: for i in 26: b.sky.append([Vector2(randf_range(0.05, 0.95), randf_range(0.07, 0.93)), randf_range(2.0, 6.5) if i % 5 else randf_range(8.0, 12.0), randf() * TAU])
	b.measure()
	return b
func wide(p: Texture2D) -> Vector2: return Vector2(p.get_size()) * (minf(92.0 / p.get_height(), 520.0 / p.get_width()) if star else PIC / maxf(p.get_width(), p.get_height()))
func measure() -> void:
	var w := 0.0
	for p in pics: w += (wide(p).x if star else PIC) + 8.0
	box = Vector2(maxf(w - 8.0, 60.0) + (104.0 if star else 62.0), 178.0 if star else PIC + 44.0)
func _process(dt: float) -> void:
	left -= dt
	age += dt
	grow = minf(1.0, grow + dt * 5.5) if left > 0.0 and not out else maxf(0.0, grow - dt * 7.0)
	if left <= 0.0 and grow <= 0.0: queue_free()
	queue_redraw()
## Keeps the whole bubble on the screen while its tail stays on the cat.
func aim_at(p: Vector2, view: Vector2) -> void:
	tip = Vector2(clampf(p.x, EDGE, view.x - EDGE), p.y)
	position = Vector2(clampf(p.x - box.x * 0.5, EDGE, maxf(EDGE, view.x - box.x - EDGE)), clampf(p.y - box.y - 46, 150, view.y - box.y - EDGE))
	# an older bubble keeps its place: this one climbs above it, or drops below when there is no room
	for pass_ in 3:
		for b in get_parent().get_children() if get_parent() else []:
			if b == self: break
			if not (b is Bubble) or b.out or not Rect2(position, box).grow(10).intersects(Rect2(b.position, b.box)): continue
			position.y = b.position.y - box.y - 22
			if position.y < 150: position.y = b.position.y + b.box.y + 22
func outline(fat: float, k: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	var c := box / 2
	var tx := clampf(tip.x - position.x - c.x, -box.x * 0.30, box.x * 0.30)
	var n := wob.size()
	for i in n:
		var a := TAU * i / n + PI / 2
		var q := Vector2(cos(a), sin(a))
		var r := Vector2(signf(q.x) * pow(absf(q.x), 0.58), signf(q.y) * pow(absf(q.y), 0.58)) * c
		r += q * (fat + wob[i] * 1.1 + (2.2 * sin(a * 2.0 + 0.7) if fat > 0 else 0.0))
		if q.y > 0.0 and absf(r.x - tx) < 26.0:               # the tail
			var u := 1.0 - absf(r.x - tx) / 26.0
			var to := Vector2(tip.x - position.x - c.x, clampf(tip.y - position.y - c.y, box.y * 0.5 + 24, box.y * 0.5 + 110))
			r = r.lerp(to + Vector2(0, fat * 1.6), u * u * 0.6 + u * 0.4)
		o.append(c + r * k)
	return o
func shade(P: PackedVector2Array, top: Color, low: Color) -> void:
	var c := PackedColorArray()
	for p in P: c.append(top.lerp(low, clampf(p.y / box.y, 0.0, 1.0)))
	draw_polygon(P, c)
func twinkle(p: Vector2, r: float, c: Color) -> void:
	var o := PackedVector2Array()
	for i in 8: o.append(p + Vector2.from_angle(TAU * i / 8.0 - PI / 2) * (r if i % 2 == 0 else r * 0.30))
	draw_colored_polygon(o, c)
func _draw() -> void:
	if grow <= 0.0: return
	var k := 1.0 + sin(minf(grow, 1.0) * PI) * 0.12 if grow > 0.6 else maxf(grow, 0.02) / 0.6
	var ink := outline(8.0, k)
	var paper := outline(0.0, k)
	var sh := ink.duplicate()
	for i in sh.size(): sh[i] += Vector2(7, 9) * k
	var line := Color("0e0a14")
	if star:                                                    # moonlight round the edge
		for i in 3: draw_colored_polygon(outline(26.0 - i * 6.0, k), Color(0.72, 0.60, 1.0, 0.07 + 0.03 * sin(age * 2.4)))
	draw_colored_polygon(sh, Color(line, 0.30))
	draw_colored_polygon(ink, line)
	draw_polyline(ink, line, 1.5, true)
	shade(paper, NIGHT_TOP if star else PAPER_TOP, NIGHT_LOW if star else PAPER_LOW)
	paper.append(paper[0])
	draw_polyline(paper, GOLD if star else line, 3.0 if star else 1.5, true)
	if grow < 0.6: return
	var c := box / 2
	if star:
		for s in sky:
			var p: Vector2 = s[0] * box
			if ((p - c) / c).length() > 1.04: continue
			twinkle(p, s[1], Color(1.0, 0.95, 0.80, 0.35 + 0.45 * sin(age * 2.2 + s[2])))
		var m := Vector2(box.x - 40, 38)                        # a thin moon
		draw_circle(m, 15.0, GOLD, true, -1.0, true)
		draw_circle(m + Vector2(-7, -4), 13.0, NIGHT_TOP.lerp(NIGHT_LOW, 0.2), true, -1.0, true)
	var w := 0.0
	for p in pics: w += (wide(p).x if star else PIC) + 8.0
	var x := c.x - (w - 8.0) / 2
	for p in pics:
		var s := wide(p)
		var at := Vector2(x if star else x + (PIC - s.x) / 2, c.y - s.y / 2 + (4.0 + 3.0 * sin(age * 1.8) if star else 0.0))
		if star:
			var g := 0.10 + 0.05 * sin(age * 3.0)
			for i in 10: draw_texture_rect(p, Rect2(at + Vector2.from_angle(TAU * i / 10.0) * (5.0 if i % 2 else 9.0), s), false, Color(1.0, 0.72, 0.35, g))
			for i in 8: draw_texture_rect(p, Rect2(at + Vector2.from_angle(TAU * i / 8.0) * 3.0, s), false, Color(0.05, 0.03, 0.10, 0.55))
		draw_texture_rect(p, Rect2(at, s), false)
		x += (s.x if star else PIC) + 8.0
