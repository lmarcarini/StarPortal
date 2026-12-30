// The colour of a person's skin (person_skin and studio_skin.gdshader). The paint is
// tools/people/masks.py's: a holds the lips, the flush and the shade of the lids; b the folds of age,
// where a beard grows and the scar; c how far inside three hairlines a place is.

uniform sampler2D paint_a : hint_default_black, filter_linear_mipmap_anisotropic;
uniform sampler2D paint_b : hint_default_black, filter_linear_mipmap_anisotropic;
uniform sampler2D paint_c : hint_default_black, filter_linear_mipmap_anisotropic;
// Its blue holds freckles.
uniform sampler2D strands : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 skin : source_color = vec3(0.8, 0.6, 0.5);
uniform vec3 hair : source_color = vec3(0.1);
uniform vec3 hairline = vec3(1.0, 0.0, 0.0);
uniform float scalp = 0.96;
uniform float lips = 0.5;
uniform float flush = 0.4;
uniform float folds = 0.0;
uniform float stubble = 0.0;
uniform float scar = 0.0;
uniform float freckles = 0.0;

// The colour at `uv`, straight (person_colour.gdshaderinc, which must come first).
vec3 skin_tone(vec2 uv) {
	vec3 a = texture(paint_a, uv).rgb;
	vec3 b = texture(paint_b, uv).rgb;
	vec3 ink = straight(hair);
	vec3 base = straight(skin) * vec3(0.90, 0.83, 0.80);
	vec3 tone = base * mix(vec3(1.0), vec3(0.92, 0.45, 0.45), a.r * lips);
	tone *= mix(vec3(1.0), vec3(1.08, 0.74, 0.70), a.g * flush);
	tone *= 1.0 - a.b * vec3(0.45, 0.60, 0.60);
	tone *= 1.0 - b.r * folds;
	vec2 speck = abs(uv - vec2(0.5, 0.47)) / vec2(0.16, 0.12);
	float spotted = texture(strands, uv * vec2(3.1, 2.2)).b * smoothstep(1.0, 0.3, length(speck));
	tone *= mix(vec3(1.0), vec3(0.72, 0.52, 0.42), spotted * freckles * (1.0 - a.r));
	tone = mix(tone, ink * 0.7 + base * 0.25, b.g * stubble);
	tone = mix(tone, min(vec3(1.0), base * 1.5 + 0.05), b.b * scar * 0.55);
	float grown = smoothstep(0.42, 0.72, dot(texture(paint_c, uv).rgb, hairline));
	// Clipped hair lets the skin through in places.
	float dense = mix(0.55 + 0.75 * texture(strands, uv * vec2(9.0, 7.0)).r, 1.0, step(0.9, scalp));
	return mix(tone, ink * mix(0.9, 0.7, step(0.9, scalp)), clamp(grown * scalp * dense, 0.0, 1.0));
}
