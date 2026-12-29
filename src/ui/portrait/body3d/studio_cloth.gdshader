shader_type spatial;
// A photographed uniform (PersonStudioLook); the paint and the vertex colours are
// person_cloth.gdshader's.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"

uniform sampler2D paint : hint_default_white, filter_linear_mipmap;
uniform vec3 top : source_color = vec3(0.3);
uniform vec3 legs : source_color = vec3(0.2);
uniform vec3 accent : source_color = vec3(0.5, 0.2, 0.1);
uniform vec3 second : source_color = vec3(0.8);
uniform vec3 leather : source_color = vec3(0.1);

void fragment() {
	vec3 seen = texture(paint, UV).rgb;
	vec3 colour = mix(mix(top, legs, COLOR.b), accent, seen.g);
	colour = mix(mix(colour, second, seen.b), leather, COLOR.g);
	float shade = min(seen.r * 2.0, 1.15);
	lift = -(1.0 - COLOR.r) * 0.25;
	ALBEDO = colour * shade * shade;
	EMISSION = edge(NORMAL, VIEW) * 0.7;
}

void light() {
	float at = stepped(brightness(dot(NORMAL, LIGHT), ATTENUATION));
	// PortraitTones' cloth: from 0.28 of the colour to 1.28, in steps, turning blue in shade.
	float much = pow(0.28 + at / 7.0, 2.2);
	DIFFUSE_LIGHT += much * mix(vec3(0.86, 0.95, 1.18), vec3(1.0), clamp(at / 5.0, 0.0, 1.0));
}
