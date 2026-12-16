// A kit model's surface (art/3d/nature, art/3d/village) recoloured to a Drone set's palette: the
// texture's brightness, divided by its own average, keeps its detail while the prop's colour
// (a world's leaves, its rock) sets the hue. Cut-out leaves keep their holes.
// Bible: docs/content/act1-locations.md section 6 (way 1, props)
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec3 tint : source_color = vec3(0.5);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// The texture's average colour over its solid pixels (DroneModels measures it).
uniform vec3 mean = vec3(0.5);
uniform float detail : hint_range(0.0, 1.0) = 0.85;
uniform float alpha_cut = 0.5;

void fragment() {
	vec4 colour = texture(albedo_texture, UV);
	vec3 luma = vec3(0.299, 0.587, 0.114);
	float shade = dot(colour.rgb, luma) / max(dot(mean, luma), 0.02);
	ALBEDO = clamp(tint * mix(1.0, shade, detail), 0.0, 1.0);
	ALPHA = colour.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ROUGHNESS = 0.9;
}
