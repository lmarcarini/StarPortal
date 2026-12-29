shader_type spatial;
// A whole person at the base's distance, in one surface (PersonMesh). Where the vertex colour's
// alpha is 1 this is the uniform, as in person_cloth.gdshader; where it is 0 the vertex colour is
// the colour itself (skin, hair, eyes).
render_mode cull_disabled, specular_disabled;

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
	colour = mix(colour * shade * shade, leather, COLOR.g) * mix(0.35, 1.0, COLOR.r);
	ALBEDO = clamp(mix(COLOR.rgb, colour, step(0.5, COLOR.a)), 0.0, 1.0);
	ROUGHNESS = 0.9;
}
