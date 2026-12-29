shader_type spatial;
// The dark contour of a photographed person (PersonStudioLook): the form a little larger, seen from
// behind.
render_mode unshaded, cull_front, shadows_disabled;

uniform vec3 ink : source_color = vec3(0.045, 0.05, 0.075);
uniform float wide = 0.0016;
uniform float back = 0.003;

void vertex() {
	vec4 at = MODELVIEW_MATRIX * vec4(VERTEX + NORMAL * wide, 1.0);
	POSITION = PROJECTION_MATRIX * (at - vec4(0.0, 0.0, back, 0.0));
}

void fragment() {
	ALBEDO = ink;
}
