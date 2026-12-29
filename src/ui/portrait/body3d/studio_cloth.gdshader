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
// PersonDetails' picture, laid straight on the chest at the drawn portrait's places; `eyes` is the
// height of the eyes in the mesh and `pixel` the metres of one drawn pixel there.
uniform sampler2D details : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform float eyes = 0.0;
uniform float pixel = 0.005;
uniform vec3 leather : source_color = vec3(0.1);

// The front of the uniform (tools/people/fronts.py), laid flat under `collar`, the height of the
// collar's line in the mesh; its red, green and blue are the paint's.
uniform sampler2D front : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform float collar = 0.0;

// The drawn row of the eyes, and a little more as the chest is lower in 3D.
const float ROW = 45.0;

varying vec2 place;
varying vec2 chest;
varying float ahead;

void vertex() {
	place = vec2(0.5 + VERTEX.x / pixel / 96.0, (ROW + (eyes - VERTEX.y) / pixel - 70.0) / 28.0);
	chest = vec2(0.5 + VERTEX.x / pixel / 96.0, (8.0 + (collar - VERTEX.y) / pixel) / 40.0);
	ahead = NORMAL.z;
}

void fragment() {
	vec3 seen = texture(paint, UV).rgb;
	seen = mix(vec3(0.5, 0.0, 0.0), texture(front, clamp(chest, 0.0, 1.0)).rgb, smoothstep(-0.25, 0.0, ahead));
	vec3 colour = mix(mix(top, legs, COLOR.b), accent, seen.g);
	colour = mix(mix(colour, second, seen.b), leather, COLOR.g);
	float shade = min(seen.r * 2.0, 1.15);
	lift = -(1.0 - COLOR.r) * 0.25;
	vec4 worn = texture(details, clamp(place, 0.0, 1.0));
	float shown = worn.a * step(0.0, place.y) * smoothstep(-0.05, 0.1, ahead);
	ALBEDO = mix(colour * shade * shade, worn.rgb, shown);
	EMISSION = edge(NORMAL, VIEW) * 0.7;
}

void light() {
	float at = toned(brightness(dot(NORMAL, LIGHT), ATTENUATION));
	// PortraitTones' cloth: from 0.28 of the colour to 1.28, in steps, turning blue in shade.
	float much = pow(0.28 + at / 7.0, 2.2);
	DIFFUSE_LIGHT += much * mix(vec3(0.86, 0.95, 1.18), vec3(1.0), clamp(at / 5.0, 0.0, 1.0));
}
