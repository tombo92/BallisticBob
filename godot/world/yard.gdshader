shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_never;
// Trodden earth around a house or a crossing: a patch with ragged edges in
// the colours of the paths, so both run into each other.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float ragged = noise(p * 3.5 + 5.0) * 0.32 + noise(p * 11.0) * 0.16;
	float fine = noise(p * 34.0);
	vec3 earth = mix(vec3(0.6, 0.47, 0.31), vec3(0.79, 0.66, 0.45), noise(p * 5.0 + 2.0) * 0.65 + fine * 0.35);
	float pebble = smoothstep(0.86, 0.93, noise(p * 22.0 + 9.0));
	ALBEDO = mix(earth, vec3(0.83, 0.79, 0.72), pebble * 0.7);
	ROUGHNESS = 1.0;
	ALPHA = 0.95 * (1.0 - smoothstep(0.52, 0.8, length(p) + ragged - 0.2));
}

void light() {
	float soft = smoothstep(-0.35, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += soft * mix(0.4, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
