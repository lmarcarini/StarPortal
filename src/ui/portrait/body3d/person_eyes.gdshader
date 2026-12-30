shader_type spatial;
// A person's eyes (PersonMesh).

#include "res://src/ui/portrait/body3d/person_colour.gdshaderinc"
#include "res://src/ui/portrait/body3d/person_iris.gdshaderinc"

void fragment() {
	ALBEDO = written(eye_tone(UV));
	ROUGHNESS = 0.25;
}
