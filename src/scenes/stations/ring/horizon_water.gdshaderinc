// The event horizon's water, shared by horizon_3d.gdshader and ui/station/gate/horizon.gdshader:
// one height field (a drifting swell, a slow pulse from the centre, the ripples of whatever goes
// through) with its slope, and the light on it. The slope bends what is seen of the depths below,
// tilts the reflections of the hall's lamps and shades each wave on its far side, so ripples
// read as waves in water and not as rings painted on it. Points are in the disc: the centre is
// 0, the rim is 1, y up.
// Bible: docs/content/interface-reference.md section 7

// Where something went through (HorizonRipples): x, y in the disc, z 0 to 1 run (below 0:
// none), w how hard it hit (1: a person).
uniform vec4 ripples[6];
// Seconds one ripple runs (HorizonRipples.SECONDS).
uniform float ripple_seconds = 2.6;
// How rough the water is over its calm swell (0: calm).
uniform float chop = 0.0;
// How much of the hole the water covers, 0 to 1; it comes in from the rim as the horizon opens,
// and with `closing` it breaks away from the rim and drains into the centre.
uniform float amount = 1.0;
uniform float closing = 0.0;
uniform float time = 0.0;
uniform float hostile = 0.0;
// A dial that fails (HorizonFailure): how bright the water is (1: as in an open Ring), how much
// lightning runs over it, how far it has set against what blocks the far side, and the last blow
// on that (1 as it lands).
uniform float power = 1.0;
uniform float arcs = 0.0;
uniform float solid = 0.0;
uniform float knock = 0.0;
uniform vec3 tint : source_color = vec3(0.247, 0.663, 0.961);
uniform vec3 deep : source_color = vec3(0.012, 0.075, 0.26);
uniform vec3 alarm : source_color = vec3(0.898, 0.325, 0.239);

const vec3 FOAM = vec3(0.86, 0.96, 1.0);
const float RIPPLE_SPEED = 0.62;
const float RIPPLE_WAVES = 38.0;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453);
}

// Gradient noise and its slope: x the value (-1 to 1), yz the derivatives.
vec3 noise_slope(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
	vec2 ga = hash2(i);
	vec2 gb = hash2(i + vec2(1.0, 0.0));
	vec2 gc = hash2(i + vec2(0.0, 1.0));
	vec2 gd = hash2(i + vec2(1.0, 1.0));
	float va = dot(ga, f);
	float vb = dot(gb, f - vec2(1.0, 0.0));
	float vc = dot(gc, f - vec2(0.0, 1.0));
	float vd = dot(gd, f - vec2(1.0, 1.0));
	float k = va - vb - vc + vd;
	vec2 g = ga + u.x * (gb - ga) + u.y * (gc - ga) + u.x * u.y * (ga - gb - gc + gd);
	return vec3(
			va + u.x * (vb - va) + u.y * (vc - va) + u.x * u.y * k,
			g + du * (u.yx * k + vec2(vb, vc) - va));
}

// The swell: octaves of noise, each turned and drifting its own way, so no grid shows and the
// surface never slides as one piece. x the height, yz the slope.
vec3 swell(vec2 p, float t) {
	vec3 sum = vec3(0.0);
	float frequency = 2.1;
	float height = 0.05;
	for (int k = 0; k < 4; k++) {
		float a = 1.1 + float(k) * 2.4;
		mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		vec2 drift = vec2(0.22, 0.13) * t * (1.0 + float(k) * 0.45) + float(k) * 7.3;
		vec3 n = noise_slope(turn * p * frequency + drift);
		sum += height * vec3(n.x, (n.yz * turn) * frequency);
		frequency *= 1.9;
		height *= 0.36;
	}
	return sum;
}

