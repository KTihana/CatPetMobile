class_name Bubble
extends Control
## An inked comic bubble that follows a cat's head: a bold picture, a word or two, and a tail.
const WORDS := {"ic_food": "Hungry!", "ic_water": "Thirsty", "ic_sleep": "Sleepy", "ic_play": "Play!", "ic_love": "Pet me!", "ic_bath": "Bath?", "ic_angry": "Hmph!", "ic_treat": "Treat?"}
static var glag: Array = []
var pic: Texture2D
var text := ""
var sub := ""
var left := 2.4
var grow := 0.0
var tip := Vector2.ZERO             # where the tail points, on screen
var box := Vector2.ZERO
var wob := PackedFloat32Array()
var fs := 50
static func make(ic: String, words: String, secs: float) -> Bubble:
	var b := Bubble.new()
	b.pic = UI.icon(ic)
	b.text = words
	b.left = secs
	if ic.begins_with("word_"):
		if glag.is_empty(): glag = JSON.parse_string(FileAccess.get_file_as_string("res://assets/words.json"))
		var w: Array = glag[clampi(int(ic.trim_prefix("word_")), 0, glag.size() - 1)]
		b.sub = "“%s” means %s" % [w[0], w[1]]
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 64: b.wob.append(randf_range(-1, 1))
	b.measure()
	return b
func measure() -> void:
	var w := 0.0
	var h := 0.0
	if sub != "":
		w = maxf(300, UI.font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x)
		h = 150
	else:
		w = (84.0 if pic else 0.0) + (UI.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + (14 if pic else 0) if text != "" else 0.0)
		h = 84
	box = Vector2(w + 64, h + 40)
func _process(dt: float) -> void:
	left -= dt
	grow = minf(1.0, grow + dt * 5.5) if left > 0.0 else grow - dt * 7.0
	if left <= 0.0 and grow <= 0.0: queue_free()
	queue_redraw()
## Keeps the whole bubble on the screen while its tail stays on the cat.
func aim_at(p: Vector2, view: Vector2) -> void:
	tip = p
	position = Vector2(clampf(p.x - box.x * 0.5, 16, maxf(16, view.x - box.x - 16)), clampf(p.y - box.y - 46, 150, view.y - box.y))
	# an older bubble keeps its place: this one climbs above it, or drops below when there is no room
	for pass_ in 3:
		for b in get_parent().get_children() if get_parent() else []:
			if b == self: break
			if not (b is Bubble) or not Rect2(position, box).grow(10).intersects(Rect2(b.position, b.box)): continue
			position.y = b.position.y - box.y - 22
			if position.y < 150: position.y = b.position.y + b.box.y + 22
func outline(fat: float, k: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	var c := box / 2
	var tx := clampf(tip.x - position.x - c.x, -box.x * 0.32, box.x * 0.32)
	var n := 64
	for i in n:
		var a := TAU * i / n + PI / 2
		var q := Vector2(cos(a), sin(a))
		var r := Vector2(signf(q.x) * pow(absf(q.x), 0.52), signf(q.y) * pow(absf(q.y), 0.52)) * c
		r += q * (fat + wob[i] * 1.1 + (2.2 * sin(a * 2.0 + 0.7) if fat > 0 else 0.0))
		if q.y > 0.0 and absf(r.x - tx) < 26.0:               # the tail
			var u := 1.0 - absf(r.x - tx) / 26.0
			var to := Vector2(tip.x - position.x - c.x, clampf(tip.y - position.y - c.y, box.y * 0.5 + 24, box.y * 0.5 + 110))
			r = r.lerp(to + Vector2(0, fat * 1.6), u * u * 0.6 + u * 0.4)
		o.append(c + r * k)
	return o
func _draw() -> void:
	if grow <= 0.0: return
	var k := 1.0 + sin(minf(grow, 1.0) * PI) * 0.16 if grow > 0.6 else grow / 0.6
	var ink := outline(7.0, k)
	var paper := outline(0.0, k)
	var sh := ink.duplicate()
	for i in sh.size(): sh[i] += Vector2(7, 9) * k
	draw_colored_polygon(sh, Color(UI.INK, 0.30))
	draw_colored_polygon(ink, UI.INK)
	draw_colored_polygon(paper, Color("fffaf0"))
	draw_polyline(ink, UI.INK, 1.5, true)
	draw_polyline(paper, UI.INK, 1.5, true)
	if grow < 0.6: return
	var c := box / 2
	if sub != "":
		if pic:
			var s := Vector2(pic.get_width(), pic.get_height()) * minf(110.0 / pic.get_height(), (box.x - 60) / pic.get_width())
			draw_texture_rect(pic, Rect2(Vector2(c.x - s.x / 2, 18), s), false)
		draw_string(UI.font, Vector2(0, box.y - 34), sub, HORIZONTAL_ALIGNMENT_CENTER, box.x, 36, UI.INK)
		return
	var x := 32.0
	if pic:
		draw_texture_rect(pic, Rect2(x if text != "" else c.x - 42, c.y - 42, 84, 84), false)
		x += 98
	if text != "": draw_string(UI.font, Vector2(x, c.y + fs * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
