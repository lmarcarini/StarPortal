// The Lab's cork board: fine and coarse grain in dark cork, lit by one lamp over the middle and
// lost in the dark at the edges.
shader_type canvas_item;

uniform vec2 board_size = vec2(1920.0, 1080.0);
uniform vec3 cork : source_color = vec3(0.36, 0.23, 0.13);
uniform vec3 fleck : source_color = vec3(0.16, 0.09, 0.05);
uniform vec3 pale : source_color = vec3(0.52, 0.37, 0.22);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float top = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x);
	float low = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x);
	return mix(top, low, f.y);
}

void fragment() {
	vec2 at = UV * board_size;
	vec3 ink = mix(cork * 0.86, cork * 1.12, noise(at / 46.0));
	ink = mix(ink, fleck, smoothstep(0.66, 0.84, noise(at / 3.4)) * 0.5);
	ink = mix(ink, pale, smoothstep(0.70, 0.86, noise(at / 4.2 + 40.0)) * 0.35);
	ink *= 0.92 + 0.16 * noise(at / 1.6);
	vec2 away = (at - board_size * vec2(0.52, 0.42)) / (board_size * vec2(0.62, 0.72));
	float light = clamp(1.0 - dot(away, away), 0.0, 1.0);
	COLOR = vec4(ink * mix(0.10, 0.74, light * light * (3.0 - 2.0 * light)), 1.0);
}
