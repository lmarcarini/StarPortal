// A Drone set's ground: the vertex colours (DroneTerrainRules) carry the hue, and a CC0 texture
// (DroneGroundSurfaces) adds its detail and bumps. The texture is divided by its own average,
// so it varies the colour without changing it. Peaks and steep slopes wear the top surface.
// Two scales of the same texture are mixed so the tiling does not show from the air.
// Bible: docs/content/act1-locations.md section 6 (way 1, terrain)
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D ground_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Texture repeats per metre.
uniform float tile = 0.28;
// The set's relief height (0: flat ground has no peaks).
uniform float relief_height = 0.0;
// How strongly the texture varies the colour.
uniform float detail : hint_range(0.0, 1.0) = 0.9;
// Shadows of the drifting clouds (drone_cloud.gdshader): how dark, and the wind (m/s).
uniform float cloud_shadow : hint_range(0.0, 1.0) = 0.0;
uniform vec2 wind = vec2(0.0);
// The path leading away (DroneCourse; the two must work out the same line): its origin, the way
// it runs, its sway and wave, its half width and widening, and where it begins and ends.
uniform float path_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 path_colour : source_color = vec3(0.5);
uniform vec2 path_origin = vec2(0.0);
uniform vec2 path_ahead = vec2(1.0, 0.0);
uniform vec2 path_sway = vec2(5.0, 47.0);
uniform vec2 path_width = vec2(2.0, 0.0);
uniform vec2 path_ends = vec2(0.0, 400.0);
uniform bool path_paved = false;
// Infected patches (DroneHazardLayer): x, z and radius of each, and how many there are.
uniform vec3 patches[8];
uniform int patch_count = 0;
// The dead ground of a patch and its veins (DroneBlightLook).
uniform vec3 rot_colour : source_color = vec3(0.1);
uniform vec3 vein_colour : source_color = vec3(0.6, 0.18, 0.18);

varying vec3 ground_at;
varying float upright;

void vertex() {
	ground_at = VERTEX;
	upright = NORMAL.y;
}

vec3 detail_of(sampler2D colour, vec2 uv) {
	vec3 mean = max(textureLod(colour, vec2(0.5), 12.0).rgb, vec3(0.02));
	vec3 near = texture(colour, uv).rgb;
	vec3 far = texture(colour, uv * 0.21 + vec2(0.37, 0.71)).rgb;
	return mix(near, far, 0.35) / mean;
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

// How much of the path shows here: ragged edges, worn away in places.
float path_at(vec2 at, out float shade) {
	vec2 offset = at - path_origin;
	float along = dot(offset, path_ahead);
	float aside = dot(offset, vec2(-path_ahead.y, path_ahead.x));
	float turn = along / path_sway.y;
	float centre = path_sway.x * (sin(turn) + 0.4 * sin(turn * 2.3));
	float slope = path_sway.x / path_sway.y * (cos(turn) + 0.92 * cos(turn * 2.3));
	float across = (aside - centre) / sqrt(1.0 + slope * slope);
	float half_width = path_width.x + path_width.y * abs(along);
	float inside = half_width - abs(across) + (noise(at * 0.9) - 0.5) * half_width * 0.6;
	float shown = smoothstep(-0.25, 0.35 + along * 0.004, inside);
	shown *= smoothstep(path_ends.x, path_ends.x + 6.0, along);
	shown *= 1.0 - smoothstep(path_ends.y * 0.8, path_ends.y, along);
	shade = 1.0;
	if (path_paved) {
		vec2 slab = vec2(along / 1.05, across / 0.85 + 0.5);
		slab.x += 0.5 * mod(floor(slab.y), 2.0);
		vec2 gap = abs(fract(slab) - 0.5);
		float joint = smoothstep(0.43, 0.49, max(gap.x, gap.y));
		float near = 1.0 - smoothstep(20.0, 60.0, along);
		shade = mix(1.0, (0.86 + 0.28 * hash(floor(slab))) * (1.0 - 0.35 * joint), near);
		shown *= smoothstep(0.34, 0.56, noise(at * 0.31 + 4.0) * 0.7 + noise(at * 1.3) * 0.3);
	}
	return shown * path_strength;
}

// Rot creeping out from each infected patch: x how black the ground is, y how much of a vein
// shows. Veins branch outward and run past the rot's ragged edge.
vec2 rot_at(vec2 at) {
	vec2 most = vec2(0.0);
	for (int index = 0; index < patch_count; index++) {
		vec2 off = at - patches[index].xy;
		float out_by = length(off) / patches[index].z;
		if (out_by > 2.2) {
			continue;
		}
		vec2 warped = off + 0.55 * vec2(noise(at * 1.7), noise(at * 1.7 + 9.0));
		float turn = atan(warped.y, warped.x);
		float edge = out_by + (noise(at * 1.3) - 0.5) * 0.7 + (noise(at * 4.0) - 0.5) * 0.25;
		float rot = 1.0 - smoothstep(0.75, 1.05, edge);
		float vein = 0.0;
		for (int split = 0; split < 3; split++) {
			float arms = 5.0 * exp2(float(split));
			float bend = (noise(at * 1.1 + float(split) * 7.0) - 0.5) * 2.4;
			float gap = abs(fract(turn * arms / TAU + bend) - 0.5) * TAU * length(off) / arms;
			float from = smoothstep(0.25 * float(split), 0.25 * float(split) + 0.2, out_by);
			vein = max(vein, from * (1.0 - smoothstep(0.03, 0.09, gap)));
		}
		vein *= 1.0 - smoothstep(1.1, 1.9, edge);
		most = max(most, vec2(rot, vein));
	}
	return most;
}

void fragment() {
	vec2 uv = ground_at.xz * tile;
	float level = relief_height > 0.0 ? clamp(ground_at.y / relief_height, 0.0, 1.0) : 0.0;
	float top = max(smoothstep(0.45, 0.95, level), 1.0 - smoothstep(0.62, 0.82, upright));
	vec3 texture_detail = mix(detail_of(ground_colour, uv), detail_of(top_colour, uv), top);
	vec3 ground = COLOR.rgb;
	if (path_strength > 0.0) {
		float shade = 1.0;
		float shown = path_at(ground_at.xz, shade);
		ground = mix(ground, path_colour * shade, shown);
	}
	if (cloud_shadow > 0.0) {
		vec2 cloud = (ground_at.xz - wind * 1.6 * TIME) / 130.0;
		float cover = noise(cloud) * 0.65 + noise(cloud * 2.6 + 3.0) * 0.35;
		ground *= 1.0 - cloud_shadow * smoothstep(0.56, 0.7, cover);
	}
	ALBEDO = ground * mix(vec3(1.0), texture_detail, detail);
	if (patch_count > 0) {
		vec2 rot = rot_at(ground_at.xz);
		ALBEDO = mix(ALBEDO, rot_colour * (0.6 + noise(ground_at.xz * 6.0)), rot.x * 0.93);
		ALBEDO = mix(ALBEDO, vein_colour, rot.y * 0.85);
	}
	NORMAL_MAP = mix(texture(ground_normal, uv).rgb, texture(top_normal, uv).rgb, top);
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = 0.95;
}
