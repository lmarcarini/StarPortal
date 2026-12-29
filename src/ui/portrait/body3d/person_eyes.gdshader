shader_type spatial;
// A person's eyes (PersonMesh): the uv is the place on the eyeball, 1 at its rim.

uniform vec3 iris : source_color = vec3(0.2, 0.3, 0.4);

void fragment() {
	float out_from = length(UV);
	vec3 colour = vec3(0.62, 0.59, 0.56);
	colour = mix(iris, colour, smoothstep(0.44, 0.52, out_from));
	colour = mix(vec3(0.01), colour, smoothstep(0.17, 0.24, out_from));
	ALBEDO = colour * mix(0.4, 1.0, COLOR.r) * smoothstep(1.0, 0.1, UV.y);
	ROUGHNESS = 0.25;
}
