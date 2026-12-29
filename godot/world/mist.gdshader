shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Light mist that drifts over the land beyond the border.
varying vec3 at;

void vertex() {
	at = VERTEX;
}

float hash(vec3 p) {
	p = fract(p * 0.3183 + 0.1) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	// Two sheets of cloud that slide past each other.
	float cloud = noise(at * 7.0 + vec3(TIME * 0.12, 0.0, TIME * 0.07));
	float wisp = noise(at * 17.0 - vec3(TIME * 0.18, TIME * 0.09, 0.0));
	ALBEDO = mix(vec3(0.72, 0.70, 0.95), vec3(0.93, 0.92, 1.0), wisp);
	ALPHA = smoothstep(0.25, 0.85, COLOR.a) * clamp(0.28 + 0.42 * cloud + 0.2 * wisp, 0.0, 0.8);
}