// The ripples: each a train of waves running out from the point touched, highest behind its
// front, wider and lower as it goes, and the dip and rebound of the point itself.
vec3 step_waves(vec2 p) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float run = ripples[i].z;
		if (run < 0.0) {
			continue;
		}
		vec2 away = p - ripples[i].xy;
		float d = length(away) + 0.0001;
		float age = run * ripple_seconds;
		float x = d - RIPPLE_SPEED * age;
		float width = (x > 0.0 ? 0.05 : 0.13) + 0.13 * run;
		float height = 0.034 * ripples[i].w * pow(1.0 - run, 1.3) / sqrt(1.0 + 3.5 * d);
		height *= smoothstep(0.0, 0.12, age);
		float envelope = exp(-x * x / (width * width));
		float s = sin(x * RIPPLE_WAVES);
		float c = cos(x * RIPPLE_WAVES);
		float slope = height * envelope * (-RIPPLE_WAVES * s - 2.0 * x / (width * width) * c);
		float hollow = 0.06 * min(ripples[i].w, 1.5) * exp(-age * 2.8) * cos(age * 9.0);
		float bowl = exp(-d * d * 55.0);
		slope += hollow * 110.0 * d * bowl;
		sum += vec3(height * envelope * c - hollow * bowl, slope * away / d);
	}
	return sum;
}

// The whole surface at [param p]: x the height, yz the slope.
vec3 surface(vec2 p, float t) {
	float r = length(p) + 0.0001;
	vec3 s = swell(p, t) * (1.0 + chop);
	float fade = 0.0032 * exp(-r * 1.4) * (1.0 + chop);
	float phase = r * 24.0 - t * 2.4;
	s += fade * vec3(sin(phase), (24.0 * cos(phase) - 1.4 * sin(phase)) * p / r);
	return s + step_waves(p);
}

// Light caught in threads by the water above, deep down: where two drifting noises meet.
float caustics(vec2 p, float t) {
	float a = noise_slope(p * 3.4 + vec2(t * 0.16, -t * 0.11)).x;
	float b = noise_slope(p.yx * 4.3 + vec2(-t * 0.13, t * 0.17) + 4.0).x;
	return pow(clamp(1.0 - abs(a + b) * 1.5, 0.0, 1.0), 5.0);
}

// What the water mirrors along [param ray] (z toward the viewer): the dark hall, paler above,
// with a row of lamps overhead and a lower light at the side.
vec3 hall(vec3 ray) {
	vec3 sky = mix(vec3(0.0, 0.015, 0.05), vec3(0.16, 0.36, 0.58), smoothstep(-0.35, 0.8, ray.y));
	float lamps = smoothstep(0.80, 1.0, dot(ray, normalize(vec3(-0.34, 0.52, 0.78))));
	lamps += 0.6 * smoothstep(0.86, 1.0, dot(ray, normalize(vec3(0.42, 0.40, 0.81))));
	return sky + vec3(0.9, 0.97, 1.0) * lamps;
}

// The colour of the water at [param p] with the surface [param s] there, seen along
// [param view] (toward the eye, z out of the disc).
vec3 water_colour(vec2 p, vec3 s, vec3 view, float t) {
	vec3 normal = normalize(vec3(-s.yz, 1.0));
	vec2 through = view.xy / max(view.z, 0.25);
	// Two depths, each bent by the slope above it: the deeper one moves more.
	vec2 near = p - through * 0.10 - s.yz * 0.16;
	vec2 far = p - through * 0.34 - s.yz * 0.42;
	vec3 body = mix(tint, mix(deep, alarm, 0.85), hostile);
	vec3 dark = mix(deep, alarm * 0.16, hostile);
	float glow = exp(-dot(far, far) * 2.3);
	float murk = 0.5 + 0.9 * noise_slope(far * 1.7 + vec2(-t * 0.05, t * 0.04)).x;
	vec3 colour = mix(dark, body, clamp(glow * 0.85 + murk * 0.22, 0.0, 1.0));
	colour += mix(FOAM, body, 0.6) * glow * glow * 0.16;
	colour += mix(body, FOAM, 0.35) * caustics(far, t) * (0.08 + 0.16 * glow);
	colour += body * caustics(near * 1.7 + 3.0, t * 1.3) * 0.10;
	// The lit and the far side of each wave.
	float side = dot(s.yz, normalize(vec2(0.45, -0.9)));
	colour *= 1.0 + clamp(side * 1.6, -0.6, 1.0);
	float facing = clamp(dot(normal, view), 0.0, 1.0);
	float mirror = 0.10 + 0.9 * pow(1.0 - facing, 4.0);
	return colour + hall(reflect(-view, normal)) * mix(vec3(1.0), body, hostile * 0.6) * mirror * 2.2;
}

