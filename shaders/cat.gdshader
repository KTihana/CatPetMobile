shader_type spatial;
render_mode ambient_light_disabled, cull_back, specular_disabled;
// Coat from a painted texture; eyes, brows, mouth, blush and tears are drawn here, so they stay sharp at any size.
// CUSTOM0 = across the face, up the face, towards the front, how much this is head.
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/cat_body.gdshaderinc"
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 iris[3]; uniform vec3 nose_c : source_color = vec3(0.9, 0.45, 0.5);
uniform float eye_scale = 1.0; uniform float line_boost = 0.0;
uniform float lid = 0.0;            // how far this face lowers its upper lids: 0 wide .. 1
uniform float shut = 0.0;           // the blink: 0 as the face has it .. 1 closed. Everything moves smoothly from one to the other
uniform float smile = 0.0;          // shape of the closed line: 0 asleep, 1 happy
uniform float squeeze = 0.0;        // closed line folding into > <
uniform float low_lid = 0.0;        // cheeks pushing up
uniform float slant = 0.0;          // + cross, - sad
uniform float pupil = 1.0;
uniform int pupil_kind = 0;         // 0 cat, 1 four-point star, 2 stars and sparkles, 3 pinpoint, 4 spiral
uniform vec4 brow = vec4(0.0);      // strength, height, angle, left one raised
uniform float blush = 0.0; uniform float tear = 0.0; uniform vec2 look = vec2(0.0);
uniform int mouth_kind = 0;         // 0 small smile, 1 deadpan ^, 2 frown, 3 awe o, 4 jaw drop, 5 tongue out, 6 sly grin, 7 beam, 8 drool
uniform float mouth_open = 0.0;
uniform float glow = 0.0; uniform float flash = 0.0; uniform float dirt = 0.0; uniform float clock = 0.0;
varying vec3 pool; varying float ao; varying float rimk; varying vec3 base; varying vec3 dark; varying float shine; varying vec4 q;
void vertex() { q = vec4(CUSTOM0.x, CUSTOM0.y, CUSTOM0.z, CUSTOM0.w); ao = COLOR.r; rimk = COLOR.b; hid = under_cloth(UV); VERTEX = dressed(VERTEX, NORMAL, hid, CUSTOM0.w); }
float band(float d, float e) { float w = fwidth(d) * 0.75 + 0.0012; return smoothstep(e - w, e + w, d); }
float bandw(float d, float e, float w) { return smoothstep(e - w, e + w, d); }
float ell(vec2 p, vec2 r) { return (length(p / r) - 1.0) * min(r.x, r.y); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float star4(vec2 p, float r) { p = abs(p); return (pow(p.x, 0.55) + pow(p.y, 0.55)) - pow(r, 0.55); }
float seg(vec2 p, vec2 a, vec2 b, float w) { vec2 d = b - a; float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * t) - w * (0.55 + 0.9 * t * (1.0 - t) * 2.0); }
// the closed line, and the two lids on their way to it (x grows outwards, R = half size of the eye)
float shut_line(float x) { return mix(-0.200 + 2.0 * x * x, 0.085 - 2.7 * x * x, smile) * (1.0 - smoothstep(0.0, 0.4, squeeze)); }
float upper_open(float x, vec2 R) {
	float t = min(R.y * sqrt(max(1.0 - x * x / (R.x * R.x), 0.0)), mix(R.y * 1.30, -R.y * 0.95, lid) - x * x * 1.3 * (1.0 - lid));
	if (slant > 0.001) t = min(t, R.y * (1.05 - 0.75 * slant) + (x - 0.02) * slant * 0.95); else if (slant < -0.001) t = min(t, R.y * (1.02 + 0.30 * slant) + x * slant * 0.75);
	return t;
}
float upper(float x, vec2 R) {               // the middle sinks evenly; the lid stays an arch until only a slit is left, then bends into the closed line
	float o = upper_open(0.0, R), c = shut_line(0.0);
	return mix(o, c, shut) + mix((upper_open(x, R) - o) * (1.0 - 0.45 * shut), shut_line(x) - c, smoothstep(0.70, 1.0, shut));
}
float lower(float x, vec2 R) { return mix(max(-R.y * sqrt(max(1.0 - x * x / (R.x * R.x), 0.0)), -R.y * (1.3 - 1.0 * low_lid) - x * x * 1.1 * low_lid), shut_line(x), shut); }
void fragment() {
	if (hid > 0.20) discard;
	vec3 c = texture(paint, UV).rgb; shine = 0.0;
	if (dirt > 0.0 && q.w < 0.6) { float k = hash(floor(UV * 26.0)); c = mix(c, vec3(0.10, 0.05, 0.03), 0.55 * step(k, dirt * 0.35)); }
	if (q.w > 0.7 && q.z > 0.12) {
		vec2 f = q.xy;
		for (int s = -1; s < 2; s += 2) {
			float sd = float(s); vec2 p = vec2(f.x * sd - 0.475, f.y + 0.10); vec2 R = vec2(0.262, 0.318) * eye_scale;      // p.x grows outwards
			if (blush > 0.0) { vec2 b = p - vec2(0.13, -0.375); float a = 1.0 - band(ell(b, vec2(0.155, 0.075)), 0.0); c = mix(c, vec3(0.93, 0.20, 0.26), a * blush * 0.45); float st = abs(fract((b.x + b.y * 0.5) * 13.0) - 0.5); c = mix(c, vec3(0.70, 0.08, 0.16), a * blush * (1.0 - band(st, 0.09)) * 0.75); }
			{
				float e = ell(p, R), px = max(fwidth(p.x), fwidth(p.y)) * 0.75 + 0.0012;
				float top = upper(p.x, R), bot = lower(p.x, R); float sT = (upper(p.x + 0.004, R) - upper(p.x - 0.004, R)) / 0.008, sB = (lower(p.x + 0.004, R) - lower(p.x - 0.004, R)) / 0.008;
				float up_ = (p.y - top) / sqrt(1.0 + min(sT * sT, 1.0)), dn_ = (bot - p.y) / sqrt(1.0 + min(sB * sB, 1.0));
				float in_ = max(e, max(up_, dn_));
				c *= 1.0 - 0.09 * smoothstep(0.03, -0.05, e) * smoothstep(0.0, 0.03, up_) * max(sin(3.14159 * shut), 0.0);      // the lid itself: fur, a shade darker while it moves
				vec2 g = p - vec2(look.x * sd, look.y) * vec2(0.062, 0.055);
				vec3 ic = mix(iris[1], iris[2], smoothstep(-0.02, 0.10, g.y + 0.02 * sin(g.x * 40.0))); ic = mix(iris[0], ic, band(ell(g - vec2(0.0, -0.17), vec2(0.16, 0.12)), 0.0));
				ic = mix(ic, iris[2] * 0.45, 1.0 - bandw(-in_, 0.022, px)); 
				if (pupil_kind == 0 || pupil_kind == 2) ic = mix(INK, ic, band(ell(g, vec2(0.125, 0.190) * pupil), 0.0));
				if (pupil_kind == 1) ic = mix(INK, ic, band(star4(g / vec2(1.0, 1.15), 0.245), 0.0));
				if (pupil_kind == 3) ic = mix(INK, mix(vec3(0.95), iris[1], 0.18), band(ell(g, vec2(0.036, 0.046)), 0.0));
				if (pupil_kind == 4) { float r = length(g); float a = atan(g.y, g.x) * sd; float sp = abs(fract(r * 9.5 - a / 6.28318 - clock * 0.9) - 0.5); ic = mix(INK, vec3(0.95), band(sp, 0.20)); }
				if (pupil_kind == 2) {                 // a sky full of twinkles
					ic = mix(ic, mix(vec3(0.05, 0.04, 0.20), vec3(0.32, 0.12, 0.45), smoothstep(-0.2, 0.2, g.y)), 1.0 - band(ell(g, vec2(0.20, 0.255)), 0.0));
					vec3 tc[3] = {vec3(1.0, 0.82, 0.30), vec3(0.45, 0.85, 1.0), vec3(1.0, 0.55, 0.80)};
					for (int j = 0; j < 7; j++) { float a = float(j) * 2.399 + 0.4; vec2 o = vec2(cos(a), sin(a) * 1.25) * (0.055 + 0.018 * float(j)); float tw = 0.045 + 0.022 * sin(clock * 4.0 + float(j) * 1.9); float st = star4(p - o, j == 0 ? 0.13 : tw * 1.5); ic = mix(j == 0 ? vec3(1.0, 0.95, 0.75) : tc[j % 3], ic, band(st, 0.0)); }
				}
				if (pupil_kind != 4) {                 // wet highlights, same side on both eyes
					vec2 hp = p - vec2(-0.088 * sd, 0.125); float hi = pupil_kind == 3 ? 0.45 : 1.0;
					ic = mix(vec3(1.0), ic, band(ell(hp, vec2(0.078, 0.092) * hi), 0.0)); ic = mix(vec3(1.0), ic, band(ell(p - vec2(0.095 * sd, -0.130), vec2(0.040, 0.044) * hi), 0.0));
					if (tear > 0.0) ic = mix(vec3(0.85, 0.95, 1.0), ic, band(abs(p.y + 0.21 + 0.012 * sin(p.x * 34.0 + clock * 5.0)) - 0.022, 0.0));
				}
				ic *= 1.0 - 0.45 * max(lid * 0.6, shut) * (1.0 - bandw(-up_, 0.050, px));                                // shade under a lowered lid
				float eye_ = (1.0 - bandw(in_, 0.0, px)) * (1.0 - smoothstep(0.96, 1.0, shut)); c = mix(c, ic, eye_); shine = max(shine, eye_);
				float open_ = 1.0 - smoothstep(0.0, 0.5, squeeze); float mid = (top + bot) * 0.5 + mix(0.06, 0.0, shut), sp_ = mix(0.08, 0.010, shut);
				float lash = mix(mix(0.016, 0.026, shut), mix(0.042 + 0.016 * smoothstep(0.0, 0.25, p.x), 0.040, shut), smoothstep(mid - sp_, mid + sp_, p.y));      // thick above, thin below, one line when closed
				lash *= mix(1.0, sqrt(max(1.0 - 0.72 * p.x * p.x / (R.x * R.x), 0.05)), shut) * open_;
				c = mix(c, INK, (1.0 - bandw(abs(in_) - lash * (1.0 + line_boost), 0.0, px)) * smoothstep(0.0, 0.15, open_));
				float cx = R.x * 0.80, cy = min(upper(cx, R), R.y * 0.62) - 0.01 * (1.0 - shut); float hair = open_ * (1.0 - smile * shut);
				if (hair > 0.02) { float fl = seg(p, vec2(cx, cy), vec2(cx + mix(R.x * 0.44, 0.062, shut), cy + mix(0.085, -0.036, shut)), 0.022 * hair); c = mix(INK, c, band(fl, 0.0));      // one flick of a lash, that turns down as the eye closes
					float h2 = hair * smoothstep(0.55, 1.0, shut); if (h2 > 0.02) { float y0 = upper(0.13, R); c = mix(INK, c, band(seg(p, vec2(0.13, y0), vec2(0.185, y0 - 0.040), 0.017 * h2), 0.0)); } }
				if (squeeze > 0.01) { float w = smoothstep(0.25, 1.0, squeeze), th = 0.036 * smoothstep(0.0, 0.4, squeeze); c = mix(INK, c, band(min(seg(p, vec2(0.17, 0.15 * w), vec2(-0.14, 0.0), th), seg(p, vec2(-0.14, 0.0), vec2(0.17, -0.15 * w), th)), 0.0)); }
			}
			if (brow.x > 0.01) { float up = sd > 0.0 ? brow.w : 0.0; vec2 a = vec2(-0.15, 0.40 + brow.y + brow.z * 0.12 + up * 0.10), b = vec2(0.16, 0.43 + brow.y - brow.z * 0.12 + up * 0.14); vec2 pp = p + vec2(0.0, 0.9 * (p.x - 0.0) * (p.x - 0.0)); c = mix(c, INK, (1.0 - band(seg(pp, a, b, 0.036), 0.0)) * brow.x); }
			if (tear > 0.0) { vec2 t = p - vec2(0.17, -0.40 - 0.05 * fract(clock * 0.45)); float d = length(vec2(t.x, t.y + 0.0)) - 0.062; float tip = max(abs(t.x) - 0.052 * (1.0 - t.y / 0.14), max(-t.y, t.y - 0.14)); d = min(d, tip); float a = clamp(tear, 0.0, 1.0); c = mix(c, INK, (1.0 - band(d, 0.016)) * a); c = mix(c, vec3(0.42, 0.78, 1.0), (1.0 - band(d, 0.0)) * a); c = mix(c, vec3(1.0), (1.0 - band(ell(t - vec2(-0.02, 0.012), vec2(0.016, 0.026)), 0.0)) * a); }
		}
		vec2 m = vec2(f.x, f.y + 0.335);                 // nose: a small rounded triangle
		vec2 np = vec2(abs(m.x), m.y); float nd = max(dot(np - vec2(0.0, -0.050), normalize(vec2(0.78, -0.62))), np.y - 0.034) - 0.010; c = mix(INK, c, band(nd, 0.013)); c = mix(nose_c, c, band(nd, 0.0)); c = mix(vec3(1.0, 0.85, 0.86), c, band(ell(m - vec2(-0.022, 0.018), vec2(0.022, 0.010)), 0.0));
		vec2 mm = vec2(abs(m.x), m.y + 0.105); vec3 red = vec3(0.36, 0.02, 0.06), tongue = vec3(0.95, 0.26, 0.32); float line = 9.0, hole = 9.0;
		line = seg(m, vec2(0.0, -0.055), vec2(0.0, -0.105), 0.013);
		float arc = abs(length(mm - vec2(0.070, 0.0)) - 0.070) - 0.0145; arc = max(arc, mm.y);
		if (mouth_kind == 0 || mouth_kind == 8) line = min(line, arc);
		if (mouth_kind == 1) line = min(seg(mm, vec2(0.0, 0.010), vec2(0.115, -0.052), 0.018), 9.0);
		if (mouth_kind == 2) line = min(line, max(abs(length(vec2(m.x, m.y + 0.225)) - 0.115) - 0.017, -(m.y + 0.165)));
		if (mouth_kind == 6) { line = min(line, arc); line = min(line, max(abs(length(m - vec2(0.140, 0.010)) - 0.115) - 0.0155, max(m.y + 0.06, 0.13 - m.x))); }
		if (mouth_kind == 3) hole = ell(m + vec2(0.0, 0.165), vec2(0.050, 0.062));
		if (mouth_kind == 4) hole = max(ell(m + vec2(0.0, 0.245), vec2(0.150, 0.165)), m.y + 0.105);
		if (mouth_kind == 7) hole = max(ell(m + vec2(0.0, 0.110), vec2(0.150, 0.150)), m.y + 0.105 - 0.35 * m.x * m.x);
		if (mouth_kind == 5) { line = min(9.0, max(abs(m.y + 0.125 + 0.020 * sin(m.x * 42.0)) - 0.016, abs(m.x) - 0.150)); }
		if (mouth_open > 0.02 && hole > 8.0) hole = max(ell(m + vec2(0.0, 0.115 + 0.055 * mouth_open), vec2(0.105, 0.03 + 0.095 * mouth_open)), m.y + 0.095);
		c = mix(INK, c, band(line, 0.0));
		if (hole < 8.0) { c = mix(INK, c, band(hole, 0.020)); vec3 hc = mix(tongue, red, band(ell(m + vec2(0.0, mouth_kind == 4 ? 0.37 : 0.25), vec2(0.105, 0.085)), 0.0)); if (mouth_kind == 4 || mouth_kind == 7) { float ft = max(-(m.y + 0.105) + 0.0, abs(abs(m.x) - 0.082) - 0.020 + (-(m.y + 0.105)) * 0.55); hc = mix(vec3(1.0), hc, band(ft, 0.0)); } c = mix(hc, c, band(hole, 0.0)); }
		if (mouth_kind == 5) { float t = ell(m + vec2(-0.035, 0.195), vec2(0.052, 0.082)); t = max(t, m.y + 0.125); c = mix(INK, c, band(t, 0.015)); c = mix(tongue, c, band(t, 0.0)); }
		if (mouth_kind == 8) { float r = 0.075 + 0.025 * sin(clock * 1.6); float d = length(m + vec2(-0.15, 0.17)) - r; c = mix(c, vec3(0.72, 0.90, 1.0), (1.0 - band(d, 0.0)) * 0.65); c = mix(c, INK, 1.0 - band(abs(d) - 0.008, 0.0)); c = mix(c, vec3(1.0), 1.0 - band(ell(m + vec2(-0.125, 0.135), vec2(0.018, 0.022)), 0.0)); }
	}
	base = mix(c, vec3(1.0), flash); ALBEDO = base; ROUGHNESS = 1.0;
	float fl = clamp(shine, 0.0, 1.0);
	dark = mix(shade_of(base) * mix(0.74, 1.0, smoothstep(0.2, 0.7, ao)), mix(shade_of(base), base * scene_tint, 0.55), max(fl, glow));
	dark = mix(dark, INK, hatch(FRAGCOORD.xy, 0.12) * (1.0 - smoothstep(0.30, 0.55, ao)) * (1.0 - fl));
	pool = lamps(VERTEX, NORMAL, INV_VIEW_MATRIX); dark = max(dark + pool_step(base, pool), dark * 0.4);
	float fr = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	EMISSION = dark + toon_rim * mix(base, vec3(0.6), 0.25) * smoothstep(0.42, 0.50, fr) * rimk * 0.34;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float s = sun_edge(ATTENUATION);
		float d = dot(NORMAL, LIGHT) + (ao - 0.75) * 0.40;
		float m = min(aa(d, 0.02), s), h = min(aa(d, 0.66), s) * (1.0 - shine);
		vec3 L = lit_by(base, pool); vec3 H = L * vec3(1.20, 1.15, 1.04);
		SPECULAR_LIGHT += step_up_(mix(mix(dark, L, m), H, h), dark);
	}
	if (!LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += beam_step(base, pool, beam_edge(ATTENUATION) * smoothstep(0.0, 0.12, dot(NORMAL, LIGHT)));
}
