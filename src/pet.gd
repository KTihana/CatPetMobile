class_name Pet
extends Node3D
## A cat with a mind and a body: it finds its way round the furniture, never walks through anybody,
## turns before it strides, hops on and off beds, and chooses what to do from its needs, the hour,
## its age, its nature, its clothes and the company it keeps.
signal arrived
static var wide := 1.35         # how far to the side cats may settle on this screen
const CELL := 0.1
const X0 := -2.4
const Z0 := -1.5
const NX := 49
const NZ := 34
const FRONT := 1.85              # nobody walks into the glass
var a: Cat3D
var c: Dictionary
var room: Room
var moving := false
var _to := Vector3.ZERO
var _cb := Callable()
var _run := false
var _path := PackedVector3Array()
var _pi := 0
var _speed := 0.0
var _stuck := 0.0
var _long := 0.0
var _pivot := ""                 # what to do once the turn is finished
var _hop := {}                   # {from, to, t, secs, up, cb}
var think_t := 1.5
var auto := true                 # false: a care scene or guest tells it what to do
var lock := ""                   # the scene that holds this cat; nobody else moves it, turns its eyes or speaks for it
var visitor := false
var bub: Bubble
var in_bed := false
var seat := {}                   # {node, i, pos}: a bed, a perch, the tub
var snooze := false
var shiver := 0.0
var zz := 0.0
var fx: Sparks
var turn_to := 0.0
var lights_off := false
var way: Dictionary = {}         # State.persona
var mate: Pet                    # the cat it is busy with
var game := ""                   # groom, nap, chase, nose
var _nap_face := ""

static func make(cat: Dictionary, r: Room, f: Sparks) -> Pet:
	var p := Pet.new()
	p.c = cat
	p.room = r
	p.fx = f
	p.a = Cat3D.make(int(cat.kind), int(cat.get("grown", 2)) if cat.has("from") else State.stage_of(cat), cat.wear)
	p.a.free_phase = false
	p.way = State.persona(cat)
	p.add_child(p.a)
	p.a.mood = p.rest_face()
	return p
func stage() -> int: return a.stage
func talk(k := "hi", pitch := 1.0) -> void:
	if State.s.set.quiet and State.asleep_hours(): return
	a.meow(k, pitch)
func top() -> Vector3: return a.head_pos() + Vector3(0, float(a.S.head) * 1.15 + float(a.S.ear) * 0.5, 0)
func sleeping() -> bool: return a.anim == "sleep" or snooze
## The face it wears when nothing special is going on.
func rest_face() -> String:
	if c.get("grump", false): return "grumpy_glare"
	if lights_off: return "sleepy_drowsy"
	return way.get("face", "neutral")

## A thought in a bubble: a picture, two joined with "+", or a star cat's word. Never our words.
## While a scene holds the cat, only that scene may use it (scene = true).
func say(ic: String, t := 2.4, scene := false) -> void:
	if lock != "" and not scene: return
	hush()
	var s := fx.get_parent() as Screen if fx else null
	if s == null: return
	bub = Bubble.make(ic, t)
	if scene: bub.set_meta("scene", true)
	s.ui.add_child(bub)
	s.ui.move_child(bub, 0)
	_place_bubble()
## Luna, Cosmo and Commet know a few words of their own. Everybody else thinks in pictures.
func star() -> bool: return int(c.get("kind", 0)) >= 5
func speak(hr: String, t := 3.4, scene := false) -> bool:
	var i := Bubble.word(hr) if star() else -1
	if i >= 0: say("word_%d" % i, t, scene)
	return i >= 0
func hush() -> void:
	if is_instance_valid(bub): bub.queue_free()
	bub = null
func _exit_tree() -> void: hush()
func _place_bubble() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if not cam or not is_instance_valid(bub): return
	bub.out = not on_screen(cam)
	if not bub.out: bub.aim_at(cam.unproject_position(top()), get_viewport().get_visible_rect().size)
## Most of the head is in the picture.
func on_screen(cam: Camera3D) -> bool:
	var h := a.head_pos()
	return not cam.is_position_behind(h) and get_viewport().get_visible_rect().has_point(cam.unproject_position(h))

# ------------------------------------------------------------------ the floor
static var _sig := 0
static var _solids: Array = []           # [centre, axis x, axis z, half x, half z, node]
static var _field := PackedFloat32Array()
static var _grid: AStarGrid2D
static var _seen_frame := -1
## Furniture as turned rectangles on the floor. Things on a table or on the wall take no floor.
static func solids(r: Room) -> Array:
	var fr := Engine.get_process_frames()
	if fr == _seen_frame and _solids.size(): return _solids
	_seen_frame = fr
	var list: Array = []
	for o in r.things:
		if is_instance_valid(o) and Data.items[o.get_meta("id")].cat in ["furn", "bed", "plant", "trinket", "card"] and o.position.y < 0.12: list.append([o, Data.bounds(o.get_meta("id")), Room.FS])
	for o in r.get_meta("extra", []):
		if is_instance_valid(o): list.append([o, o.get_meta("foot"), 1.0])
	var sig := 17
	for q in list: sig = hash([sig, q[0].get_instance_id(), q[0].position.snappedf(0.01), snappedf(q[0].rotation.y, 0.01), q[1]])
	sig = hash([sig, r.get_instance_id()])
	if sig == _sig: return _solids
	_sig = sig
	_solids = []
	for q in list:
		var n: Node3D = q[0]
		var b: AABB = q[1]
		var B := Basis(Vector3.UP, n.rotation.y)
		var m: Vector3 = B * (b.get_center() * q[2])
		_solids.append([Vector2(n.position.x + m.x, n.position.z + m.z), Vector2(B.x.x, B.x.z), Vector2(B.z.x, B.z.z), b.size.x * 0.5 * q[2], b.size.z * 0.5 * q[2], n])
	_field.resize(NX * NZ)
	for j in NZ: for i in NX: _field[j * NX + i] = raw_gap(Vector2(X0 + i * CELL, Z0 + j * CELL))
	return _solids
