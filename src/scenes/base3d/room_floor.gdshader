shader_type spatial;
render_mode specular_disabled;

// A room's floor finish: a pattern in metres over two colours, worn a little, with the room's
// own light spilling in from its walls. Bible: docs/content/interface-reference.md section 11.

uniform vec3 tint_a : source_color = vec3(0.5);
uniform vec3 tint_b : source_color = vec3(0.4);
uniform vec3 light : source_color = vec3(1.0);
uniform vec2 room_m = vec2(6.0);
uniform int pattern = 0;
uniform float power = 1.0;

varying vec2 spot;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(
		mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// 1 on the joints between tiles of `size` metres, `width` metres wide.
float joints(vec2 p, vec2 size, float width) {
	vec2 to = min(mod(p, size), size - mod(p, size));
	vec2 soft = fwidth(p) + 0.001;
	vec2 on = 1.0 - smoothstep(vec2(width * 0.5) - soft * 0.5, vec2(width * 0.5) + soft, to);
	return max(on.x, on.y);
}

// How much of colour b shows at p, 0 to 1.
float drawn(vec2 p) {
	if (pattern == 0) { // large slabs
		return max(joints(p, vec2(3.0), 0.09), 0.35 * hash(floor(p / 3.0)));
	}
	if (pattern == 1) { // small tiles
		return max(joints(p, vec2(0.75), 0.05), 0.3 * hash(floor(p / 0.75)));
	}
	if (pattern == 2) { // checker
		vec2 c = floor(p / 0.75);
		return mod(c.x + c.y, 2.0);
	}
	if (pattern == 3) { // planks
		float row = floor(p.y / 0.5);
		vec2 q = vec2(p.x + hash(vec2(row, 3.0)) * 3.0, p.y);
		float board = hash(vec2(floor(q.x / 3.0), row));
		return max(joints(q, vec2(3.0, 0.5), 0.05), 0.7 * board);
	}
	if (pattern == 4) { // tread plate: short bars, turned from cell to cell
		vec2 c = floor(p / 0.375);
		vec2 f = fract(p / 0.375) - 0.5;
		if (mod(c.x + c.y, 2.0) > 0.5) { f = f.yx; }
		float bar = 1.0 - smoothstep(0.7, 1.1, length(f * vec2(2.6, 7.0)));
		return max(bar * 0.8, joints(p, vec2(3.0), 0.08));
	}
	if (pattern == 5) { // round studs
		vec2 f = fract(p / 0.5) - 0.5;
		return 1.0 - smoothstep(0.24, 0.34, length(f));
	}
	if (pattern == 6) { // hexagons
		vec2 s = vec2(1.0, 1.732);
		vec2 q = p / 0.9;
		vec2 a = mod(q, s) - s * 0.5;
		vec2 b = mod(q - s * 0.5, s) - s * 0.5;
		vec2 g = dot(a, a) < dot(b, b) ? a : b;
		vec2 e = abs(g);
		float edge = max(e.x, dot(e, normalize(s)));
		return max(smoothstep(0.44, 0.48, edge), 0.35 * hash(floor((q - g) * 4.0 + 0.5)));
	}
	return 0.5 * noise(p * 6.0); // carpet, poured floor
}

void vertex() {
	spot = VERTEX.xz;
}

void fragment() {
	vec2 half_m = room_m * 0.5;
	vec2 from_corner = spot + half_m;
	vec3 ink = mix(tint_a, tint_b, drawn(from_corner));
	ink *= 0.86 + 0.24 * noise(spot * 0.8) + 0.06 * noise(spot * 7.0);
	vec2 to_wall = half_m - abs(spot);
	float wall = min(to_wall.x, to_wall.y);
	float spill = exp(-max(wall - 0.2, 0.0) * 0.75);
	ink = mix(vec3(dot(ink, vec3(0.3, 0.59, 0.11))), ink, 0.8);
	ALBEDO = ink * mix(vec3(0.3), mix(vec3(1.0), light, 0.25) * 0.62, power);
	EMISSION = light * (ink + 0.05) * (0.03 + 0.5 * spill) * power;
	ROUGHNESS = 0.95;
}
