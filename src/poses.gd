class_name Poses
## The original pose recipes, now worked out live. Cat space: x ahead, y left, z up.
class Pose:
	var sp := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var paw := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]     # front left, front right, back left, back right
	var pp := [0.0, 0.0, 0.0, 0.0]
	var head := Vector3.ZERO
	var hr := Vector3.ZERO           # yaw, pitch, roll
	var tail := []
	var ears := Vector2.ZERO
	var fat := 1.0
	var side := Vector3(0, 1, 0)
	var fw := Vector3(1, 0, 0)
	var pyaw := 0.0
	var twist := 0.0                 # turn about the spine: PI is belly up
	var tip := Vector2.ZERO          # small roll of hips and chest while walking
	func copy() -> Pose:
		var o := Pose.new()
		o.sp = sp.duplicate(); o.paw = paw.duplicate(); o.pp = pp.duplicate(); o.head = head; o.hr = hr; o.tail = tail.duplicate()
		o.ears = ears; o.fat = fat; o.side = side; o.fw = fw; o.pyaw = pyaw; o.twist = twist; o.tip = tip
		return o
static func mix(a: Pose, b: Pose, t: float) -> Pose:
	var o := Pose.new()
	for i in 4:
		o.sp[i] = a.sp[i].lerp(b.sp[i], t)
		o.paw[i] = a.paw[i].lerp(b.paw[i], t)
		o.pp[i] = lerpf(a.pp[i], b.pp[i], t)
	o.head = a.head.lerp(b.head, t)
	o.hr = a.hr.lerp(b.hr, t)
	for i in 7: o.tail.append(a.tail[i].lerp(b.tail[i], t))
	o.ears = a.ears.lerp(b.ears, t)
	o.fat = lerpf(a.fat, b.fat, t)
	o.side = a.side.lerp(b.side, t).normalized() if a.side.dot(b.side) > -0.9 else (a.side if t < 0.5 else b.side)
	o.fw = a.fw.lerp(b.fw, t).normalized() if a.fw.dot(b.fw) > -0.9 else (a.fw if t < 0.5 else b.fw)
	o.pyaw = lerpf(a.pyaw, b.pyaw, t)
	o.twist = lerpf(a.twist, b.twist, t)
	o.tip = a.tip.lerp(b.tip, t)
	return o

## Nothing sinks: spine, tail and paws keep their own thickness above the floor.
static func ground(S: Dictionary, p: Pose) -> void:
	var rf: float = float(S.r) * (1.13 if S.get("fluff", false) else 1.02)
	var up: float = p.sp[1].z - p.sp[0].z
	for i in 4:
		var need: float = rf * (1.0 + 0.62 * maxf(0.0, p.fat - 1.0)) * [1.02, 1.0, 1.0, 1.24 if S.get("fluff", false) else 1.05][i]
		if p.sp[i].z < need:
			if i == 3: p.head.z += need - p.sp[i].z
			p.sp[i].z = need
		p.paw[i].z = maxf(p.paw[i].z, 0.05 + 0.040 * absf(sin(p.pp[i])))
	if up > 0.0: p.sp[1].z = maxf(p.sp[1].z, p.sp[0].z + up * 0.25)      # a lifted hip never passes the joint above it, or the pelvis turns over (fluffy kittens, sitting)
	for i in 7: p.tail[i].z = maxf(p.tail[i].z, float(S.tr) * (1.0 if i else 0.9) + 0.005)
static func S1(t: float) -> float: return sin(TAU * t)
static func C1(t: float) -> float: return cos(TAU * t)
static func sm(t: float) -> float:
	t = clampf(t, 0, 1)
	return t * t * (3 - 2 * t)
static func tw(t: float, c: float, w: float) -> float: return exp(-pow((t - c) / w, 2))
static func V(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)

static func tail_c(S: Dictionary, base: Vector3, th: float, curl: Variant, sway := 0.0) -> Array:
	var p := base
	var out := [p]
	var seg: float = S.tail / 6.0
	for i in 6:
		th += curl[i] if curl is Array else curl
		p += seg * V(cos(th), 0, sin(th))
		var w := (i + 1) / 6.0
		out.append(p + V(0, sway * w * w * S.tail, 0))
	return out

