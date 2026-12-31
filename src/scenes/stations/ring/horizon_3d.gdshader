// The event horizon in 3D (M5-03; the water since 2026-12-28): a disc in the Ring's hole whose
// surface is the water of horizon_water.gdshaderinc, moved and lit per pixel. `surge` throws the
// middle out toward the camera as a column of white water (below 0: it is sucked in behind the
// Ring), `amount` and `closing` bring the water in from the rim and drain it into the centre.
// Everything is still with reduced motion (`time` stops and no surge or ripple is sent).
// Bible: docs/content/interface-reference.md section 7
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_always;

#include "res://src/scenes/stations/ring/horizon_water.gdshaderinc"

uniform float surge = 0.0;
// How far the column reaches (in radii of the hole).
uniform float surge_depth = 1.5;

// The hall is shown over-exposed and with less colour (gate_hall.tscn, its Environment): the water
// is kept under the one and given more of the other.
const float LEVEL = 0.47;
const float COLOURFUL = 1.35;

varying vec2 disc;
varying vec3 thrown_normal;
varying float thrown;

// Where the point [param p] of the flat disc is while the column stands.
vec3 throw_out(vec2 p) {
	float r = length(p);
	vec2 dir = r > 0.0 ? p / r : vec2(0.0, 1.0);
	float push = max(surge, 0.0);
	// From the rim: a short skirt, the column's wall, then its round head.
	float wall = 1.0 - smoothstep(0.52, 0.97, r);
	float head = sqrt(max(0.0, 1.0 - r * r / 0.32));
	float lumps = 1.2 * noise_slope(p * 2.3 + vec2(time * 0.7, -time * 0.9)).x;
	lumps += 0.4 * noise_slope(p * 5.0 - vec2(time * 1.2, time * 0.8)).x;
	// Tongues of spray round the head's edge.
	float crown = exp(-pow((r - 0.55) * 7.0, 2.0));
	lumps += crown * 0.85 * noise_slope(p * 7.5 + vec2(time * 1.4, -time * 1.9)).x;
	float reach = push * surge_depth * (0.5 * wall + 0.5 * head * (1.0 + lumps) + lumps * 0.22 * wall);
	float neck = r * mix(1.0, 0.86 + 0.16 * head, push * wall);
	neck *= 1.0 + (lumps * 0.34 + crown * 0.10) * push * wall;
	float sink = min(surge, 0.0) * exp(-r * r * 5.0) * 1.6;
	return vec3(dir * neck, reach + sink);
}

void vertex() {
	disc = VERTEX.xy;
	vec3 at = vec3(disc, 0.0);
	thrown_normal = vec3(0.0, 0.0, 1.0);
	thrown = 0.0;
	if (abs(surge) > 0.001) {
		at = throw_out(disc);
		vec3 across = throw_out(disc + vec2(0.02, 0.0)) - at;
		vec3 up = throw_out(disc + vec2(0.0, 0.02)) - at;
		thrown_normal = normalize(cross(across, up));
		thrown = clamp(at.z / surge_depth, 0.0, 1.0);
	}
	float drain = closing * (1.0 - amount);
	at.z += surface(disc, time).x * 0.7 * (1.0 - smoothstep(0.86, 1.0, length(disc)));
	at.z -= drain * 0.55 * exp(-dot(disc, disc) * 6.0);
	VERTEX = at;
}

void fragment() {
	float drain = closing * (1.0 - amount);
	// Draining, the water turns faster the nearer it is to the centre.
	float turn = drain * drain * 5.0 * (1.0 - length(disc));
	vec2 p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * disc;
	vec2 edge = film(p, time);
	if (edge.x < 0.01) {
		discard;
	}
	vec3 view = normalize(transpose(mat3(MODEL_MATRIX)) * mat3(INV_VIEW_MATRIX) * VIEW);
	vec3 s = surface(p, time);
	s.yz += thrown_normal.xy / max(thrown_normal.z, 0.3) * -0.35;
	vec3 colour = water_colour(p, s, view, time);
	// The column: white water, streaked, lit from above and blue in its hollows.
	float push = clamp(surge, 0.0, 1.0);
	// Foam, churned: noise bent by noise, running outward as the column does.
	vec2 churn = disc * (3.4 - 1.2 * push);
	churn += 0.45 * noise_slope(churn * 1.3 + vec2(time * 0.8, -time * 1.1)).yz;
	float foam = noise_slope(churn * 1.5 - time * 0.5).x + 0.6 * noise_slope(churn * 3.6 + time).x;
	foam += 0.35 * noise_slope(churn * 8.0 - time * 1.6).x;
	float lit = 0.5 + 0.5 * dot(thrown_normal, normalize(vec3(-0.35, 0.8, 0.35)));
	float edge_on = 1.0 - clamp(dot(thrown_normal, view), 0.0, 1.0);
	vec3 body = mix(tint, alarm, hostile);
	vec3 column = mix(body * 0.7, body * 1.9, lit);
	column = mix(column, FOAM * (0.85 + 1.0 * lit), smoothstep(-0.35, 0.45, foam + lit * 0.5 - 0.28));
	column += FOAM * pow(edge_on, 3.0) * 0.45;
	colour = mix(colour, column, clamp(push * 0.35 + thrown * 1.6, 0.0, 0.96));
	colour += FOAM * edge.y * 0.9;
	colour += FOAM * drain * drain * 0.8;
	colour = failing(colour, p, time);
	float rim = 1.0 - smoothstep(0.985, 1.0, length(disc));
	// A thin line of light where the water meets the Ring.
	colour += mix(tint, alarm, hostile) * smoothstep(0.93, 1.0, length(disc)) * 0.35;
	float grey = dot(colour, vec3(0.30, 0.59, 0.11));
	ALBEDO = max(mix(vec3(grey), colour, COLOURFUL), vec3(0.0)) * LEVEL;
	ALPHA = rim * edge.x;
}
