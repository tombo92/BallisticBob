shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_disabled;
// Lakes. UV.x is the depth: 0 at the shore, 1 where it is dark. Everything is
// computed from it: colour, foam that comes and goes at the shore, a net of
// light on the shallow ground, waves, the mirrored sky and the glitter.
uniform vec3 sky = vec3(0.45, 0.6, 1.0);
uniform vec3 shallow = vec3(0.36, 0.9, 0.82);
uniform vec3 middle = vec3(0.06, 0.66, 0.72);
uniform vec3 deep = vec3(0.02, 0.34, 0.54);
#include "res://world/snow.gdshaderinc"
varying vec3 at;
varying vec3 up;

void vertex() {
	at = VERTEX;
	up = normalize(VERTEX);
	float swell = sin(dot(at, vec3(41.0, 23.0, 37.0)) + TIME * 1.3) + sin(dot(at, vec3(-29.0, 47.0, 31.0)) - TIME * 1.7);
	VERTEX += up * swell * 0.0006 * (1.0 - (snowy > 0.5 ? snow_at(up) : 0.0));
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

	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float mirror = 0.05 + 0.95 * pow(1.0 - facing, 4.0);
	vec3 seen = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 above = mix(sky * 0.55, sky * 1.15 + 0.12, smoothstep(0.1, 0.9, noise(seen * 3.0 + 5.0)));

	ALBEDO = mix(paint, vec3(1.0), foam);
	EMISSION = above * mirror * (1.0 - foam) * 0.55 + vec3(0.75, 1.0, 0.9) * net * 0.26 + paint * 0.1;
	ROUGHNESS = foam;
	float body = mix(0.3, 0.94, smoothstep(0.0, 0.6, depth));
	ALPHA = clamp(max(body, max(foam, mirror)), 0.0, 1.0) * smoothstep(0.0, 0.02, UV.x);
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
