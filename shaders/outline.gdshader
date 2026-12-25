shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Dark contour: the same shape again, pushed outwards by a fixed width on screen.
uniform float width = 0.0036;
uniform bool smooth_custom = true;
uniform vec3 ink = vec3(0.0044, 0.0030, 0.0070);
varying float thin;
void vertex() {
	vec3 n = smooth_custom ? CUSTOM0.xyz : NORMAL;
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float size = (PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : -v.z) / abs(PROJECTION_MATRIX[1][1]) * 2.0;
	VERTEX += n * min(width * size, 0.045) / max(sc, vec3(0.0001));
}
void fragment() { ALBEDO = ink; }
