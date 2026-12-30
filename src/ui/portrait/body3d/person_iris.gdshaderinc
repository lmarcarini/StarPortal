// The front of an eyeball (person_eyes and studio_eyes.gdshader): the uv is the place on the iris, 1
// at its rim, with y down.

uniform vec3 iris : source_color = vec3(0.2, 0.3, 0.4);

// The colour at `uv`, straight (person_colour.gdshaderinc, which must come first).
vec3 eye_tone(vec2 uv) {
	vec3 ink = straight(iris);
	float out_from = length(uv);
	vec3 ring = mix(min(vec3(1.0), ink * 1.5 + 0.02), ink * 0.85 + 0.012, smoothstep(0.46, 0.72, out_from));
	vec3 colour = mix(ring, vec3(0.008, 0.008, 0.010), smoothstep(0.76, 0.94, out_from));
	colour = mix(vec3(0.004), colour, smoothstep(0.38, 0.47, out_from));
	vec3 white = mix(vec3(0.60, 0.58, 0.56), vec3(0.50, 0.44, 0.42), smoothstep(1.2, 2.6, out_from));
	colour = mix(colour, white, smoothstep(0.96, 1.04, out_from));
	// The lid's shadow.
	return colour * mix(0.62, 1.0, smoothstep(-0.95, -0.35, uv.y));
}
