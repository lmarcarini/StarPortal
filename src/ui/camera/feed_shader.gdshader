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
// The Drone's thermal camera: brightness read as heat and mapped to the thermal palette.
uniform float thermal : hint_range(0.0, 1.0) = 0.0;

// Radiation striking the Drone's sensor: how many bright specks and streaks (0 none).
uniform float specks : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// The thermal palette (cold to hot): navy, blue, cyan, green, yellow, orange, red, white.
vec3 heat_colour(float t) {
	const int COUNT = 8;
	vec3 stops[COUNT] = vec3[](vec3(0.0, 0.0, 0.18), vec3(0.0, 0.12, 0.85), vec3(0.0, 0.75, 0.95),
		vec3(0.1, 0.85, 0.25), vec3(0.95, 0.95, 0.1), vec3(1.0, 0.55, 0.0), vec3(0.95, 0.08, 0.05),
		vec3(1.0, 1.0, 1.0));
	float at = clamp(t, 0.0, 1.0) * float(COUNT - 1);
	int low = min(int(floor(at)), COUNT - 2);
	return mix(stops[low], stops[low + 1], at - float(low));
}

// Short bright streaks, white to magenta and cyan, in new places a few times a second.
vec3 speck_at(vec2 uv) {
	vec2 grid = vec2(96.0, 108.0);
	vec2 cell = floor(uv * grid);
	float when = floor(TIME * 8.0);
	float roll_on = hash(cell + when * 0.37);
	float on = step(1.0 - specks * 0.03, roll_on);
	vec2 inside = fract(uv * grid);
	float length_of = 0.25 + 0.75 * hash(cell * 1.7 + when);
	float streak = step(inside.x, length_of) * step(abs(inside.y - 0.5), 0.17);
	vec3 tint = mix(vec3(1.0, 0.45, 1.0), vec3(0.5, 1.0, 1.0), step(0.5, hash(cell + 3.1)));
	return mix(vec3(1.0), tint, 0.65) * on * streak;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 base = texture(TEXTURE, UV).rgb;
	vec3 blur = (texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb + texture(TEXTURE, UV - vec2(px.x, 0.0)).rgb
		+ texture(TEXTURE, UV + vec2(0.0, px.y)).rgb + texture(TEXTURE, UV - vec2(0.0, px.y)).rgb) * 0.25;
	float bright = max(max(blur.r, blur.g), blur.b);
	vec3 colour = base + blur * smoothstep(0.6, 1.0, bright) * bloom;
	float heat = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, heat_colour(heat), thermal);
	float line = 0.5 + 0.5 * sin(UV.y * lines * 3.14159 * 2.0);
	colour *= 1.0 - scanline_strength * (1.0 - line);
	colour += (hash(UV * 512.0 + floor(TIME * 18.0)) - 0.5) * grain_strength;
	colour = max(colour, speck_at(UV));
	float band = fract(UV.y - TIME * 0.12);
	colour *= 1.0 + roll * 0.12 * smoothstep(0.0, 0.04, band) * (1.0 - smoothstep(0.04, 0.1, band));
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey), wash);
	vec2 centred = UV - vec2(0.5);
	colour *= 1.0 - vignette * smoothstep(0.25, 0.75, length(centred * vec2(1.2, 1.0)));
	COLOR = vec4(colour, 1.0);
}
