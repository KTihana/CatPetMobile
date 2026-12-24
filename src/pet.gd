class_name Pet
extends Node3D
## A cat with a mind: picks what to do from its needs, the hour, its age and its nature.
signal arrived
static var wide := 1.35         # how far to the side cats may settle on this screen
var a: Cat3D
var c: Dictionary
var room: Room
var moving := false
var _to := Vector3.ZERO
var _cb := Callable()
var _run := false
var think_t := 1.5
var auto := true                 # false: a care scene or guest tells it what to do
var visitor := false
var bub: Node3D
var _bub_t := 0.0
var in_bed := false
var shiver := 0.0
var zz := 0.0
var fx: Sparks
var turn_to := 0.0
var lights_off := false

static func make(cat: Dictionary, r: Room, f: Sparks) -> Pet:
	var p := Pet.new()
	p.c = cat
	p.room = r
	p.fx = f
	p.a = Cat3D.make(int(cat.kind), int(cat.get("grown", 2)) if cat.has("from") else State.stage_of(cat), cat.wear)
	p.a.free_phase = false
	p.add_child(p.a)
	return p
func stage() -> int: return a.stage
func talk(k := "hi", pitch := 1.0) -> void:
	if State.s.set.quiet and State.asleep_hours(): return
	a.meow(k, pitch)
func top() -> Vector3: return a.head_pos() + Vector3(0, 0.62, 0)

func say(ic: String, t := 2.4) -> void:
	hush()
	bub = Node3D.new()
	var disc := fx.sprite("bubble", 0.62)
	disc.no_depth_test = true
	disc.render_priority = 3
	bub.add_child(disc)
	if ic.begins_with("word_"):
		disc.pixel_size *= 1.7
		disc.scale.y = 0.75
		var w := fx.sprite(ic, 0.3)
		w.pixel_size = 0.72 / w.texture.get_width()
		w.position.y = 0.05
		bub.add_child(w)
	else:
		var i := fx.sprite(ic, 0.34)
		i.position.y = 0.04
		bub.add_child(i)
	add_child(bub)
	_bub_t = t
func hush() -> void:
	if bub: bub.queue_free()
	bub = null

## Stay clear of furniture: try the straight way, else go round by the front of the room.
func clear(p: Vector3, q: Vector3) -> bool:
	if room == null: return true
	for o in room.things:
		var it: Dictionary = Data.items[o.get_meta("id")]
		if not (it.cat in ["furn", "bed", "plant"]): continue
		var b := Data.bounds(o.get_meta("id"))
		var r := minf(maxf(b.size.x, b.size.z) * Room.FS * 0.5, 0.75) + 0.16
		var o2 := Vector2(o.position.x, o.position.z)
		var n := Geometry2D.get_closest_point_to_segment(o2, Vector2(p.x, p.z), Vector2(q.x, q.z))
		if n.distance_to(o2) < r: return false
	return true
func roomy(q: Vector3) -> bool:
	for o in get_parent().get_children():
		if o is Pet and o != self and (o._to if o.moving else o.position).distance_to(q) < 1.0: return false
	return true
func free_spot() -> Vector3:
	for i in 24:
		var q := Vector3(randf_range(-wide, wide), 0, randf_range(-0.5, 1.5))
		if clear(q, q) and clear(position, q) and roomy(q): return q
	return Vector3(randf_range(-minf(wide, 1.0), minf(wide, 1.0)), 0, 1.45)
func walk_to(p: Vector3, cb := Callable(), run := false) -> void:
	leave_bed()
	_to = p
	_cb = cb
	_run = run
	moving = true
	a.play("run" if run else "walk")
func stop() -> void:
	moving = false
	_cb = Callable()
func leave_bed() -> void:
	if in_bed:
		in_bed = false
		var b := room.find("bed") if room else null
		position = Vector3(position.x, 0, (b.position.z if b else 0.0) + 1.0)
func face(yaw: float) -> void: turn_to = yaw

func tick(dt: float) -> void:
	if moving:
		var d := _to - position
		d.y = 0
		var sp: float = (1.75 if _run else 0.72) * (1.0 if stage() else 0.8)
		var l := d.length()
		var m := sp * dt
		if l <= m:
			position = _to
			moving = false
			turn_to = 0.35 * signf(rotation.y)
			var cb := _cb
			_cb = Callable()
			a.play("sit")
			arrived.emit()
			if cb.is_valid(): cb.call()
		else:
			turn_to = atan2(d.x, d.z)
			var ahead := cos(angle_difference(rotation.y, turn_to))
			m *= clampf(ahead, 0.1, 1.0)
			position += d / l * m
			a.step(m)
	rotation.y = lerp_angle(rotation.y, turn_to, 1.0 - exp(-dt * 7.0))
	if bub:
		bub.global_position = top()
		bub.scale = Vector3.ONE * minf(1.0, bub.scale.x + dt * 6 if bub.has_meta("up") else 0.2)
		bub.set_meta("up", 1)
		_bub_t -= dt
		if _bub_t <= 0: hush()
	if a.anim == "sleep":
		zz += dt
		if zz > 1.7:
			zz = 0
			fx.word(a.head_pos() + Vector3(0.25, 0.3, 0.2), "z", Color.WHITE, 70, 1.8, 0.35)
		a.mood = "sleep"
	a.position.x = sin(Time.get_ticks_msec() * 0.07) * 0.012 if shiver > 0 else 0.0
	shiver = maxf(0, shiver - dt)
	if auto and not moving:
		think_t -= dt
		if think_t <= 0: think()

