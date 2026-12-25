class_name Rig
## Turns a pose recipe into bones. Every joint is worked out as "how far it moved from standing", so any model built
## on the same skeleton (cats, clothes) follows. Cat space: x ahead, y left, z up.
const LIMB := [["Shoulder_L", "UpperArm_L", "Forearm_L", "FrontPaw_L"], ["Shoulder_R", "UpperArm_R", "Forearm_R", "FrontPaw_R"], ["Thigh_L", "Shin_L", "Hock_L", "BackPaw_L"], ["Thigh_R", "Shin_R", "Hock_R", "BackPaw_R"]]
const SPINE := ["Pelvis", "Spine_01", "Spine_02", "Chest"]
static func g(v: Vector3) -> Vector3: return Vector3(v.y, v.z, v.x)
static func gb(b: Basis) -> Basis:       # the same turn, said in game space
	var A := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	return A * b * A.transposed()
static func rot(yaw: float, pitch: float, roll: float) -> Basis: return Basis(Vector3(0, 0, 1), yaw) * Basis(Vector3(0, 1, 0), -pitch) * Basis(Vector3(1, 0, 0), roll)
static func bend(a: Vector3, b: Vector3, l1: float, l2: float, d: Vector3) -> Vector3:      # knee or elbow, bent towards d
	var ab := b - a
	var L := ab.length()
	var L2 := minf(L, (l1 + l2) * 0.999)
	var x := (l1 * l1 - l2 * l2 + L2 * L2) / (2 * L2 + 1e-9)
	var t := ab / (L + 1e-9)
	d = (d - t * d.dot(t)).normalized()
	return a + t * x + d * sqrt(maxf(l1 * l1 - x * x, 0))
## The shortest turn that takes one direction to another.
static func arc(a: Vector3, b: Vector3) -> Basis:
	a = a.normalized()
	b = b.normalized()
	if a.dot(b) < -0.9995: return Basis(a.cross(Vector3(0, 0, 1) if absf(a.z) < 0.9 else Vector3(0, 1, 0)).normalized(), PI)
	return Basis(Quaternion(a, b)) if a.dot(b) < 0.99999 else Basis()
## Where every joint is: spine frames, and the points of each leg.
static func joints(S: Dictionary, p: Poses.Pose) -> Dictionary:
	var F := []
	var s: Vector3 = p.side           # the cat's own left, carried along the spine
	for i in 4:
		var T: Vector3 = (p.sp[mini(i + 1, 3)] - p.sp[maxi(i - 1, 0)]).normalized()
		s = (s - T * s.dot(T)).normalized()
		F.append(Basis(T, p.twist + lerpf(p.tip.x, p.tip.y, i / 3.0)) * Basis(T, s, T.cross(s)))
	var l: float = S.leg
	var r: float = S.r
	var legs := []
	for i in 4:
		var sg := 1.0 if i % 2 == 0 else -1.0
		var hind := i > 1
		var B: Basis = F[0] if hind else F[3]
		var o: Vector3 = (p.sp[0] if hind else p.sp[3]) + B.y * sg * r * 0.60 * (1.05 if hind else 0.82) - B.z * r * 0.30
		var paw: Vector3 = p.paw[i]
		var ank := paw + Vector3(0, 0, 0.05) - p.fw * (0.06 if hind else 0.03)
		var kn := bend(o, ank, l * 0.62, l * 0.66, p.fw + B.y * sg * 0.25) if hind else bend(o, ank, l * 0.60, l * 0.60, -p.fw + Vector3(0, 0, -0.2))
		kn.z = maxf(kn.z, float(S.lr) * (1.62 if hind else 1.42) * (1.14 if S.get("fluff", false) else 1.0))          # knees and elbows rest on the floor, not in it
		legs.append([o, kn, ank, paw])
	return {"F": F, "legs": legs}
## Moves of each bone since standing: name -> Transform3D in game space. Every turn is handed down the chain
## by the shortest arc, so nothing ever twists shut.
static func moves(S: Dictionary, p: Poses.Pose, rest_pose: Poses.Pose, R: Dictionary) -> Dictionary:
	var J := joints(S, p)
	var D := {}
	for i in 4: D[SPINE[i]] = [J.F[i] * (R.F[i] as Basis).transposed(), p.sp[i], rest_pose.sp[i]]
	var hb := rot(p.hr.x, p.hr.y, p.hr.z) * rot(rest_pose.hr.x, rest_pose.hr.y, rest_pose.hr.z).transposed()
	D.Head = [hb, p.head, rest_pose.head]
	var nb := Vector3(0.02, 0, 0.04)
	D.Neck = [Basis(Quaternion(D.Chest[0]).slerp(Quaternion(hb), 0.5)), p.sp[3] + D.Chest[0] * nb, rest_pose.sp[3] + nb]
	for i in 4:
		var sg := 1.0 if i % 2 == 0 else -1.0
		var q: Array = J.legs[i]
		var z: Array = R.legs[i]
		var n: Array = LIMB[i]
		var base: Basis = D.Pelvis[0] if i > 1 else D.Chest[0]
		var A := arc(base * (z[1] - z[0]), q[1] - q[0]) * base
		var B := arc(A * (z[2] - z[1]), q[2] - q[1]) * A
		var P := rot(atan2(p.fw.y, p.fw.x) + p.pyaw * sg, p.pp[i], 0)
		if i > 1:
			D[n[0]] = [Basis(Quaternion(base).slerp(Quaternion(A), 0.85)), q[0], z[0]]
			D[n[1]] = [B, q[1], z[1]]
			D[n[2]] = [Basis(Quaternion(B).slerp(Quaternion(P), 0.55)), q[2], z[2]]
		else:
			D[n[0]] = [Basis(Quaternion(base).slerp(Quaternion(A), 0.45)), q[0], z[0]]
			D[n[1]] = [A, q[0], z[0]]
			D[n[2]] = [B, q[1], z[1]]
		D[n[3]] = [P, q[3], z[3]]
	var t: Basis = D.Pelvis[0]
	for i in 6:
		t = arc(t * (rest_pose.tail[i + 1] - rest_pose.tail[i]), p.tail[i + 1] - p.tail[i]) * t
		D["Tail_%02d" % (i + 1)] = [t, p.tail[i], rest_pose.tail[i]]
	var h: float = S.head
	for s in 2:
		var sg := 1.0 if s == 0 else -1.0
		var ea: float = p.ears[s]
		var e := Vector3(-0.02 * h, sg * 0.47 * h, 0.60 * h)
		D["Ear_L" if s == 0 else "Ear_R"] = [hb * rot(0, ea * 0.75, 0) * rot(sg * ea * 0.3, 0, ea * sg * -0.30), p.head + hb * e, rest_pose.head + e]
	var o := {}
	for k in D:
		var B := gb(D[k][0])
		o[k] = Transform3D(B, g(D[k][1]) - B * g(D[k][2]))
	return o
