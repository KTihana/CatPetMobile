extends RefCounted
## A cat after something that moves: runs, skids, slaps, leaps. Used on the living-room floor, outside any care scene.
var p: Pet
var by := ""
var cool := 0.0                   # until the next slap or leap
var hush := 0.0                   # until it may change its mind about where to run
var goal := Vector3.INF
var leap_t := -1.0
var up := 0.5
var skid := 0.0
var skid_v := Vector3.ZERO
var side := 0.0                   # which side of the toy is its own, so that you see the toy and two cats don't crowd
var shy := 0.0                    # how long it has been standing between you and the toy
var _puff := 0.0
func _init(pet: Pet, why: String) -> void:
	p = pet
	by = why
static func fit(q: Pet) -> bool: return is_instance_valid(q) and q.auto and q.lock == "" and not q.sleeping() and not q.c.grump and not q.lights_off and q._hop.is_empty()
func take() -> void:
	p.seize(by)
	p.a.mood = "focused_hunt"
	p.a.emote("!")
func mine() -> bool: return is_instance_valid(p) and p.lock == by
func drop(face := "", think := 2.0) -> void:
	if not is_instance_valid(p): return
	if leap_t >= 0.0:
		p.a.hop = 0.0
		p.a.play("sit", 0.15)
	leap_t = -1.0
	skid = 0.0
	if p.lock != by: return
	p.let_go(think)
	if face != "": p.a.mood = face
	elif p.a.mood == "focused_hunt": p.a.mood = p.rest_face()
func dist(q: Vector3) -> float: return Vector2(q.x - p.position.x, q.z - p.position.z).length()
func at_ease() -> bool: return leap_t < 0.0 and skid <= 0.0 and p._hop.is_empty()
func chase(q: Vector3, d := 0.62, run := true) -> void:
	if not at_ease() or hush > 0.0: return
	var v := (p.position - q) * Vector3(1, 0, 1)
	if v.length() < 0.05: v = Vector3(0.3, 0, -0.3)
	v = v.normalized()
	if side != 0.0: v = (Vector3(side, 0, -0.45) + v * (0.35 if v.z <= 0.0 else 0.0)).normalized()
	var to := q * Vector3(1, 0, 1) + v * d
	if p.moving and goal.distance_to(to) < 0.30: return
	hush = 0.22
	goal = to
	p.walk_to(to, func() -> void:
		p.look_to(q)
		if p.a.anim == "sit" and p.fits("crouch", p.rotation.y): p.a.play("crouch"), run)
	p.a.mood = "focused_hunt"
## Too fast to stop: the last stretch goes by on its haunches.
func slide() -> void:
	if not at_ease() or not p.moving or p._speed < 1.1: return
	skid = 0.42
	skid_v = Vector3(sin(p.rotation.y), 0, cos(p.rotation.y)) * minf(p._speed, 2.2)
	p.stop()
	p.a.play("crouch", 0.10)
	Sfx.play("whoosh", 1.5, -14)
func swat() -> void:
	if p.moving: p.stop()
	p.a.play("slap", 0.08, 1.5)
	p.a.phase = 0.0
	p.a.finished = false
	cool = 0.60
	Sfx.play("swipe", 1.3, -8)
	Sfx.buzz(25)
func leap(high := 0.55) -> void:
	if not at_ease() or cool > 0.0: return
	p.stop()
	leap_t = 0.0
	up = high
	p.a.mood = "ecstatic"
	Sfx.play("jump", 1.1, -4)
	Sfx.buzz(30)
	if randi() % 2: p.talk("chirp")
func tick(dt: float, fx: Sparks) -> void:
	cool = maxf(0.0, cool - dt)
	hush = maxf(0.0, hush - dt)
	if leap_t >= 0.0:
		leap_t += dt / 0.62
		var k := clampf(leap_t, 0.0, 1.0)
		p.a.jump_pose(k * 5.0)
		p.a.hop = sin(k * PI) * up
		if leap_t >= 1.0:
			leap_t = -1.0
			p.a.hop = 0.0
			p.a.play("sit", 0.15)
			p.a.squash = 0.86
			p.a.mood = "focused_hunt"
			Sfx.play("land", 1.2, -10)
			cool = 0.7
	if skid > 0.0:
		skid -= dt
		skid_v *= exp(-dt * 4.5)
		var n := p.position + skid_v * dt
		if p.gap(Vector2(n.x, n.z)) > p.body_r() * 0.85 and n.z < Pet.FRONT and p.cat_gap(n, p.rotation.y, "crouch") >= 0.0: p.position = n
		else: skid = 0.0
		_puff -= dt
		if _puff <= 0.0 and skid_v.length() > 0.5:
			_puff = 0.07
			fx.burst(p.position + Vector3(randf_range(-0.12, 0.12), 0.06, 0.1), ["ball:cream"], 1, 0.5, -0.6, 0.09, 0.45)
