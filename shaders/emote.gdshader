shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// Comic marks beside the head, drawn with a pen: 0 sparkles 1 sweatdrop 2 anger 3 heart 4 note 5 z's 6 ! 7 ?
uniform int kind = 0; uniform float clock = 0.0; uniform float fade = 1.0;
const vec3 INK = vec3(0.0044, 0.0030, 0.0070);
void vertex() { vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
float star(vec2 p, float r) { p = abs(p); return (sqrt(p.x) + sqrt(p.y) - sqrt(r)) * sqrt(r) * 0.62; }
float heart(vec2 p) { p.x = abs(p.x); p.y += 0.52; if (p.y + p.x > 1.0) return length(p - vec2(0.25, 0.75)) - 0.3536; return sqrt(min(dot(p - vec2(0.0, 1.0), p - vec2(0.0, 1.0)), dot(p - 0.5 * max(p.x + p.y, 0.0), p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y); }
float zed(vec2 p, float r) { p /= r; return (min(min(seg(p, vec2(-0.5, 0.5), vec2(0.5, 0.5)), seg(p, vec2(0.5, 0.5), vec2(-0.5, -0.5))), seg(p, vec2(-0.5, -0.5), vec2(0.5, -0.5))) - 0.17) * r; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.3, -2.3); float d = 9.0; vec3 c = vec3(1.0, 0.72, 0.16); vec3 lightc = vec3(1.0, 0.95, 0.70);
	if (kind == 0) { d = min(star(p - vec2(-0.18, -0.10), 0.62 + 0.06 * sin(clock * 7.0)), min(star(p - vec2(0.55, 0.52), 0.34 + 0.05 * sin(clock * 9.0 + 1.0)), star(p - vec2(0.50, -0.60), 0.24 + 0.05 * sin(clock * 8.0 + 2.0)))); }
	else if (kind == 1) { vec2 q = p - vec2(0.0, -0.20); float t = clamp((q.y) / 0.95, 0.0, 1.0); d = length(q - vec2(0.0, 0.95 * t)) - 0.42 * (1.0 - t) * (1.0 - 0.25 * t); c = vec3(0.16, 0.55, 0.95); lightc = vec3(0.75, 0.93, 1.0); }
	else if (kind == 2) { vec2 q = abs(p); d = abs(length(q - vec2(0.92)) - 0.66); d = max(d, max(q.x, q.y) - 0.78) - 0.13; c = vec3(0.80, 0.04, 0.05); lightc = vec3(1.0, 0.30, 0.22); }
	else if (kind == 3) { d = heart(p * 0.82 * (1.0 - 0.06 * sin(clock * 9.0))) ; c = vec3(0.90, 0.07, 0.18); lightc = vec3(1.0, 0.45, 0.50); }
	else if (kind == 4) { vec2 q = p; d = min(length((q - vec2(-0.38, -0.52)) * vec2(0.85, 1.15)) - 0.25, length((q - vec2(0.42, -0.38)) * vec2(0.85, 1.15)) - 0.25); d = min(d, min(seg(q, vec2(-0.17, -0.48), vec2(-0.17, 0.55)), seg(q, vec2(0.63, -0.34), vec2(0.63, 0.70))) - 0.075); d = min(d, seg(q, vec2(-0.17, 0.52), vec2(0.63, 0.68)) - 0.15); c = vec3(0.25, 0.16, 0.62); lightc = vec3(0.55, 0.45, 0.95); }
	else if (kind == 5) { float b = 0.05 * sin(clock * 2.4); d = min(zed(p - vec2(-0.55, -0.55 + b), 0.42), min(zed(p - vec2(0.0, 0.0 - b), 0.62), zed(p - vec2(0.55, 0.62 + b), 0.80))); c = vec3(0.30, 0.38, 0.85); lightc = vec3(0.78, 0.86, 1.0); }
	else if (kind == 6) { d = min(seg(p, vec2(0.0, 0.70), vec2(0.0, -0.10)) - 0.20 - 0.06 * p.y, length(p - vec2(0.0, -0.62)) - 0.20); c = vec3(1.0, 0.45, 0.05); }
	else { d = min(abs(length(p - vec2(0.0, 0.32)) - 0.38), 9.0); d = p.x < 0.0 && p.y < 0.32 ? length(p - vec2(-0.38, 0.32)) : d; d = min(d, seg(p, vec2(0.0, -0.06), vec2(0.0, -0.22))) - 0.15; d = min(d, length(p - vec2(0.0, -0.68)) - 0.18); c = vec3(0.10, 0.55, 0.60); }
	float w = fwidth(d) * 0.8; float body = 1.0 - smoothstep(-w, w, d); float line = 1.0 - smoothstep(-w, w, d - 0.085);
	ALBEDO = mix(INK, mix(c, lightc, smoothstep(-0.25, 0.55, p.y - p.x * 0.5)), body); ALPHA = line * fade;
}
