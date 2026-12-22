// A Drone set's sea, lake or river (DroneWaterMesh): its own colour looked down on, the sky's
// at a low angle, with ripples the wind moves; in the cold, floes of ice lie on it.
// Bible: docs/content/act1-locations.md section 6 (way 1, paths and water)
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 tint : source_color = vec3(0.2, 0.34, 0.44);
uniform vec3 sky : source_color = vec3(0.6);
uniform float ice : hint_range(0.0, 1.0) = 0.0;
uniform vec2 wind = vec2(2.0, 0.0);

varying vec3 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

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
	vec2 at = world_at.xz;
	vec3 look = normalize(CAMERA_POSITION_WORLD - world_at);
	float away = length(CAMERA_POSITION_WORLD - world_at);
	vec2 drift = wind * TIME * 0.25;
	// Ripples are drawn longer across the view far off, where single ones are too small.
	float near_ripple = noise(at * 1.1 - drift) * 0.5 + noise(at * 2.7 - drift * 1.7) * 0.5;
	float swell = noise(at * 0.09 - drift * 0.12) * 0.6 + noise(at * 0.021 - drift * 0.03) * 0.4;
	float ripple = mix(near_ripple, swell, smoothstep(25.0, 160.0, away)) - 0.5;
	float glance = pow(1.0 - clamp(look.y + ripple * 0.12, 0.0, 1.0), 3.0);
	vec3 colour = mix(tint, sky, clamp(glance * 0.7, 0.0, 0.8));
	colour *= 1.0 + ripple * 0.35;
	float floes = noise(at * 0.13) * 0.65 + noise(at * 0.41 + 7.0) * 0.35;
	float floe = ice * smoothstep(0.5, 0.54, floes);
	ALBEDO = mix(colour, mix(vec3(0.86, 0.9, 0.94), sky, 0.25), floe);
}
