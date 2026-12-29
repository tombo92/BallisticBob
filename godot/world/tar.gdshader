shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// The bubbling tar of the Fizzers' ground.
varying vec3 at;

void vertex() {
	at = VERTEX;
}

float hash(vec3 p) {
	p = fract(p * 0.3183 + 0.1) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void fragment() {
	vec3 cell = at * 24.0;
	vec3 id = floor(cell);
	// One bubble per cell: it swells, shines and bursts.
	float age = fract(TIME * (0.25 + 0.3 * hash(id)) + hash(id + 7.0));
	float d = length(fract(cell) - 0.5);
	float size = 0.12 + 0.3 * age;
	float rim = smoothstep(size - 0.09, size, d) * (1.0 - smoothstep(size, size + 0.03, d)) * (1.0 - age);
	float ooze = sin(at.x * 31.0 + TIME) * sin(at.y * 29.0 - TIME * 0.8) * sin(at.z * 33.0);
	vec3 tar = mix(vec3(0.07, 0.04, 0.11), vec3(0.17, 0.08, 0.25), 0.5 + ooze);
	ALBEDO = tar + vec3(0.55, 0.38, 0.8) * rim;
	ALPHA = smoothstep(0.2, 0.55, COLOR.a + ooze * 0.18) * 0.95;
}