static func stand(S: Dictionary, hz := 0.0, cz := 0.0, ext := 0.0, arch := 0.0, headup := 0.0, hy := 0.0, pitch := 0.0, tth := 2.2, tc := -0.22, sway := 0.0, ears := Vector2.ZERO, roll := 0.0) -> Pose:
	var p := Pose.new()
	var L: float = S.L; var l: float = S.leg; var r: float = S.r; var h: float = S.head
	var z := l + r * 0.42
	var hip := V(-L / 2 - ext / 2, 0, z + hz)
	var ch := V(L / 2 + ext / 2, 0, z + cz + 0.02)
	p.sp = [hip, hip * 0.67 + ch * 0.33 + V(0, 0, arch), hip * 0.33 + ch * 0.67 + V(0, 0, arch), ch]
	var w := r * 0.56
	p.paw = [V(L / 2, w, 0.05), V(L / 2 + 0.03, -w, 0.05), V(-L / 2 - 0.02, w * 1.1, 0.05), V(-L / 2 + 0.02, -w * 1.1, 0.05)]
	p.head = ch + V(r * 0.55 + h * 0.35, 0, r * 0.55 + h * 0.62 + S.neck * 0.6 + headup)
	p.hr = V(hy, pitch, roll)
	p.tail = tail_c(S, hip + V(-r * 0.75, 0, r * 0.35), tth, tc, sway)
	p.ears = ears
	return p

static func sit(S: Dictionary, br := 0.0, hy := -0.10, pitch := 0.0, roll := 0.0, sway := 0.0, ears := Vector2.ZERO, lean := 0.0, tup := 0.0) -> Pose:
	var p := Pose.new()
	var r: float = S.r; var h: float = S.head
	var bl: float = S.L * 0.80
	var hip := V(-0.12, 0, r * 0.82)
	var ch := V(0.12 + lean, 0, r * 0.72 + bl * 0.62 + br * 0.012)
	p.sp = [hip, V(-0.13, 0, r * 0.8 + bl * 0.24), V(-0.02 + lean * 0.5, 0, r * 0.76 + bl * 0.46 + br * 0.008), ch]
	var w := r * 0.50
	p.tail = [hip + V(-r * 0.45, 0, -r * 0.45)]
	var from := 1.16 if S.tr > S.tail * 0.25 else 0.97     # a short bushy tail starts straight back, or its root folds inside out
	for i in range(1, 7):
		var a := PI * from - i / 6.0 * (2.15 + sway * 0.35)
		var R: float = r * 1.25 + S.tail * 0.10
		p.tail.append(V(hip.x + cos(a) * R, -sin(a) * R * 1.18, S.tr * 1.05 + maxf(0, i - 3) * (0.035 + 0.05 * tup + 0.035 * sway)))
	p.paw = [V(0.36 + lean * 0.3, w * 0.72, 0.05), V(0.38 + lean * 0.3, -w * 0.72, 0.05), V(0.13, r * 1.02, 0.05), V(0.13, -r * 1.02, 0.05)]
	p.head = ch + V(0.10 + h * 0.12, 0, h * 0.70 + S.neck * 0.35 + br * 0.006)
	p.hr = V(hy, pitch, roll)
	p.ears = ears
	p.fat = 1.12 + br * 0.014
	p.pyaw = 0.18
	return p

static func loaf(S: Dictionary, br := 0.0, hy := 0.0, sway := 0.0, ears := Vector2.ZERO, pitch := 0.0, roll := 0.0, low := 0.0) -> Pose:
	var p := Pose.new()
	var L: float = S.L; var r: float = S.r; var h: float = S.head
	var w := r * 0.5
	var hip := V(-L * 0.36, 0, r * 0.98)
	var ch := V(L * 0.34, 0, r + br * 0.012)
	p.sp = [hip, V(-L * 0.12, 0, r * 1.12 + br * 0.016), V(L * 0.12, 0, r * 1.12 + br * 0.016), ch]
	p.paw = [V(L * 0.42, w * 0.7, 0.06), V(L * 0.42, -w * 0.7, 0.06), V(-L * 0.12, r * 0.95, 0.05), V(-L * 0.12, -r * 0.95, 0.05)]
	p.head = ch + V(r * 0.55 + h * 0.22, 0, h * 0.62 + r * 0.25 - low + br * 0.008)
	p.hr = V(hy, pitch, roll)
	p.ears = ears
	p.fat = 1.18 + br * 0.012
	p.tail = [hip + V(-r * 0.7, 0, -r * 0.5)]
	var R := r * 1.35
	for i in range(1, 7):
		var a := PI * 0.95 - i / 6.0 * 1.75
		p.tail.append(V(hip.x + 0.08 + cos(a) * R * 1.15, -sin(a) * R, S.tr * 1.05 + maxf(0, i - 4) * (0.03 + 0.05 * sway)))
	return p