## Metres from a spot on the floor to the nearest furniture or wall. Below zero: inside it.
static func raw_gap(p: Vector2, skip: Node3D = null) -> float:
	var d := minf(minf(p.x + Room.W / 2, Room.W / 2 - p.x), p.y + Room.D / 2)
	for s in _solids:
		if s[5] == skip and skip: continue
		var v: Vector2 = p - s[0]
		var e := Vector2(absf(v.dot(s[1])) - s[3], absf(v.dot(s[2])) - s[4])
		d = minf(d, e.max(Vector2.ZERO).length() + minf(maxf(e.x, e.y), 0.0))
	return d
func gap(p: Vector2, skip: Node3D = null) -> float:
	if room == null: return 9.0
	solids(room)
	return raw_gap(p, skip)
func reach() -> float: return float(a.S.L) * 0.5 + float(a.S.r) * 0.55 + float(a.S.head) * 0.35
func body_r() -> float: return 0.32 if a.stage == 0 else 0.40
## The room a pose takes: circles along the body, [ahead, radius].
func discs(anim := "") -> Array:
	if anim == "": anim = a.anim
	var h: float = a.S.head
	var r: float = a.S.r
	var L: float = a.S.L
	match anim:
		"sleep": return [[0.0, L * 0.46 + r * 0.9]]
		"walk", "run", "stand", "eat", "chew", "stretch", "loaf", "roll", "flop", "knead", "crouch", "pounce", "tippytap", "shake", "scared", "twirl", "air", "rollover", "playdead": return [[reach(), h * 0.95], [0.08, r * 1.15], [-L * 0.42, r * 1.15]]
	return [[0.24, h], [-0.12, r * 1.4]]
func _disc_at(d: Array, p: Vector3, yaw: float) -> Vector2: return Vector2(p.x + sin(yaw) * d[0], p.z + cos(yaw) * d[0])
## On the floor, or about to be. A cat still turning at the foot of its perch counts too.
func on_floor() -> bool: return seat.is_empty() or (_hop.is_empty() and position.y < 0.06 and seat.get("pos", Vector3.ZERO).distance_to(position) > 0.25)
func others() -> Array:
	var o := []
	if room and get_parent():
		for p in get_parent().get_children():
			if p is Pet and p != self and p.on_floor() and not p.is_queued_for_deletion(): o.append(p)
	return o
## Space left between this cat, standing so, and every other cat on the floor.
func cat_gap(p: Vector3, yaw: float, anim := "") -> float:
	var g := 9.0
	var mine := discs(anim)
	for q in others():
		var at: Vector3 = q._hop.to if not q._hop.is_empty() else q.position        # a jumping cat already owns its landing
		if Vector2(at.x - p.x, at.z - p.z).length() > 2.6: continue
		for e in q.discs():
			var w: Vector2 = q._disc_at(e, at, q.rotation.y)
			for d in mine: g = minf(g, w.distance_to(_disc_at(d, p, yaw)) - d[1] - e[1])
	return g
func wall_gap(p: Vector3, yaw: float, anim := "", skip: Node3D = null) -> float:
	var g := 9.0
	for d in discs(anim): g = minf(g, gap(_disc_at(d, p, yaw), skip) - d[1] * 0.82)
	return g
func fits(anim: String, yaw: float, p := Vector3.INF) -> bool:
	if room == null: return true
	if p == Vector3.INF: p = position
	return cat_gap(p, yaw, anim) >= 0.0 and wall_gap(p, yaw, anim) >= 0.0
## The nearest way of facing, to the one wished for, that touches nothing.
func fit_yaw(anim: String, want: float) -> float:
	for d in [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0, 1.4, -1.4, 1.9, -1.9, 2.5, -2.5, PI]:
		if fits(anim, want + d): return want + d
	return NAN

static func _cell(p: Vector3) -> Vector2i: return Vector2i(clampi(roundi((p.x - X0) / CELL), 0, NX - 1), clampi(roundi((p.z - Z0) / CELL), 0, NZ - 1))
static func _spot(i: Vector2i) -> Vector3: return Vector3(X0 + i.x * CELL, 0, Z0 + i.y * CELL)
## A way over the floor round furniture and resting cats. Empty when there is none.
func find_path(p: Vector3, q: Vector3) -> PackedVector3Array:
	if room == null: return PackedVector3Array([q])
	solids(room)
	if _grid == null:
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(0, 0, NX, NZ)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
	var r := body_r()
	var cats := []
	for o in others():
		if o.moving and _stuck < 0.5: continue
		for d in o.discs(): cats.append([o._disc_at(d, o.position, o.rotation.y), d[1] + r * 0.9])
	var open := PackedByteArray()
	open.resize(NX * NZ)
	for j in NZ:
		var z := Z0 + j * CELL
		for i in NX:
			var f := _field[j * NX + i]
			var free := f >= r and z <= FRONT
			if free:
				for k in cats:
					if absf(k[0].y - z) < k[1] and Vector2(X0 + i * CELL, z).distance_to(k[0]) < k[1]:
						free = false
						break
			open[j * NX + i] = 1 if free else 0
			_grid.set_point_solid(Vector2i(i, j), not free)
			_grid.set_point_weight_scale(Vector2i(i, j), 1.0 + maxf(0.0, 0.62 - f) * 2.5)
	var s := _near(_cell(p), open)
	var e := _near(_cell(q), open)
	if s.x < 0 or e.x < 0: return PackedVector3Array()
	var ids := _grid.get_id_path(s, e, true)
	if ids.is_empty(): return PackedVector3Array()
	var out := PackedVector3Array()
	var i := 0
	while i < ids.size() - 1:                       # pull the string tight
		var j := ids.size() - 1
		while j > i + 1 and not _sees(ids[i], ids[j], open): j = i + maxi(1, (j - i) * 3 / 4)
		out.append(_spot(ids[j]))
		i = j
	if out.is_empty(): out.append(_spot(ids[0]))
	if e == _cell(q) and ids[-1] == e: out[-1] = Vector3(q.x, 0, q.z)
	return out
