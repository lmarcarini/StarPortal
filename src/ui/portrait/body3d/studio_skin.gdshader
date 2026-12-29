shader_type spatial;
// A photographed face (PersonStudioLook). The paint and the marks are person_skin.gdshader's; folds
// and the scar are also raised and sunk, so that the lamp catches them.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"

uniform sampler2D paint : hint_default_white, filter_linear_mipmap;
uniform sampler2D marks : hint_default_black, filter_linear_mipmap;
uniform vec3 tones[8];
uniform vec3 hair : source_color = vec3(0.1);
uniform float stubble = 0.0;
uniform float lips = 0.5;
// A woman's colour in the cheeks and dark lashes.
uniform float rouge = 0.0;
uniform float folds = 0.0;
uniform float tired = 0.0;
uniform float scar = 0.0;

varying vec3 inks; // lips, stubble, scar
varying float blush;
varying float lash;

float height(vec2 uv) {
	vec3 mark = texture(marks, uv).rgb;
	return mark.b * scar * 0.0004 - mark.r * folds * 0.0016 - mark.g * tired * 0.0016;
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
	lift = (seen.r - 0.5) * 0.75 - (1.0 - COLOR.r) * 0.16 - mark.r * 0.1 - mark.g * 0.05;
	inks = vec3(seen.g, seen.b * stubble * (0.5 + 0.5 * grain(UV * 330.0)), mark.b);
	vec2 cheek = vec2(abs(UV.x * 2.2 - 1.1) - 0.47, 6.99 - (8.7 - UV.y * 3.6)) / vec2(0.2, 0.15);
	blush = exp(-dot(cheek, cheek)) * (0.25 + 0.75 * rouge) * step(0.05, UV.x);
	lash = smoothstep(0.4, 0.15, seen.r) * step(UV.y, 0.41) * step(0.35, UV.y);
	ALBEDO = vec3(1.0);
	EMISSION = edge(NORMAL, VIEW) * smoothstep(0.35, 0.8, COLOR.r) * smoothstep(-0.4, 0.0, NORMAL.y);
}

void light() {
	float at = toned(brightness(dot(NORMAL, LIGHT), ATTENUATION));
	vec3 colour = mix(tones[int(at)], tones[min(int(at) + 1, 7)], fract(at));
	colour = mix(colour, colour * mix(vec3(0.9, 0.55, 0.5), vec3(1.0, 0.42, 0.42), rouge), inks.x * lips * 0.8);
	colour = mix(colour, colour * vec3(1.12, 0.72, 0.68), blush * 0.5);
	// Blended as the drawn portrait blends its pixels, before the screen's curve.
	vec3 lit = hair * (0.25 + 0.9 * at / 7.0);
	lit = mix(colour * vec3(0.62, 0.58, 0.58), lit, smoothstep(0.15, 0.4, hair.g));
	vec3 grown = mix(pow(colour, vec3(0.4545)), pow(lit, vec3(0.4545)), min(inks.y, 0.45));
	colour = pow(grown, vec3(2.2));
	colour = mix(colour, tones[7] * vec3(1.05, 0.9, 0.86), inks.z * 0.22);
	colour = mix(colour, tones[0] * 0.35, lash * (0.65 + 0.3 * rouge));
	// Warmer than the drawn tones, whose pale skin turns to chalk in a smooth light.
	float pale = smoothstep(0.12, 0.5, dot(tones[5], vec3(0.3, 0.6, 0.1)));
	colour = pow(colour, mix(vec3(1.0), vec3(1.02, 1.12, 1.12), pale)) * mix(1.0, 0.86, pale);
	// A soft sheen on the nose, the brow and the lower lip.
	float sheen = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 26.0) * ATTENUATION;
	colour += tones[7] * sheen * (0.24 + 0.25 * inks.x);
	// Dark skin takes a little more of the lamp, so that its features read.
	float dark = 1.0 - smoothstep(0.05, 0.3, dot(tones[5], vec3(0.3, 0.6, 0.1)));
	DIFFUSE_LIGHT += colour * (1.0 + 0.65 * dark);
}
