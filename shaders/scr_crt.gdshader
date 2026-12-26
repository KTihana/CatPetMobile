shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// An old green screen. The picture has one dot per screen dot; edges stay sharp however near the camera is.
#include "res://shaders/toon.gdshaderinc"
uniform sampler2D pic : filter_linear_mipmap, repeat_disable;
uniform vec2 dots = vec2(160.0, 120.0);
uniform vec3 on : source_color = vec3(0.45, 1.0, 0.55);
uniform vec3 off : source_color = vec3(0.045, 0.17, 0.10);
void fragment() {
	vec2 p = UV * dots; vec2 w = max(fwidth(p), vec2(0.0001)); vec2 q = floor(p + 0.5); vec2 s = q + clamp((p - q) / w, vec2(-0.5), vec2(0.5));
	float v = texture(pic, s / dots).r; vec2 g = floor(p);
	float cur = step(0.5, fract(TIME * 0.8)) * step(26.0, g.x) * step(g.x, 30.0) * step(104.0, g.y) * step(g.y, 110.0); v = max(v, cur);
	vec2 e = abs(fract(p) - 0.5); float grid = (1.0 - 0.45 * smoothstep(0.34, 0.46, max(e.x, e.y)) * (1.0 - smoothstep(0.12, 0.35, max(w.x, w.y))));
	float d = length((UV - 0.5) * vec2(1.0, 0.92)); vec3 c = off * (1.55 - 1.7 * d); c *= 1.0 + 0.10 * smoothstep(0.86, 1.0, 1.0 - abs(fract(UV.y + TIME * 0.12) - 0.5) * 2.0);
	c = mix(c, on * (0.92 + 0.08 * sin(TIME * 9.0)), v * grid);
	float gl = UV.x * 0.9 + UV.y; float gw = fwidth(gl); c += vec3(0.75, 1.0, 0.85) * 0.09 * (1.0 - smoothstep(0.33 - gw, 0.33 + gw, gl)) + vec3(0.75, 1.0, 0.85) * 0.06 * (1.0 - smoothstep(0.025 - gw, 0.025 + gw, abs(gl - 0.40)));
	vec2 b = 0.5 - abs(UV - 0.5); ALBEDO = mix(INK, c, smoothstep(0.0, 0.03, min(b.x, b.y)));
}
