shader_type spatial;
// The eyes of a photographed figure of another people (PersonStudioLook), with one glint.
render_mode ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"
#include "res://src/ui/portrait/body3d/alien_eye.gdshaderinc"

// Where a live eye looks (LivePortrait): right and down in the picture, in radii of the iris.
uniform vec2 look = vec2(0.0);

void fragment() {
	seen_tone = eye_tone(UV - look) * mix(0.45, 1.0, COLOR.r);
	ALBEDO = vec3(1.0);
	EMISSION = ambient(seen_tone, NORMAL, VIEW) + seen_tone * glow;
	EMISSION += vec3(0.9) * smoothstep(0.24, 0.17, length(UV + vec2(0.36, 0.38)));
	EMISSION += vec3(0.10, 0.12, 0.15) * smoothstep(0.9, 0.4, length(UV - vec2(0.25, 0.42)));
}

void light() {
	DIFFUSE_LIGHT += seen_tone * LIGHT_COLOR * lit(dot(NORMAL, LIGHT), ATTENUATION, 0.8) * 0.5;
}
