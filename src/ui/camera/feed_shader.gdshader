// Security camera look: the low-resolution feed upscaled with scanlines, grain and a slight
// bloom on bright parts. The dialogue screen's video link adds a slow rolling band (roll > 0).
// Bible: docs/content/interface-pass.md sections 1 and 2, docs/content/dialogue-screen.md
// section 3
shader_type canvas_item;

uniform float scanline_strength : hint_range(0.0, 1.0) = 0.25;
uniform float grain_strength : hint_range(0.0, 0.3) = 0.06;
uniform float bloom : hint_range(0.0, 1.0) = 0.25;
uniform float lines = 240.0;
uniform float roll : hint_range(0.0, 1.0) = 0.0;
// Share of grey mixed in (the security cameras' washed look); the Drone's feed uses none.
uniform float wash : hint_range(0.0, 1.0) = 0.35;
// Darkening towards the corners.
uniform float vignette : hint_range(0.0, 1.0) = 0.0;
// The Drone's thermal camera: brightness mapped to an iron palette (dark blue cold, white hot).
uniform float thermal : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 iron(float t) {
	vec3 c0 = vec3(0.01, 0.01, 0.06);
	vec3 c1 = vec3(0.10, 0.06, 0.38);
	vec3 c2 = vec3(0.55, 0.06, 0.52);
	vec3 c3 = vec3(0.92, 0.32, 0.06);
	vec3 c4 = vec3(1.0, 0.82, 0.2);
	vec3 c5 = vec3(1.0, 1.0, 0.92);
	t = clamp(t, 0.0, 1.0);
	if (t < 0.3) return mix(c0, c1, t / 0.3);
	if (t < 0.5) return mix(c1, c2, (t - 0.3) / 0.2);
	if (t < 0.65) return mix(c2, c3, (t - 0.5) / 0.15);
	if (t < 0.8) return mix(c3, c4, (t - 0.65) / 0.15);
	return mix(c4, c5, (t - 0.8) / 0.2);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 base = texture(TEXTURE, UV).rgb;
	vec3 blur = (texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb + texture(TEXTURE, UV - vec2(px.x, 0.0)).rgb
		+ texture(TEXTURE, UV + vec2(0.0, px.y)).rgb + texture(TEXTURE, UV - vec2(0.0, px.y)).rgb) * 0.25;
	float bright = max(max(blur.r, blur.g), blur.b);
	vec3 colour = base + blur * smoothstep(0.6, 1.0, bright) * bloom;
	colour = mix(colour, iron(dot(colour, vec3(0.299, 0.587, 0.114))), thermal);
	float line = 0.5 + 0.5 * sin(UV.y * lines * 3.14159 * 2.0);
	colour *= 1.0 - scanline_strength * (1.0 - line);
	colour += (hash(UV * 512.0 + floor(TIME * 18.0)) - 0.5) * grain_strength;
	float band = fract(UV.y - TIME * 0.12);
	colour *= 1.0 + roll * 0.12 * smoothstep(0.0, 0.04, band) * (1.0 - smoothstep(0.04, 0.1, band));
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey), wash);
	vec2 centred = UV - vec2(0.5);
	colour *= 1.0 - vignette * smoothstep(0.25, 0.75, length(centred * vec2(1.2, 1.0)));
	COLOR = vec4(colour, 1.0);
}
