shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;
// Heat shimmer: a quad right in front of the camera that redraws the picture behind it with
// a rippling sideways shift in a band over the horizon, where hot ground meets air. The ripples are
// fine and small: bigger ones bent the Ring and far towers, and were taken for something uncanny.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.008;

void fragment() {
	vec2 uv = SCREEN_UV;
	float band = smoothstep(0.42, 0.52, uv.y) * (1.0 - smoothstep(0.56, 0.68, uv.y));
	float wobble = sin(uv.y * 240.0 + TIME * 2.5) + 0.5 * sin(uv.y * 410.0 - TIME * 3.7);
	uv.x += wobble * strength * band;
	uv.y += sin(uv.x * 160.0 + TIME * 1.9) * strength * 0.8 * band;
	ALBEDO = texture(screen_tex, uv).rgb;
}
