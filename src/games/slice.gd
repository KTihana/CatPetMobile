extends Game
## Swipe through the flying snacks. Never touch the soap!
const FOOD := ["food_tuna", "food_salmon", "food_cake", "food_sushi", "food_star", "fish_gold", "fish_trout", "strawberry", "pumpkin", "fish_koi"]
const JUICE := {"food_tuna": "rose", "food_salmon": "coral", "food_cake": "pink", "food_sushi": "white", "food_star": "yellow", "fish_gold": "orange", "fish_trout": "teal", "strawberry": "red", "pumpkin": "orange", "fish_koi": "white"}
var fly := []                  # {n, p, v, w, id, r}
var bits := []
var t := 0.0
var next_ := 0.5
var trail: Line2D
var pts := {}
var swipe := 0
var bt := 0.0
func build() -> void:
	gid = "slice"
	tune = "cafe"
	how = "Swipe to slice the snacks. Not the soap!"
	per_coin = 34
	field()
	var w := Data.quad(half.x * 2 + 5, half.y * 2 + 5, Data.surface("wall_ging"))
	w.position.z = -3
	add_child(w)
	var c := my_cat(0.9)
	c.position = Vector3(0, -half.y + 0.05, -1.4)
	c.look_at_point = Vector3(0, 2, 2)
	trail = Line2D.new()
	trail.width = 26
	var cu := Curve.new()
	cu.add_point(Vector2(0, 0))
	cu.add_point(Vector2(1, 1))
	trail.width_curve = cu
	trail.default_color = Color.WHITE
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	ui.add_child(trail)
func toss() -> void:
	var h := clampf(t / 80.0, 0, 1)
	var n := 1 + randi() % (2 + int(h * 3))
	for i in n:
		var soap := randf() < 0.10 + h * 0.12
		var id: String = "soap" if soap else FOOD.pick_random()
		var nd := fit(id, 1.25 if not soap else 1.05)
		add_child(nd)
		var x := randf_range(-half.x + 0.8, half.x - 0.8)
		fly.append({"n": nd, "p": Vector2(x, -half.y - 0.8 - i * 0.5), "v": Vector2(-x * randf_range(0.1, 0.7), sqrt(2 * 9.0 * randf_range(half.y * 1.35, half.y * 1.75))), "w": Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2)), "id": id})
	Sfx.play("whoosh", 1.2, -14)
func down(i: int, q: Vector2) -> void:
	pts[i] = q
	swipe = 0
	trail.clear_points()
func move(i: int, q: Vector2, _r: Vector2) -> void:
	var o: Vector2 = pts.get(i, q)
	pts[i] = q
	trail.add_point(q)
	if trail.get_point_count() > 12: trail.remove_point(0)
	if o.distance_to(q) > 4: cut(at(o), at(q))
func up(i: int, _q: Vector2) -> void:
	pts.erase(i)
	if swipe >= 3:
		add(swipe * 10, Vector3(0, 1, 1), "%d in one! +%d" % [swipe, swipe * 10])
		Sfx.play("combo")
	swipe = 0
func cut(a: Vector3, b: Vector3) -> void:
	for i in range(fly.size() - 1, -1, -1):
		var f: Dictionary = fly[i]
		var q := Geometry2D.get_closest_point_to_segment(f.p, Vector2(a.x, a.y), Vector2(b.x, b.y))
		if q.distance_to(f.p) > 0.55: continue
		fly.remove_at(i)
		var pp := Vector3(f.p.x, f.p.y, 0.4)
		if f.id == "soap":
			f.n.queue_free()
			fx.burst(pp, ["ball:sky", "ball:white", "ball:lilac"], 22, 3, 0, 0.3)
			fx.word(pp, "Yuck, soap!", UI.ROSE, 100)
			Sfx.play("bubble")
			lose_life(1)
			continue
		swipe += 1
		hit_combo()
		add(10)
		Sfx.play("swipe", randf_range(1.0, 1.3), -3)
		Sfx.play("pop", 0.8, -8)
		Sfx.buzz(18, 0.5)
		fx.burst(pp, ["ball:" + JUICE[f.id]], 9, 2.6, 6, 0.2, 0.6)
		var side := (Vector2(b.x - a.x, b.y - a.y).orthogonal()).normalized()
		for s in [-1, 1]:
			var h := fit(f.id, 1.2)
			h.scale = Vector3(0.52, 1, 1)
			h.rotation.z = side.angle()
			add_child(h)
			bits.append({"n": h, "p": f.p + side * s * 0.28, "v": f.v * 0.4 + side * s * 2.4, "w": s * 4.0})
		f.n.queue_free()
func play(dt: float) -> void:
	t += dt
	next_ -= dt
	if next_ <= 0:
		next_ = lerpf(1.35, 0.72, clampf(t / 80.0, 0, 1))
		toss()
	if trail.get_point_count() > 0 and (pts.is_empty() or fmod(time, 0.03) < dt): trail.remove_point(0)
	for i in range(fly.size() - 1, -1, -1):
		var f: Dictionary = fly[i]
		f.v.y -= 9 * dt
		f.p += f.v * dt
		f.n.position = Vector3(f.p.x, f.p.y, 0)
		f.n.rotation += f.w * dt
		if f.p.y < -half.y - 1.2 and f.v.y < 0:
			fly.remove_at(i)
			f.n.queue_free()
			if f.id != "soap":
				fx.word(Vector3(f.p.x, -half.y + 1.2, 0.5), "Missed", UI.GREY, 70)
				lose_life(0.3)
				if state != 1: return
func idle(dt: float) -> void:
	for i in range(bits.size() - 1, -1, -1):
		var f: Dictionary = bits[i]
		f.v.y -= 9 * dt
		f.p += f.v * dt
		f.n.position = Vector3(f.p.x, f.p.y, 0)
		f.n.rotation.z += f.w * dt
		if f.p.y < -half.y - 1.5:
			f.n.queue_free()
			bits.remove_at(i)
func bot(dt: float) -> void:
	bt -= dt
	if bt > 0: return
	for f in fly:
		if f.id == "soap" or f.p.y < -half.y + 2: continue
		var ok := true
		for g in fly: if g.id == "soap" and g.p.distance_to(f.p) < 1.6: ok = false
		if ok:
			bt = 0.12
			var a := cam.unproject_position(Vector3(f.p.x - 0.6, f.p.y - 0.4, 0))
			var b := cam.unproject_position(Vector3(f.p.x + 0.6, f.p.y + 0.4, 0))
			down(0, a)
			move(0, b, b - a)
			up(0, b)
			return
