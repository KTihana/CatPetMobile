shader_type spatial;
render_mode unshaded, cull_disabled;
// Coat, outfit, eyes and mouth are all worked out here, so they stay sharp at any size.
// CUSTOM0: part, then (along, cos, sin) for tubes or the unit-sphere position for the head.
global uniform vec3 scene_tint;
uniform vec3 zl[18]; uniform vec3 zb[18]; uniform vec3 zd[18];     // light, base, dark. 16 = stripe, 17 = star
uniform bool has_stripe = false; uniform bool has_star = false; uniform bool plain_face = false;
uniform bool outfit = false; uniform bool sleeves = false;
uniform vec3 oa[3]; uniform vec3 ob[3]; uniform vec3 oc[3];
uniform vec3 iris[3]; uniform vec3 nose[3];
uniform float lid = 0.0;          // 0 open, 1 shut
uniform float happy = 0.0;        // eyes become arcs
uniform float slant = 0.0;        // +1 cross, -1 sad
uniform float pupil = 1.0; uniform vec2 look = vec2(0.0);
uniform float mouth_open = 0.0; uniform float mouth_curve = 1.0; uniform float blush = 0.0; uniform float eye_scale = 1.0;
uniform float glow = 0.0; uniform float flash = 0.0; uniform float dirt = 0.0;
varying vec4 q;
void vertex() { q = CUSTOM0; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float dots(vec2 p) {        // small gold constellations
	vec2 c = floor(p), f = fract(p) - 0.5; float h = hash(c);
	if (h > 0.34) return 0.0;
	vec2 o = vec2(hash(c + 3.1), hash(c + 7.7)) * 0.5 - 0.25; f = abs(f - o);
	return step(f.x + f.y + 5.0 * f.x * f.y, 0.17 + 0.09 * hash(c + 1.3));
}
float band(float d, float e) { float w = fwidth(d) * 0.75 + 0.0015; return smoothstep(e - w, e + w, d); }
float ell(vec2 p, vec2 r) { return (length(p / r) - 1.0) * min(r.x, r.y); }
void fragment() {
	int part = int(q.x + 0.5); int z = 0; bool st = false, sr = false; int cloth = 0;
	float A = atan(abs(q.w), q.z); bool left = q.w > 0.0; float u = q.y;
	vec3 h = q.yzw;
	if (part == 0) {
		if (A > 2.05 - 0.45 * max(0.0, u - 0.6) * 2.5) z = 3;
		else if (left && u > 0.50 + 0.03 * sin(A * 5.0) && u < 0.86 && A < 1.75) z = 5;
		else if (u < 0.33 && A < 1.5 + 0.3 * sin(u * 20.0)) z = 6;
		else if (!left && u > 0.55 && u < 0.80 - 0.04 * cos(A * 4.0) && A < 1.5) z = 5;
		if (z != 3) { st = A < 1.75 - 0.35 * sin(u * 31.0) && sin(u * 31.0 + A * 0.8) > 0.45; sr = dots(vec2(u * 13.0, q.w * 3.0 + q.z * 3.0)) > 0.5; }
		if (outfit && u > 0.20) cloth = (int(u * 11.0) % 2 == 0) ? 1 : 2;
	} else if (part >= 1 && part <= 4) {
		bool hind = part > 2;
		if (u > 0.72 + 0.02 * sin(A * 6.0)) z = 4; else if (part == 1 && u < 0.5) z = 5; else if (hind && u < 0.45) z = 6;
		if (u <= 0.72) { st = sin(u * 26.0) > 0.5; sr = dots(vec2(u * 7.0 + float(part) * 4.3, A * 2.4)) > 0.5; }
		if (outfit && sleeves && !hind && u < 0.62) cloth = 3;
	} else if (part == 5) { z = 4; }
	else if (part == 6) {
		if (u > 0.70 + 0.05 * sin(A * 3.0)) z = 7; else if (u > 0.38 + 0.06 * sin(A * 3.0 + 1.0)) z = 14; else z = 6;
		st = sin(u * 30.0) > 0.35 && z != 7; sr = dots(vec2(u * 10.0, A * 2.2)) > 0.5;
	} else if (part == 7) {
		float cx = h.x, cy = h.y, cz = h.z;
		bool mz = pow(cy / 0.50, 2.0) + pow((cz + 0.42) / 0.34, 2.0) < 1.0 && cx > 0.2;
		bool blaze = cx > 0.3 && cz > -0.25 && abs(cy) < 0.13 - 0.10 * cz && cz < 0.62;
		if (mz) z = 2; else if (cy > 0.10 && cz > -0.22 + 0.05 * sin(cy * 9.0) && cx > -0.3) z = 5; else if (cy < -0.22 && cz > 0.08 + 0.05 * sin(cy * 8.0)) z = 6;
		if (!plain_face && !mz && cx > 0.35 && cz > 0.36 && cz < 0.80 && pow(cy / 0.24, 2.0) + pow((cz - 0.57) / 0.21, 2.0) < 1.0 && pow((cy - 0.13) / 0.21, 2.0) + pow((cz - 0.64) / 0.19, 2.0) > 1.0) z = 11;
		if (!mz && z != 11) {
			float t = clamp((cz - 0.40) * 2.6, 0.0, 1.0) * clamp((1.05 - cz) * 6.0, 0.3, 1.0);
			if (cz > 0.42 && cx > 0.05 && (abs(cy) < 0.065 * t || abs(abs(cy) - 0.265) < 0.065 * t)) st = true;
			else if (abs(cy) > 0.72 && cz > -0.42 && cz < 0.25 && sin(cz * 17.0) > 0.35) st = true;
			else if (cx < -0.1 && sin(cz * 13.0) > 0.5) st = true;
			sr = dots(vec2(cy * 4.5 + step(cx, 0.0) * 9.0, cz * 4.5)) > 0.5;
		}
		if (z == 0 && blaze) z = 1;
	} else if (part == 8) { z = u > 0.62 ? 15 : 8; }
	else if (part == 9) { z = 9; }
	int zi = z; if (st && has_stripe) zi = 16; if (sr && has_star) zi = 17;
	vec3 L = zl[zi], B = zb[zi], D = zd[zi];
	if (cloth == 1) { L = oa[0]; B = oa[1]; D = oa[2]; } else if (cloth == 2) { L = ob[0]; B = ob[1]; D = ob[2]; } else if (cloth == 3) { L = oc[0]; B = oc[1]; D = oc[2]; }
	vec3 n = normalize(NORMAL);
	float d = dot(n, normalize(vec3(-0.42, 0.78, 0.46)));
	float w = fwidth(d) * 0.7 + 0.002;
	vec3 c = mix(D, B, smoothstep(-0.45 - w, -0.45 + w, d)); c = mix(c, L, smoothstep(0.10 - w, 0.10 + w, d));
	if (dirt > 0.0 && part < 7 && hash(floor(vec2(u * 16.0, A * 5.0))) < dirt * 0.35) c = mix(c, vec3(0.16, 0.08, 0.05), 0.5);
	if (part == 7 && h.x > 0.05) {
		vec3 ink = vec3(0.180, 0.102, 0.235);
		for (int s = -1; s < 2; s += 2) {
			float sd = float(s); vec2 p = vec2((h.y - sd * 0.475) * sd, h.z + 0.045);  // p.x grows outwards
			if (blush > 0.0) c = mix(c, vec3(1.0, 0.36, 0.42), blush * 0.55 * (1.0 - band(ell(p - vec2(0.10, -0.33), vec2(0.12, 0.065)), 0.0)));
			vec2 R = vec2(0.205, 0.262) * eye_scale; float e = ell(p, R);
			if (happy > 0.5 || lid > 0.85) {
				float k = happy > 0.5 ? 1.0 : -1.0; float yy = p.y - k * (0.10 - 3.6 * p.x * p.x) + k * 0.04;
				c = mix(c, ink, (1.0 - band(abs(yy) - 0.030 * (1.0 - 1.8 * abs(p.x)), 0.0)) * step(abs(p.x), R.x * 0.95));
			} else {
				float top = R.y * (1.0 - 2.0 * lid) - p.x * p.x * 1.6 * (1.0 - lid) + 0.02;     // upper lid line
				top = min(top, R.y * 0.62 + p.x * slant * 0.55 + (abs(slant) < 0.01 ? 1.0 : 0.0));
				float inside = max(e, p.y - top);
				vec2 g = p - vec2(look.x * sd, look.y) * 0.05;
				vec3 ic = mix(iris[1], iris[2], band(g.y, 0.045)); ic = mix(iris[0], ic, band(g.y, -0.085));
				ic = mix(ink, ic, band(ell(g, vec2(0.092, 0.150) * pupil), 0.0));
				ic = mix(vec3(1.0), ic, band(ell(p - vec2(-0.060 * sd, 0.105), vec2(0.062, 0.074)), 0.0));
				ic = mix(vec3(1.0), ic, band(ell(p - vec2(0.070 * sd, -0.105), vec2(0.032, 0.036)), 0.0));
				c = mix(ic, c, band(inside, 0.0));
				float rim = abs(inside) - (p.y > top - 0.05 ? 0.030 : 0.013);
				c = mix(ink, c, band(rim, 0.0));
			}
		}
		vec2 m = vec2(h.y, h.z + 0.285);
		float nd = max(ell(m, vec2(0.075, 0.048)), 0.0) ; c = mix(ink, c, band(ell(m, vec2(0.088, 0.060)), 0.0)); c = mix(nose[1], c, band(nd, 0.0)); c = mix(nose[0], c, band(ell(m - vec2(-0.02, 0.016), vec2(0.028, 0.014)), 0.0));
		vec2 mm = vec2(abs(m.x), m.y + 0.115);
		if (mouth_open > 0.02) {
			float o = max(ell(m + vec2(0.0, 0.125 + 0.05 * mouth_open), vec2(0.085, 0.03 + 0.085 * mouth_open)), m.y + 0.105);
			c = mix(ink, c, band(o, 0.016)); c = mix(vec3(0.60, 0.07, 0.16), c, band(o, 0.0)); c = mix(vec3(1.0, 0.40, 0.48), c, band(max(ell(m + vec2(0.0, 0.20 + 0.10 * mouth_open), vec2(0.06, 0.05)), o), 0.0));
		}
		float arc = abs(length((mm - vec2(0.068, 0.030)) * vec2(1.0, mouth_curve)) - 0.066) - 0.011;
		if (mouth_curve > 0.0) { if (mm.y < 0.03) c = mix(ink, c, band(arc, 0.0)); }
		else { float a2 = abs(length(vec2(m.x, m.y + 0.205)) - 0.085) - 0.011; if (m.y > -0.185) c = mix(ink, c, band(a2, 0.0)); }
		if (abs(m.x) < 0.010 && m.y < -0.05 && m.y > -0.10) c = ink;
	}
	c *= mix(scene_tint, vec3(1.0), glow);
	ALBEDO = mix(c, vec3(1.0), flash);
}
