shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// The cabinet's own game: a turning tunnel of drawn lines, falling towards something that looks back.
#include "res://shaders/toon.gdshaderinc"
uniform float aspect = 1.58;
const vec3 CY = vec3(0.10, 0.88, 1.0); const vec3 PU = vec3(0.42, 0.10, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, -1.0) * 2.0; float t = TIME; float r = length(p) + 0.0001; float px = length(fwidth(p)) * 0.75;
	float tw = 0.35 * sin(t * 0.31) * log(r) + t * 0.16; float a = atan(p.y, p.x) + tw; float n = 6.0; float k = TAU / n; float m = mod(a, k) - k * 0.5;
	float pr = r * cos(m); float q = log2(max(pr, 0.0001)) * 2.0 - t * 0.55; float qw = px / pr * 2.9; float id = floor(q + 0.5); float d = abs(q - id);
	float near_ = smoothstep(0.20, 0.55, r); float odd = mod(id, 2.0);
	vec3 col = mix(vec3(0.016, 0.006, 0.050), vec3(0.055, 0.012, 0.17), step(0.5, mod(floor(q) + floor(a / k), 2.0)) * near_);
	vec3 lc = mix(CY, PU, odd); float th = 0.045;
	col = mix(col, lc * 0.42, (1.0 - smoothstep(th * 2.6 - qw, th * 2.6 + qw, d)) * near_); col = mix(col, lc * 1.15 + 0.10, (1.0 - smoothstep(th - qw, th + qw, d)) * near_);
	float sp = r * abs(sin(k * 0.5 - abs(m))); float sw = 0.004 + 0.010 * r; col = mix(col, mix(PU, CY, 0.5 + 0.5 * sin(t * 0.7 + r * 3.0)), (1.0 - smoothstep(sw - px, sw + px, sp)) * near_ * 0.85);
	// the eye
	float open = 0.60 + 0.40 * smoothstep(-0.75, -0.55, sin(t * 0.45)); vec2 e = p / vec2(0.40, 0.40 * open); float lid = length(vec2(e.x, abs(e.y) + 0.75)) - 1.25; float lw = px * 3.2; vec2 look = vec2(0.055 * sin(t * 0.6), 0.02 * cos(t * 0.43));
	float in_ = 1.0 - smoothstep(-lw, lw, lid); vec2 i = p - look; float ir = length(i); vec3 ec = mix(vec3(0.02, 0.01, 0.06), mix(CY, vec3(0.75, 1.0, 1.0), smoothstep(0.17, 0.05, ir)), 1.0 - smoothstep(0.165 - px, 0.165 + px, ir)); float slit = length(vec2(abs(i.x) + 0.17, i.y)) - 0.215; ec = mix(ec, vec3(0.01, 0.0, 0.03), 1.0 - smoothstep(-px, px, slit));
	col = mix(col, ec, in_); col = mix(col, vec3(0.80, 0.97, 1.0), 1.0 - smoothstep(0.05 - lw, 0.05 + lw, abs(lid)));
	col *= 0.90 + 0.10 * step(0.5, fract(UV.y * 60.0)) * (1.0 - smoothstep(0.2, 0.5, fwidth(UV.y * 60.0))); vec2 b = 0.5 - abs(UV - 0.5); col *= smoothstep(0.0, 0.05, min(b.x, b.y));
	float gl = UV.x * 1.3 + UV.y; float gw = fwidth(gl); col += vec3(0.6, 0.8, 1.0) * (0.030 * (1.0 - smoothstep(0.42 - gw, 0.42 + gw, gl)) + 0.03 * (1.0 - smoothstep(0.02 - gw, 0.02 + gw, abs(gl - 0.49))));
	ALBEDO = col;
}
