// A collar is a stiff ring: whatever it lies on gives way. Fur and cloth are pinched in to the ring's inner radius (all in skeleton space).
uniform mat4 ring_inv;                       // skeleton space -> ring space (y along the neck)
uniform float ring_r = 0.0;                  // 0: no ring
uniform float ring_h = 0.03;                 // half height of the pinch
uniform float ring_low = 0.0;                 // how far a second, longer row reaches down at the front
vec3 cinch(vec3 v, float k) {
	if (ring_r <= 0.0 || k <= 0.0) return v;
	vec3 p = (ring_inv * vec4(v, 1.0)).xyz; float rho = length(p.xz);
	float over = rho - ring_r - max(max(p.y, -p.y - ring_low * (0.5 + 0.5 * p.z / max(rho, 0.001))) - ring_h, 0.0) * 1.3;
	if (over <= 0.0) return v;
	float pull = over * (1.0 - smoothstep(0.12, 0.26, rho - ring_r)) * k;
	return v + vec3(p.x, 0.0, p.z) * (-pull / rho) * mat3(ring_inv);
}
