shader_type spatial;
// The eyes of another people's figure in a scene (PersonMesh).

#include "res://src/ui/portrait/body3d/person_colour.gdshaderinc"
#include "res://src/ui/portrait/body3d/alien_eye.gdshaderinc"

void fragment() {
	vec3 colour = written(eye_tone(UV));
	ALBEDO = colour;
	EMISSION = colour * glow;
	ROUGHNESS = 0.15;
}
