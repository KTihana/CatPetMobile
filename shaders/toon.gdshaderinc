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
vec3 beam_step(vec3 base, float k) { vec3 l = lit_of(base); return step_up_(l * (vec3(1.0) + toon_beam * k) + toon_beam * k * 0.02, l); }
vec3 step_up(vec3 want, vec3 have) { return lin_(srgb_(want) - srgb_(have)); }
// Squeezes what is under 3 cm, or through the floor, into a thin layer on it (heights in the skeleton)
float settle(float y) { return y < 0.03 ? max(0.03 + (y - 0.03) * 0.2, 0.002) : y; }
