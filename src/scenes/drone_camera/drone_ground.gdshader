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

void fragment() {
	vec2 uv = ground_at.xz * tile;
	float level = relief_height > 0.0 ? clamp(ground_at.y / relief_height, 0.0, 1.0) : 0.0;
	float top = max(smoothstep(0.45, 0.95, level), 1.0 - smoothstep(0.62, 0.82, upright));
	vec3 texture_detail = mix(detail_of(ground_colour, uv), detail_of(top_colour, uv), top);
	ALBEDO = COLOR.rgb * mix(vec3(1.0), texture_detail, detail);
	NORMAL_MAP = mix(texture(ground_normal, uv).rgb, texture(top_normal, uv).rgb, top);
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = 0.95;
}
