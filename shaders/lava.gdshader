shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// The glass of the lava lamp. Blobs are drawn on the plane through the middle that faces you, and are kept
// narrower than the glass at every height, so they can never leave it.
#include "res://shaders/toon.gdshaderinc"
uniform vec3 liquid : source_color = vec3(0.45, 0.22, 0.85);
uniform vec3 wax : source_color = vec3(1.0, 0.42, 0.70);
uniform vec3 hot : source_color = vec3(1.0, 0.85, 0.45);
uniform float y0 = 0.112; uniform float y1 = 0.374; uniform float r0 = 0.046; uniform float r1 = 0.040; uniform float belly = 0.028;
varying vec3 at; varying vec3 side_v;
float rad(float y) { float k = clamp((y - y0) / (y1 - y0), 0.0, 1.0); return mix(r0, r1, k) + belly * pow(sin(PI * pow(k, 0.72)), 0.9); }
void vertex() { at = VERTEX; vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; side_v = normalize(vec3(cam.z, 0.0, -cam.x) + vec3(0.00001)); }
float smin_(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
void fragment() {
	float x = dot(at, normalize(side_v)), y = at.y, R = rad(y), h = y1 - y0; float t = TIME;
	float d = (y - y0 - 0.026 - 0.006 * sin(x * 60.0 + t * 0.6)); d = min(d, y1 - 0.012 - y);
	for (int i = 0; i < 6; i++) {
		float f = float(i); float k = 0.5 - 0.5 * cos(t * (0.13 + 0.021 * f) + f * 2.1); float cy = mix(y0 + 0.012, y1 - 0.022, k); float r = (0.013 + 0.005 * sin(f * 2.7 + 1.0)) * (0.90 + 0.10 * sin(t * 0.7 + f));
		float room = max(rad(cy) - r * 1.25 - 0.006, 0.0); float cx = room * sin(t * 0.17 + f * 2.4) * 0.8; float st = 1.0 + 0.30 * abs(sin(t * (0.13 + 0.021 * f) + f * 2.1));
		d = smin_(d, (length(vec2(x - cx, (y - cy) / st)) - r), 0.014);
	}
	d = max(d, abs(x) - R + 0.006);
	float w = fwidth(d) * 0.8 + 0.0002; float in_ = 1.0 - smoothstep(-w, w, d); float ink = 1.0 - smoothstep(0.0011 - w, 0.0011 + w, abs(d));
	float up = (y - y0) / h;
	vec3 c = mix(liquid * 1.25, liquid * 0.62, smoothstep(0.0, 1.0, up)); vec3 b = mix(hot, wax, smoothstep(0.05, 0.55, up)); b = mix(b, vec3(1.0), 0.35 * (1.0 - smoothstep(-0.0065 - w, -0.0065 + w, d + 0.10 * (x + 0.012))));
	c = mix(c, b, in_); c = mix(c, INK, ink * 0.85);
	float e = abs(x) / R; float ew = fwidth(e); c = mix(c, vec3(1.0), 0.80 * (1.0 - smoothstep(0.05 - ew, 0.05 + ew, abs(x / R + 0.66))) * step(0.12, up) * step(up, 0.80)); c = mix(c, vec3(1.0), 0.7 * (1.0 - smoothstep(0.022, 0.022 + ew, abs(x / R + 0.50))) * step(0.40, up) * step(up, 0.72));
	c = mix(c, INK, smoothstep(0.90 - ew, 0.90 + ew, e));
	ALBEDO = c * mix(vec3(1.0), scene_tint, 0.3);
}
