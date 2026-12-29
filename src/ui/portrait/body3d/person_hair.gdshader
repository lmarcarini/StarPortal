shader_type spatial;
// A person's hair, brows and beard, and what they wear on their face (PersonMesh).
render_mode cull_disabled;

uniform sampler2D strands : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 colour : source_color = vec3(0.1);
uniform float grain = 1.0;
uniform vec3 skin : source_color = vec3(0.6);

void fragment() {
	float strand = texture(strands, UV * vec2(2.0, 0.6)).r;
	// The hairline frays (blue is how far inside it this is) and clipped sides let skin through.
	if (COLOR.b < 0.95 && COLOR.b < strand * 0.9) {
		discard;
	}
	float light = mix(1.0, strand * 2.0, grain);
	ALBEDO = colour * light * light * mix(0.5, 1.0, COLOR.r) * mix(1.0, 0.55, COLOR.g);
	ALBEDO = mix(skin * 0.6, ALBEDO, mix(1.0, COLOR.a, grain));
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
}
