// A ridge line of the Drone set's far distance (DroneHorizonMesh): lit like the set, in its
// vertex colours, faded into the horizon colour by the haze each vertex carries in its alpha
// (its own colour dimmed, the horizon colour glowing in its place). The scene's fog is off here,
// because the haze already holds it.
// Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)
shader_type spatial;
render_mode cull_disabled, specular_disabled, fog_disabled;

uniform vec3 haze_colour : source_color = vec3(0.5);

void fragment() {
	float haze = COLOR.a;
	ALBEDO = COLOR.rgb * (1.0 - haze);
	EMISSION = haze_colour * haze;
	ROUGHNESS = 1.0;
}
