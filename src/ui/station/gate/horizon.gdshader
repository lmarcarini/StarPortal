shader_type canvas_item;
// The event horizon in the Ring's hole on the flat plate (no 3D): the same water as in the 3D hall
// (horizon_water.gdshaderinc), seen straight on. `surge` throws white water out past the rim and
// lets it settle back. Clipped to the hole's circle. With reduced motion `time` stops, so it
// stills.
#include "res://src/scenes/stations/ring/horizon_water.gdshaderinc"

uniform vec2 centre = vec2(0.0);
uniform float radius = 100.0;
uniform float surge = 0.0;

varying vec2 pixel;

void vertex() {
	pixel = VERTEX;
}

void fragment() {
	vec2 d = (pixel - centre) / max(radius, 1.0);
	float r = length(d);
	float push = max(surge, 0.0);
	float reach = 1.0 + push * 0.4;
	if (r > reach) {
		discard;
	}
	vec2 p = vec2(d.x, -d.y) / reach;
	vec2 edge = film(p, time);
	vec3 s = surface(p, time);
	vec3 view = normalize(vec3(-p * 0.25, 1.0));
	vec3 colour = water_colour(p, s, view, time);
	float streaks = 0.5 + noise_slope(p * 6.0 - normalize(p + 0.0001) * time * 2.0).x;
	vec3 white = mix(mix(tint, alarm, hostile), FOAM, clamp(0.45 + streaks * 0.5, 0.0, 1.0));
	colour = mix(colour, white, push * 0.8);
	colour += FOAM * edge.y * 0.7;
	colour = failing(colour, p, time);
	COLOR = vec4(colour, edge.x * (1.0 - smoothstep(reach - 0.02 - push * 0.2, reach, r)));
}
