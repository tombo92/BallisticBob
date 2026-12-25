shader_type spatial;
render_mode unshaded, shadows_disabled;
// A far moon: soft light from the sun's side, craters, and a haze that keeps
// it behind everything the player has to look at.
uniform vec3 body = vec3(0.3, 0.36, 0.62);
uniform vec3 haze = vec3(0.06, 0.08, 0.2);
varying vec3 at;

void vertex() {
	at = normalize(VERTEX);
}

float hash(vec3 p) {
	p = fract(p * 0.3183 + 0.1) * 17.0;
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

// Hills and dust, 0 to 1.
float rough(vec3 p) {
	return 0.5 * noise(p) + 0.27 * noise(p * 2.3 + 5.0) + 0.15 * noise(p * 5.1 + 9.0) + 0.08 * noise(p * 11.0);
}

float crater(vec3 where, float size) {
	float d = distance(at, normalize(where)) / size;
	return smoothstep(1.1, 0.95, d) * 0.6 - smoothstep(0.95, 0.8, d);
}

void fragment() {
	vec3 n = normalize(at);
	float sun = smoothstep(-0.25, 0.95, dot(n, normalize(vec3(-0.65, 0.6, 0.45))));
	float marks = crater(vec3(-0.3, 0.4, 0.85), 0.3) + crater(vec3(0.35, -0.1, 0.9), 0.2)
		+ crater(vec3(-0.5, -0.35, 0.8), 0.22) + crater(vec3(0.1, 0.75, 0.65), 0.16) + crater(vec3(0.0, -0.6, 0.8), 0.13);
	// Dark seas, bright dust, and slopes that catch the sun.
	float land = rough(n * 4.0);
	float slope = rough(n * 4.0 + vec3(-0.09, 0.08, 0.06)) - land;
	vec3 soil = body * mix(0.62, 1.22, smoothstep(0.34, 0.62, land));
	soil = mix(soil, soil * vec3(1.18, 0.98, 0.82), smoothstep(0.45, 0.65, rough(n * vec3(1.5, 5.0, 1.5) + 3.0)));
	ALBEDO = mix(haze, soil * (1.0 + marks * 0.3 - slope * 2.6), 0.12 + 0.76 * sun);
}
