shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
// A flat cloud deck high over the Drone: soft fractal noise on the ground plane, thinned out
// by `cover` (0 clear, 1 solid), faded towards the horizon so the deck has no edge.
uniform vec4 cloud_color : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform float cover = 0.5;
uniform vec2 seed_offset = vec2(0.0);
// The set's wind in metres a second; the deck drifts with it, and so do its shadows on the
// ground (drone_ground.gdshader).
uniform vec2 wind = vec2(0.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = (world_pos.xz - wind * TIME) / 90.0 + seed_offset;
	float n = noise(p) * 0.55 + noise(p * 2.3) * 0.3 + noise(p * 5.1) * 0.15;
	float density = smoothstep(1.0 - cover, 1.0 - cover + 0.3, n);
	float fade = 1.0 - smoothstep(300.0, 780.0, length(world_pos.xz - CAMERA_POSITION_WORLD.xz));
	ALBEDO = cloud_color.rgb * (0.75 + 0.25 * n);
	ALPHA = density * fade * 0.95;
}
