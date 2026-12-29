// The light of the drawn portraits on a 3D form (PortraitRelief, PortraitTones): one lamp from the
// upper left, turned into eight tones with soft steps between them.

uniform vec3 edge_light : source_color = vec3(0.38, 0.5, 0.63);

varying float lift; // light added to or taken from the form, as PortraitRelief.glow()

// How bright a place is, 0 to 1, for `facing` (1 straight at the lamp) and its shadow.
float brightness(float facing, float shadow) {
	float value = 0.10 + 0.72 * max(facing, 0.0) * mix(0.35, 1.0, shadow);
	return clamp(value + max(facing - 0.93, 0.0) * 2.2 * shadow + lift, 0.0, 0.999);
}

// The place among eight tones, held flat on each and moving quickly from one to the next.
float stepped(float value) {
	float at = clamp(value * 8.0 - 0.5, 0.0, 6.999);
	return floor(at) + smoothstep(0.2, 0.8, fract(at));
}

// The thin cool light along the edge away from the lamp.
vec3 edge(vec3 normal, vec3 view) {
	float rim = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0);
	float side = smoothstep(-0.1, 0.7, normal.x + normal.y * 0.35);
	return edge_light * rim * side * 0.75;
}
