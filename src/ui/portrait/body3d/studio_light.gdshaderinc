// The light of the 3D portraits: one large soft lamp from the upper left, whose light wraps round
// the form, read as a place among the drawn portraits' eight tones (PortraitTones).

uniform vec3 edge_light : source_color = vec3(0.38, 0.5, 0.63);

varying float lift; // light added to or taken from the form, as PortraitRelief.glow()

// How bright a place is, 0 to 1, for `facing` (1 straight at the lamp) and its shadow.
float brightness(float facing, float shadow) {
	float wrapped = clamp((facing + 0.45) / 1.45, 0.0, 1.0);
	float value = 0.21 + 0.53 * wrapped * mix(0.55, 1.0, shadow);
	return clamp(value + lift, 0.0, 0.999);
}

// The place among eight tones.
float toned(float value) {
	return clamp(value * 8.0 - 0.5, 0.0, 6.999);
}

// The thin cool light along the edge away from the lamp.
vec3 edge(vec3 normal, vec3 view) {
	float rim = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0);
	float side = smoothstep(-0.1, 0.7, normal.x + normal.y * 0.35);
	return edge_light * rim * side * 0.75;
}
