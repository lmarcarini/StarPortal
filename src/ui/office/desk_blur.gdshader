shader_type canvas_item;
// Softens the picture of the Office desk, drawn once in small behind an open folder.

uniform float reach = 7.0;

void fragment() {
	vec3 sum = texture(TEXTURE, UV).rgb;
	float weight = 1.0;
	for (int i = 0; i < 40; i++) {
		// a golden spiral of samples covers the disc evenly
		float r = sqrt((float(i) + 0.5) / 40.0) * reach;
		float a = float(i) * 2.39996;
		vec2 at = UV + vec2(cos(a), sin(a)) * r * SCREEN_PIXEL_SIZE;
		sum += texture(TEXTURE, at).rgb;
		weight += 1.0;
	}
	COLOR = vec4(sum / weight, 1.0);
}
