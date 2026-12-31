// The colours of another people's figure (AlienInks), for the hall's and the studio's shader. The
// vertex colour holds how open the air is (red) and how much of the second, third and fourth ink a
// place has (green, blue, alpha). The grain (tools/aliens/grain.py) holds the slope across and down,
// how light the place is and how it shines. person_colour.gdshaderinc must come first.

uniform sampler2D grain : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ink : source_color = vec3(0.4);
uniform vec3 ink_two : source_color = vec3(0.4);
uniform vec3 ink_three : source_color = vec3(0.4);
uniform vec3 ink_four : source_color = vec3(0.4);
// How many times the grain repeats in a metre, and how deep and how light and dark it is.
uniform float grain_size = 4.0;
uniform float grain_deep = 0.5;
uniform float grain_light = 1.0;
// How much the surface shines, how much of that is a metal's, and the light it gives by itself.
uniform float shine = 0.1;
uniform float metal = 0.0;
uniform float glow = 0.0;

// 1 for a Kindred shawl: the uv runs along its stripes and down across them, in metres.
uniform float woven = 0.0;

// `tone` with the pattern of a hearth at `uv`: two plain stripes (the second ink) and a row of
// diamonds between them (the third).
vec4 patterned(vec4 tone, vec2 uv) {
	float row = mod(uv.y, 0.078);
	float stitch = abs(mod(uv.x, 0.0274) - 0.0137);
	float soft = max(fwidth(uv.y), 0.0006);
	float stripes = smoothstep(soft, -soft, min(abs(row - 0.0105), abs(row - 0.0470)) - 0.0028);
	float diamonds = smoothstep(soft * 1.4, -soft * 1.4, abs(row - 0.0288) + stitch - 0.0112);
	return vec4(tone.r, mix(tone.gb, vec2(stripes, diamonds), woven), tone.a);
}

// The straight colour of a place with the vertex colour `tone` and the grain `fine`.
vec3 inked(vec4 tone, vec4 fine) {
	vec3 colour = mix(straight(ink), straight(ink_two), tone.g);
	colour = mix(colour, straight(ink_three), tone.b);
	colour = mix(colour, straight(ink_four), tone.a);
	float light = mix(1.0, fine.b * 2.0, grain_light);
	return colour * light * light;
}

// `normal` tipped by the grain; the other two say how the place and its uv change across the screen.
vec3 grained(vec3 normal, vec3 place, vec2 uv, vec4 fine) {
	vec3 across = dFdx(place) * dFdy(uv).y - dFdy(place) * dFdx(uv).y;
	vec3 down = dFdy(place) * dFdx(uv).x - dFdx(place) * dFdy(uv).x;
	float turn = sign(dFdx(uv).x * dFdy(uv).y - dFdx(uv).y * dFdy(uv).x);
	across = normalize((across - normal * dot(across, normal)) * turn + vec3(1e-9));
	down = normalize((down - normal * dot(down, normal)) * turn + vec3(1e-9));
	return normalize(normal - (across * (fine.r - 0.5) + down * (fine.g - 0.5)) * grain_deep);
}
