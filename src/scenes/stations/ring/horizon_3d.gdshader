// The event horizon in 3D (M5-03): a disc in the Ring's hole. `amount` (0 to 1) grows it
// from the centre; `burst` (the opening surge, 0 to 1) pushes the surface out toward the
// camera, and as it settles a ripple ring runs out across the surface; `time` animates the
// layered noise ripples (frozen with reduced motion). Bright core, deeper blue at the rim.
// The surface is gradient noise in rotated octaves with sharp ridged caustics, worked out per
// pixel (radius from UV too), so it stays crisp at any size (owner fix 2026-11-28: the old
// value noise read as low resolution).
// Bible: docs/content/interface-reference.md section 7
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque;

uniform float amount = 1.0;
uniform float burst = 0.0;
uniform float settle = 0.0;
uniform float time = 0.0;
uniform float surge_depth = 1.1;
uniform vec3 tint : source_color = vec3(0.247, 0.663, 0.961);
uniform vec3 deep : source_color = vec3(0.04, 0.16, 0.42);
uniform vec3 alarm : source_color = vec3(0.898, 0.325, 0.239);
uniform float hostile = 0.0;

varying float radial;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453);
}

// Gradient noise, -1 to 1: smooth, with no square cells.
float gnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(hash2(i), f);
	float b = dot(hash2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(hash2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(hash2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Layered, drifting noise, 0 to 1, [param octaves] octaves each rotated: no rotational
// symmetry, no grid.
float layered(vec2 p, float t, int octaves) {
	const mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 q = p * 6.0;
	float n = 0.0;
	float w = 0.5;
	for (int k = 0; k < octaves; k++) {
		vec2 drift = vec2(sin(t * 0.31 + float(k) * 1.7), cos(t * 0.23 + float(k) * 2.3)) * 0.6;
		n += w * gnoise(q + drift + n * 1.2);
		q = turn * q * 2.03;
		w *= 0.5;
	}
	return clamp(n * 0.9 + 0.5, 0.0, 1.0);
}

float water(vec2 p, float t) {
	return layered(p, t, 6);
}

// Thin bright ridges where the noise crosses its middle: light caught on ripples.
float caustics(vec2 p, float t) {
	float n = layered(p * 0.9 + vec2(5.2, 1.3), t * 1.1, 3);
	return pow(1.0 - abs(2.0 * n - 1.0), 14.0);
}

// The ripple ring that runs outward as the surge settles (settle 0 to 1).
float ring_wave(float r) {
	if (settle <= 0.0 || settle >= 1.0) {
		return 0.0;
	}
	float front = settle * 1.1;
	return exp(-pow((r - front) * 9.0, 2.0)) * (1.0 - settle);
}

void vertex() {
	radial = length(VERTEX.xy);
	VERTEX.xy *= amount;
	float bulge = burst * (1.0 - radial * radial) * surge_depth;
	float ripple = (water(VERTEX.xy, time) - 0.5) * 0.08 * amount;
	VERTEX.z += bulge + ripple + ring_wave(radial) * 0.35;
}

void fragment() {
	vec2 p = UV - 0.5;
	float r = min(length(p) * 2.0, 1.0);
	float n = water(p, time);
	float fine = water(p * 2.7 + 3.1, time * 1.3);
	float core = pow(max(0.0, 1.0 - r), 1.8);
	vec3 base = mix(deep, tint, smoothstep(1.0, 0.15, r));
	base = mix(base, mix(deep, alarm, 0.8), hostile);
	vec3 col = base * (0.15 + 1.5 * n * n + 0.45 * fine) + vec3(0.75, 0.9, 1.0) * core * 0.5;
	col += vec3(0.7, 0.9, 1.0) * caustics(p, time) * (0.25 + 0.35 * core);
	col += vec3(0.6, 0.85, 1.0) * ring_wave(r) * 0.9;
	col = mix(col, vec3(0.92, 0.97, 1.0), burst * 0.6);
	ALBEDO = col * 0.55;
	ALPHA = smoothstep(1.0, 0.985, r);
}
