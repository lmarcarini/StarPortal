shader_type spatial;
// A person's face and hands (PersonMesh). The paint holds shade (red, 0.5 leaves the skin as it
// is), the lips (green) and where stubble grows (blue); the vertex colour how open the air is.

uniform sampler2D paint : hint_default_white, filter_linear_mipmap;
uniform vec3 skin : source_color = vec3(0.8, 0.6, 0.5);
uniform vec3 hair : source_color = vec3(0.1);
uniform float stubble = 0.0;

void fragment() {
	vec3 seen = texture(paint, UV).rgb;
	float shade = clamp(seen.r * 2.0 * mix(0.45, 1.0, COLOR.r), 0.0, 1.4);
	// Shadows on skin turn red, as in the portraits.
	vec3 colour = skin * pow(vec3(shade), vec3(1.0, 1.45, 1.6));
	colour = mix(colour, colour * vec3(0.92, 0.6, 0.58), seen.g * 0.8);
	colour = mix(colour, min(hair * 0.8, skin * 0.6), seen.b * stubble * 0.6);
	ALBEDO = colour * 0.82;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
}
