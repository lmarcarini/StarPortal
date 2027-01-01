shader_type spatial;
// A photographed face (PersonStudioLook): person_skin.gdshader's colours with pores and blotches, and
// light that turns red where it runs out.
render_mode ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"
#include "res://src/ui/portrait/body3d/person_face.gdshaderinc"

// The slope of the skin across and down, and its blotches.
uniform sampler2D pores : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

varying float oil;

void fragment() {
	vec3 across = dFdx(VERTEX) * dFdy(UV).y - dFdy(VERTEX) * dFdx(UV).y;
	vec3 down = dFdy(VERTEX) * dFdx(UV).x - dFdx(VERTEX) * dFdy(UV).x;
	float turn = sign(dFdx(UV).x * dFdy(UV).y - dFdx(UV).y * dFdy(UV).x);
	across = normalize((across - NORMAL * dot(across, NORMAL)) * turn + vec3(1e-9));
	down = normalize((down - NORMAL * dot(down, NORMAL)) * turn + vec3(1e-9));
	vec2 at = UV * vec2(5.2, 3.7);
	vec3 fine = texture(pores, at * 3.0).rgb;
	vec3 wide = texture(pores, at * 0.8).rgb;
	// The paint is stretched over the crown.
	float seen = smoothstep(0.03, 0.16, UV.y);
	NORMAL = normalize(NORMAL - (across * (fine.r - 0.5) + down * (fine.g - 0.5)) * 0.34 * seen);
	// A scar stands a little out of the skin.
	vec2 step_at = vec2(0.0015, 0.0022);
	float raised = scar_at(UV);
	vec2 slope = vec2(scar_at(UV + vec2(step_at.x, 0.0)), scar_at(UV + vec2(0.0, step_at.y))) - raised;
	NORMAL = normalize(NORMAL - (across * slope.x + down * slope.y) * 1.3);
	// Inside a mouth that can open (FaceMouth) it is dark and wet.
	float inner = 1.0 - COLOR.a;
	float blotch = (wide.b - 0.5) + (fine.b - 0.5) * 0.7;
	seen_tone = held(skin_tone(UV) * (1.0 + blotch * vec3(0.10, 0.26, 0.28) * seen)) * mix(0.55, 1.0, COLOR.r);
	seen_tone = mix(seen_tone, vec3(0.050, 0.010, 0.010), inner);
	oil = clamp(0.35 + (fine.r + fine.g - 1.0) * 1.2 + wide.b * 0.9, 0.0, 1.6);
	ALBEDO = vec3(1.0);
	EMISSION = ambient(seen_tone, NORMAL, VIEW);
}

void light() {
	float much = lit(dot(NORMAL, LIGHT), ATTENUATION, 1.4);
	vec3 warm = mix(vec3(1.0), vec3(1.0, 0.70, 0.58), 1.0 - smoothstep(0.0, 0.55, much));
	DIFFUSE_LIGHT += seen_tone * LIGHT_COLOR * much * warm * 0.42;
	float sheen = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 12.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * sheen * oil * 0.07 * ATTENUATION * (0.3 + seen_tone);
}
