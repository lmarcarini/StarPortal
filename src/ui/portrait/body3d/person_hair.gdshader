shader_type spatial;
// A person's hair, brows, lashes and beard, and what they wear on their face (PersonMesh). The vertex
// colour holds how light the lock is (red) and how dark it is inked (green).
render_mode cull_disabled;

#include "res://src/ui/portrait/body3d/person_colour.gdshaderinc"

uniform sampler2D strands : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 colour : source_color = vec3(0.1);
uniform float grain = 1.0;

void fragment() {
	float strand = texture(strands, UV * vec2(1.6, 0.55)).r;
	float light = COLOR.r * 1.2 * (1.0 - COLOR.g) * mix(1.0, mix(0.42, 1.62, strand), grain);
	ALBEDO = written(straight(colour) * light);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
}
