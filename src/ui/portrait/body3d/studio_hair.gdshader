shader_type spatial;
// Photographed hair, brows and beard, and what is worn on the face (PersonStudioLook). The vertex
// colours are person_hair.gdshader's; the strands run along the paint, and light runs across them.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

#include "res://src/ui/portrait/body3d/studio_light.gdshaderinc"

// A strand's light (red) and its slope (green).
uniform sampler2D strands : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 colour : source_color = vec3(0.1);
uniform float grain = 1.0;

varying vec3 along;
varying float strand;

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 across = dFdx(VERTEX) * dFdy(UV).y - dFdy(VERTEX) * dFdx(UV).y;
	vec3 down = dFdy(VERTEX) * dFdx(UV).x - dFdx(VERTEX) * dFdy(UV).x;
	float turn = sign(dFdx(UV).x * dFdy(UV).y - dFdx(UV).y * dFdy(UV).x);
	across = normalize((across - NORMAL * dot(across, NORMAL)) * turn + vec3(1e-9));
	along = normalize((down - NORMAL * dot(down, NORMAL)) * turn + vec3(1e-9));
	vec2 seen = texture(strands, UV * vec2(1.6, 0.55)).rg;
	strand = seen.r;
	NORMAL = normalize(NORMAL - across * (seen.g - 0.5) * 1.5 * grain);
	seen_tone = straight(colour) * COLOR.r * 1.2 * (1.0 - COLOR.g);
	// Darker at the root.
	seen_tone *= mix(1.0, mix(0.42, 1.62, strand) * mix(0.80, 1.10, smoothstep(0.0, 0.5, UV.y)), grain);
	seen_tone = held(seen_tone);
	ALBEDO = vec3(1.0);
	EMISSION = ambient(seen_tone, NORMAL, VIEW);
}

// The light on a strand that runs along `leaned`.
float shine(vec3 half_way, vec3 leaned, float hard) {
	float leaning = dot(normalize(leaned), half_way);
	return pow(sqrt(max(0.0, 1.0 - leaning * leaning)), hard);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += seen_tone * LIGHT_COLOR * lit(facing, ATTENUATION, 0.4) * 0.42;
	vec3 half_way = normalize(LIGHT + VIEW);
	float on = smoothstep(-0.1, 0.5, facing) * ATTENUATION;
	float white = shine(half_way, along + NORMAL * (strand - 0.62) * 0.9, 70.0) * 0.035 * strand;
	float own = shine(half_way, along + NORMAL * (strand - 0.30) * 0.9, 18.0) * 0.22;
	float hard = pow(max(dot(NORMAL, half_way), 0.0), 24.0) * 0.12;
	DIFFUSE_LIGHT += LIGHT_COLOR * on * mix(vec3(hard), white + own * seen_tone, grain);
}
