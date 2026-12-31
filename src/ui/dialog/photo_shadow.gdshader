shader_type canvas_item;
// PortraitShadow for a photograph: the features sink into near-black and a thin cool light runs
// along the outline, strongest on the right and on top (docs/content/portraits.md, "Places behind
// a caller").

const vec3 DARK = vec3(0.035, 0.047, 0.071);
const vec3 EDGE = vec3(0.478, 0.580, 0.706);
const float LEFT_OF_LIGHT = 0.05;
// One pixel of the drawn portrait.
const float STEP = 1.0 / 96.0;

float open_at(sampler2D figure, vec2 uv) {
	return uv.y > 0.99 ? 0.0 : 1.0 - texture(figure, uv).a;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	float light = dot(own.rgb, vec3(0.2126, 0.7152, 0.0722)) * LEFT_OF_LIGHT;
	float bright = max(
		open_at(TEXTURE, UV + vec2(STEP, 0.0)), open_at(TEXTURE, UV - vec2(0.0, STEP)));
	float dim = open_at(TEXTURE, UV - vec2(STEP, 0.0));
	float edge = max(bright * 0.6, dim * 0.2);
	COLOR = vec4(mix(DARK + light * vec3(0.8, 0.9, 1.0), EDGE, edge), own.a);
}
