shader_type spatial;
// A figure of another people in a scene (PersonMesh).
render_mode cull_disabled;

#include "res://src/ui/portrait/body3d/person_colour.gdshaderinc"
#include "res://src/ui/portrait/body3d/alien_ink.gdshaderinc"

void fragment() {
	vec4 fine = texture(grain, UV * grain_size);
	vec3 colour = inked(patterned(COLOR, UV), fine) * mix(0.35, 1.0, COLOR.r);
	NORMAL = grained(NORMAL, VERTEX, UV, fine);
	ALBEDO = written(colour);
	EMISSION = written(colour) * glow;
	METALLIC = metal * 0.6;
	ROUGHNESS = mix(0.95, 0.35, shine * fine.a);
	SPECULAR = mix(0.2, 0.6, shine);
}
