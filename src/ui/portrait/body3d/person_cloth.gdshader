shader_type spatial;
// A person's uniform (PersonMesh). The paint holds shade (red, 0.5 leaves the colour as it is),
// the accent colour's places (green) and the second colour's (blue). The vertex colour holds how
// open the air is (red), leather (green) and trousers (blue).
render_mode cull_disabled;

uniform sampler2D paint : hint_default_white, filter_linear_mipmap;
uniform vec3 top : source_color = vec3(0.3);
uniform vec3 legs : source_color = vec3(0.2);
uniform vec3 accent : source_color = vec3(0.5, 0.2, 0.1);
uniform vec3 second : source_color = vec3(0.8);
uniform vec3 leather : source_color = vec3(0.1);

void fragment() {
	vec3 seen = texture(paint, UV).rgb;
	vec3 colour = mix(top, legs, COLOR.b);
	colour = mix(colour, accent, seen.g);
	colour = mix(colour, second, seen.b);
	float shade = seen.r * 2.0;
	colour = mix(colour * shade * shade, leather, COLOR.g);
	ALBEDO = clamp(colour * mix(0.35, 1.0, COLOR.r), 0.0, 1.0);
	ROUGHNESS = mix(0.9, 0.5, COLOR.g);
	SPECULAR = mix(0.2, 0.45, COLOR.g);
}