func worst() -> int:
	var b := -1
	var v := 38.0
	for i in 6:
		if float(c.need[i]) < v:
			v = c.need[i]
			b = i
	return b
func do(anim: String, mood := "open", t := 0.0) -> void:
	a.play(anim)
	a.mood = mood
	a.mouth_curve = 1.0
	if t > 0: think_t = t
func go_sleep() -> void:
	var bed := room.find("bed") if room else null
	if bed and not in_bed and not _bed_taken():
		walk_to(Vector3(bed.position.x, 0, bed.position.z + 0.85), func():
			in_bed = true
			var h: float = {"bed_basket": 0.13, "bed_donut": 0.12, "bed_leaf": 0.12, "bed_canopy": 0.36, "bed_sleigh": 0.26, "bed_tent": 0.10, "bed_coffin": 0.10}.get(bed.get_meta("id"), 0.12)
			position = bed.position + Vector3(0, h * Room.FS, 0.12)
			turn_to = 0.5
			do("sleep", "sleep", 30))
	else: do("sleep", "sleep", randf_range(14, 28))
	think_t = randf_range(16, 30)
func _bed_taken() -> bool:
	for p in get_parent().get_children():
		if p is Pet and p != self and p.in_bed: return true
	return false
func wake() -> void:
	leave_bed()
	do("stretch", "happy", 3)

func think() -> void:
	var st := stage()
	if visitor:
		match randi() % 6:
			0, 1: walk_to(free_spot())
			2: do("bat", "wide", 3)
			3: do("groom", "happy", 3)
			4:
				do("happy", "happy", 2)
				talk("chirp")
			_: do("sit", "open", 4)
		if not moving: think_t = randf_range(3, 6)
		return
	if c.grump:
		do("grump", "angry", 5)
		turn_to = PI * 0.8
		if randi() % 4 == 0:
			talk("angry")
			say("ic_angry")
		return
	if lights_off or (State.asleep_hours(int(c.kind)) and float(c.need[2]) < 97):
		if a.anim != "sleep": go_sleep()
		else: think_t = 9
		return
	if in_bed or a.anim == "sleep":
		wake()
		return
	var P: Array = c.pers
	var w := [26.0, 8 + float(P[3]) * 0.35, 30.0 if float(c.need[5]) < 40 else 9 + float(P[2]) * 0.12, 8 + float(P[2]) * 0.35 + (10 if st == 2 else 0), 4 + float(P[0]) * 0.22, 5 + float(P[1]) * 0.24 + [8, 14, 0][st], 26 + float(P[1]) * 0.12, 9.0, 60.0 if float(c.need[2]) < 30 else 2 + float(P[2]) * 0.10 + float(c.tired) * 0.4, 3 + float(P[1]) * 0.12 + (8 if st == 1 else 0), float(P[4]) * 0.10, 4 + float(P[1]) * 0.08]
	var s := 0.0
	for q in w: s += q
	var r := randf() * s
	var k := 0
	while k < w.size() - 1 and r >= w[k]:
		r -= w[k]
		k += 1
	think_t = randf_range(4, 8)
	turn_to = randf_range(-0.7, 0.7)
	match k:
		0:
			do("sit")
			if float(P[0]) > 62 and randi() % 3 == 0: a.slow_blink()
		1:
			var x: float = Room.WIN.position.x + Room.WIN.size.x / 2 + 0.55
			var q := Vector3(x, 0, 0.1)
			if clear(position, q): walk_to(q, func():
				turn_to = PI + 0.75
				do("sit", "wide", 6))
			else: do("sit")
		2: do("groom", "happy")
		3: do("loaf", "sleepy" if randi() % 2 else "open", randf_range(7, 14))
		4: do("knead", "happy")
		5: do("bat", "wide")
		6: walk_to(free_spot(), Callable(), randi() % 5 == 0)
		7: do("stretch", "happy", 3)
		8:
			if st < 2 and randi() % 2: do("sleep", "sleep", randf_range(14, 28))
			else: go_sleep()
		9: do("pounce", "wide", 2)
		10:
			do("sit", "sleepy")
			turn_to = 1.4
		11: do("roll", "happy", 3)
	if moving: return
	var n := worst()
	if n >= 0 and randi() % 3 == 0:
		say(State.NEED_ICON[n])
		talk("ask")
		if n == 0: a.mood = "sad"
	elif randi() % (6 if st == 0 else 10) == 0:
		if int(c.kind) >= 5 and randi() % 2: say("word_%d" % (randi() % 8), 3.4)
		talk(["hi", "chirp"].pick_random())
