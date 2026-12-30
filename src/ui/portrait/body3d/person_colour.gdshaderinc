// The Compatibility renderer gives a shader its colours as they are written, and takes ALBEDO and
// EMISSION so. Sums and products of light are true only on `straight` colours.

vec3 straight(vec3 colour) {
	return pow(colour, vec3(2.2));
}

vec3 written(vec3 colour) {
	return pow(max(colour, vec3(0.0)), vec3(1.0 / 2.2));
}
