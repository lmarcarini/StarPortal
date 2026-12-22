// A far sheet of dust, blown snow, mist or rain (DroneMotionMesh): soft noise carried along by
// the wind, thinning to nothing at every edge. Rain hangs from the clouds in slanting streaks.
// Bible: docs/content/act1-locations.md section 6 (way 1, things that move)
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec3 tint : source_color = vec3(0.7);
uniform float solid : hint_range(0.0, 1.0) = 0.5;
uniform vec2 size = vec2(150.0, 16.0);
uniform float speed = 3.0;
uniform float phase = 0.0;
uniform bool falls = false;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 at = UV * size;
	float sides = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	float shape;
	if (falls) {
		at.x += at.y * 0.18;
		shape = 0.45 + 0.55 * noise(vec2((at.x - speed * TIME) * 0.16 + phase, at.y * 0.012));
		shape *= smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.85, UV.y);
	} else {
		at.x -= speed * TIME;
		at.y += noise(vec2(at.x * 0.05 + phase, TIME * 0.2)) * size.y * 0.3;
		float puffs = noise(vec2(at.x * 0.035 + phase, at.y * 0.11)) * 0.6
				+ noise(vec2(at.x * 0.11 + phase, at.y * 0.3 + TIME * 0.15)) * 0.4;
		shape = smoothstep(0.3, 0.8, puffs + 0.25 * UV.y);
		shape *= smoothstep(0.05, 0.65, UV.y) * smoothstep(1.0, 0.86, UV.y);
	}
	ALBEDO = tint;
	ALPHA = shape * sides * solid;
}
