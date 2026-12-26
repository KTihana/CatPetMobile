// One way of catching light for everything in the world.
// Shadow colour is drawn first; the sun's pass then adds the step up to the lit colour, so real cast shadows stay crisp.
global uniform vec3 toon_light;      // warm multiplier where the sun lands
global uniform vec3 toon_shade;      // cool multiplier in shadow
global uniform vec3 toon_rim;
global uniform vec3 toon_beam;       // extra warmth where light falls through a window
global uniform vec3 scene_tint;
const vec3 INK = vec3(0.0044, 0.0030, 0.0070);          // #0e0a14, linear
vec3 lin_(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 srgb_(vec3 c) { return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)); }
float aa(float d, float e) { float w = max(fwidth(d) * 0.75, 0.0008); return smoothstep(e - w, e + w, d); }
vec3 shade_of(vec3 a) { return a * toon_shade * scene_tint; }
vec3 lit_of(vec3 a) { return a * toon_light * scene_tint; }
// little diagonal pen strokes, fixed to the page
float hatch(vec2 frag, float amount) { float s = abs(fract((frag.x + frag.y * 0.92) / 13.0 + 0.10 * sin(frag.y * 0.05)) - 0.5); return (1.0 - smoothstep(0.05, 0.13, s)) * amount; }
// what the sun pass has to add so that shadow + added = wanted (the phone renderer adds in screen colour)
vec3 step_up_(vec3 want, vec3 have) { return max(lin_(max(srgb_(want) - srgb_(have), vec3(0.0))), vec3(0.0)); }
global uniform int lamp_n;           // how many are lit; 0 costs nothing
global uniform vec4 lamp_p0; global uniform vec4 lamp_c0;
global uniform vec4 lamp_p1; global uniform vec4 lamp_c1;
global uniform vec4 lamp_p2; global uniform vec4 lamp_c2;
global uniform vec4 lamp_p3; global uniform vec4 lamp_c3;
global uniform vec4 lamp_p4; global uniform vec4 lamp_c4;
global uniform vec4 lamp_p5; global uniform vec4 lamp_c5;
global uniform vec4 lamp_p6; global uniform vec4 lamp_c6;
global uniform vec4 lamp_p7; global uniform vec4 lamp_c7;
// moonlight steps back when a lamp is on, so the room stays golden
float moon_rest() { return lamp_n < 1 ? 1.0 : 1.0 - 0.80 * clamp(lamp_c0.a * 1.3, 0.0, 1.0) * smoothstep(0.95, 0.55, toon_light.r); }
float top_(vec3 c) { return max(c.r, max(c.g, c.b)); }
// Adds coloured light to a light that is already there: the colour moves towards it, the brightness only as far as room allows.
// So white fur and cream paint take on the colour and never burn out.
vec3 blend_(vec3 have, vec3 more, float room) {
	float m = top_(more); if (m < 0.0005) return have;
	float h = top_(have); vec3 q = have + more; return q * ((h + room * (1.0 - exp(-m / room))) / top_(q));
}
// the light have, with the lamp pool (from lamps()) in it. Near a lamp the blue of the night gives way.
vec3 with_lamps(vec3 have, vec3 pool) {
	float m = top_(pool); if (m < 0.0005) return have;
	have *= mix(vec3(1.0), vec3(1.0, 0.92, 0.70), (1.0 - exp(-2.2 * m)) * smoothstep(0.0, 0.30, have.b - have.r));
	return blend_(have, pool, max(0.98 - top_(have), 0.07));
}
vec3 lit_by(vec3 a, vec3 pool) { return a * with_lamps(toon_light * scene_tint, pool); }
vec3 beam_step(vec3 base, vec3 pool, float k) { vec3 l = with_lamps(toon_light * scene_tint, pool); return step_up_(base * blend_(l, toon_beam * k * moon_rest(), 0.13), base * l); }
vec3 step_up(vec3 want, vec3 have) { return lin_(srgb_(want) - srgb_(have)); }
// Squeezes what is under 3 cm, or through the floor, into a thin layer on it (heights in the skeleton)
float settle(float y) { return y < 0.03 ? max(0.03 + (y - 0.03) * 0.2, 0.002) : y; }
// The edge of a cast shadow: as crisp as the shadow map allows without showing its squares
float sun_edge(float a) { return smoothstep(0.22, 0.78, a); }
float beam_edge(float a) { return smoothstep(0.15, 0.75, a); }
// Lamps in the room: up to eight soft pools of coloured light. No real lights, so no shadow faults.
vec3 lamp_(vec4 at, vec4 col, vec3 w, vec3 n, float hand) {
	vec3 d = at.xyz - w; float l = length(d); float k = 1.0 - l / at.w + hand;
	if (k <= 0.0) return vec3(0.0);
	k = min(k, 1.0); float pool = 0.88 * k * k * (1.7 - 0.7 * k) + 0.06 * smoothstep(0.30, 0.60, k) + 0.06 * smoothstep(0.58, 0.88, k);      // fades out with no rim; two breaths of a step inside
	return col.rgb * (col.a * pool * (0.50 + 0.50 * smoothstep(-0.20, 0.35, dot(n, d) / max(l, 0.001))));
}
// the lamp light that falls on a point. at and n as fragment() has them (seen from the camera)
vec3 lamps(vec3 at, vec3 n, mat4 inv_view) {
	if (lamp_n < 1) return vec3(0.0);
	vec3 w = (inv_view * vec4(at, 1.0)).xyz; n = mat3(inv_view) * n;
	float h = 0.016 * sin(w.x * 6.0 + 2.0 * sin(w.y * 3.7) + w.z * 4.0) + 0.010 * sin(w.y * 11.0 - w.z * 8.0 + w.x * 3.0);
	vec3 s = lamp_(lamp_p0, lamp_c0, w, n, h);
	if (lamp_n > 1) s += lamp_(lamp_p1, lamp_c1, w, n, h);
	if (lamp_n > 2) s += lamp_(lamp_p2, lamp_c2, w, n, h);
	if (lamp_n > 3) s += lamp_(lamp_p3, lamp_c3, w, n, h);
	if (lamp_n > 4) s += lamp_(lamp_p4, lamp_c4, w, n, h);
	if (lamp_n > 5) s += lamp_(lamp_p5, lamp_c5, w, n, h);
	if (lamp_n > 6) s += lamp_(lamp_p6, lamp_c6, w, n, h);
	if (lamp_n > 7) s += lamp_(lamp_p7, lamp_c7, w, n, h);
	return s;
}
// what a pool adds to a surface in shadow
vec3 pool_step(vec3 paint_, vec3 pool) { vec3 h = toon_shade * scene_tint; return paint_ * (with_lamps(h, pool) - h); }
