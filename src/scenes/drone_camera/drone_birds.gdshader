// A far flock (DroneMotionMesh): every bird goes round the flock's circle, beating its wings and
// gliding in turn. INSTANCE_CUSTOM: x its place in the beat, y how much it wanders.
// Bible: docs/content/act1-locations.md section 6 (way 1, things that move)
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 tint : source_color = vec3(0.1);
uniform float circle = 42.0;
uniform float phase = 0.0;

void vertex() {
	float turn = TIME * 0.2 + phase + INSTANCE_CUSTOM.y * 0.35;
	float beat = TIME * 7.0 + INSTANCE_CUSTOM.x * 6.283;
	float beating = smoothstep(-0.3, 0.4, sin(TIME * 0.6 + INSTANCE_CUSTOM.x * 9.0));
	vec3 at = VERTEX;
	at.y += UV.x * (0.35 + sin(beat) * beating) * 0.8;
	// Birds fly along the circle, leaning into the turn.
	float c = cos(-turn);
	float s = sin(-turn);
	at.y += at.x * 0.35;
	at = vec3(at.x * c + at.z * s, at.y, -at.x * s + at.z * c);
	at += vec3(cos(turn), 0.0, sin(turn)) * circle;
	at.y += sin(TIME * 0.5 + INSTANCE_CUSTOM.y * 12.0) * 1.8;
	VERTEX = at;
}

void fragment() {
	ALBEDO = tint;
}
