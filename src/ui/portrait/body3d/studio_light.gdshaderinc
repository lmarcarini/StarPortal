// The light of the 3D portraits (PortraitStudio): a large warm lamp from the upper left, a faint cool
// one from the right, and the cool light of the station along the edge away from the lamp.

#include "res://src/ui/portrait/body3d/person_colour.gdshaderinc"

varying vec3 seen_tone; // the place's colour, straight

// Pale skin and white cloth stay under the picture's full white.
vec3 held(vec3 colour) {
	return colour * mix(1.0, 0.62, smoothstep(0.12, 0.75, dot(colour, vec3(0.3, 0.6, 0.1))));
}

// What a place shows without the lamps: the room's light, and the edge light.
vec3 ambient(vec3 colour, vec3 normal, vec3 view) {
	float rim = pow(1.0 - max(dot(normal, view), 0.0), 3.0);
	float side = smoothstep(-0.1, 0.7, normal.x + normal.y * 0.4);
	return colour * vec3(0.16, 0.19, 0.27) + vec3(0.30, 0.42, 0.62) * rim * side * 0.42 * (0.35 + colour);
}

// How much of a lamp reaches a place, wrapped round the form by `soft` in its shadow.
float lit(float facing, float shadow, float soft) {
	return smoothstep(-0.35 * soft, 1.0, facing) * mix(0.35, 1.0, shadow);
}
