extends Game
## Turn two cards at a time and find the matching pairs.
const PIC := ["food_sushi", "food_cake", "fish_koi", "toy_yarn", "crown", "pl_cactus", "plush_bear", "ic_star", "moonlamp", "boombox", "strawberry", "wings_bat", "toy_ufo", "globe", "ic_love", "pumpkin"]
var cards := []                # {n, id, up, gone, p}
var open_ := []
var left := 60.0
var clock: Label
var level := 0
var wait := 0.0
var c: Cat3D
var seen := {}
var bt := 0.0
var mis := 0
func build() -> void:
	gid = "pairs"
	tune = "lofi"
	how = "Find all the pairs before time runs out."
	per_coin = 26
	show_lives = false
	field()
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, Data.surface("wall_night"))
	w.position.z = -2
	add_child(w)
	c = my_cat(0.9)
	c.position = Vector3(0, -half.y + 0.1, 0)
	clock = clock_label()
	deal()
func deal() -> void:
	for q in cards: q.n.queue_free()
	cards.clear()
	open_.clear()
	seen.clear()
	mis = 0
	var g: Array = [[3, 4], [4, 4], [4, 5]][mini(level, 2)]
	level += 1
	var ids := PIC.duplicate()
	ids.shuffle()
	ids = ids.slice(0, g[0] * g[1] / 2)
	ids += ids
	ids.shuffle()
	var s := minf(5.3 / g[0], 6.6 / g[1])
	for i in ids.size():
		var n := Node3D.new()
		var b := Data.solid("box", ["rose", "purple", "teal"][(level - 1) % 3], Vector3(s * 0.88, s * 0.88, 0.1))
		n.add_child(b)
		var f := Data.solid("box", "cream", Vector3(s * 0.74, s * 0.74, 0.04))
		f.position.z = -0.05
		n.add_child(f)
		var bk := fit("ic_star", s * 0.4)
		bk.position.z = 0.1
		n.add_child(bk)
		var pic := fit(ids[i], s * 0.6)
		pic.scale = Vector3(1, 1, 0.45)
		pic.rotation.y = PI
		pic.position.z = -0.28
		n.add_child(pic)
		n.position = Vector3((i % g[0] - (g[0] - 1) / 2.0) * s, 0.9 + ((g[1] - 1) / 2.0 - i / g[0]) * s, 0)
		add_child(n)
		n.scale = Vector3.ONE * 0.01
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n, "scale", Vector3.ONE, 0.3).set_delay(i * 0.03)
		cards.append({"n": n, "id": ids[i], "up": false, "gone": false, "s": s})
func turn(q: Dictionary, on: bool) -> void:
	q.up = on
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(q.n, "rotation:y", PI if on else 0.0, 0.28)
	Sfx.play("page", 1.2 if on else 0.9, -5)
func down(_i: int, p: Vector2) -> void:
	var q := at(p)
	for k in cards:
		if not k.gone and not k.up and absf(q.x - k.n.position.x) < k.s / 2 and absf(q.y - k.n.position.y) < k.s / 2: return pick(k)
func pick(k: Dictionary) -> void:
	if wait > 0 or open_.size() >= 2: return
	turn(k, true)
	Sfx.buzz(15, 0.4)
	open_.append(k)
	if open_.size() == 2: wait = 0.45 if open_[0].id == open_[1].id else 0.8
func play(dt: float) -> void:
	left -= dt
	clock.text = str(int(ceil(left)))
	if left <= 0: over("Time's up!"); return
	if wait > 0:
		wait -= dt
		if wait <= 0 and open_.size() == 2:
			var a: Dictionary = open_[0]
			var b: Dictionary = open_[1]
			open_.clear()
			if a.id == b.id:
				hit_combo()
				add(10 + mini(combo, 8) * 5, (a.n.position + b.n.position) / 2 + Vector3(0, 0, 1))
				Sfx.play("coin", 1 + minf(combo, 8) * 0.07)
				Sfx.buzz(40)
				c.mood = "happy"
				c.squash = 1.15
				for k in [a, b]:
					k.gone = true
					fx.burst(k.n.position + Vector3(0, 0, 0.5), ["ic_star"], 5, 1.6, 2, 0.2)
					create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).tween_property(k.n, "scale", Vector3.ONE * 0.01, 0.25)
				if cards.all(func(k): return k.gone):
					left = minf(left + 25, 99)
					add(50, Vector3(0, 1, 1), "All found! +50")
					Sfx.play("win")
					c.meow("happy")
					get_tree().create_timer(0.8).timeout.connect(func(): if state == 1: deal())
			else:
				no_combo()
				c.mood = "open"
				turn(a, false)
				turn(b, false)
func bot(dt: float) -> void:
	bt -= dt
	if bt > 0 or wait > 0: return
	bt = 0.35
	for k in open_: seen[k.n] = k
	var fr := cards.filter(func(k): return not k.gone and not k.up)
	if fr.is_empty(): return
	if open_.size() == 1:
		for k in seen.values(): if k.id == open_[0].id and not k.up and not k.gone: return pick(k)
	var k: Dictionary = fr.pick_random()
	seen[k.n] = k
	pick(k)