static func curl(S: Dictionary, br := 0.0, ears := Vector2.ZERO) -> Pose:
	var p := Pose.new()
	var r: float = S.r; var h: float = S.head; var tr: float = S.tr
	var R: float = S.L * 0.46 + 0.03
	var z := r * 0.92 + br * 0.012
	for i in 4:
		var a: float = [2.75, 1.95, 1.05, 0.25][i]
		p.sp[i] = V(cos(a) * R * 1.25, sin(a) * R, z)
	p.paw = [V(0.30, -0.24, 0.07), V(0.12, -0.34, 0.07), V(-0.30, -0.26, 0.07), V(-0.16, -0.36, 0.07)]
	p.head = V(R * 1.02, -0.20 - h * 0.18, h * (1.12 if S.get("fluff", false) else 1.0) + br * 0.006)
	p.hr = V(-1.25, -0.18, 0.30)
	p.ears = ears
	p.fat = 1.16 + br * 0.016
	p.side = V(0, 0, 1).cross(p.sp[1] - p.sp[0]).normalized()
	p.fw = V(0, -1, 0)
	p.tail = [V(-R * 1.25, 0, tr * 1.2), V(-R * 1.35, -0.22, tr * 1.2), V(-R, -0.42, tr * 1.2), V(-R * 0.55, -0.54, tr * 1.2), V(-R * 0.10, -0.58, tr * 1.2), V(R * 0.25, -0.60, tr * 1.2), V(R * 0.5, -0.60, tr * 1.2)]
	return p

static func gait(S: Dictionary, p: Pose, t: float, starts: Array, durs: Array, ah: float, af: float, lh: float, lf: float, off := [0.0, 0.0, 0.0, 0.0]) -> void:
	var slot := [2, 3, 0, 1]
	for i in 4:
		var u := fposmod(t - starts[i], 1.0)
		var hind := i < 2
		var x0: float = (-S.L / 2 if hind else S.L / 2) + off[i]
		var y: float = S.r * 0.5 * (1 if i % 2 == 0 else -1)
		var A := ah if hind else af
		var x: float; var z := 0.0; var pi_ := 0.0
		if u < durs[i]: x = A - 2 * A * u / durs[i]
		else:
			var q: float = (u - durs[i]) / (1 - durs[i])
			x = -A * cos(PI * sm(q))
			z = pow(sin(PI * q), 0.9) * (lh if hind else lf)
			pi_ = -1.1 * sin(PI * minf(1, q * 1.25)) if q < 0.8 else 0.0
		p.paw[slot[i]] = V(x0 + x, y, 0.05 + z)
		p.pp[slot[i]] = pi_

static func run_stride(S: Dictionary) -> float: return (S.leg * 1.9 + S.L * 0.9) * 1.45
static func walk_stride(S: Dictionary) -> float: return S.leg * 1.7 + 0.12

static func run(S: Dictionary, t: float) -> Pose:
	var L: float = S.L; var l: float = S.leg; var r: float = S.r; var h: float = S.head
	var ext := C1(t - 0.34)
	var D := run_stride(S)
	var p := stand(S, 0.05 * S1(t + 0.10) + 0.05 * C1(2 * (t - 0.34)), 0.05 * S1(t - 0.40) + 0.05 * C1(2 * (t - 0.34)), 0.16 * L * ext, 0.13 * L * maxf(0, -ext) - 0.03 * ext, 0, 0, 0.10 * S1(t - 0.1) - 0.02, PI - 0.45, 0.0, 0.0, Vector2(0.55 + 0.25 * S1(t - 0.2), 0.55 + 0.25 * S1(t - 0.27)))
	var c := []
	for i in 6: c.append(0.30 * S1(t - 0.20 - i * 0.09))
	p.tail = tail_c(S, p.sp[0] + V(-r * 0.75, 0, r * 0.3), PI - 0.35 + 0.45 * S1(t - 0.10), c)
	for i in 4: p.sp[i] += V(0, S.r * 0.06 * C1(t - 0.10 - i / 3.0 * 0.45), -0.02)
	p.tip = Vector2(0.06 * C1(t - 0.10), 0.05 * C1(t - 0.55))
	p.head = p.sp[3] + V(r * 0.75 + h * 0.42, 0, h * 0.40 + r * 0.45 - 0.03 * ext)
	gait(S, p, t, [0.98, 0.05, 0.44, 0.53], [0.24, 0.24, 0.22, 0.22], D * 0.12, D * 0.11, l * 0.55, l * 0.6, [0.10 * L - 0.06 * L * ext, 0.10 * L - 0.06 * L * ext, 0.03, 0.06])
	return p

