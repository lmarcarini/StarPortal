shader_type spatial;
// A photographed eye (PersonStudioLook): the white is dull and shaded under the lid, the iris hangs
// from it, with one glint toward the lamp. The uv is the place on the eyeball, 1 at its rim.
render_mode unshaded;

uniform vec3 iris : source_color = vec3(0.2, 0.3, 0.4);

void fragment() {
	vec2 at = UV - vec2(0.0, 0.03);
	float out_from = length(at);
	vec3 white = vec3(0.74, 0.69, 0.64);
	vec3 ring = iris * (1.3 - 0.9 * smoothstep(0.2, 0.5, out_from) - at.y * 0.8);
	vec3 colour = mix(ring, white, smoothstep(0.45, 0.52, out_from));
	colour = mix(vec3(0.006), colour, smoothstep(0.19, 0.25, out_from));
	colour *= mix(0.6, 1.0, COLOR.r) * smoothstep(0.95, 0.05, UV.y) * smoothstep(1.15, 0.55, abs(UV.x));
	colour = mix(colour, vec3(0.85), smoothstep(0.1, 0.05, length(UV - vec2(-0.16, 0.2))));
	ALBEDO = colour;
}
