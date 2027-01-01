shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// The land of the Inkcaps: a dark dusk that runs in threads over the ground,
// with a faint green light where it ends.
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
	float slow = noise(at * 9.0 + vec3(0.0, TIME * 0.05, 0.0));
	// Threads: thin lines where the noise passes its middle.
	float thread = 1.0 - smoothstep(0.0, 0.07, abs(noise(at * 15.0) - 0.5));
	float a = COLOR.a;
	float rim = smoothstep(0.3, 0.5, a) * (1.0 - smoothstep(0.5, 0.75, a));
	vec3 glow = vec3(0.25, 0.95, 0.6);
	ALBEDO = mix(vec3(0.05, 0.07, 0.14), glow, rim * 0.75 + thread * 0.3 * (0.6 + 0.4 * sin(TIME * 1.3 + at.x * 20.0)));
	ALPHA = smoothstep(0.3, 0.6, a) * (0.5 + 0.18 * slow + 0.2 * rim);
}
