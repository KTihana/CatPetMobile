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
	func copy() -> Pose:
		var o := Pose.new()
		o.sp = sp.duplicate(); o.paw = paw.duplicate(); o.pp = pp.duplicate(); o.head = head; o.hr = hr; o.tail = tail.duplicate()
		o.ears = ears; o.fat = fat; o.side = side; o.fw = fw; o.pyaw = pyaw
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
	return o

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
	for i in range(1, 7):
		var a := PI * 0.97 - i / 6.0 * (2.15 + sway * 0.35)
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
	p.head = V(R * 1.02, -0.20 - h * 0.18, h * 0.74 + br * 0.006)
	p.hr = V(-1.25, -0.18, 0.30)
	p.ears = ears
	p.fat = 1.16 + br * 0.016
	p.side = V(0, -1, 0)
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
	for i in 4: p.sp[i] += V(0, 0, -0.02)
	p.head = p.sp[3] + V(r * 0.75 + h * 0.42, 0, h * 0.40 + r * 0.45 - 0.03 * ext)
	gait(S, p, t, [0.98, 0.05, 0.44, 0.53], [0.24, 0.24, 0.22, 0.22], D * 0.12, D * 0.11, l * 0.55, l * 0.6, [0.10 * L - 0.06 * L * ext, 0.10 * L - 0.06 * L * ext, 0.03, 0.06])
	return p

static func walk(S: Dictionary, t: float) -> Pose:
	var D := walk_stride(S)
	var l: float = S.leg
	var p := stand(S, 0.012 * C1(2 * t), 0.012 * C1(2 * t + 0.5), 0, 0, 0, 0, 0.03 * S1(2 * t), PI * 0.60, 0.0, 0.0, Vector2(0.05 * S1(2 * t), 0.05 * S1(2 * t + 0.2)))
	var c := []
	for i in 6: c.append(-0.04 + 0.13 * S1(t - i * 0.10) + (0.12 if i > 3 else 0.0))
	p.tail = tail_c(S, p.sp[0] + V(-S.r * 0.7, 0, S.r * 0.35), PI * 0.66, c, 0.16 * S1(t))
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

const PERIOD := {"sit": 1.6, "happy": 0.96, "groom": 0.8, "stretch": 1.5, "loaf": 1.7, "sleep": 2.4, "knead": 0.9, "pounce": 0.8, "eat": 0.66, "bat": 0.72, "grump": 1.4, "scared": 0.4, "desk": 0.9, "walk": 0.76, "run": 0.45, "stand": 1.8, "tumble": 0.45, "crouch": 0.7, "roll": 3.0, "wave": 0.9, "ride": 1.2}
const ONCE := ["stretch", "pounce"]

static func at(n: String, S: Dictionary, t: float) -> Pose:
	var L: float = S.L; var l: float = S.leg; var r: float = S.r; var h: float = S.head
	match n:
		"sit": return sit(S, S1(t), 0.05 * S1(t), 0, 0.025 * S1(t), 0.5 * S1(t - 0.15), Vector2(0, 0.55 * tw(t, 0.62, 0.06)))
		"happy": return sit(S, S1(t), -0.1, 0.16 + 0.05 * C1(t), 0.22 * S1(t), S1(t), Vector2(0.25, 0.25), 0.03 * S1(t), 1)
		"groom":
			var p := sit(S, 0, -0.45, -0.34 + 0.10 * S1(t), -0.12, 0.3 * S1(t))
			p.paw[1] = p.head + V(h * 0.78, -h * 0.52, -h * (0.62 - 0.20 * S1(t)))
			p.pp[1] = 1.0
			return p
		"stretch":
			var b := stand(S, 0.06, -l * 0.78, 0.10, 0, -0.02, 0, 0.10, PI * 0.55, 0.08, 0, Vector2(0.4, 0.4))
			for i in 2: b.paw[i] += V(l * 0.95, 0, 0)
			return mix(stand(S), b, sm(t * 2.6) if t < 0.65 else sm((1 - t) * 2.9))
		"loaf": return loaf(S, S1(t), 0.04 * S1(t), S1(t), Vector2(0.5 * tw(t, 0.4, 0.08), 0))
		"sleep": return curl(S, S1(t), Vector2(0.4 * tw(t, 0.7, 0.06), 0))
		"knead":
			var p := loaf(S, S1(2 * t), 0, S1(t), Vector2.ZERO, -0.10, 0.06 * S1(t))
			var f := V(L * 0.40 + h * 0.35, 0, 0)
			p.paw[0] = f + V(0.02, r * 0.45, 0.06 + 0.13 * maxf(0, S1(t)))
			p.paw[1] = f + V(0.02, -r * 0.45, 0.06 + 0.13 * maxf(0, -S1(t)))
			p.sp[3] += V(0, 0, 0.05)
			p.head += V(0, 0, 0.07 + 0.02 * S1(2 * t))
			return p
		"crouch": return stand(S, 0.035 + 0.02 * S1(t * 2), -l * 0.56, -0.06, 0, -0.04, 0, 0, PI * 0.56, 0.08, 0.25 * S1(t * 2), Vector2(-0.1, -0.1))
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
			p.paw[1] = p.sp[3] + V(0.20 + 0.22 * k, -r * (0.6 if n == "bat" else 1.0 + 0.25 * S1(t)), -0.08 + 0.34 * k)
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
			p.paw = [V(L * 0.30, r * 0.5, r * 2.1 + 0.05 * S1(t)), V(L * 0.34, -r * 0.5, r * 2.0 - 0.05 * S1(t)), V(-L * 0.25, r * 0.7, r * 2.0 + 0.04 * S1(t + 0.3)), V(-L * 0.22, -r * 0.7, r * 2.05)]
			p.pp = [1.2, 1.2, 1.2, 1.2]
			p.head = p.sp[3] + V(r * 0.7 + h * 0.3, 0, h * 0.55 - r * 0.3)
			p.hr = V(0.35 * S1(t), 0.2, 2.5)
			return p
		"ride":
			var p := sit(S, S1(t), 0, 0, 0.08 * S1(t), 0.8 * S1(t), Vector2(0.4, 0.4), 0.04)
			return p
		"walk": return walk(S, t)
		"run": return run(S, t)
		"tumble": return tumble(S, -TAU * t)
	return stand(S, 0.006 * S1(t), 0.008 * S1(t + 0.2), 0, 0, 0, 0.06 * S1(t), 0, 2.0, -0.14 + 0.05 * S1(t), 0.25 * S1(t))