static func walk(S: Dictionary, t: float) -> Pose:
	var D := walk_stride(S)
	var l: float = S.leg
	var bob: float = 0.012 * S.get("bob", 1.0)
	var sw: float = S.get("strut", 1.0)
	var p := stand(S, bob * C1(2 * t), bob * C1(2 * t + 0.5), 0, 0, 0, 0, 0.0, PI * 0.60)
	p.head.z = lerpf(p.head.z, stand(S).head.z, 0.6)                             # the head rides level while the body works
	for i in 4: p.sp[i].y = S.r * 0.085 * sw * C1(t - 0.31 - i / 3.0 * 0.34)     # hips lean over the standing leg, the chest answers: a soft S
	p.tip = Vector2(0.065 * C1(t - 0.31), 0.050 * C1(t - 0.65)) * sw
	var c := []
	for i in 6: c.append(-0.04 + 0.13 * sw * S1(t - i * 0.10) + (0.12 if i > 3 else 0.0))
	p.tail = tail_c(S, p.sp[0] + V(-S.r * 0.7, 0, S.r * 0.35), PI * 0.66, c, 0.16 * sw * S1(t))
	gait(S, p, t, [0.0, 0.5, 0.25, 0.75], [0.62, 0.62, 0.62, 0.62], D * 0.31, D * 0.31, l * 0.24, l * 0.28)
	return p

## Jump arc: 0 crouch, 1 launch, 2 rise, 3 apex, 4 fall, 5 reach. Anything between blends.
static func air(S: Dictionary, k: float) -> Pose:
	var i := clampi(int(k), 0, 4)
	return mix(_air(S, i), _air(S, i + 1), clampf(k - i, 0, 1))
static func _air(S: Dictionary, k: int) -> Pose:
	var L: float = S.L; var l: float = S.leg; var r: float = S.r; var h: float = S.head
	var ti: float = [0.0, 0.30, 0.24, 0.02, -0.22, -0.30][k]
	var z: float = [-0.12, 0.02, 0.04, 0.04, 0.03, 0.0][k]
	var c := stand(S, 0, 0, [-0.08, 0.10, 0.14, 0.02, 0.05, 0.10][k] * L, [0.05, -0.02, -0.02, 0.06, 0.02, -0.02][k])
	var mid := l + r * 0.42
	for i in 4:
		var q: Vector3 = c.sp[i]
		c.sp[i] = V(q.x * cos(ti) - (q.z - mid) * sin(ti), q.y, q.x * sin(ti) + (q.z - mid) * cos(ti) + mid + z)
	c.head = c.sp[3] + V(r * 0.6 + h * 0.40, 0, h * 0.50 + r * 0.45)
	c.hr = V(0, ti * 0.55, 0)
	var H: Vector3 = c.sp[0]; var F: Vector3 = c.sp[3]
	var y := r * 0.5
	var fx: Array = [[0.02, -0.75], [0.24, -0.50], [0.32, -0.30], [0.22, -0.42], [0.26, -0.72], [0.18, -0.95]][k]
	var hx: Array = [[0.10, -0.8], [-0.30, -1.02], [-0.34, -0.75], [0.02, -0.55], [-0.08, -0.5], [-0.10, -0.45]][k]
	c.paw = [F + V(fx[0] + 0.04, y, fx[1] * l - 0.05), F + V(fx[0] - 0.04, -y, fx[1] * l), H + V(hx[0] - 0.03, y, hx[1] * l), H + V(hx[0] + 0.05, -y, hx[1] * l - 0.03)]
	for i in 4: c.paw[i].z = maxf(c.paw[i].z, 0.05)
	var a: float = [0, -0.4, -0.9, -0.5, -0.2, 0.2][k]; var b: float = [0, -0.3, -0.2, -0.5, 0.1, 0.25][k]
	c.pp = [b, b, a, a]
	c.tail = tail_c(S, H + V(-r * 0.7, 0, r * 0.3), PI + [-0.7, 0.35, 0.25, -0.35, -0.8, -0.9][k], [0.1, -0.2, -0.12, 0.10, 0.16, 0.14][k])
	var e: float = [0.1, 0.6, 0.6, 0.1, -0.1, 0.2][k]
	c.ears = Vector2(e, e)
	return c

static func tumble(S: Dictionary, a: float) -> Pose:
	var r: float = S.r; var h: float = S.head
	var c := V(0, 0, r + h * 0.55)
	var R: float = S.L * 0.30 + 0.02
	var f := func(ang: float, k := 1.0) -> Vector3: return c + V(cos(a + ang) * R * k, 0, sin(a + ang) * R * k)
	var p := stand(S)
	p.sp = [f.call(2.6), f.call(1.75), f.call(0.95), f.call(0.15)]
	p.head = f.call(-0.75, 1.35)
	p.hr = V(0, a - 1.1, 0)
	var y := r * 0.6
	p.paw = [f.call(-1.5, 1.0) + V(0, y, 0), f.call(-1.6, 1.1) + V(0, -y, 0), f.call(-2.6, 1.25) + V(0, y, 0), f.call(-2.5, 1.35) + V(0, -y, 0)]
	p.tail = []
	for i in 7: p.tail.append(f.call(2.8 + i * 0.17, 1.25 + i * 0.16))
	p.ears = Vector2(0.5, 0.5)
	p.fw = V(cos(a - 1.2), 0, sin(a - 1.2))
	return p

