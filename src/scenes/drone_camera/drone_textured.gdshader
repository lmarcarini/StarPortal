// A Drone set prop wearing a CC0 texture (DroneGroundSurfaces) over its own flat colour: the
// texture, divided by its average, varies the tint without changing it, and its normal map adds
// bumps. Projected from three sides in world space, so any primitive takes it without UVs.
// Bible: docs/content/act1-locations.md section 6 (way 1, props)
shader_type spatial;
render_mode specular_disabled;

uniform vec3 tint : source_color = vec3(0.5);
uniform sampler2D surface_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Texture repeats per metre.
uniform float tile = 0.5;
uniform float detail : hint_range(0.0, 1.0) = 0.9;

varying vec3 world_at;
varying vec3 world_normal;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 weights = pow(abs(world_normal), vec3(4.0));
	weights /= weights.x + weights.y + weights.z;
	vec3 at = world_at * tile;
	vec3 mean = max(textureLod(surface_colour, vec2(0.5), 12.0).rgb, vec3(0.02));
	vec3 colour = texture(surface_colour, at.zy).rgb * weights.x
		+ texture(surface_colour, at.xz).rgb * weights.y
		+ texture(surface_colour, at.xy).rgb * weights.z;
	vec3 bumps = texture(surface_normal, at.zy).rgb * weights.x
		+ texture(surface_normal, at.xz).rgb * weights.y
		+ texture(surface_normal, at.xy).rgb * weights.z;
	ALBEDO = tint * mix(vec3(1.0), colour / mean, detail);
	NORMAL_MAP = bumps;
	ROUGHNESS = 0.95;
}
