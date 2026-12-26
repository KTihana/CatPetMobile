shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Rain or snow in the open air, hung just behind the balcony railing. kind as in sky: 2 rain 3 snow 5 storm. dim: metres.
uniform int kind = 2; uniform vec2 dim = vec2(5.0, 6.0); uniform float day = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y) * dim; float a = 0.0; float w;
	if (kind == 3) for (int i = 0; i < 4; i++) { float fi = float(i);       // far flakes: tiny, many, slow. near ones: bigger, few, quick
		vec2 r = vec2(p.x + (0.03 + 0.03 * fi) * sin(TIME * 0.8 + p.y * 2.2 + fi * 2.0), p.y + TIME * (0.20 + 0.13 * fi)) * (8.5 - 1.8 * fi); vec2 g = floor(r), f = fract(r) - 0.5; float h = hash(g + fi * 5.0); vec2 o = (vec2(hash(g + 3.0), hash(g + 8.0)) - 0.5) * 0.7;
		w = 0.05; a = max(a, step(0.50, h) * (1.0 - smoothstep(0.0, w, length(f - o) - 0.05 - 0.06 * h)) * (0.60 + 0.13 * fi)); }
	else for (int i = 0; i < 2; i++) { float fi = float(i);
		vec2 r = vec2(p.x * (7.0 - fi * 2.0) + p.y * 0.7, p.y * (0.85 - 0.2 * fi) + TIME * (3.6 + fi * 0.9)); vec2 g = floor(r), f = fract(r); w = fwidth(r.x) + 0.001;
		a = max(a, step(0.58, hash(g + fi * 9.0)) * (1.0 - smoothstep(0.0, w, abs(f.x - 0.5) - 0.045 * (1.0 - f.y))) * step(f.y, 0.55) * (0.38 + 0.17 * fi)); }
	ALBEDO = mix(vec3(0.42, 0.46, 0.80), kind == 3 ? vec3(1.0) : vec3(0.88, 0.94, 1.0), max(day, 0.35)); ALPHA = a;
}
