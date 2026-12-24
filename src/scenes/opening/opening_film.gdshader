// The opening video on screen. The video is stored with its shadows lifted, where Theora would
// otherwise turn them to blocks; this puts them back, and adds the film's grain.
// tools/cutscene/render.sh stores it with the same LIFT.
shader_type canvas_item;

const float LIFT = 1.5;
uniform float grain : hint_range(0.0, 0.05) = 0.012;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec3 stored = texture(TEXTURE, UV).rgb;
	vec3 seen = pow(max(stored, vec3(0.0)), vec3(LIFT));
	float frame = mod(floor(TIME * 24.0), 97.0);
	float noise = hash(FRAGCOORD.xy + frame * 17.0) + hash(FRAGCOORD.yx + frame * 31.0) - 1.0;
	COLOR = vec4(seen + noise * grain * smoothstep(0.0, 0.05, seen.g + 0.01), 1.0);
}
