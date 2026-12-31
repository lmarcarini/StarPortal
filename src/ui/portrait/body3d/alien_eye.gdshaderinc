// The eye of another people: the uv is the place on the iris, 1 at its rim, with y down
// (tools/aliens/figure.py). person_colour.gdshaderinc must come first.

uniform vec3 iris : source_color = vec3(0.8, 0.5, 0.2);
uniform vec3 white : source_color = vec3(0.1);
// The pupil's half-widths across and down, as shares of the iris.
uniform vec2 pupil = vec2(0.5);
// The light the iris gives by itself.
uniform float glow = 0.0;

vec3 eye_tone(vec2 uv) {
	vec3 ink = straight(iris);
	float out_from = length(uv);
	float turn = atan(uv.y, uv.x);
	float rays = 0.5 + 0.5 * sin(turn * 23.0 + 2.0 * sin(turn * 7.0));
	vec3 colour = mix(ink * 1.5 + 0.015, ink * 0.55, smoothstep(0.45, 0.95, out_from));
	colour *= mix(0.78, 1.12, rays);
	colour = mix(colour, vec3(0.006), smoothstep(0.88, 1.0, out_from));
	colour = mix(vec3(0.004), colour, smoothstep(0.88, 1.06, length(uv / pupil)));
	colour = mix(colour, straight(white), smoothstep(0.99, 1.07, out_from));
	return colour * mix(0.5, 1.0, smoothstep(-0.95, -0.2, uv.y));
}
