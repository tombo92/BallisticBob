shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_disabled;
// Lakes. UV.x is the depth: 0 at the shore, 1 where it is dark. Everything is
// computed from it: colour, foam that comes and goes at the shore, a net of
// light on the shallow ground, waves, the mirrored sky and the glitter.
uniform vec3 sky = vec3(0.45, 0.6, 1.0);
uniform vec3 shallow = vec3(0.36, 0.9, 0.82);
uniform vec3 middle = vec3(0.06, 0.66, 0.72);
uniform vec3 deep = vec3(0.02, 0.34, 0.54);
#include "res://world/taint.gdshaderinc"
// The shadow in the river, see world/river_beast.gd: points along its back from
// nose to tail, how clearly it shows, and how far its back is out of the water.
uniform vec4 beast[9];
uniform float beast_seen = 0.0;
uniform float beast_rise = 0.0;
uniform float beast_size = 1.0;
varying vec3 at;
varying vec3 up;
varying float sick;  // poison of the Fizzers in it, 0..1

void vertex() {
	at = VERTEX;
	up = normalize(VERTEX);
	float swell = sin(dot(at, vec3(41.0, 23.0, 37.0)) + TIME * 1.3) + sin(dot(at, vec3(-29.0, 47.0, 31.0)) - TIME * 1.7);
	sick = tainted > 0.5 ? taint_at(up) : 0.0;
	VERTEX += up * swell * 0.0006 * (1.0 - (snowy > 0.5 ? snow_at(up) : 0.0)) * (1.0 - 0.6 * sick);
}

