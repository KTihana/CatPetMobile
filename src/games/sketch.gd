extends Control
## Flat ink-and-gouache drawings for the "how to play" pictures and the comic marks: arrows, paws, stars, bursts.
const INK := Color("0e0a14")
const CREAM := Color("fff4dc")
const HIT := Color("f0655a")          # the attacker's colour
const SAFE := Color("5cb8e6")         # the defender's colour
const GOLD := Color("ffcf4a")
var art := Callable()                 # art(sketch): draws, 60 times a second
var clock := 0.0
static func make(sz: Vector2, how: Callable) -> Control:
	var s: Control = load("res://src/games/sketch.gd").new()
	s.custom_minimum_size = sz
	s.size = sz
	s.art = how
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	clock += dt
	queue_redraw()
func _draw() -> void: if art.is_valid(): art.call(self)

## A painted shape: ink line, body colour, a cool shade along the lower right and a warm light on the upper left.
func shape(p: PackedVector2Array, col: Color, w := 8.0, tone := true) -> void:
	if p.size() < 3: return
	var mid := Vector2.ZERO
	for q in p: mid += q / p.size()
	draw_colored_polygon(p, col.darkened(0.20).lerp(Color("5b3a78"), 0.16) if tone else col)
	if tone:
		var a := PackedVector2Array()
		for q in p: a.append(mid + (q - mid) * 0.90 + Vector2(-w * 0.45, -w * 0.55))
		draw_colored_polygon(a, col)
	line(p, w, INK, true)
func line(p: PackedVector2Array, w := 8.0, col := INK, closed := false) -> void:
	var n := p.size()
	for i in n if closed else n - 1: draw_line(p[i], p[(i + 1) % n], col, w, true)
	for q in p: draw_circle(q, w * 0.5, col, true, -1.0, true)
func disc(c: Vector2, r: float, col: Color, w := 8.0) -> void:
	draw_circle(c, r + w * 0.5, INK, true, -1.0, true)
	draw_circle(c, r - w * 0.5, col.darkened(0.20).lerp(Color("5b3a78"), 0.16), true, -1.0, true)
	draw_circle(c + Vector2(-r, -r) * 0.07, r * 0.88 - w * 0.5, col, true, -1.0, true)
## A fat arrow from a to b.
func arrow(a: Vector2, b: Vector2, col := GOLD, w := 54.0, ink := 8.0) -> void:
	var d := (b - a).normalized()
	var s := d.orthogonal()
	var h := b - d * w * 1.05
	shape(PackedVector2Array([a + s * w * 0.40, h + s * w * 0.46, h + s * w, b, h - s * w, h - s * w * 0.46, a - s * w * 0.40]), col, ink)
## An arrow that bends round: from angle a0 to a1 on a circle.
func bend(c: Vector2, r: float, a0: float, a1: float, col := GOLD, w := 26.0, ink := 7.0) -> void:
	var out := PackedVector2Array()
	var back := PackedVector2Array()
	for i in 15:
		var u := Vector2.from_angle(lerpf(a0, a1, i / 14.0))
		out.append(c + u * (r + w * 0.5))
		back.append(c + u * (r - w * 0.5))
	var e := Vector2.from_angle(a1)
	var f := e.orthogonal() * -signf(a1 - a0)
	out.append_array([c + e * (r + w * 1.15), c + e * r + f * w * 1.5, c + e * (r - w * 1.15)])
	back.reverse()
	shape(out + back, col, ink, false)
static func star(c: Vector2, r: float, points := 5, inner := 0.46, turn := -PI / 2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in points * 2: p.append(c + Vector2.from_angle(turn + i * PI / points) * r * (inner if i % 2 else 1.0))
	return p
## A comic burst with uneven spikes.
static func spikes(c: Vector2, r: Vector2, n: int, inner := 0.66, sd := 3) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n * 2:
		var k := (1.0 + 0.16 * sin(i * 2.399 + sd)) if i % 2 == 0 else inner * (1.0 + 0.07 * sin(i * 1.7 + sd))
		p.append(c + Vector2.from_angle(-PI / 2 + i * PI / n) * r * k)
	return p
## A cat's paw reaching in from "from" and resting its pad at p.
## The card an arm reaches in from: arms are cut along its border, so the border's ink closes them.
var inside := Rect2()
var corner := 34.0
func within(poly: PackedVector2Array) -> PackedVector2Array:
	if not inside.has_area(): return poly
	var r := inside.grow(-4.0)
	var edge := PackedVector2Array()
	for k in 4:
		var c := Vector2(r.end.x - corner if k in [0, 3] else r.position.x + corner, r.end.y - corner if k < 2 else r.position.y + corner)
		for i in 7: edge.append(c + Vector2.from_angle(k * PI / 2 + i * PI / 12) * corner)
	var got := Geometry2D.intersect_polygons(poly, edge)
	return got[0] if got.size() else PackedVector2Array()
func paw(p: Vector2, from: Vector2, col := Color("f2a35e"), w := 62.0, ink := 8.0, band := Color("3f8f6a")) -> void:
	var d := (p - from).normalized()
	var s := d.orthogonal()
	var b := p - d * w * 0.55
	var arm := PackedVector2Array([b + s * w * 0.60])
	for i in 13: arm.append(b + d * w * 0.55 + Vector2.from_angle(s.angle() + PI * i / 12.0) * w * 0.86)
	arm.append_array([b - s * w * 0.60, from - s * w * 0.62, from + s * w * 0.62])
	arm = within(arm)
	if arm.size() > 2: shape(arm, col, ink)
	var q := p - d * w * 1.25                  # the wristband
	var ring := within(PackedVector2Array([q + s * w * 0.66, q + d * w * 0.26 + s * w * 0.66, q + d * w * 0.26 - s * w * 0.66, q - s * w * 0.66]))
	if ring.size() > 2: shape(ring, band, ink * 0.8)
	for k in [-0.30, 0.30]: line(PackedVector2Array([p + s * w * k + d * w * 0.74, p + s * w * k * 1.05 + d * w * 0.34]), ink * 0.8)
## Rings where a finger rests or taps.
func ripple(p: Vector2, r: float, col := CREAM) -> void:
	for i in 2:
		var k := fposmod(clock * 0.9 + i * 0.5, 1.0)
		draw_arc(p, r * (0.5 + k * 0.8), 0, TAU, 40, Color(col, (1.0 - k) * 0.9), 9.0, true)
func words(t: String, c: Vector2, sz: int, col := Color.WHITE, out := 16, oc := INK, wide := 0.0) -> void:
	var f := UI.font
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if wide > 0 and w > wide: sz = int(sz * wide / w)
	w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var at := c + Vector2(-w / 2, (f.get_ascent(sz) - f.get_descent(sz)) / 2)
	if out: draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, out, oc)
	draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
func pic(id: String, r: Rect2, tint := Color.WHITE) -> void:
	var t := UI.icon(id)
	if t: draw_texture_rect(t, r, false, tint)
func card(r: Rect2, col: Color, round := 34, w := 8) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = col
	b.border_color = INK
	b.set_border_width_all(w)
	b.set_corner_radius_all(round)
	b.corner_detail = 12
	draw_style_box(b, r)
