shader_type spatial;
// A photographed eye (PersonStudioLook): the white is dull and shaded under the lid, the iris hangs
// from it, with one glint toward the lamp. The uv is the place on the eyeball, 1 at its rim.
render_mode unshaded;

uniform vec3 iris : source_color = vec3(0.2, 0.3, 0.4);

void fragment() {
	vec2 at = UV - vec2(0.0, 0.03);
	float out_from = length(at);
	vec3 white = vec3(0.84, 0.81, 0.78);
	vec3 ring = mix(iris, vec3(dot(iris, vec3(0.34))), 0.35);
	ring *= 0.13 / (dot(iris, vec3(0.34)) + 0.05);
	ring *= 1.6 - 1.0 * smoothstep(0.4, 0.66, out_from) - at.y * 0.9;
	vec3 colour = mix(ring, white, smoothstep(0.61, 0.7, out_from));
	colour = mix(vec3(0.006), colour, smoothstep(0.24, 0.31, out_from));
	colour *= mix(0.8, 1.0, COLOR.r) * smoothstep(1.0, 0.2, UV.y) * smoothstep(1.15, 0.55, abs(UV.x));
	colour = mix(colour, vec3(0.95), smoothstep(0.13, 0.08, length(UV - vec2(-0.2, 0.22))));
	ALBEDO = colour;
}
