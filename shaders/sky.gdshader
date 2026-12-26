shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Flat, stepped sky for windows and outdoors. kind: 0 clear 1 cloud 2 rain 3 snow 4 fog 5 storm 6 space
uniform int kind = 6; uniform float day = 1.0; uniform float dusk = 0.0; uniform float aspect = 1.0; uniform float zoom = 1.0;
uniform bool hills = true; uniform float scroll = 0.0; uniform float bolt = 0.0; uniform float horizon = 0.22; uniform float sun_at = 0.27; uniform float sun_size = 1.0; uniform bool falling = true;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 lin(vec3 c) { return c; }
float puff(vec2 p) { float d = length(p * vec2(0.8, 1.4)) - 0.16; d = min(d, length(p - vec2(0.17, -0.03)) - 0.11); d = min(d, length(p + vec2(0.18, 0.03)) - 0.10); return max(d, -p.y - 0.09); }
float step_aa(float d) { float w = fwidth(d) + 0.0005; return smoothstep(-w, w, d); }
// Watercolour washes: soft steps with a wandering edge
float wash(float v, float x) { v += 0.16 * sin(x * 4.1 + v * 1.7) + 0.07 * sin(x * 11.0 - v * 3.0); float f = floor(v); return f + smoothstep(0.15, 0.95, v - f); }
vec3 stars(vec2 p, vec3 c, float amt) {
	for (int i = 0; i < 2; i++) { float s = 11.0 + float(i) * 9.0; vec2 g = floor(p * s), f = fract(p * s) - 0.5; float h = hash(g + float(i) * 17.0);
		if (h > 0.72) { float tw = 0.7 + 0.3 * sin(TIME * (1.0 + h * 3.0) + h * 40.0); vec2 a = abs(f - vec2(hash(g + 2.0), hash(g + 5.0)) * 0.6 + 0.3); float r = (h - 0.70) * 0.42 * tw; c = mix(c, vec3(1.0, 0.96, 0.85), (1.0 - step_aa(a.x + a.y + a.x * a.y * 14.0 - r)) * amt); } }
	return c;
}
vec3 planet(vec2 p, vec3 c, vec3 col, vec3 dk, float r) { float d = length(p) - r; vec3 k = mix(col, dk, step_aa(length(p - vec2(-r, r) * 0.35) - r * 0.95)); return mix(k, c, step_aa(d)); }
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * aspect, 1.0 - UV.y) / zoom; float y = p.y; vec3 c;
	if (kind == 6) {
		float b = wash(clamp(y, 0.0, 1.2) * 5.0, p.x) / 5.0; c = mix(lin(vec3(0.42, 0.25, 0.60)), lin(vec3(0.10, 0.08, 0.26)), clamp(b * 1.25, 0.0, 1.0));
		for (int i = 0; i < 3; i++) { float fi = float(i); float w = y - (0.52 + fi * 0.13 + 0.07 * sin(p.x * 3.0 + TIME * 0.12 + fi * 2.0) + 0.03 * sin(p.x * 9.0 - TIME * 0.2)); c = mix(c, c * 1.0 + lin(vec3(0.22, 0.52 - fi * 0.1, 0.52 + fi * 0.12)) * 0.55, (1.0 - step_aa(abs(w) - 0.045)) * 0.8); }
		c = stars(p + vec2(scroll * 0.2, 0.0), c, 1.0);
		vec2 a = p - vec2(-0.30 * aspect + 0.03 * sin(TIME * 0.05), 0.74); float ring = abs(length(a * mat2(vec2(0.95, 0.30), vec2(-0.9, 2.8))) - 0.21) - 0.014;
		c = planet(a, c, lin(vec3(1.0, 0.60, 0.52)), lin(vec3(0.86, 0.40, 0.50)), 0.12); if (a.y < a.x * 0.32 || length(a) > 0.12) c = mix(lin(vec3(1.0, 0.90, 0.60)), c, step_aa(ring));
		c = planet(p - vec2(0.33 * aspect, 0.86 + 0.01 * sin(TIME * 0.1)), c, lin(vec3(0.60, 0.82, 1.0)), lin(vec3(0.40, 0.56, 0.90)), 0.055);
		float tt = fract(TIME * 0.11); vec2 s0 = vec2(0.6 - tt * 6.0, 1.15 - tt * 2.4) - p; float along = dot(s0, normalize(vec2(-1.0, -0.4))); float off = abs(dot(s0, normalize(vec2(-0.4, 1.0)))); if (tt < 0.28 && along > 0.0 && along < 0.25) c = mix(c, vec3(1.0, 0.95, 0.7), 1.0 - step_aa(off - 0.007 * (1.0 - along * 4.0)));
	} else {
		vec3 dt = lin(vec3(0.50, 0.77, 0.99)), db = lin(vec3(0.86, 0.96, 1.0)); if (kind != 0) { float g = kind == 5 ? 0.62 : kind == 1 ? 0.92 : 0.80; dt = mix(dt, lin(vec3(0.66, 0.70, 0.84)), 0.7) * g; db = mix(db, lin(vec3(0.84, 0.85, 0.93)), 0.7) * g; }
		vec3 nt = lin(vec3(0.12, 0.13, 0.32)), nb = lin(vec3(0.33, 0.28, 0.56)); vec3 st = lin(vec3(0.55, 0.45, 0.80)), sb = lin(vec3(1.0, 0.70, 0.58));
		float b = clamp(wash(clamp(y, 0.0, 1.0) * 4.0 + 0.5, p.x) / 4.0, 0.0, 1.0); vec3 dc = mix(db, dt, b), nc = mix(nb, nt, b), sc = mix(sb, st, b); c = mix(nc, dc, day); if (kind < 2) c = mix(c, sc, dusk * 0.85);
		if (kind < 2) c = stars(p, c, clamp(1.0 - day * 1.6, 0.0, 1.0) * (kind == 0 ? 1.0 : 0.4));
		if (kind < 2) { vec2 s = p - vec2(sun_at * aspect, 0.55 + 0.27 * max(day, 1.0 - day * 2.0)); s /= sun_size; if (day > 0.4) { c = mix(mix(c, vec3(1.0, 0.95, 0.75), 0.35), c, step_aa(length(s) - 0.12)); c = mix(lin(vec3(1.0, 0.90, 0.50)), c, step_aa(length(s) - 0.08)); } else { float m = max(length(s) - 0.08, 0.075 - length(s - vec2(0.045, 0.025))); c = mix(lin(vec3(1.0, 0.97, 0.82)), c, step_aa(m)); } }
		int nc2 = kind == 0 ? 3 : 6; vec3 cl = mix(lin(vec3(0.34, 0.32, 0.55)), kind == 5 ? lin(vec3(0.50, 0.50, 0.66)) : kind == 0 ? vec3(1.0) : lin(vec3(0.93, 0.94, 0.99)), max(day, 0.12));
		for (int i = 0; i < nc2; i++) { float fi = float(i); float xx = mod(fi * 0.43 + TIME * (0.006 + 0.003 * mod(fi, 3.0)) - scroll * 0.3, aspect + 0.9) - aspect * 0.5 - 0.45; vec2 cp = p - vec2(xx, 0.60 + 0.30 * hash(vec2(fi, 3.0))); float d = puff(cp / (0.8 + 0.5 * hash(vec2(fi, 9.0)))); c = mix(mix(cl * 0.86, cl, step_aa(cp.y + 0.01)), c, step_aa(d)); }
	}
	if (hills) { float hz = horizon;
		vec3 h1 = kind == 3 ? lin(vec3(0.86, 0.92, 1.0)) : kind == 6 ? lin(vec3(0.42, 0.28, 0.62)) : lin(vec3(0.60, 0.86, 0.70)), h2 = kind == 3 ? vec3(1.0) : kind == 6 ? lin(vec3(0.33, 0.20, 0.50)) : lin(vec3(0.42, 0.74, 0.55));
		float nk = kind == 6 ? 1.0 : mix(0.30, 1.0, day); float sx = p.x + scroll;
		c = mix(h1 * nk, c, step_aa(y - hz - 0.08 - 0.06 * sin(sx * 3.1 + 1.0) - 0.02 * sin(sx * 7.0))); c = mix(h2 * nk, c, step_aa(y - hz + 0.03 - 0.05 * sin(sx * 4.0 + 3.0))); }
	if (kind == 4) c = mix(c, lin(vec3(0.88, 0.90, 0.95)) * mix(0.4, 1.0, day), 0.35 + 0.35 * step_aa(sin(y * 14.0 + sin(p.x * 2.0 + TIME * 0.2) * 2.0)));
	if (falling && (kind == 2 || kind == 5)) for (int i = 0; i < 2; i++) { float fi = float(i); vec2 r = vec2(p.x * (16.0 + fi * 8.0) + y * 2.5, y * (3.2 + fi) + TIME * (6.0 + fi * 2.0)); vec2 g = floor(r), f = fract(r); if (hash(g + fi * 9.0) > 0.55) c = mix(c, lin(vec3(0.80, 0.90, 1.0)), 0.7 * (1.0 - step_aa(abs(f.x - 0.5) - 0.06)) * step(f.y, 0.45)); }
	if (falling && kind == 3) for (int i = 0; i < 3; i++) { float fi = float(i); vec2 r = vec2(p.x + 0.03 * sin(TIME + y * 6.0 + fi), y + TIME * (0.09 + 0.04 * fi)) * (22.0 - fi * 5.0); vec2 g = floor(r), f = fract(r) - 0.5; if (hash(g + fi * 5.0) > 0.6) c = mix(vec3(1.0), c, step_aa(length(f - (vec2(hash(g + 3.0), hash(g + 8.0)) - 0.5) * 0.6) - 0.07 - 0.025 * fi)); }
	ALBEDO = mix(c, vec3(1.0), bolt);
}
