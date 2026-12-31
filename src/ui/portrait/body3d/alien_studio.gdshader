shader_type spatial;
// A photographed figure of another people (PersonStudioLook), under the lamps of PortraitStudio.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"
#include "res://src/ui/portrait/body3d/alien_ink.gdshaderinc"

// How far light runs round the form into its shadow, and the colour it takes there.
uniform float soft = 0.7;
uniform vec3 dusk : source_color = vec3(1.0);

varying float gloss;

// The lamps' sum is shown as it is, so a straight colour would come out too dark and too strong.
vec3 toned(vec3 colour) {
	vec3 out_of = mix(vec3(dot(colour, vec3(0.3, 0.6, 0.1))), colour, 0.86);
	return pow(out_of, vec3(0.95)) * mix(0.95, 0.62, smoothstep(0.15, 0.65, out_of.g));
}

// The room a metal mirrors: the warm lamp on the upper left, the cool station below and behind.
vec3 room(vec3 way) {
	float lamp = smoothstep(0.55, 0.95, dot(way, normalize(vec3(-0.62, 0.52, 0.59))));
	float wall = smoothstep(-0.25, 0.75, way.y + way.z * 0.25);
	float right = smoothstep(0.55, 0.95, dot(way, normalize(vec3(0.9, 0.1, 0.35))));
	return vec3(0.05, 0.06, 0.09) + vec3(0.36, 0.35, 0.35) * wall + vec3(1.35, 1.2, 1.0) * lamp
			+ vec3(0.25, 0.36, 0.55) * right;
}

void fragment() {
	vec4 fine = texture(grain, UV * grain_size);
	NORMAL = grained(NORMAL, VERTEX, UV, fine);
	float air = mix(0.32, 1.0, COLOR.r);
	vec3 colour = toned(inked(patterned(COLOR, UV), fine)) * air;
	seen_tone = colour * (1.0 - metal * 0.72);
	gloss = shine * fine.a;
	ALBEDO = vec3(1.0);
	EMISSION = ambient(seen_tone, NORMAL, VIEW);
	EMISSION += colour * room(reflect(-VIEW, NORMAL)) * metal * mix(0.75, 1.15, fine.a);
	EMISSION += colour * glow;
}

void light() {
	float much = lit(dot(NORMAL, LIGHT), ATTENUATION, soft);
	vec3 turned = mix(vec3(1.0), dusk, 1.0 - smoothstep(0.0, 0.6, much));
	DIFFUSE_LIGHT += seen_tone * LIGHT_COLOR * much * turned * 0.42;
	float facing = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float sheen = pow(facing, 16.0) * 0.09 + pow(facing, 70.0) * 0.30 * gloss;
	DIFFUSE_LIGHT += LIGHT_COLOR * sheen * gloss * ATTENUATION * (0.35 + seen_tone);
}
