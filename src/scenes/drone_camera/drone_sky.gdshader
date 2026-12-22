// A Drone set's sky (DroneSetRenderer): the horizon's colour, which is also the colour the land
// fades into, deepening to the top; the glow of the sun; banks of cloud standing far off along
// the horizon; and stars where there is no air. It does not move, so the engine draws its light
// once (the clouds overhead, drone_cloud.gdshader, do move).
// Bible: docs/content/act1-locations.md section 6 (way 1, sky)
shader_type sky;

uniform vec3 top_colour : source_color = vec3(0.2, 0.3, 0.5);
uniform vec3 horizon_colour : source_color = vec3(0.6);
uniform vec3 cloud_colour : source_color = vec3(0.8);
uniform vec3 sun_colour : source_color = vec3(1.0);
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform float sun_strength = 1.0;
// How much of the horizon the far banks cover (0 none), and how many stars show.
uniform float banks : hint_range(0.0, 1.0) = 0.0;
uniform float stars : hint_range(0.0, 1.0) = 0.0;
uniform float seed_offset = 0.0;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float billows(vec3 p) {
	return noise(p) * 0.5 + noise(p * 2.1) * 0.27 + noise(p * 4.3) * 0.15 + noise(p * 8.9) * 0.08;
}

void sky() {
	vec3 look = EYEDIR;
	float height = max(look.y, 0.0);
	vec3 colour = mix(horizon_colour, top_colour, pow(smoothstep(0.0, 0.85, height), 0.62));
	float facing = max(dot(look, normalize(to_sun)), 0.0);
	colour += sun_colour * sun_strength * (pow(facing, 10.0) * 0.16 + pow(facing, 900.0) * 1.2);
	if (stars > 0.0) {
		vec3 cell = floor(look * 170.0);
		float star = step(0.9965, hash(cell + 3.0));
		float dot_size = 1.0 - smoothstep(0.1, 0.45, length(fract(look * 170.0) - 0.5));
		colour += vec3(star * dot_size * stars * (0.3 + 0.7 * hash(cell + 9.0)))
				* smoothstep(0.02, 0.25, height);
	}
	if (banks > 0.0) {
		vec3 at = vec3(normalize(look.xz + vec2(1e-5)) * 4.2, height * 15.0 + seed_offset).xzy;
		float tall = 0.09 + 0.26 * banks * noise(at * vec3(0.55, 0.0, 0.55) + seed_offset);
		float body = billows(at) + 0.5 * banks - 0.75 * smoothstep(0.0, tall, height);
		float cloud = smoothstep(0.42, 0.56, body);
		float lit = clamp(0.55 + (body - billows(at + vec3(0.0, 0.9, 0.0))) * 1.1
				+ height * 1.5, 0.0, 1.0);
		vec3 bank = mix(mix(cloud_colour, top_colour, 0.55), mix(cloud_colour, vec3(1.0), 0.5), lit);
		// The foot of a bank sinks into the haze on the horizon.
		cloud *= 0.92 * smoothstep(0.0, 0.05, height);
		colour = mix(colour, bank, cloud);
	}
	COLOR = colour;
}
