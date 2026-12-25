shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Window glass: two slanting reflections; in rain, drops that sit, swell and run.
uniform float rain = 0.0; uniform float frost = 0.0; uniform float day = 1.0; uniform vec2 dim = vec2(1.25, 1.55);
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 p = UV * dim; float s = p.x + p.y * 0.55; float w = fwidth(s) + 0.0005; float a = 0.0; vec3 c = vec3(1.0);
	a = max(a, 0.17 * (1.0 - smoothstep(0.10 - w, 0.10 + w, abs(s - 0.78)))); a = max(a, 0.13 * (1.0 - smoothstep(0.028 - w, 0.028 + w, abs(s - 0.98)))); a *= mix(0.45, 1.0, day);
	if (rain > 0.0) {
		for (int l = 0; l < 2; l++) {
			float n = l == 0 ? 9.0 : 15.0; vec2 q = p * n; vec2 g = floor(q); vec2 f = fract(q) - 0.5; float h = h1(g + float(l) * 31.0); vec2 o = vec2(h1(g + 3.0), h1(g + 5.0)) * 0.5 - 0.25; float r = (0.10 + 0.16 * h) * step(0.42, h) * (0.75 + 0.25 * sin(TIME * 0.7 + h * 30.0)); vec2 e = f - o; float d = length(e * vec2(1.0, 0.82)) - r; float ww = fwidth(d) + 0.002;
			float in_ = (1.0 - smoothstep(-ww, ww, d)) * step(0.02, r); float ln = (1.0 - smoothstep(0.035, 0.035 + ww, abs(d))) * step(0.02, r); float sp = 1.0 - smoothstep(r * 0.28, r * 0.28 + ww, length(e + vec2(r * 0.35)));
			c = mix(c, vec3(0.80, 0.90, 1.0), in_); a = max(a, in_ * 0.42); c = mix(c, vec3(0.10, 0.09, 0.22), ln * 0.8); a = max(a, ln * 0.55); c = mix(c, vec3(1.0), sp * in_); a = max(a, sp * in_ * 0.95);
		}
		float col = floor(p.x * 7.0); float x0 = (col + 0.5 + 0.28 * sin(col * 7.0) + 0.10 * sin(p.y * 9.0 + col)) / 7.0; float hd = fract(TIME * (0.10 + 0.07 * h1(vec2(col, 1.0))) + h1(vec2(col, 2.0))) * (dim.y + 0.5); float run = step(0.35, h1(vec2(col, floor(TIME * 0.1)))); float dy = hd - p.y; float ta = (1.0 - smoothstep(0.004, 0.008, abs(p.x - x0))) * step(0.0, dy) * step(dy, 0.42) * run; float hdp = 1.0 - smoothstep(0.013, 0.017, length((p - vec2(x0, hd)) * vec2(1.0, 0.7))); c = mix(c, vec3(0.86, 0.94, 1.0), max(ta, hdp * run)); a = max(a, max(ta * 0.40 * (1.0 - dy / 0.42), hdp * run * 0.9));
	}
	if (frost > 0.0) { vec2 e = min(p, dim - p); float d = min(e.x, e.y) - 0.07 - 0.05 * sin(p.x * 23.0) * sin(p.y * 19.0) - 0.10 * smoothstep(0.35, 0.0, length(e)); a = max(a, frost * 0.55 * (1.0 - smoothstep(0.0, 0.006, d))); }
	ALBEDO = c; ALPHA = a;
}