float hash(vec3 p) {
	p = fract(p * 0.3183 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float waves(vec3 p) {
	vec3 drift = vec3(TIME * 0.5, -TIME * 0.35, TIME * 0.42);
	return 0.62 * noise(p * 34.0 + drift) + 0.38 * noise(p * 78.0 - drift * 1.7);
}

// How wide it is to each side at `s`, 0 at the nose and 1 at the tip of the
// tail: a head, a long neck, a body with two pairs of fins, a thin tail.
float beast_width(float s) {
	float head = 0.019 * (1.0 - smoothstep(0.0, 0.075, abs(s - 0.06)));
	float body = 0.036 * smoothstep(0.2, 0.42, s) * (1.0 - smoothstep(0.5, 0.86, s));
	float fins = 0.036 * (smoothstep(0.34, 0.43, s) * (1.0 - smoothstep(0.43, 0.46, s))
			+ 0.7 * smoothstep(0.58, 0.66, s) * (1.0 - smoothstep(0.66, 0.69, s)));
	return 0.009 * (1.0 - 0.7 * s) + head + body + fins;
}

// x: how far `p` lies outside of it, below 0 inside; y: where along it.
vec2 beast_near(vec3 p) {
	vec2 best = vec2(1.0, 0.0);
	for (int i = 0; i < 8; i++) {
		vec3 along = beast[i + 1].xyz - beast[i].xyz;
		float h = clamp(dot(p - beast[i].xyz, along) / max(dot(along, along), 1e-8), 0.0, 1.0);
		float s = (float(i) + h) / 8.0;
		float out_by = length(p - beast[i].xyz - along * h) - beast_width(s) * beast_size;
		if (out_by < best.x) {
			best = vec2(out_by, s);
		}
	}
	return best;
}

void fragment() {
	// Banks and holes: no lake is a flat bowl.
	float depth = clamp(UV.x * (0.62 + 0.8 * noise(at * 13.0)), 0.0, 1.0);
	// The slope of the waves, as a push on the normal.
	float e = 0.004;
	vec3 side = normalize(cross(up, abs(up.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0)));
	vec3 ahead = cross(side, up);
	float here = waves(at);
	vec2 slope = vec2(waves(at + side * e) - here, waves(at + ahead * e) - here);
	vec3 bent = normalize(up - (side * slope.x + ahead * slope.y) * 1.2);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(bent, 0.0)).xyz);

	vec3 paint = mix(shallow, middle, smoothstep(0.05, 0.45, depth));
	paint = mix(paint, deep, smoothstep(0.4, 1.0, depth));
	paint *= 0.72 + 0.56 * here;

	// Light that the waves gather on the ground, where one can still see it.
	float net = abs(noise(at * 46.0 + vec3(TIME * 0.4, 0.0, TIME * 0.3)) - noise(at * 52.0 - vec3(0.0, TIME * 0.45, 0.0)));
	net = (1.0 - smoothstep(0.0, 0.12, net)) * (1.0 - smoothstep(0.25, 0.85, depth));

	// Foam: a ragged seam at the shore and a second line that rolls in.
	float ragged = 0.55 * noise(at * 95.0 + TIME * 0.25) + 0.45 * noise(at * 40.0 - TIME * 0.12);
	float seam = 1.0 - smoothstep(0.035, 0.1, UV.x + 0.06 * (ragged - 0.5));
	float roll = fract(TIME * 0.11 + 0.7 * noise(at * 9.0));
	float line = 0.3 * (1.0 - roll);
	float surf = (1.0 - smoothstep(0.012, 0.035, abs(UV.x - line))) * smoothstep(0.42, 0.62, ragged) * roll;
	float foam = clamp(seam * smoothstep(0.25, 0.5, ragged) + surf * 0.8, 0.0, 1.0);

	float dark = 0.0;
	if (beast_seen > 0.0) {
		vec2 shape = beast_near(at + side * slope.x * 0.02 + ahead * slope.y * 0.02);
		float wet = smoothstep(0.15, 0.45, UV.x) * beast_seen;
		dark = (1.0 - smoothstep(-0.012, 0.012, shape.x / beast_size)) * wet;
		paint = mix(paint, vec3(0.0, 0.07, 0.15), 0.95 * dark);
		net *= 1.0 - dark;
		// Its back: a wet ridge, and the water that runs off it.
		float hump = smoothstep(0.35, 0.9, sin(shape.y * 30.0 - 9.0)) * smoothstep(0.28, 0.36, shape.y)
				* (1.0 - smoothstep(0.7, 0.8, shape.y)) * beast_rise * wet;
		float ring = 1.0 - smoothstep(0.0, 0.008, abs(shape.x / beast_size + 0.02));
		foam = max(foam, ring * hump * smoothstep(0.3, 0.55, ragged));
	}

	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float mirror = (0.05 + 0.95 * pow(1.0 - facing, 4.0)) * (1.0 - 0.6 * dark);
	vec3 seen = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 above = mix(sky * 0.55, sky * 1.15 + 0.12, smoothstep(0.1, 0.9, noise(seen * 3.0 + 5.0)));

	ALBEDO = mix(paint, vec3(1.0), foam);
	EMISSION = above * mirror * (1.0 - foam) * 0.55 + vec3(0.75, 1.0, 0.9) * net * 0.26 + paint * 0.1;
	ROUGHNESS = foam;
	float body = max(mix(0.3, 0.94, smoothstep(0.0, 0.6, depth)), 0.94 * dark);
	ALPHA = clamp(max(body, max(foam, mirror)), 0.0, 1.0) * smoothstep(0.0, 0.02, UV.x);
	if (sick > 0.01) {
		// Poisoned: thick and dark, a film of oil on it, scum at the shore and bubbles that burst.
		float much = smoothstep(0.3, 0.6, sick + 0.3 * (noise(at * 21.0) - 0.5));
		float flow = noise(at * 15.0 + vec3(TIME * 0.06, 0.0, -TIME * 0.05)) + 0.3 * here;
		vec3 brew = mix(vec3(0.09, 0.05, 0.14), vec3(0.26, 0.13, 0.36), smoothstep(0.3, 0.9, flow));
		vec3 film = 0.5 + 0.5 * cos(TAU * (flow * 3.0 + facing + vec3(0.0, 0.33, 0.67)));
		float oil = smoothstep(0.5, 0.75, noise(at * 11.0 - vec3(0.0, TIME * 0.04, 0.0)));
		float scum = max(seam, smoothstep(0.62, 0.78, ragged * 0.6 + noise(at * 19.0) * 0.5));
		vec3 cell = at * 30.0;
		vec3 id = floor(cell);
		float age = fract(TIME * (0.2 + 0.3 * hash(id)) + hash(id + 7.0));
		float d = length(fract(cell) - 0.5);
		float size = 0.1 + 0.28 * age;
		float bubble = smoothstep(size - 0.09, size, d) * (1.0 - smoothstep(size, size + 0.04, d)) * (1.0 - age);
		brew = mix(brew, vec3(0.5, 0.45, 0.4), 0.7 * scum);
		ALBEDO = mix(ALBEDO, brew + vec3(0.6, 0.4, 0.85) * bubble, much);
		EMISSION = mix(EMISSION, film * vec3(0.3, 0.2, 0.34) * oil * (1.0 - scum) * 0.6 + above * mirror * 0.2
				+ vec3(0.4, 0.2, 0.6) * bubble * 0.5, much);
		ROUGHNESS = mix(ROUGHNESS, 0.35 + 0.65 * scum, much);
		ALPHA = mix(ALPHA, 0.96 * smoothstep(0.0, 0.03, UV.x), much);
	}
	if (snowy > 0.5) {
		float ice = smoothstep(0.4, 0.55, snow_at(up) + 0.2 * (noise(at * 40.0) - 0.5));
		float drift = smoothstep(0.5, 0.72, noise(at * 11.0) * 0.6 + noise(at * 31.0) * 0.4);
		float crack = 1.0 - smoothstep(0.006, 0.03, abs(noise(at * 17.0) - 0.5) + 0.3 * abs(noise(at * 41.0) - 0.5));
		vec3 sheet = mix(vec3(0.42, 0.68, 0.84), vec3(0.62, 0.84, 0.94), noise(at * 23.0));
		sheet = mix(mix(sheet, vec3(0.9, 0.97, 1.0), crack * 0.8), vec3(0.88, 0.94, 1.0), drift);
		ALBEDO = mix(ALBEDO, sheet, ice);
		NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(up, 0.0)).xyz), ice));
		EMISSION = mix(EMISSION, sky * (1.0 - drift) * (0.06 + 0.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0)), ice);
		ROUGHNESS = mix(ROUGHNESS, 0.5 + 0.5 * drift, ice);
		ALPHA = mix(ALPHA, smoothstep(0.0, 0.02, UV.x), ice);
	}
}

void light() {
	float soft = smoothstep(-0.35, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += soft * mix(0.45, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
	// Glitter: a broad path of light and hard sparks in it.
	float gloss = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float shine = 0.12 * pow(gloss, 70.0) + 0.85 * smoothstep(0.9962, 0.9995, gloss);
	SPECULAR_LIGHT += shine * (1.0 - ROUGHNESS) * ATTENUATION * LIGHT_COLOR;
}
