shader_type spatial;
// A person's face and hands (PersonMesh). The vertex colour holds how open the air is (red).

#include "res://src/ui/portrait/body3d/person_colour.gdshaderinc"
#include "res://src/ui/portrait/body3d/person_face.gdshaderinc"

void fragment() {
	ALBEDO = written(skin_tone(UV) * mix(0.5, 1.0, COLOR.r));
	ROUGHNESS = 0.65;
	SPECULAR = 0.3;
}
