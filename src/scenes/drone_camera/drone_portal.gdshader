// The open wormhole in the Ring of a Drone's set (DronePortal): the calm water of the base's Ring
// (horizon_water.gdshaderinc) on a flat disc. Solid, unlike horizon_3d.gdshader: the heat shimmer
// (drone_shimmer.gdshader) redraws the solid part of the picture and would hide it otherwise.
// Bible: docs/content/location-record.md section 4 (Step 3)
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://src/scenes/stations/ring/horizon_water.gdshaderinc"

// The Drone's picture shows colours darker and paler than the water's own.
const float LEVEL = 0.6;
const float COLOURFUL = 1.35;

varying vec2 disc;

void vertex() {
	disc = VERTEX.xy;
}

void fragment() {
	vec3 view = normalize(transpose(mat3(MODEL_MATRIX)) * mat3(INV_VIEW_MATRIX) * VIEW);
	// The same from behind.
	view.z = abs(view.z);
	vec3 colour = water_colour(disc, surface(disc, time), view, time);
	// A thin line of light where the water meets the Ring.
	colour += tint * smoothstep(0.93, 1.0, length(disc)) * 0.35;
	float grey = dot(colour, vec3(0.30, 0.59, 0.11));
	ALBEDO = max(mix(vec3(grey), colour, COLOURFUL), vec3(0.0)) * LEVEL;
}