func _near(i: Vector2i, open: PackedByteArray) -> Vector2i:
	for r in 22:
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for y in range(maxi(0, i.y - r), mini(NZ - 1, i.y + r) + 1):
			for x in range(maxi(0, i.x - r), mini(NX - 1, i.x + r) + 1):
				if maxi(absi(x - i.x), absi(y - i.y)) != r or not open[y * NX + x]: continue
				var d := Vector2(x - i.x, y - i.y).length()
				if d < bd:
					bd = d
					best = Vector2i(x, y)
		if best.x >= 0: return best
	return Vector2i(-1, -1)
func _sees(p: Vector2i, q: Vector2i, open: PackedByteArray) -> bool:
	var n := maxi(absi(q.x - p.x), absi(q.y - p.y)) * 2
	for k in range(1, n):
		var v := Vector2(p).lerp(Vector2(q), float(k) / n)
		if not open[roundi(v.y) * NX + roundi(v.x)]: return false
	return true
## Nothing solid in a straight line.
func clear(p: Vector3, q: Vector3) -> bool:
	if room == null: return true
	var n := maxi(1, int(p.distance_to(q) / 0.12))
	for k in n + 1:
		var v := p.lerp(q, float(k) / n)
		if gap(Vector2(v.x, v.z)) < body_r(): return false
	return true
func roomy(q: Vector3) -> bool:
	for o in others():
		var at: Vector3 = o._path[-1] if o.moving and o._path.size() else o.position
		if Vector2(at.x - q.x, at.z - q.z).length() < 1.3: return false
	return true
func free_spot(near := Vector3.INF, far := 9.0) -> Vector3:
	for i in 40:
		var q := Vector3(randf_range(-wide, wide), 0, randf_range(-0.7, 1.5))
		if near != Vector3.INF and near.distance_to(q) > far: continue
		if gap(Vector2(q.x, q.z)) >= 0.56 and roomy(q) and q.distance_to(position) > 0.5: return q
	return position * Vector3(1, 0, 1)

# ------------------------------------------------------------------ getting about
func walk_to(p: Vector3, cb := Callable(), run := false) -> void:
	_to = Vector3(p.x, 0, p.z)
	_cb = cb
	_run = run
	_stuck = 0.0
	_long = 0.0
	snooze = false
	if not _hop.is_empty(): 
		_hop.then = true
		return
	if not seat.is_empty():
		leave_bed()
		_hop.then = true
		return
	_set_off()
func _set_off() -> void:
	_path = find_path(position, _to)
	_pi = 0
	if _path.is_empty(): _path = PackedVector3Array([position])
	moving = true
	_pivot = ""
	_dodge_t = 0.0
	if room == null or cat_gap(position, rotation.y, "walk") >= 0.0: _gait(true, true)
func stop() -> void:
	if moving or (_pivot != "" and a.anim in ["walk", "run"]): a.play("sit", 0.28)
	_pivot = ""
	if _turn_cb.is_valid() and _hop.is_empty() and on_floor(): seat = {}        # it was only about to climb up there
	_turn_cb = Callable()
	moving = false
	_speed = 0.0
	_cb = Callable()
	if _hop.has("then"): _hop.erase("then")
func face(yaw: float) -> void: turn_to = yaw
## Jump from here to there in one clean arc.
func hop_to(q: Vector3, cb := Callable(), high := 0.0) -> void:
	moving = false
	_pivot = ""
	_speed = 0.0
	var d := position.distance_to(q)
	_hop = {"from": position, "to": q, "t": 0.0, "secs": clampf(0.42 + d * 0.16, 0.45, 0.85), "up": 0.22 + maxf(0.0, q.y - position.y) * 0.35 + high, "cb": cb, "yaw": rotation.y}
	Sfx.play("jump", 1.25 - 0.1 * a.stage, -10)
## Step down from a bed or a perch, onto the nearest free floor.
func leave_bed() -> void:
	if seat.is_empty(): return
	var q := edge_of(seat.pos)
	seat = {}
	in_bed = false
	snooze = false
	turn_to = atan2(q.x - position.x, q.z - position.z)
	hop_to(q)
