shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// The glass of the lava lamp. The wax lives on the plane through the lamp's axis that faces you, found by following
// the real line of sight, and every blob is made to fit the glass at its own height before it is drawn: it can never
// touch, cross or be cut off by the edge.
#include "res://shaders/toon.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.23, 0.10, 0.52);
uniform vec3 liquid : source_color = vec3(0.50, 0.24, 0.86);
uniform vec3 lamp : source_color = vec3(1.0, 0.52, 0.72);
uniform vec3 wax : source_color = vec3(1.0, 0.38, 0.62);
uniform vec3 hot : source_color = vec3(1.0, 0.80, 0.36);
uniform float power = 1.0;
uniform float y0 = 0.112; uniform float y1 = 0.374; uniform float r0 = 0.046; uniform float r1 = 0.040; uniform float belly = 0.028;
const float WALL = 0.0095;                   // clear liquid kept between wax and glass, more than the melting of two blobs can add
const vec2 SUN = vec2(-0.60, 0.80);
varying vec3 at; varying vec3 eye;
float rad(float y) { float k = clamp((y - y0) / (y1 - y0), 0.0, 1.0); return mix(r0, r1, k) + belly * pow(sin(PI * pow(k, 0.72)), 0.9); }
void vertex() { at = VERTEX; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
void melt(inout float d, inout vec2 g, float d2, vec2 g2, float k) { float h = clamp(0.5 + 0.5 * (d2 - d) / k, 0.0, 1.0); d = mix(d2, d, h) - k * h * (1.0 - h); g = mix(g2, g, h); }
void fragment() {
	vec3 n = normalize(vec3(eye.x, 0.0, eye.z) + vec3(0.00001)); vec3 v = at - eye; float s = -dot(n, eye) / min(dot(n, v), -0.00001); vec3 q = eye + v * s;
	vec2 p = vec2(dot(q, vec3(n.z, 0.0, -n.x)), q.y); float h = y1 - y0; float t = TIME * 0.8; float up = clamp((p.y - y0) / h, 0.0, 1.0);
	// a warm pool at the foot, a thin cushion under the cap
	vec2 e = vec2(p.x / (r0 - WALL * 0.6), (p.y - y0) / (0.027 + 0.004 * sin(t * 0.7))); float l = length(e); float d = (l - 1.0) * 0.024; vec2 g = normalize(e + vec2(0.00001));
	e = vec2(p.x / (r1 - WALL * 0.6), (p.y - y1) / 0.013); l = length(e); melt(d, g, (l - 1.0) * 0.011, normalize(e + vec2(0.00001)), 0.010);
	for (int i = 0; i < 7; i++) {
		float f = float(i); float w = 0.17 + 0.023 * f; float a = t * w + f * 2.17; float k = 0.5 - 0.5 * cos(a); k = k * k * (3.0 - 2.0 * k); float go = abs(sin(a));
		float r = 0.0085 + 0.0105 * fract(f * 0.618 + 0.35); float st = 1.0 + 0.34 * go; float ry = r * st;
		float cy = mix(y0 + 0.010, y1 - 0.016 - ry, k); float room = min(rad(cy), min(rad(cy - ry), rad(cy + ry))) - WALL; r = min(r, room);
		float cx = (room - r) * sin(t * 0.21 + f * 2.4); vec2 o = p - vec2(cx, cy); o.x += 0.0; vec2 m = vec2(o.x, o.y / st); float ll = length(m) + 0.000001;
		melt(d, g, (ll - r), normalize(vec2(m.x, m.y / st)), 0.013);
	}
	float w_ = fwidth(p.y) * 0.8 + fwidth(p.x) * 0.3 + 0.00005; float in_ = 1.0 - smoothstep(-w_, w_, d); float pen = max(0.0010, w_ * 0.9); float ink = 1.0 - smoothstep(pen - w_, pen + w_, abs(d));
	// liquid: lit from below in soft steps, brighter round the wax
	vec3 c = mix(liquid, deep, smoothstep(0.10, 0.95, up)); c = mix(c, lamp, power * (0.34 * step(up, 0.36 + 0.02 * sin(p.x * 90.0 + t)) + 0.26 * step(up, 0.20 + 0.02 * sin(p.x * 70.0 - t)))); c = mix(c, lamp, 0.26 * power * (1.0 - smoothstep(0.0055 - w_, 0.0055 + w_, d)));
	// wax: glowing low, rosy high, with a lit side, a shaded side and a wet spark
	vec3 b = mix(hot, wax, smoothstep(0.10, 0.70, up)); float side = dot(g, SUN); float skin = -d;
	b = mix(b, b * vec3(0.74, 0.46, 0.66), (1.0 - smoothstep(-0.30, -0.22, side)) * (1.0 - smoothstep(0.0048 - w_, 0.0048 + w_, skin)));
	b = mix(b, mix(b, vec3(1.0, 0.97, 0.86), 0.62), smoothstep(0.10, 0.18, side) * (1.0 - smoothstep(0.0058 - w_, 0.0058 + w_, skin)));
	b = mix(b, vec3(1.0), smoothstep(0.86, 0.90, side) * smoothstep(0.0020 - w_, 0.0020 + w_, skin) * (1.0 - smoothstep(0.0042 - w_, 0.0042 + w_, skin)));
	c = mix(c, b, in_); c = mix(c, INK * 3.0, ink * 0.88);
	for (int i = 0; i < 4; i++) { float f = float(i); float k = fract(t * (0.050 + 0.011 * f) + f * 0.37); vec2 o = vec2((rad(mix(y0, y1, k)) - WALL) * 0.75 * sin(f * 2.6 + t * 0.3), mix(y0 + 0.02, y1 - 0.01, k)); float bd = length(p - o) - 0.0013; c = mix(c, vec3(1.0, 0.92, 1.0), 0.75 * (1.0 - smoothstep(-w_, w_, bd)) * (1.0 - in_)); }
	// the glass itself: shine and an inked edge, from the true angle of the surface
	vec3 nn = normalize(NORMAL); float x = nn.x; float ew = fwidth(x) + 0.0005; c = mix(c, vec3(1.0), 0.72 * (1.0 - smoothstep(0.055 - ew, 0.055 + ew, abs(x + 0.68))) * step(0.12, up) * step(up, 0.80)); c = mix(c, vec3(1.0), 0.55 * (1.0 - smoothstep(0.022 - ew, 0.022 + ew, abs(x + 0.50))) * step(0.40, up) * step(up, 0.72));
	float f = abs(dot(nn, VIEW)); float fw = fwidth(f) + 0.0005; c = mix(c, c * vec3(0.55, 0.45, 0.75), 1.0 - smoothstep(0.42 - fw, 0.42 + fw, f)); c = mix(c, INK, 1.0 - smoothstep(0.24 - fw, 0.24 + fw, f));
	ALBEDO = c * mix(vec3(1.0), scene_tint, 0.3) * mix(0.55, 1.0, power);
}
