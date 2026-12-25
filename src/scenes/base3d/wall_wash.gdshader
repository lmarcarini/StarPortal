shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;

// The room's light on its far walls, strongest at the floor.

uniform vec3 light : source_color = vec3(1.0);
uniform float power = 1.0;

void fragment() {
	float up = 1.0 - UV.y;
	ALBEDO = light * power * 0.32 * pow(1.0 - up, 1.6);
}
