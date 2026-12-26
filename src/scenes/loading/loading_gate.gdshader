// The Ring's lamps lit one after another, clockwise, each fading behind the light. TEXTURE is the
// Ring with its lamps out, lit the same picture with all of them on.
// It is added to the black it stands on, so it fades with the screen and leaves no square.
shader_type canvas_item;
render_mode blend_add;

const float LAMPS = 8.0;
// The lamps' distance from the middle, and the size of the glow round each (of the picture).
const float LAMP_RADIUS = 0.435;
const float GLOW_SIZE = 0.075;
const vec3 GLOW = vec3(1.0, 0.55, 0.18);

uniform sampler2D lit : source_color, filter_linear_mipmap;
uniform float phase = 0.0;
uniform float steady : hint_range(0.0, 1.0) = 0.0;

varying float shown;

void vertex() {
	shown = COLOR.a;
}

// Lamp i's light: it comes up just ahead of phase and fades over the lamps behind it.
float lamp(float i) {
	float behind = mod(phase - i, LAMPS);
	float tail = pow(max(1.0 - behind / 4.5, 0.0), 1.6);
	float rise = smoothstep(LAMPS - 0.6, LAMPS, behind);
	return mix(max(tail, rise), 0.8, steady);
}

void fragment() {
	vec2 from = UV - 0.5;
	float turn = fract(atan(from.x, -from.y) / TAU) * LAMPS;
	float before = floor(turn - 0.5);
	float share = smoothstep(0.25, 0.75, fract(turn - 0.5));
	float light = mix(lamp(before), lamp(before + 1.0), share);
	vec3 ring = mix(texture(TEXTURE, UV).rgb, texture(lit, UV).rgb, light);

	float near = floor(turn);
	float angle = (near + 0.5) / LAMPS * TAU;
	float away = distance(from, vec2(sin(angle), -cos(angle)) * LAMP_RADIUS) / GLOW_SIZE;
	COLOR = vec4(ring + GLOW * exp(-away * away * 2.0) * lamp(near) * 0.55, shown);
}
