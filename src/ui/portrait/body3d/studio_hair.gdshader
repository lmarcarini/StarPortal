shader_type spatial;
// Photographed hair, brows, beard and what is worn on the face (PersonStudioLook); the vertex
// colours are person_hair.gdshader's.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"

uniform sampler2D strands : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tones[8];
uniform vec3 skin : source_color = vec3(0.6);
uniform float grain = 1.0;

varying float solid;

void fragment() {
	float strand = texture(strands, UV * vec2(2.0, 0.6)).r;
	if (COLOR.b < 0.95 && COLOR.b < strand * 0.9) {
		discard;
	}
	solid = mix(1.0, COLOR.a, grain);
	// Brows (green) are drawn dark.
	lift = (strand - 0.5) * 1.1 * grain - (1.0 - COLOR.r) * 0.2 - COLOR.g * 0.3;
	ALBEDO = vec3(1.0);
	EMISSION = edge(NORMAL, VIEW) * 0.8;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float at = stepped(brightness(facing, ATTENUATION));
	vec3 colour = mix(tones[int(at)], tones[min(int(at) + 1, 7)], fract(at));
	DIFFUSE_LIGHT += mix(skin * (0.2 + 0.7 * max(facing, 0.0) * ATTENUATION), colour, solid);
}
