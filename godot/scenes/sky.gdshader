shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The night around the planet, a big ball: dark above, a glow in the level's
// own colour low on one side, and a band of star mist across. The mist is
// worked out per vertex, so a full screen of sky costs next to nothing.
uniform vec3 night = vec3(0.04, 0.055, 0.15);
uniform vec3 glow = vec3(0.14, 0.22, 0.42);
uniform vec3 mist = vec3(0.4, 0.3, 0.7);
uniform float aurora = 0.0;  // how bright the northern lights are
varying vec3 paint;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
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

void vertex() {
	vec3 d = normalize(VERTEX);
	float k = smoothstep(-0.55, 0.8, dot(d, normalize(vec3(-0.4, -0.35, -0.8))));
	paint = mix(night, glow, k * k);
	float swirl = noise(d * 3.0 + 4.0) * 0.5 + noise(d * 7.0) * 0.3 + noise(d * 15.0) * 0.2;
	float band = 1.0 - smoothstep(0.0, 0.62, abs(dot(d, normalize(vec3(0.45, 0.8, 0.3))) + (swirl - 0.5) * 0.7 - 0.18));
	paint += mist * band * smoothstep(0.32, 0.75, swirl) * 0.62;
	if (aurora > 0.0) {
		// Two curtains over the horizon that hang down in folds.
		for (int i = 0; i < 2; i++) {
			float fold = noise(vec3(d.x * 5.0 + float(i) * 9.0, TIME * 0.06, d.z * 5.0));
			float foot = 0.12 + float(i) * 0.2 + (fold - 0.5) * 0.34;
			float high = d.y - foot;
			float veil = smoothstep(0.0, 0.05, high) * exp(-max(high, 0.0) * 5.5) * (0.35 + fold);
			paint += mix(vec3(0.12, 0.95, 0.6), vec3(0.5, 0.3, 1.0), smoothstep(0.0, 0.4, high)) * veil * aurora;
		}
	}
}

void fragment() {
	ALBEDO = paint;
}
