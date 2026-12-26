shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, specular_disabled;
// Wallpapers and floors. pat picks the drawing; UV is in room units.
#include "res://shaders/toon.gdshaderinc"
varying vec3 base; varying vec3 dark; varying vec3 pool;
uniform int pat = 0; uniform vec3 a; uniform vec3 b; uniform vec3 k; uniform float shade = 1.0; uniform vec2 light_at = vec2(-99.0); uniform float light_amt = 0.0;
float sa(float d) { float w = fwidth(d) * 0.8 + 0.0008; return 1.0 - smoothstep(-w, w, d); }
float heart(vec2 p) { p.x = abs(p.x); return max(p.x * 0.78 + abs(p.y) * 0.62 - 0.1, 0.0) < 0.001 ? length(p - vec2(0.045, 0.03)) - 0.07 : p.x + p.y > 0.12 ? length(p - vec2(0.05, 0.04)) - 0.065 : (p.x - p.y) * 0.7 - 0.075; }
float star5(vec2 p, float r) { float an = atan(p.x, p.y), s = 6.28318 / 5.0; an = mod(an + s * 0.5, s) - s * 0.5; float l = length(p); vec2 q = l * vec2(sin(abs(an)), cos(an)); return dot(q - vec2(0.0, r), normalize(vec2(1.0, 0.55))) ; }
float leafd(vec2 p) { p = mat2(vec2(0.7, 0.7), vec2(-0.7, 0.7)) * p; return max(length(p - vec2(0.07, 0.0)), length(p + vec2(0.07, 0.0))) - 0.12; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 p = UV; vec3 c = a; vec2 g = floor(p / 0.5), f = fract(p / 0.5) - 0.5; float odd = mod(g.x + g.y, 2.0); f *= 0.5;
	if (pat == 0) { float x = fract(p.x / 0.36); c = mix(a, b, sa(abs(x - 0.5) - 0.18)); c = mix(c, k, sa(abs(abs(x - 0.5) - 0.18) - 0.012)); }
	else if (pat == 1) c = mix(a, odd > 0.5 ? b : k, sa(heart(f)));
	else if (pat == 2) { c = mix(a, odd > 0.5 ? b : k, sa(star5(f, 0.10))); vec2 h = fract(p / 0.21) - 0.5; c = mix(c, vec3(0.7, 0.85, 1.0), sa(length(h * 0.21) - 0.008) * step(0.6, hash(floor(p / 0.21)))); }
	else if (pat == 3) c = mix(a, odd > 0.5 ? b : k, sa(leafd(odd > 0.5 ? f : -f.yx)));
	else if (pat == 4) { vec2 h = step(0.5, fract(p / 0.40)); c = mix(a, b, h.x * 0.5 + h.y * 0.5); }
	else if (pat == 5) { vec2 h = vec2(abs(f.x), f.y); float d = max(length(h - vec2(0.05, -0.02)) - 0.09, -(length(h - vec2(0.045, -0.085)) - 0.055)); d = min(d, length(h) - 0.035); c = mix(a, odd > 0.5 ? b : k, sa(d) * step(0.0, 1.0)); c = mix(c, k, sa(abs(fract(p.x / 0.5) - 0.5) * 0.5 - 0.246 + 0.0) * 0.0); }
	else if (pat == 6) { vec2 h = abs(fract(p / 0.16) - 0.5) * 0.16; c = mix(a, b, max(sa(0.076 - h.x), sa(0.076 - h.y))); vec2 r = abs(f); c = mix(c, k, sa(min(max(r.x - 0.045, r.y - 0.012), max(r.y - 0.045, r.x - 0.012))) * odd); }
	else if (pat == 7) c = mix(a, odd > 0.5 ? b : k, sa(star5(f, 0.085)));
	else if (pat == 8) { vec2 r = abs(f); float d = min(min(r.x, r.y), abs(r.x - r.y) * 0.7) - 0.011; d = max(d, length(f) - 0.10); c = mix(a, odd > 0.5 ? b : k, sa(d)); }
	else if (pat == 9) { vec2 h = p / vec2(0.46, 0.20); h.x += 0.5 * mod(floor(h.y), 2.0); vec2 i = abs(fract(h) - 0.5) * vec2(0.46, 0.20); c = mix(a, b, 0.6 * step(0.72, hash(floor(h)))); c = mix(c, k, max(sa(0.217 - i.x), sa(0.087 - i.y))); }
	else if (pat == 10) { float h = hash(g); vec3 q = h < 0.25 ? vec3(1.0, 0.45, 0.35) : h < 0.5 ? vec3(0.36, 0.69, 0.96) : h < 0.75 ? vec3(1.0, 0.68, 0.11) : vec3(0.37, 0.80, 0.60); vec2 o = vec2(hash(g + 4.0), hash(g + 8.0)) * 0.24 - 0.12; float r = 0.05 + 0.05 * hash(g + 2.0); c = mix(a, q, sa(min(length(f - o) - r, length(f - o - vec2(r * 1.2, r)) - r * 0.35))); }
	else if (pat == 20) { vec2 h = p / vec2(1.4, 0.26); h.x += hash(vec2(floor(h.y), 1.0)); vec2 i = abs(fract(h) - 0.5) * vec2(1.4, 0.26); c = mix(a, b, 0.35 * step(0.6, hash(floor(h)))); c = mix(c, k, max(sa(0.694 - i.x), sa(0.124 - i.y))); }
	else if (pat == 21) c = mix(a, b, mod(floor(p.x / 0.42) + floor(p.y / 0.42), 2.0));
	else if (pat == 22) { vec2 i = abs(fract(p / 0.36) - 0.5) * 0.36; c = mix(a, b, max(sa(0.172 - i.x), sa(0.172 - i.y))); }
	else if (pat == 23) { vec2 h = floor(p / 0.045); c = mix(a, b, step(0.80, hash(h))); c = mix(c, k, step(0.90, hash(h + 7.0))); }
	else if (pat == 24) { vec2 h = p / vec2(0.62, 0.42); h.x += 0.5 * mod(floor(h.y), 2.0); vec2 i = abs(fract(h) - 0.5) * vec2(0.62, 0.42); c = mix(a, b, 0.7 * step(0.6, hash(floor(h)))); c = mix(c, k, sa(min(0.31 - i.x, 0.21 - i.y) - 0.014)); }
	else if (pat == 25) { vec2 h = fract(p / 0.30) - 0.5; vec2 o = (vec2(hash(floor(p / 0.30)), hash(floor(p / 0.30) + 3.0)) - 0.5) * 0.5; h = (h - o) * 0.30; float d = min(abs(h.x - h.y * 0.35), abs(h.x + h.y * 0.35)) - 0.010; c = mix(a, b, sa(max(d, max(-h.y, h.y - 0.07)))); }
	else if (pat == 26) { vec2 i = abs(fract(p / 0.7) - 0.5) * 0.7; c = mix(a, b, sa(0.338 - max(i.x, i.y))); vec2 h = floor(p / 0.17); vec2 fh = (fract(p / 0.17) - 0.5) * 0.17; c = mix(c, k, sa(length(fh) - 0.012) * step(0.72, hash(h))); }
	c *= shade; if (light_amt > 0.0) c *= 1.0 + light_amt * (0.5 * sa(length((p - light_at) * vec2(1.0, 1.0)) - 0.95) + 0.5 * sa(length(p - light_at) - 0.6));
	base = lin_(c); pool = lamps(VERTEX, NORMAL, INV_VIEW_MATRIX); dark = shade_of(base) + pool_step(base, pool); ALBEDO = base; EMISSION = dark;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) { float m = sun_edge(ATTENUATION) * step(-0.2, dot(NORMAL, LIGHT)); SPECULAR_LIGHT += step_up_(mix(dark, lit_by(base, pool), m), dark); }
	if (!LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += beam_step(base, pool, beam_edge(ATTENUATION) * smoothstep(0.0, 0.12, dot(NORMAL, LIGHT)));
}
