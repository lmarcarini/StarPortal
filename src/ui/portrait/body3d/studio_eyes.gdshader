shader_type spatial;
// A photographed eye (PersonStudioLook): the white is dull and shaded under the lid, the iris hangs
// from it, with one glint toward the lamp. The uv is the place on the eyeball, 1 at its rim.
render_mode unshaded;

uniform vec3 iris : source_color = vec3(0.2, 0.3, 0.4);

void fragment() {
	vec2 at = UV - vec2(0.0, 0.03);
	float out_from = length(at);
	vec3 white = vec3(0.74, 0.71, 0.68);
	vec3 ring = iris * (1.0 - 0.8 * smoothstep(0.4, 0.62, out_from) - at.y * 1.1);
	vec3 colour = mix(ring, white, smoothstep(0.58, 0.66, out_from));
	colour = mix(vec3(0.006), colour, smoothstep(0.27, 0.34, out_from));
	colour *= mix(0.6, 1.0, COLOR.r) * smoothstep(1.05, 0.1, UV.y) * smoothstep(1.15, 0.55, abs(UV.x));
	colour = mix(colour, vec3(0.95), smoothstep(0.13, 0.08, length(UV - vec2(-0.2, 0.22))));
	ALBEDO = colour;
}
