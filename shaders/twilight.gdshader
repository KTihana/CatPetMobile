shader_type spatial;
render_mode unshaded, depth_draw_opaque, shadows_disabled, cull_disabled;
// Twilight over the rooftops: indigo down to peach in brushed bands, pen-drawn constellations, far hills.
uniform float aspect = 1.0;
uniform float bright = 1.0;
const vec3 INK = vec3(0.055, 0.039, 0.078);
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
vec3 L(vec3 c) { return c; }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
float star4(vec2 p, float r) { p = abs(p); return (sqrt(p.x) + sqrt(p.y)) / sqrt(r); }
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * aspect, 1.0 - UV.y);
	float br = (vn(vec2(p.x * 5.0, p.y * 42.0)) - 0.5) * 0.045 + (vn(p * vec2(16.0, 90.0)) - 0.5) * 0.018;
	float y = p.y + br - 0.10;
	vec3 c = L(vec3(1.00, 0.76, 0.55));
	c = mix(c, L(vec3(0.97, 0.58, 0.50)), smoothstep(0.27, 0.31, y));
	c = mix(c, L(vec3(0.82, 0.42, 0.53)), smoothstep(0.35, 0.39, y));
	c = mix(c, L(vec3(0.56, 0.32, 0.58)), smoothstep(0.43, 0.48, y));
	c = mix(c, L(vec3(0.34, 0.25, 0.55)), smoothstep(0.53, 0.58, y));
	c = mix(c, L(vec3(0.21, 0.19, 0.46)), smoothstep(0.65, 0.71, y));
	c = mix(c, L(vec3(0.13, 0.13, 0.35)), smoothstep(0.80, 0.88, y));
	float up = smoothstep(0.42, 0.60, p.y);
	vec2 g = p * 26.0, i = floor(g), f = fract(g) - 0.5; float h = h1(i);
	vec2 o = vec2(h1(i + 3.1), h1(i + 7.7)) * 0.6 - 0.3; float tw = 0.6 + 0.4 * sin(TIME * (1.0 + h * 2.0) + h * 40.0);
	c = mix(c, L(vec3(1.0, 0.95, 0.80)), step(0.72, h) * (1.0 - smoothstep(0.045, 0.075, length(f - o))) * up * tw);
	// constellations: a cat's face, a fish, a paw
	vec2 S[19] = vec2[](vec2(-0.20, 0.86), vec2(-0.155, 0.80), vec2(-0.085, 0.80), vec2(-0.04, 0.86), vec2(-0.045, 0.75), vec2(-0.12, 0.705), vec2(-0.195, 0.75),
		vec2(0.08, 0.68), vec2(0.13, 0.715), vec2(0.19, 0.68), vec2(0.13, 0.645), vec2(0.235, 0.71), vec2(0.235, 0.65),
		vec2(0.11, 0.90), vec2(0.15, 0.93), vec2(0.19, 0.93), vec2(0.23, 0.90), vec2(0.17, 0.865), vec2(0.17, 0.865));
	ivec2 ED[15] = ivec2[](ivec2(0, 1), ivec2(1, 2), ivec2(2, 3), ivec2(3, 4), ivec2(4, 5), ivec2(5, 6), ivec2(6, 0), ivec2(7, 8), ivec2(8, 9), ivec2(9, 10), ivec2(10, 7), ivec2(9, 11), ivec2(9, 12), ivec2(11, 12), ivec2(17, 17));
	float d = 9.0; vec2 wob = p + (vec2(vn(p * 40.0), vn(p * 40.0 + 9.0)) - 0.5) * 0.004;
	for (int k = 0; k < 14; k++) d = min(d, seg(wob, S[ED[k].x], S[ED[k].y]));
	float dash = step(0.30, fract((p.x + p.y * 0.7) * 55.0));
	c = mix(c, L(vec3(0.93, 0.86, 1.0)), (1.0 - smoothstep(0.0010, 0.0022, d)) * dash * 0.85);
	for (int k = 0; k < 18; k++) { float r = 0.017 + 0.004 * sin(TIME * 1.7 + float(k) * 2.0); float s = star4(p - S[k], r); c = mix(c, INK, 1.0 - smoothstep(1.16, 1.24, s)); c = mix(c, L(vec3(1.0, 0.93, 0.68)), 1.0 - smoothstep(0.92, 1.0, s)); }
	// moon
	vec2 m = p - vec2(-0.21, 0.575); float md = max(length(m) - 0.040, 0.034 - length(m - vec2(0.019, 0.011)));
	c = mix(c, INK, 1.0 - smoothstep(0.0025, 0.0040, md)); c = mix(c, L(vec3(1.0, 0.90, 0.66)), 1.0 - smoothstep(-0.0006, 0.0006, md));
	// hills with an inked ridge, lit windows below
	for (int k = 0; k < 3; k++) {
		float q = float(k); float r = 0.425 - q * 0.032 + 0.020 * sin(p.x * (7.0 + q * 3.0) + q * 2.1) + 0.010 * sin(p.x * 19.0 + q * 5.0) + 0.003 * vn(vec2(p.x * 120.0, q));
		vec3 hc = L(k == 0 ? vec3(0.62, 0.36, 0.55) : k == 1 ? vec3(0.40, 0.27, 0.50) : vec3(0.23, 0.19, 0.40));
		c = mix(c, INK, 1.0 - smoothstep(0.0, 0.0012, p.y - r - 0.0028)); c = mix(c, hc * (1.0 + br * 4.0), 1.0 - smoothstep(0.0, 0.0012, p.y - r));
		if (k == 2) { vec2 a = p * vec2(52.0, 60.0); vec2 b = fract(a); float on = step(0.80, h1(floor(a))) * step(p.y, r - 0.014); c = mix(c, L(vec3(1.0, 0.80, 0.42)), on * step(0.35, b.x) * step(b.x, 0.62) * step(0.35, b.y) * step(b.y, 0.70)); }
	}
	ALBEDO = c * bright;
}