const PERIOD := {"sit": 1.6, "happy": 0.96, "groom": 0.8, "stretch": 1.5, "loaf": 1.7, "sleep": 2.4, "knead": 0.9, "pounce": 0.8, "eat": 0.66, "bat": 0.72, "grump": 1.4, "scared": 0.4, "desk": 0.9, "walk": 0.76, "run": 0.45, "stand": 1.8, "tumble": 0.45, "crouch": 0.7, "roll": 3.0, "wave": 0.8, "ride": 1.2, "yawn": 1.9, "watch": 4.0, "headbob": 0.62, "twirl": 1.05, "tippytap": 0.42, "chew": 0.5, "lick": 0.85, "bath": 2.0, "slap": 0.42, "shake": 0.16, "flop": 1.1, "swim": 1.0, "sitpretty": 1.5, "highfive": 1.4, "rollover": 1.5, "playdead": 2.3}
## Where the front paws rest when the cat sits in a tub: how far ahead of it, and how high.
static var rim := Vector2(0.42, 0.52)
## High-five: where the raised paw goes, in cat space. The trick scene moves it to your finger.
static var five := Vector3.INF
const ONCE := ["stretch", "pounce", "yawn", "twirl", "slap", "flop", "rollover", "playdead"]

static func at(n: String, S: Dictionary, t: float) -> Pose:
	var L: float = S.L; var l: float = S.leg; var r: float = S.r; var h: float = S.head
	match n:
		"sit": return sit(S, S1(t), 0, 0, 0, 0.35 * S1(t - 0.15))              # still but for the breath; ears flick now and then from cat.gd
		"happy": return sit(S, S1(t), -0.1, 0.16 + 0.05 * C1(t), 0.22 * S1(t), S1(t), Vector2(0.25, 0.25), 0.03 * S1(t), 1)
		"groom":
			var p := sit(S, 0, -0.45, -0.34 + 0.10 * S1(t), -0.12, 0.3 * S1(t))
			p.paw[1] = p.head + V(h * 0.78, -h * 0.52, -h * (0.62 - 0.20 * S1(t)))
			p.pp[1] = 1.0
			return p
		"stretch":
			var b := stand(S, 0.06, r * 0.72 - l, 0.10, 0, -0.02, 0, 0.10, PI * 0.55, 0.08, 0, Vector2(0.4, 0.4))
			for i in 2: b.paw[i] += V(l * 0.95, 0, 0)
			return mix(stand(S), b, sm(t * 2.6) if t < 0.65 else sm((1 - t) * 2.9))
		"loaf": return loaf(S, S1(t), 0, 0.35 * S1(t))
		"sleep": return curl(S, S1(t))
		"knead":
			var p := loaf(S, S1(2 * t), 0, S1(t), Vector2.ZERO, -0.10, 0.06 * S1(t))
			var f := V(L * 0.40 + h * 0.35, 0, 0)
			p.paw[0] = f + V(0.02, r * 0.45, 0.06 + 0.13 * maxf(0, S1(t)))
			p.paw[1] = f + V(0.02, -r * 0.45, 0.06 + 0.13 * maxf(0, -S1(t)))
			for i in 4: p.sp[i].z += l * 0.16
			p.sp[3] += V(0, 0, 0.05)
			p.head.z += l * 0.16
			p.head += V(0, 0, 0.07 + 0.02 * S1(2 * t))
			return p
		"crouch": return stand(S, 0.035 + 0.02 * S1(t * 2), -l * 0.50, -0.06, 0, -0.04, 0, 0, PI * 0.56, 0.08, 0.25 * S1(t * 2), Vector2(-0.1, -0.1))
		"pounce":
			if t < 0.25: return mix(sit(S), at("crouch", S, t * 2), sm(t * 4))
			if t < 0.8: return air(S, lerpf(0.5, 5.0, (t - 0.25) / 0.55))
			return mix(stand(S, -0.05, -0.08), sit(S), sm((t - 0.8) * 5))
		"eat":
			var p := stand(S, -0.01, -l * 0.50, 0, 0, -h * 0.62 - 0.02 * S1(2 * t), 0, -0.42 + 0.10 * S1(2 * t), PI * 0.60, -0.05 + 0.10 * S1(t), 0.2 * S1(t))
			p.head += V(0.05, 0, 0)
			return p
		"bat", "wave":
			var p := sit(S, 0, -0.12 * S1(t), 0.16, 0, S1(t), Vector2(-0.1, -0.1), 0.05 * S1(t))
			var k := maxf(0, S1(t)) if n == "bat" else 0.75 + 0.25 * S1(t)
			p.paw[1] = p.sp[3] + (V(0.20 + 0.22 * k, -r * 0.6, -0.08 + 0.34 * k) if n == "bat" else V(0.24, -r * (2.05 + 0.40 * S1(t)), 0.30 + 0.04 * C1(t)))
			p.pp[1] = 0.6 * k
			return p
		"grump": return sit(S, S1(t), 0.10 * S1(t), 0, 0, 1.2 * S1(t), Vector2(0.75, 0.75 + 0.2 * tw(t, 0.5, 0.1)))
		"scared":
			var p := loaf(S, 0, 0, 0.2 * S1(t), Vector2(1, 1), -0.05, 0, h * 0.34)
			p.fat = 1.05
			p.head += V(0, 0.010 * S1(2 * t), 0)
			return p
		"desk":
			var p := sit(S, S1(t), -0.1, -0.12 + 0.03 * S1(2 * t), 0, 0.5 * S1(t), Vector2.ZERO, 0.05)
			p.paw[0] = p.sp[3] + V(0.30, r * 0.45, -0.06 + 0.05 * S1(2 * t))
			p.paw[1] = p.sp[3] + V(0.30, -r * 0.45, -0.06 - 0.05 * S1(2 * t))
			return p
		"roll":       # belly up, paws in the air
			var p := loaf(S, S1(t), 0, S1(t))
			for i in 4: p.sp[i].z = r * 1.05
			p.twist = PI
			p.paw = [V(L * 0.30, -r * 0.5, r * 2.1 + 0.05 * S1(t)), V(L * 0.34, r * 0.5, r * 2.0 - 0.05 * S1(t)), V(-L * 0.25, -r * 0.7, r * 2.0 + 0.04 * S1(t + 0.3)), V(-L * 0.22, r * 0.7, r * 2.05)]
			p.pp = [1.2, 1.2, 1.2, 1.2]
			p.head = p.sp[3] + V(r * 0.7 + h * 0.42, 0.02, 0)
			p.head.z = h * (1.18 if S.get("fluff", false) else 1.15) + (float(S.ear) - 0.27) * 1.4                          # cheek on the floor, ears out to the side and clear of it
			p.hr = V(0.18 * S1(t), 0.10, 1.66 + 0.05 * S1(t + 0.2))
			for i in range(1, 7): p.tail[i].z = S.tr * 1.15 + 0.03 * maxf(0, S1(t - i * 0.08)) * i / 6.0
			return p
		"flop": return mix(loaf(S), at("roll", S, 0.0), sm(t))
		"yawn":
			var k := sm(t * 3.2) if t < 0.62 else sm((1.0 - t) * 2.7)
			var p := sit(S, k * 2.0, 0, 0.34 * k, 0.05 * k, 0.4 * k, Vector2(0.7, 0.7) * k, -0.02 * k)
			return p
		"watch": return sit(S, S1(t), 0.10 * sm(0.5 + 0.9 * S1(t)) - 0.05, 0.14, 0.03 * S1(t), 0.35 * S1(t * 2), Vector2(0.45 * tw(t, 0.35, 0.02), 0.45 * tw(t, 0.80, 0.02)))
		"headbob":
			var p := sit(S, S1(t), 0.10 * S1(t * 0.5), 0.10 * C1(t) - 0.02, 0.10 * S1(t * 0.5), 0.8 * S1(t * 0.5))
			p.head.z -= 0.022 * (0.5 + 0.5 * C1(t))
			p.paw[1].z += 0.05 * maxf(0.0, C1(t))
			p.pp[1] = 0.45 * maxf(0.0, C1(t))
			return p
		"twirl":                 # the skeleton turns once, see Cat3D
			var k := sin(PI * clampf(t, 0, 1))
			var p := stand(S, 0.02 * k, 0.07 * k, 0, 0, 0.02 * k, 0, 0.12 * k, 2.0, -0.10 - 0.05 * k, 0.5 * k, Vector2(0.3, 0.3) * k)
			for i in 4: p.paw[i].z += 0.07 * maxf(0.0, sin(TAU * (t * 2.0 + [0.0, 0.5, 0.5, 0.0][i]))) * k
			return p
		"tippytap":
			var p := stand(S, 0.010 * C1(2 * t), 0.018 * C1(2 * t), 0, 0, 0.01, 0.05 * S1(t), 0.10, 1.95, -0.10, 0.45 * S1(t), Vector2(0.15, 0.15))
			for i in 4:
				var k := maxf(0.0, S1(t + [0.0, 0.5, 0.55, 0.05][i]))
				p.paw[i].z += (0.085 if i < 2 else 0.05) * k
				p.pp[i] = -0.35 * k
			return p
		"chew":                  # crouched at the bowl: rump down, chest low, nose just over the food, jaw working
			var p := sit(S)
			var was: Vector3 = p.sp[0]
			var hip := V(-L * 0.36, 0, r * 0.88)
			var ch := V(L * 0.46, 0, l * 0.54 + r * 0.42 + 0.01)
			p.sp = [hip, hip.lerp(ch, 0.33) + V(0, 0, r * 0.22), hip.lerp(ch, 0.67) + V(0, 0, r * 0.18), ch]
			p.paw = [V(L * 0.46, r * 0.62, 0.05), V(L * 0.49, -r * 0.62, 0.05), V(hip.x + 0.24, r * 1.02, 0.05), V(hip.x + 0.24, -r * 1.02, 0.05)]
			for i in 7: p.tail[i] += V(hip.x - was.x, 0, 0)
			p.head = ch + V(r * 0.55 + h * 0.35 + L * 0.04 + 0.04, 0, r * 0.55 + h * 0.12 + S.neck * 0.6 + 0.014 * S1(t))
			p.hr = V(0.03 * S1(t), -0.36 + 0.05 * S1(t), 0)
			p.ears = Vector2(0.10, 0.10) * (0.5 - 0.5 * C1(t))
			p.fat = 1.08
			return p
		"lick":
			var p := sit(S, S1(t), 0.10 * S1(t), 0.16, 0.10 * S1(t), 0.5 * S1(t), Vector2(0.15, 0.15))
			return p
		"bath":
			var p := sit(S, S1(t), 0.05 * S1(t), 0.05, 0.04 * S1(t), 0.0, Vector2(0.15, 0.15) + Vector2(0.4, 0) * tw(t, 0.5, 0.04))
			p.paw[0] = V(rim.x, r * 0.52, rim.y + 0.05)
			p.paw[1] = V(rim.x, -r * 0.52, rim.y + 0.05)
			for i in 2:            # the tail stays tucked inside the tub
				p.paw[2 + i] = V(0.16, r * (0.75 if i == 0 else -0.75), 0.05)
			for i in range(1, 7):
				var a := PI * 0.97 - i / 6.0 * 1.9
				p.tail[i] = V(p.sp[0].x + cos(a) * r * 1.15, -sin(a) * r * 1.10, S.tr * 1.05)
			return p
		"slap":                  # wind up, whip across, back to sitting
			var a := sit(S, 0, 0.15, 0.02, 0, 0.6, Vector2(0.5, 0.5), -0.04)
			a.paw[1] = a.sp[3] + V(0.10, -r * 1.35, 0.24)
			a.pp[1] = 0.9
			var b := sit(S, 0, -0.18, -0.08, -0.06, -0.4, Vector2(0.7, 0.7), 0.10)
			b.paw[1] = b.sp[3] + V(0.46, r * 0.25, -0.02)
			b.pp[1] = 0.1
			if t < 0.34: return mix(sit(S), a, sm(t / 0.34))
			if t < 0.56: return mix(a, b, sm((t - 0.34) / 0.22))
			return mix(b, sit(S), sm((t - 0.56) / 0.44))
		"shake":                 # a wet-dog shiver from nose to tail
			var p := stand(S, -0.02, -0.03, 0, 0, -0.03, 0, -0.10, 2.2, -0.1, 0.35 * S1(t - 0.3), Vector2(0.6 + 0.4 * S1(t), 0.6 - 0.4 * S1(t)))
			p.hr = V(0.10 * S1(t), -0.10, 0.42 * S1(t))
			p.side = V(0, cos(0.34 * S1(t - 0.15)), sin(0.34 * S1(t - 0.15)))
			for i in 4: p.paw[i].y *= 1.18
			return p
		"ride":
			var p := sit(S, S1(t), 0, 0, 0.08 * S1(t), 0.8 * S1(t), Vector2(0.4, 0.4), 0.04)
			return p
		"sitpretty":             # up on its haunches, front paws tucked under the chin
			var p := sit(S, S1(t), 0.05 * S1(t * 0.5), 0.16, 0.06 * S1(t), 0.7 * S1(t), Vector2(0.15, 0.15), -0.05, 0.5)
			var up := V(-0.02, 0.018 * S1(t), S.L * 0.13)
			p.sp[1] += up * 0.2
			p.sp[2] += up * 0.6
			p.sp[3] += up
			p.head += up
			for i in 2:
				var sg := 1.0 if i == 0 else -1.0
				p.paw[i] = p.sp[3] + V(r * 0.80 + l * 0.12, sg * r * 0.42, -r * 0.42 + 0.020 * S1(t * 2 + (0.0 if i == 0 else 0.35)))
				p.pp[i] = -0.75
			return p
		"highfive":              # one paw up, to wherever your finger is
			var p := sit(S, S1(t), -0.10, 0.14, 0.10 + 0.03 * S1(t), 0.8 * S1(t), Vector2(0.1, 0.1), -0.01)
			var sh: Vector3 = p.sp[3] + V(0.02, -r * 0.50, -r * 0.25)
			var to: Vector3 = five if five.is_finite() else sh + V(r * 1.35, -r * 1.70, r * 0.95 + 0.015 * S1(t))
			var d := to - sh
			d.x = maxf(d.x, r * 1.1)
			d.y = minf(d.y, -r * 1.35)      # beside the big head, never behind it
			p.paw[1] = sh + d.limit_length(r * 2.7)
			p.pp[1] = 1.30
			return p
		"rollover":              # once all the way round, nose to tail
			var k := sm((t - 0.06) / 0.86)
			var a := TAU * k
			var up := sin(PI * k)
			var c := r * 1.06 + 0.045 * minf(1.0, up * 3.0)      # a little higher while it turns, so no thigh goes through the floor
			var p := loaf(S, 0, 0, 0, Vector2(0.35, 0.35) + Vector2(0.6, 0.6) * up, 0, 0, h * 0.16)
			var turn := func(x: float, y: float, z: float) -> Vector3: return V(x, y * cos(a) - z * sin(a), c + y * sin(a) + z * cos(a))
			for i in 4: p.sp[i].z = lerpf(p.sp[i].z, c, minf(1.0, up * 3.0))
			var out := lerpf(c - 0.06, r * 0.95 + l * 0.42, sm(up * 1.3))
			var tuck := minf(1.0, up * 4.0)
			for i in 4:
				var sg := 1.0 if i % 2 == 0 else -1.0
				p.paw[i] = p.paw[i].lerp(turn.call(L * (0.36 if i < 2 else -0.24) + 0.03 * sg, sg * r * 0.55, -out), tuck)
				p.pp[i] = 1.1 * up
			var hz: float = p.head.z - c
			var hx: float = p.head.x
			p.head = turn.call(hx, 0.0, hz)
			p.head.z = maxf(p.head.z, h * 1.13 + float(S.ear) * 0.75 * maxf(0.0, -cos(a)))
			p.twist = a if k < 0.5 else a - TAU
			p.hr = V(0, 0.04, p.twist)
			return p
		"playdead":              # a paw to the heart, a wobble, and down it goes with four stiff legs
			var hurt := sit(S, 0, 0.25, 0.42, -0.16, 0, Vector2(0.5, 0.5), -0.05)
			hurt.paw[1] = hurt.sp[3] + V(r * 0.95, r * 0.10, -r * 0.10)
			hurt.pp[1] = 0.8
			if t < 0.16: return mix(sit(S), hurt, sm(t / 0.12))
			if t < 0.34:
				hurt.hr.z += 0.22 * sin((t - 0.16) / 0.18 * TAU * 1.5)
				hurt.head.y += 0.05 * sin((t - 0.16) / 0.18 * TAU * 1.5)
				return hurt
			var down := at("roll", S, 0.0)
			var stiff := sm((t - 0.46) / 0.10)
			for i in 4: down.paw[i] = down.paw[i].lerp(V((L * 0.34 if i < 2 else -L * 0.26), r * (0.52 if i % 2 else -0.52), r * 1.35 + l * 1.02), stiff)
			for i in 4: down.pp[i] = 1.45
			down.hr.x = 0.10
			if t > 0.52 and t < 0.66: for i in 4: down.paw[i].x += 0.03 * sin((t - 0.52) / 0.14 * TAU * 2.0 + i)      # one last twitch
			return mix(mix(hurt, loaf(S), sm((t - 0.34) / 0.07)), down, sm((t - 0.38) / 0.12))
		"walk": return walk(S, t)
		"run": return run(S, t)
		"tumble": return tumble(S, -TAU * t)
	return stand(S, 0.006 * S1(t), 0.008 * S1(t + 0.2), 0, 0, 0, 0.06 * S1(t), 0, 2.0, -0.14 + 0.05 * S1(t), 0.25 * S1(t))
