extends Game
## Star Signs: watch the line join the stars, then draw it with one finger.
var st := []                   # {n, p}
var way := []
var pos_ := 0
var turn := false
var line: Line2D
var ghost: Line2D
var c: Cat3D
var level := 0
var drawing := false
var bt := 0.0
var sky: MeshInstance3D
const NAMES := ["The Sleepy Cat", "The Big Fish", "The Yarn Ball", "The Little Paw", "The Milk Jug", "The Long Tail", "The Moon Mouse", "The Warm Lap", "The Whisker", "The Cardboard Box"]
func build() -> void:
	gid = "stars"
	tune = "glide"
	how = "Watch how the stars join up, then draw the same line."
	per_coin = 1.6
	field()
	sky = sky_quad(half.x * 2 + 8, half.y * 2 + 8, -6, 0, false)
	space(sky.material_override)
	ghost = mk_line(Color(UI.GOLD, 0.9), 16)
	line = mk_line(Color("bff4ff"), 22)
	c = my_cat(1.0)
	c.position = Vector3(0, -half.y + 0.35, 0)
	c.rotation.y = PI - 0.5
	var g := Data.solid("ball", "purple", Vector3(half.x * 3, 1.8, 3))
	g.position = Vector3(0, -half.y - 0.5, -0.4)
	add_child(g)
func mk_line(col: Color, w: float) -> Line2D:
	var l := Line2D.new()
	l.width = w
	l.default_color = col
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	ui.add_child(l)
	return l
func begin() -> void: next()
func scr_p(i: int) -> Vector2: return cam.unproject_position(st[i].n.position)
func next() -> void:
	turn = false
	level += 1
	for q in st: q.n.queue_free()
	st.clear()
	line.clear_points()
	ghost.clear_points()
	var n := mini(5 + level / 2, 12)
	for tries in 4000:
		if st.size() >= n: break
		var p := Vector2(randf_range(-half.x + 0.6, half.x - 0.6), randf_range(-half.y + 2.7, half.y - 2.2))
		if st.any(func(q): return q.p.distance_to(p) < 1.15): continue
		var s := fit("ic_star", 0.5)
		s.position = Vector3(p.x, p.y, 0)
		add_child(s)
		st.append({"n": s, "p": p})
	way = [randi() % st.size()]
	while way.size() < mini(3 + level / 2, st.size()):
		var a: Vector2 = st[way[-1]].p
		var o := range(st.size()).filter(func(i): return not i in way and range(st.size()).all(func(j): return j == i or j == way[-1] or Geometry2D.get_closest_point_to_segment(st[j].p, a, st[i].p).distance_to(st[j].p) > 0.45))
		if o.is_empty(): break
		o.sort_custom(func(i, j): return st[i].p.distance_to(a) < st[j].p.distance_to(a))
		way.append(o[randi() % mini(3, o.size())])
	if way.size() < 3:
		level -= 1
		next()
		return
	com.text = "Watch..."
	await get_tree().create_timer(0.5).timeout
	show_way()
func show_way() -> void:
	turn = false
	ghost.clear_points()
	line.clear_points()
	var gap := maxf(0.2, 0.5 - level * 0.018)
	for i in way:
		while paused: await get_tree().process_frame
		if state != 1: return
		ghost.add_point(scr_p(i))
		twinkle(i)
		await get_tree().create_timer(gap).timeout
	await get_tree().create_timer(0.45).timeout
	if state != 1: return
	ghost.clear_points()
	pos_ = 0
	turn = true
	com.text = "Draw it!"
func twinkle(i: int) -> void:
	var n: Node3D = st[i].n
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 1.6, 0.08)
	tw.tween_property(n, "scale", Vector3.ONE, 0.2)
	Sfx.play("bell", [1.0, 1.12, 1.26, 1.5, 1.68, 2.0][int((st[i].p.y + half.y) / (half.y * 2) * 5.99)], -5)
	Sfx.buzz(20, 0.4)
	c.look_at_point = n.position
func near(p: Vector2) -> int:
	for i in st.size(): if scr_p(i).distance_to(p) < 75: return i
	return -1
func down(_i: int, p: Vector2) -> void:
	drawing = turn
	touch(p)
func move(_i: int, p: Vector2, _r: Vector2) -> void: touch(p)
func up(_i: int, _p: Vector2) -> void: drawing = false      # lifting is fine, just carry on from the last star
func touch(p: Vector2) -> void:
	if not turn: return
	var i := near(p)
	if pos_ > 0:
		while line.get_point_count() > pos_: line.remove_point(line.get_point_count() - 1)
		line.add_point(p)
	if i < 0 or (pos_ > 0 and i == way[pos_ - 1]): return
	if i == way[pos_]:
		pos_ += 1
		while line.get_point_count() >= pos_: line.remove_point(line.get_point_count() - 1)
		line.add_point(scr_p(i))
		twinkle(i)
		if pos_ >= way.size():
			turn = false
			hit_combo()
			add(way.size() - 1)
			fx.word(Vector3(0, half.y - 2.6, 1), NAMES.pick_random(), UI.GOLD, 120, 1.3, 0.2)
			for k in way: fx.burst(st[k].n.position, ["ic_star"], 4, 1.6, 0, 0.2)
			Sfx.play("combo")
			c.meow("happy")
			await get_tree().create_timer(1.2).timeout
			if state == 1: next()
	elif not (pos_ > 1 and i == way[pos_ - 2]):
		turn = false
		c.meow("sad")
		lose_life(0.6)
		if state != 1: return
		com.text = "Once more..."
		await get_tree().create_timer(0.9).timeout
		show_way()
func idle(dt: float) -> void: for i in st.size(): st[i].n.rotation.y = sin(time * 1.5 + i) * 0.5
func bot(dt: float) -> void:
	bt -= dt
	if turn and bt <= 0:
		bt = 0.15
		touch(scr_p(way[pos_]))
