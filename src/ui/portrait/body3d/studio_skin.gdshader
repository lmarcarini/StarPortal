shader_type spatial;
// A photographed face (PersonStudioLook). The paint and the marks are person_skin.gdshader's; folds
// and the scar are also raised and sunk, so that the lamp catches them.
render_mode ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"

uniform sampler2D paint : hint_default_white, filter_linear_mipmap;
uniform sampler2D marks : hint_default_black, filter_linear_mipmap;
uniform vec3 tones[8];
uniform vec3 hair : source_color = vec3(0.1);
uniform float stubble = 0.0;
uniform float lips = 0.5;
uniform float folds = 0.0;
uniform float tired = 0.0;
uniform float scar = 0.0;

varying vec3 inks; // lips, stubble, scar

float height(vec2 uv) {
	vec3 mark = texture(marks, uv).rgb;
	return mark.b * scar * 0.0007 - mark.r * folds * 0.0016 - mark.g * tired * 0.0016;
}

// The normal turned by the slope of `height` over the screen.
vec3 bumped(vec3 normal, vec3 at, vec2 uv) {
	vec3 across = dFdx(at);
	vec3 down = dFdy(at);
	vec3 r1 = cross(down, normal);
	vec3 r2 = cross(normal, across);
	float area = dot(across, r1);
	float h = height(uv);
	vec3 slope = sign(area) * ((height(uv + dFdx(uv)) - h) * r1 + (height(uv + dFdy(uv)) - h) * r2);
	return normalize(abs(area) * normal - slope);
}

float grain(vec2 at) {
	return fract(sin(dot(floor(at), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 seen = texture(paint, UV).rgb;
	vec3 mark = texture(marks, UV).rgb * vec3(folds, tired, scar);
	NORMAL = bumped(NORMAL, VERTEX, UV);
	lift = (seen.r - 0.5) * 0.75 - (1.0 - COLOR.r) * 0.16 - mark.r * 0.12 - mark.g * 0.09;
	inks = vec3(seen.g, seen.b * stubble * (0.5 + 0.5 * grain(UV * 330.0)), mark.b);
	ALBEDO = vec3(1.0);
	EMISSION = edge(NORMAL, VIEW);
}

void light() {
	float at = stepped(brightness(dot(NORMAL, LIGHT), ATTENUATION));
	vec3 colour = mix(tones[int(at)], tones[min(int(at) + 1, 7)], fract(at));
	colour = mix(colour, colour * vec3(0.95, 0.5, 0.5), inks.x * lips * 0.8);
	// Blended as the drawn portrait blends its pixels, before the screen's curve.
	vec3 grown = mix(pow(colour, vec3(0.4545)), pow(hair, vec3(0.4545)), min(inks.y * 0.7, 0.3));
	colour = pow(grown, vec3(2.2));
	colour = mix(colour, tones[7] * vec3(1.05, 0.9, 0.86), inks.z * 0.6);
	DIFFUSE_LIGHT += colour;
}