## The free floor nearest to a seat, kindest from the front.
func edge_of(s: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := 1e9
	for r in [0.5, 0.65, 0.8, 0.95, 1.1, 1.3, 1.5, 1.8, 2.2]:
		for k in 20:
			var an := TAU * k / 20.0
			var q := Vector3(s.x + sin(an) * r, 0, s.z + cos(an) * r)
			if q.z > FRONT - 0.1 or absf(q.x) > 2.1 or gap(Vector2(q.x, q.z)) < body_r() + 0.02 or cat_gap(q, atan2(q.x - s.x, q.z - s.z), "stand") < 0.0: continue
			var v: float = r - 0.35 * cos(an) + 0.10 * absf(q.x)
			if v < bd:
				bd = v
				best = q
		if bd < 1e8 and r > 0.9: break
	return best if best != Vector3.INF else edge_near(Vector3(s.x, 0, s.z + 0.9))
## The free floor nearest to a wished-for spot.
func edge_near(q: Vector3) -> Vector3:
	for r in 24:
		for k in maxi(1, r * 5):
			var an := TAU * k / maxi(1, r * 5) + 0.4
			var p := Vector3(clampf(q.x + sin(an) * r * 0.1, -2.0, 2.0), 0, clampf(q.z + cos(an) * r * 0.1, -1.1, FRONT - 0.1))
			if gap(Vector2(p.x, p.z)) >= body_r() + 0.02 and cat_gap(p, rotation.y, "sit") >= 0.0: return p
	return Vector3(q.x, 0, q.z)
func taken(n: Node3D, i := 0) -> bool:
	for p in get_parent().get_children():
		if p is Pet and p != self and p.seat.get("node") == n and p.seat.get("i", 0) == i: return true
	return false
## Walk up to a seat, turn to it, hop on. then() runs once it has landed.
func climb(n: Node3D, i: int, spot: Vector3, then: Callable, run := false, face := 0.0) -> void:
	var foot := edge_of(Vector3(spot.x, 0, spot.z))
	walk_to(foot, func() -> void:
		if not is_instance_valid(n) or taken(n, i):
			do("sit")
			return
		seat = {"node": n, "i": i, "pos": spot}
		turn_to = atan2(spot.x - position.x, spot.z - position.z)
		_pivot_then(func() -> void:
			turn_to = face
			hop_to(spot, then)), run)
var _turn_cb := Callable()
func _pivot_then(cb: Callable) -> void:
	if absf(angle_difference(rotation.y, turn_to)) < 0.2: cb.call()
	else: _turn_cb = cb
func seat_pos(n: Node3D, s: Dictionary) -> Vector3: return n.position + Basis(Vector3.UP, n.rotation.y) * s.pos

## On its feet or sitting. It never changes its mind faster than you can see.
var _swap := 0.0
func _gait(up: bool, now_ := false) -> void:
	var g := "sit" if not up else "run" if _run and moving else "walk"
	if a.anim == g or (_swap > 0.0 and not now_): return
	_swap = 0.40
	a.play(g, 0.24)
## Little hops while it shuffles; they fade out by themselves.
var _bounce := 0.0
var _bounce_to := 0.0
func _hopping(dt: float) -> void:
	if _bounce > 0.0 or _bounce_to > 0.0:
		_bounce = move_toward(_bounce, _bounce_to, dt * 0.9)
		a.hop = _bounce
	_bounce_to = 0.0
## One step of a turn. With room to spare it steps round on its paws; squeezed in, it shuffles round sitting.
func _turn_step(dt: float, rate: float) -> bool:
	var err := angle_difference(rotation.y, turn_to)
	var ny := rotate_toward(rotation.y, turn_to, dt * rate * clampf(absf(err) * 2.0, 0.25, 1.0))
	if room == null or (seat.is_empty() and cat_gap(position, rotation.y, "walk") >= -0.02 and cat_gap(position, ny, "walk") >= -0.02):
		_gait(true)
		a.step(absf(angle_difference(rotation.y, ny)) * 0.30 * clampf(1.0 - _speed * 2.0, 0.0, 1.0))
		rotation.y = ny
		return true
	_gait(false)
	if a.anim in ["walk", "run"]: return false            # only just got up: waits rather than swinging its nose into somebody
	if cat_gap(position, ny, "sit") < minf(-0.02, cat_gap(position, rotation.y, "sit")): return false
	_shuffle += dt * 9.0
	_bounce_to = absf(sin(_shuffle)) * 0.05
	rotation.y = ny
	return true
var _shuffle := 0.0
func _steer(dt: float) -> void:
	var goal := _path[-1]
	var here := Vector3(position.x, 0, position.z)
	while _pi < _path.size() - 1 and here.distance_to(_path[_pi]) < 0.13: _pi += 1
	var aim_: Vector3 = _path[_pi]
	var left := here.distance_to(aim_)
	for k in range(_pi, _path.size() - 1): left += _path[k].distance_to(_path[k + 1])
	var tempo: float = way.get("tempo", 1.0)
	var top_v: float = (1.9 if _run else 0.78 * tempo) * (1.0 if a.stage else 0.8)
	var last := _pi == _path.size() - 1
	_long += dt
	if last and (left < 0.05 or (auto and left < 0.5 and wall_gap(here, rotation.y, "walk") < -0.02 and _long > 0.4)) or _long > 14.0:
		_arrive()
		return
	var d := aim_ - here
	if d.length() > (0.14 if last else 0.02): turn_to = atan2(d.x, d.z)       # so close to the end a direction means nothing
	_dodge_t = maxf(0.0, _dodge_t - dt)
	if room and (_speed < 0.2 or _dodge_t > 0.0):                             # a cat in the way at once: set off past it, on one side
		if cat_gap(here, turn_to, "walk") >= (0.07 if _dodge_t > 0.0 else 0.0): _dodge_t = 0.0
		elif _dodge_t > 0.0 and _way_out(here, _dodge, 0.0): turn_to = _dodge
		else:
			for k in [0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4, 1.8, -1.8, 2.3, -2.3, 2.8, -2.8, PI]:
				k *= _side                               # the side it chose last time comes first
				if not _way_out(here, turn_to + k, 0.02): continue
				turn_to += k
				_side = signf(k)
				_dodge = turn_to
				_dodge_t = 0.9
				break
	var err := absf(angle_difference(rotation.y, turn_to))
	if err > 0.02 and not _turn_step(dt, 6.5 if _run else 4.6): _stuck += dt
	err = absf(angle_difference(rotation.y, turn_to))
	# strides only the way it faces, and slows into the stop
	var want := minf(top_v, sqrt(2.0 * 2.2 * maxf(left - 0.03, 0.0)) + 0.06) * clampf((cos(err) - 0.80) / 0.17, 0.0, 1.0)
	if room and cat_gap(here, rotation.y, "walk") < -0.02 and not _way_out(here, rotation.y, 0.0):
		want = 0.0
		_gait(false)
	elif want > 0.0:
		_gait(true)
		if a.anim == "sit": want = 0.0                # up first, then off
	_speed = move_toward(_speed, want, dt * (5.0 if want < _speed else 3.2))
	var m := minf(_speed * dt, left)
	if m > 0.0:
		var n := here + Vector3(sin(rotation.y), 0, cos(rotation.y)) * m
		var ok := true
		if room:
			var g := cat_gap(n, rotation.y, "walk")
			if g < 0.0 and g < cat_gap(here, rotation.y, "walk"): ok = false
			var w := gap(Vector2(n.x, n.z))
			if w < body_r() * 0.80 and w < gap(Vector2(here.x, here.z)): ok = false
		if ok:
			position = Vector3(n.x, position.y, n.z)
			a.step(m)
			_stuck = maxf(0.0, _stuck - dt * 0.5)
		else:
			_speed = 0.0
			_stuck += dt
	elif err < 0.1: _stuck += dt
	if _stuck > 0.9:                                    # somebody is in the way: look for another
		_stuck = 0.55
		_path = find_path(position, _to)
		_pi = 0
		if not auto and _long > 3.0 and Vector2(_to.x - position.x, _to.z - position.z).length() < 2.2:      # a scene is waiting: over their heads, then
			var cb := _cb
			var to := edge_near(_to)
			stop()
			hop_to(to, cb if cb.is_valid() else Callable(), 0.35)
		elif _path.is_empty() or _long > 7.0: _arrive()
var _dodge := 0.0
var _side := 1.0
var _dodge_t := 0.0
func _way_out(here: Vector3, yaw: float, room_: float) -> bool:
	var g := cat_gap(here, yaw, "walk")
	if g < room_ and (auto or cat_gap(here + Vector3(sin(yaw), 0, cos(yaw)) * 0.15, yaw, "walk") < g + 0.05): return false       # already touching: only in a scene, and only a step that leads apart
	return gap(Vector2(here.x + sin(yaw) * 0.3, here.z + cos(yaw) * 0.3)) >= body_r() * 0.86
func _arrive() -> void:
	moving = false
	_speed = 0.0
	_stuck = 0.0
	turn_to = rotation.y
	var cb := _cb
	_cb = Callable()
	a.play("sit", 0.3)
	if a.mood in ["focused_hunt", "wide"]: a.mood = rest_face()
	arrived.emit()
	if cb.is_valid(): cb.call()
	if auto and not moving and _hop.is_empty() and seat.is_empty() and room and is_inside_tree():
		var y := fit_yaw(a.anim, turn_to)
		if not is_nan(y): turn_to = y

func _flying(dt: float) -> void:
	_hop.t += dt / _hop.secs
	var k := clampf(_hop.t, 0.0, 1.0)
	if k < 0.35 and auto and seat.is_empty() and room and cat_gap(_hop.to, turn_to, "sit") < -0.05: _hop.to = edge_near(_hop.to)      # someone took the landing
	var e := smoothstep(0.10, 0.92, k)
	var p: Vector3 = _hop.from.lerp(_hop.to, e)
	p.y = lerpf(_hop.from.y, _hop.to.y, smoothstep(0.1, 0.75, k)) + 4.0 * _hop.up * e * (1.0 - e)
	position = p
	rotation.y = lerp_angle(_hop.yaw, turn_to, smoothstep(0.15, 0.88, k))       # twists in the air, lands facing right
	a.jump_pose(k * 5.0)
	if k < 1.0: return
	var h := _hop
	_hop = {}
	a.play("sit", 0.2)
	a.squash = 0.86
	Sfx.play("land", 1.2, -12)
	Sfx.buzz(14, 0.2)
	if h.cb.is_valid(): h.cb.call()
	if h.has("then"): _set_off() if seat.is_empty() else walk_to(_to, _cb, _run)

const STAY := ["sleep", "roll", "flop", "scared", "bath", "tumble", "twirl", "pounce", "rollover", "playdead"]
func _turning(dt: float) -> void:
	var err := angle_difference(rotation.y, turn_to)
	if _pivot == "" and absf(err) > 0.42 and not (a.anim in STAY) and not snooze and seat.is_empty(): _pivot = a.anim
	if _pivot != "":
		if not (a.anim in ["walk", "sit"]):           # told to do something else meanwhile
			_pivot = a.anim
			if _pivot in STAY and _pivot != "pounce":
				_pivot = ""
				return
		if not _turn_step(dt, 4.2) and not (a.anim in ["walk", "run"]): turn_to = rotation.y
		if absf(angle_difference(rotation.y, turn_to)) < 0.03:
			var q := _pivot
			_pivot = ""
			if not (q in ["sit", "walk"]) and not fits(q, rotation.y): q = "sit"         # somebody came along meanwhile
			a.play(q if q != "walk" else "sit", 0.24)
			if q == "flop": _roll_on()
	else:
		var ny := lerp_angle(rotation.y, turn_to, 1.0 - exp(-dt * 5.0))
		if absf(err) > 0.01 and room and seat.is_empty() and cat_gap(position, ny) < minf(-0.03, cat_gap(position, rotation.y)): turn_to = rotation.y      # no elbow room
		else: rotation.y = ny
	if _pivot == "" and _turn_cb.is_valid() and absf(angle_difference(rotation.y, turn_to)) < 0.12:
		var cb := _turn_cb
		_turn_cb = Callable()
		cb.call()

## If a pose or a new chair leaves two too close, they shuffle apart; it is the last resort, not a plan.
## Two walkers nose to nose: one sits down and lets the other by.
var _held := 0.0
func _yield(dt: float) -> void:
	_held = _held + dt if moving and _speed < 0.03 and (a.anim == "sit" or cat_gap(position, rotation.y, "sit") < -0.03) else 0.0
	if _held < 0.25 or room == null: return
	var star := func(p: Pet) -> bool: return not p.auto and room.get_parent().get("me") == p
	if star.call(self): return
	if auto and _held > 0.5 and minf(cat_gap(position, rotation.y, "walk"), cat_gap(position, rotation.y, "sit")) < -0.03:      # pressed against someone who cannot move: give up the walk and step back
		_held = 0.0
		stop()
		think_t = maxf(think_t, 1.5)
		return
	for q in others():
		if not q.moving or Vector2(q.position.x - position.x, q.position.z - position.z).length() > 1.6: continue
		if not star.call(q) and q.get_instance_id() > get_instance_id(): continue
		_held = 0.0
		stop()
		think_t = maxf(think_t, 1.5)
		return
func _apart(dt: float) -> void:
	if room == null or not seat.is_empty(): return
	var push := Vector2.ZERO
	for q in others():
		for e in q.discs("walk" if q.moving else ""):      # walkers claim the room their stride needs
			var w: Vector2 = q._disc_at(e, q.position, q.rotation.y)
			for d in discs("walk" if moving else ""):
				var m := _disc_at(d, position, rotation.y)
				var over: float = d[1] + e[1] - m.distance_to(w)
				if over > 0.0: push += (m - w).normalized() * over if m != w else Vector2(0.1, 0)
	var g := gap(Vector2(position.x, position.z))
	if g < 0.26:
		var u := Vector2.ZERO
		for k in 8:
			var v := Vector2.from_angle(TAU * k / 8.0)
			u += v * gap(Vector2(position.x, position.z) + v * 0.12)
		push += u.normalized() * (0.28 - g)
	if push.length() < 0.004:
		return
	var s := push.limit_length(0.35) * minf(1.0, dt * 9.0)
	for tr: Vector2 in [s, s.rotated(0.8), s.rotated(-0.8), s.rotated(PI / 2), s.rotated(-PI / 2)]:      # slides along whatever is behind it
		var n := position + Vector3(tr.x, 0, tr.y)
		if cat_gap(n, rotation.y) < minf(0.0, cat_gap(position, rotation.y)) - 0.004: continue        # not out of one cat and into another
		if gap(Vector2(n.x, n.z)) >= minf(g, 0.30) and n.z < FRONT and absf(n.x) <= maxf(2.1, absf(position.x)):
			position = n
			if s.length() > 0.004 and a.anim == "sit":            # scoots over in little hops, never glides
				_shuffle += dt * 16.0
				_bounce_to = absf(sin(_shuffle)) * 0.05
			return

func tick(dt: float) -> void:
	dt = minf(dt, 0.05)
	_swap = maxf(0.0, _swap - dt)
	if not (is_finite(turn_to) and is_finite(rotation.y) and position.is_finite()): _mend()
	if not _hop.is_empty(): _flying(dt)
	elif moving:
		_steer(dt)
		_yield(dt)
		if moving and _speed < 0.03 and room and cat_gap(position, rotation.y, "sit") < -0.15: _apart(dt)
	else:
		_turning(dt)
		if _hop.is_empty(): _apart(dt)
	if seat.is_empty() and _hop.is_empty() and room: position.y = move_toward(position.y, room.floor_y(position.x, position.z), dt * 0.3)
	_hopping(dt)
	if is_instance_valid(bub): _place_bubble()
	if sleeping():
		zz += dt
		if zz > 2.6:
			zz = 0
			if fx: fx.word(a.head_pos() + Vector3(0.25, 0.3, 0.2), "z", Color.WHITE, 70, 1.8, 0.35)
		if a.mood != "asleep": a.mood = "asleep"
	a.position.x = sin(Time.get_ticks_msec() * 0.07) * 0.012 if shiver > 0 else 0.0
	shiver = maxf(0, shiver - dt)
	if auto and lock == "" and not moving and _hop.is_empty() and _pivot == "" and not _turn_cb.is_valid():
		think_t -= dt
		if think_t <= 0: think()

## Should a number ever break, the cat sits down where it last made sense.
func _mend() -> void:
	push_warning("Pet: mended a broken place")
	if not is_finite(rotation.y): rotation.y = 0.0
	turn_to = rotation.y
	if not position.is_finite(): position = Vector3(0, 0, 0.6)
	_hop = {}
	seat = {}
	stop()

# ------------------------------------------------------------------ who is in charge
## A scene takes the cat: whatever it was up to is forgotten, and nothing idle can touch it until let_go().
func seize(by: String) -> void:
	lock = by
	auto = false
	part()
	hush()
	snooze = false
	shiver = 0.0
	_cb = Callable()
	if not _hop.is_empty():
		_hop.cb = Callable()
		_hop.erase("then")
	if moving or _pivot != "": stop()
	_turn_cb = Callable()
	a.look_at_point = Vector3.INF
func let_go(think_in := 2.0) -> void:
	lock = ""
	auto = true
	think_t = think_in
	a.look_at_point = Vector3.INF
## Where idle eyes go. A scene points them itself, through a.look_at_point.
func gaze(p: Vector3) -> void: if lock == "": a.look_at_point = p

# ------------------------------------------------------------------ what to do
func worst() -> int:
	var b := -1
	var v := 38.0
	for i in 6:
		if float(c.need[i]) < v:
			v = c.need[i]
			b = i
	return b
func do(anim: String, mood := "", t := 0.0) -> void:
	snooze = false
	if auto and room and seat.is_empty() and _hop.is_empty() and not moving:   # lie down only where there is space to
		var y := fit_yaw(anim, turn_to)
		if is_nan(y): anim = "sit"
		else: turn_to = y
		if absf(angle_difference(rotation.y, turn_to)) > (0.35 if fits(anim, rotation.y) else 0.05) and anim != "sit":
			if a.anim != "sit": a.play("sit", 0.2)          # turn first, then lie down
			_pivot = anim
			a.mood = rest_face() if mood == "" or mood == "open" else mood
			if t > 0: think_t = t
			return
	a.play(anim, 0.3 if anim in ["loaf", "sleep", "roll", "flop"] else 0.22)
	a.mood = rest_face() if mood == "" or mood == "open" else mood
	if t > 0: think_t = t
func _roll_on() -> void: a.anim_done.connect(func() -> void: if a.anim == "flop": a.play("roll", 0.05), CONNECT_ONE_SHOT)
func fall_asleep(pose := "sleep") -> void:
	do(pose, "asleep")
	snooze = pose != "sleep"
	think_t = randf_range(16, 30)
func go_sleep() -> void:
	think_t = randf_range(16, 30)
	if room and seat.is_empty():
		for bed in room.things:
			if Data.items[bed.get_meta("id")].cat != "bed" or taken(bed): continue
			var sp := Room.bed_spot(bed.get_meta("id"))
			climb(bed, 0, seat_pos(bed, sp), func() -> void:
				in_bed = true
				turn_to = bed.rotation.y + (0.5 if sp.pose == "curl" else 0.35)
				rotation.y = turn_to if absf(angle_difference(rotation.y, turn_to)) < 0.4 else rotation.y
				fall_asleep("sleep" if sp.pose == "curl" else "loaf"), false, bed.rotation.y + (0.5 if sp.pose == "curl" else 0.35))
			return
	fall_asleep("sleep" if fits("sleep", turn_to) else "loaf")
func wake() -> void:
	snooze = false
	if not seat.is_empty():
		do("yawn", "sleepy_drowsy", 2.2)
		in_bed = false
		return
	do("stretch", "purr_bliss", 2.4)
func climb_up(n: Node3D, i := -1) -> bool:
	var P := Room.perch(n.get_meta("id")) if n.has_meta("id") else []
	if n.has_meta("inside"): P = [{"pos": n.get_meta("inside"), "r": 0.4}]
	if P.is_empty(): return false
	var free_ := range(P.size()).filter(func(k): return not taken(n, k) and room.seat_clear(n, k))
	if i < 0 and free_.size(): i = free_.pick_random()
	if not i in free_: return false
	climb(n, i, seat_pos(n, P[i]), func() -> void:
		a.play("sit", 0.2)
		a.mood = "purr_bliss" if n.has_meta("inside") else rest_face()
		think_t = randf_range(6, 11), false, 0.0 if n.has_meta("inside") else randf_range(-0.35, 0.35))
	return true
## Trot to the window and watch the weather.
func to_window(secs := 7.0) -> void:
	walk_to(Vector3(Room.WIN.position.x + Room.WIN.size.x / 2 + 0.35, 0, -0.55), func() -> void:
		turn_to = PI + 0.30 * signf(position.x - (Room.WIN.position.x + Room.WIN.size.x / 2)) + 0.45
		do("watch", "focused_hunt" if State.weather() in [2, 3, 5] else rest_face(), secs))

# two cats together
func friend_near() -> Pet:
	var o := others().filter(func(p): return p.auto and p.mate == null and not p.moving and not p.sleeping() and not p.c.grump)
	return o.pick_random() if o.size() else null
func part() -> void:
	if is_instance_valid(mate) and mate.mate == self:
		mate.mate = null
		mate.game = ""
	mate = null
	game = ""
func together(m: Pet, what: String) -> void:
	mate = m
	game = what
	m.mate = self
	m.game = what
	m.think_t = 14
	think_t = 14
	match what:
		"groom", "nose":
			var side := signf(position.x - m.position.x) if absf(position.x - m.position.x) > 0.1 else 1.0
			var q := m.position + Vector3(side * 1.14, 0, 0.05)
			if gap(Vector2(q.x, q.z)) < body_r():
				side = -side
				q = m.position + Vector3(side * 1.14, 0, 0.05)
			walk_to(q, func() -> void:
				if not is_instance_valid(mate) or position.distance_to(mate.position) > 1.7: return part()
				look_to(mate.position)
				mate.look_to(position)
				if what == "nose":
					do("sit", "neutral")
					mate.do("sit", "neutral")
					talk("chirp")
					a.look_at_point = mate.a.head_pos()
					mate.a.look_at_point = a.head_pos()
				else:
					do("lick", "purr_bliss")
					mate.do("sit", "purr_bliss")
					mate.a.emote("heart")
				think_t = 5.0
				mate.think_t = 5.2)
		"nap":
			var side := 1.0 if position.x > m.position.x else -1.0
			var q := m.position + Vector3(side * 1.02, 0, 0.0)
			m.turn_to = 0.15
			walk_to(q, func() -> void:
				if not is_instance_valid(mate): return part()
				turn_to = 0.1
				mate.turn_to = 0.1
				do("loaf", "asleep")
				snooze = a.anim == "loaf"
				mate.do("loaf", "asleep")
				mate.snooze = mate.a.anim == "loaf"
				think_t = randf_range(12, 18)
				mate.think_t = think_t + 1.0)
		"chase": _chase(3)
func look_to(p: Vector3) -> void: turn_to = atan2(p.x - position.x, p.z - position.z)
func _chase(n: int) -> void:
	if not is_instance_valid(mate) or not is_inside_tree(): return part()
	var m := mate
	if n <= 0:
		do("happy", "ecstatic", 2.5)
		m.stop()
		m.look_to(position)
		m.do("crouch", "smug_mischief", 2.0)
		talk("chirp")
		part()
		return
	var q := free_spot()
	a.mood = "ecstatic"
	m.a.mood = "focused_hunt"
	think_t = 9
	m.think_t = 10
	walk_to(q, func(): _chase(n - 1), true)
	get_tree().create_timer(0.45).timeout.connect(func() -> void:
		if is_instance_valid(m) and is_instance_valid(self) and m.mate == self and m.auto: m.walk_to(position.lerp(q, 0.55), Callable(), true))

func think() -> void:
	if lock != "": return
	var st := stage()
	way = State.persona(c)
	a.look_at_point = Vector3.INF
	if mate != null: part()
	if visitor:
		match randi() % 6:
			0, 1: walk_to(free_spot() if room else position + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.3, 0.3)))
			2: do("bat", "focused_hunt", 3)
			3: do("groom", "purr_bliss", 3)
			4:
				do("happy", "ecstatic", 2)
				talk("chirp")
			_: do("sit", "neutral", 4)
		if not moving: think_t = randf_range(3, 6)
		return
	if c.grump:
		turn_to = PI * 0.8
		do("grump", "grumpy_glare", 5)
		if randi() % 4 == 0:
			talk("angry")
			say("ic_angry")
		return
	if lights_off or (State.asleep_hours(int(c.kind)) and float(c.need[2]) < 97):
		if not sleeping(): go_sleep()
		else: think_t = 9
		return
	if sleeping(): return wake()
	if not seat.is_empty():                        # up on a perch or fresh out of sleep
		if randi() % 3 == 0 and not in_bed and seat.node.get_meta("id", "") != "" and Data.items[seat.node.get_meta("id")].cat != "bed": do(["groom", "watch", "yawn"].pick_random(), "", randf_range(3, 6))
		else: walk_to(free_spot())
		return
	var P: Array = c.pers
	var main: String = way.get("main", "")
	var mix: Dictionary = way.get("mix", {})
	var night := State.daylight() < 0.3
	var W := {"still": 24.0, "look": 9.0, "window": 6 + float(P[3]) * 0.28 + (26.0 * mix.get("goth_grunge", 0.0) if night else 0.0) + (12.0 if State.weather() in [2, 3, 5] else 0.0),
		"groom": 26.0 if float(c.need[5]) < 40 else 7 + float(P[2]) * 0.10, "loaf": 7 + float(P[2]) * 0.28 + (8 if st == 2 else 0) + 14.0 * mix.get("skater", 0.0), "knead": 3 + float(P[0]) * 0.15,
		"bat": 4 + float(P[1]) * 0.18 + [8, 12, 0][st], "stroll": 20 + float(P[1]) * 0.12, "stretch": 7.0, "yawn": 5.0, "sleep": 56.0 if float(c.need[2]) < 30 else 2 + float(P[2]) * 0.08 + float(c.tired) * 0.4,
		"pounce": 2 + float(P[1]) * 0.10 + (8 if st == 1 else 0), "flop": 3 + float(P[1]) * 0.07 + (5 if State.bond_level(c) >= 5 else 0), "perch": 9 + float(P[3]) * 0.08, "rug": 6.0, "friend": 17.0 if others().size() else 0.0,
		"groove": (26.0 if Sfx.song != "" or c.wear.get("head", "").begins_with("headphones") else 8.0) * mix.get("y2k", 0.0), "tap": 14.0 * mix.get("cutesy", 0.0), "mirror": 16.0 * maxf(mix.get("cutesy", 0.0), mix.get("y2k", 0.0) * 0.7), "knock": 18.0 * mix.get("skater", 0.0) + float(P[4]) * 0.05, "brood": 14.0 * mix.get("goth_grunge", 0.0)}
	var s := 0.0
	for q in W: s += W[q]
	var r := randf() * s
	var k := ""
	for q in W:
		k = q
		r -= W[q]
		if r < 0: break
	think_t = randf_range(4, 8)
	if randi() % 2: turn_to = randf_range(-0.7, 0.7)
	match k:
		"still":
			do(["sit", "sit", "watch"].pick_random() if main != "skater" else "loaf", "", randf_range(5, 10))
			if float(P[0]) > 62 and randi() % 3 == 0: a.slow_blink()
		"look": do("watch", "", randf_range(4, 7))
		"window": to_window(randf_range(6, 11))
		"groom": do("groom", "purr_bliss")
		"loaf": do("loaf", "sleepy_drowsy" if randi() % 2 else "", randf_range(7, 14))
		"knead": do("knead", "purr_bliss")
		"bat": do("bat", "focused_hunt", 3)
		"stroll": walk_to(free_spot(), func(): do("sit"), randi() % 6 == 0 and main != "goth_grunge")
		"stretch":
			do("stretch", "purr_bliss", 3)
			a.anim_done.connect(func(): if auto and not moving and _hop.is_empty(): do("yawn", "sleepy_drowsy", 2.4), CONNECT_ONE_SHOT)
		"yawn": do("yawn", "sleepy_drowsy", 2.6)
		"sleep":
			if st < 2 and randi() % 2: fall_asleep("sleep")
			else: go_sleep()
		"pounce": do("pounce", "focused_hunt", 2)
		"flop":
			do("flop", "purr_bliss", 4.5)
			if a.anim == "flop": _roll_on()
		"perch":
			var seats: Array = room.things.filter(func(o): return Room.perch(o.get_meta("id")).size() > 0) + room.get_meta("extra", []).filter(func(o): return is_instance_valid(o) and o.has_meta("inside"))
			if seats.is_empty() or not climb_up(seats.pick_random()): do("sit")
		"rug":
			var rug := room.find("rug")
			if rug and roomy(rug.position): walk_to(rug.position + Vector3(randf_range(-0.3, 0.3), 0, randf_range(0, 0.3)), func(): do(["loaf", "flop", "knead"].pick_random(), "purr_bliss", 8))
			else: do("sit")
		"friend":
			var m := friend_near()
			if m: together(m, ["groom", "nap", "chase", "nose"][randi() % 4 if float(P[1]) > 45 else [0, 1, 3].pick_random()])
			else: do("sit")
		"groove": do("headbob", "cool_sassy", randf_range(5, 9))
		"tap": do("tippytap", "ecstatic", 2.6)
		"mirror":
			var g: Node3D = null
			for o in room.things: if String(o.get_meta("id")).begins_with("mirror") or o.get_meta("id") == "dresser_pink": g = o
			if g: walk_to(Vector3(g.position.x + 0.2, 0, g.position.z + 0.9), func() -> void:
				turn_to = PI * 0.85
				do("twirl", "starry_awe", 2.6))
			else: do("twirl", "ecstatic", 2.4)
		"knock": _knock()
		"brood":
			if night: to_window(12)
			else: do("loaf", "cool_sassy", 9)
	if moving or not _hop.is_empty(): return
	var n := worst()
	if n >= 0 and randi() % 3 == 0:
		if not (star() and randi() % 3 == 0 and speak(["riba", "voda", "san", "igra", "da", "voda"][n])): say(State.NEED_ICON[n])
		talk("ask")
		if n == 0 and a.anim in ["sit", "watch"]: a.mood = "teary_pout"
	elif randi() % (6 if st == 0 else 10) == 0:
		if star() and randi() % 2: speak(["svemir", "nebo"].pick_random() if State.daylight() < 0.3 else ["mačka", "dobro", "igra", "riba", "nebo", "svemir", "dom", "mir"].pick_random())
		talk(["hi", "chirp"].pick_random())
## A smug little push at something small. It wobbles and stands up again.
func _knock() -> void:
	var small := room.things.filter(func(o): return Data.items[o.get_meta("id")].cat in ["trinket", "plant"] and o.position.y < 0.9 and Data.bounds(o.get_meta("id")).size.y < 0.9)
	if small.is_empty(): return do("slap", "smug_mischief", 2.4)
	var o: Node3D = small.pick_random()
	walk_to(o.position + Vector3(signf(position.x - o.position.x) * 0.9, 0, 0.5), func() -> void:
		look_to(o.position)
		_pivot_then(func() -> void:
			do("slap", "smug_mischief", 3.0)
			if position.distance_to(o.position * Vector3(1, 0, 1)) > 1.6: return
			var z := signf(o.position.x - position.x)
			var t := o.create_tween()
			t.tween_interval(0.38)
			t.tween_callback(func(): Sfx.play("wood", 1.3, -8))
			t.tween_property(o, "rotation:x", 0.30, 0.12)
			for v in [-0.18, 0.12, -0.06, 0.0]: t.tween_property(o, "rotation:x", v, 0.13).set_trans(Tween.TRANS_SINE)))
