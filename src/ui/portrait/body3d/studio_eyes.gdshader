shader_type spatial;
// A photographed eye (PersonStudioLook), with one glint toward the lamp.
render_mode ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"
#include "res://src/ui/portrait/body3d/person_iris.gdshaderinc"

// Where a live eye looks (LivePortrait): right and down in the picture, in radii of the iris.
uniform vec2 look = vec2(0.0);

void fragment() {
	seen_tone = eye_tone(UV - look);
	ALBEDO = vec3(1.0);
	EMISSION = ambient(seen_tone, NORMAL, VIEW);
	EMISSION += vec3(0.85) * smoothstep(0.21, 0.16, length(UV + vec2(0.30, 0.33)));
}

void light() {
	DIFFUSE_LIGHT += seen_tone * LIGHT_COLOR * lit(dot(NORMAL, LIGHT), ATTENUATION, 0.8) * 0.42;
}
