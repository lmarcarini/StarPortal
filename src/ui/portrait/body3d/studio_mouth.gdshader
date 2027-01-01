shader_type spatial;
// The teeth and the tongue of a live portrait (FaceMouth), in the colours of their points, in the shade
// of the lips.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"

void fragment() {
	seen_tone = COLOR.rgb;
	ALBEDO = vec3(1.0);
	EMISSION = ambient(seen_tone, NORMAL, VIEW);
}

void light() {
	DIFFUSE_LIGHT += seen_tone * LIGHT_COLOR * lit(dot(NORMAL, LIGHT), ATTENUATION, 1.0) * 0.42;
}