// Lightning over the water at [param p]: thin threads where a drifting noise crosses zero, jumping
// to a new shape several times a second.
float lightning(vec2 p, float t) {
	float jump = floor(t * 14.0);
	vec2 seed = vec2(fract(jump * 0.37) * 19.0, fract(jump * 0.71) * 23.0);
	float a = noise_slope(p * 2.4 + seed).x + 0.35 * noise_slope(p * 7.0 - seed).x;
	float b = noise_slope(p.yx * 3.1 - seed * 1.7).x + 0.35 * noise_slope(p * 9.0 + seed).x;
	float threads = pow(clamp(1.0 - abs(a) * 7.0, 0.0, 1.0), 4.0);
	threads += 0.7 * pow(clamp(1.0 - abs(b) * 8.0, 0.0, 1.0), 4.0);
	return threads * smoothstep(0.05, 0.75, length(p) + 0.25);
}

// The colour [param colour] of the water at [param p] as a failing dial shows it.
vec3 failing(vec3 colour, vec2 p, float t) {
	if (solid > 0.0) {
		// Grey and still as slate, cracked by pale rings where it was struck.
		float grey = dot(colour, vec3(0.30, 0.59, 0.11));
		float grain = noise_slope(p * 5.0).x * 0.5 + noise_slope(p * 13.0).x * 0.3;
		vec3 slate = vec3(0.20, 0.17, 0.15) * (1.0 + grain) + vec3(0.42, 0.36, 0.31) * grey;
		float crack = pow(clamp(1.0 - abs(noise_slope(p * 3.2 + 11.0).x) * 9.0, 0.0, 1.0), 3.0);
		slate += alarm * crack * (0.25 + 1.6 * knock);
		colour = mix(colour, slate, solid * 0.92);
	}
	float blow = exp(-pow((length(p) - (1.0 - knock) * 1.1) * 7.0, 2.0));
	colour += mix(FOAM, alarm, 0.45) * knock * (0.35 * exp(-dot(p, p) * 3.0) + 0.7 * blow);
	colour += vec3(0.80, 0.86, 1.0) * lightning(p, t) * arcs * 2.2;
	// Short of power the light goes yellow as well as dim; over it, white.
	float weak = 1.0 - smoothstep(0.25, 0.7, power);
	float glow = dot(colour, vec3(0.30, 0.59, 0.11));
	colour = mix(colour, vec3(1.9, 1.05, 0.42) * glow, weak * 0.85) * power;
	return mix(colour, FOAM * 1.7, clamp((power - 1.0) * 0.38, 0.0, 0.7));
}

// The water's edge while it comes in or drains: x how much of it there is at [param p], y the
// white line along the edge.
vec2 film(vec2 p, float t) {
	if (amount >= 1.0) {
		return vec2(1.0, 0.0);
	}
	float ragged = noise_slope(p * 4.0 + t * 0.9).x * 0.16 + noise_slope(p * 9.0 - t * 1.4).x * 0.07;
	float r = length(p);
	float in_from_rim = r - (1.0 - amount * 1.25);
	float to_centre = amount * 1.12 - r;
	float inside = mix(in_from_rim, to_centre, closing) + ragged * smoothstep(0.0, 0.15, amount);
	return vec2(smoothstep(0.0, 0.035, inside), exp(-max(inside, 0.0) * 11.0));
}
