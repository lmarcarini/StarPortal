shader_type spatial;
// A photographed uniform (PersonStudioLook): the shoulders are painted from straight ahead, and the
// collar (green in the vertex colour) has one colour.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"

// The front of the uniform (tools/people/fronts.py): shade (red, 0.5 leaves the colour as it is), the
// accent colour's places (green) and the second colour's (blue).
uniform sampler2D front : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 top : source_color = vec3(0.3);
uniform vec3 accent : source_color = vec3(0.5, 0.2, 0.1);
uniform vec3 second : source_color = vec3(0.8);
// How much of the collar is of the second colour.
uniform float lined = 0.0;
// PersonDetails' picture, laid over it.
uniform sampler2D details : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
// The height of the collar's line in the mesh, and the metres of one pixel of a drawn portrait.
uniform float collar = 0.0;
uniform float pixel = 0.0046;

// The drawn row of the collar's line.
const float ROW = 78.0;

varying vec2 place;
varying vec2 chest;
varying float ahead;

void vertex() {
	float down = (collar - VERTEX.y) / pixel;
	place = vec2(0.5 + VERTEX.x / pixel / 96.0, (ROW + down - 70.0) / 28.0);
	chest = vec2(0.5 + VERTEX.x / pixel / 96.0, (8.0 + down) / 40.0);
	ahead = NORMAL.z;
}

void fragment() {
	float before = smoothstep(-0.25, 0.0, ahead);
	vec3 seen = mix(vec3(0.5, 0.0, 0.0), texture(front, clamp(chest, 0.0, 1.0)).rgb, before);
	vec3 colour = mix(mix(straight(top), straight(accent), seen.g), straight(second), seen.b);
	float shade = min(seen.r * 2.0, 1.15);
	colour *= shade * shade;
	vec4 worn = texture(details, clamp(place, 0.0, 1.0));
	colour = mix(colour, straight(worn.rgb), worn.a * step(0.0, place.y) * smoothstep(-0.05, 0.1, ahead));
	colour = mix(colour, mix(straight(top), straight(second), lined) * 0.92, step(0.5, COLOR.g));
	seen_tone = held(colour) * mix(0.5, 1.0, COLOR.r);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = vec3(1.0);
	EMISSION = ambient(seen_tone, NORMAL, VIEW);
}

void light() {
	DIFFUSE_LIGHT += seen_tone * LIGHT_COLOR * lit(dot(NORMAL, LIGHT), ATTENUATION, 0.4) * 0.42;
}
