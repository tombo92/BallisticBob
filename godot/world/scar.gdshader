shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_never;
// The furrow a crash ploughs: raw earth in the middle, thrown up soil and
// torn grass at the rims. UV.y runs along it (0 = where it began).
uniform float open = 0.0;  // how far it is ploughed
uniform float strength = 1.0;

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
	float x = abs(UV.x - 0.5) * 2.0;
	vec2 p = vec2(UV.x * 5.0, UV.y * 26.0);
	float rough = noise(p * 1.3);
	float fine = noise(p * 5.0);
	float wide = 0.86 - rough * 0.32 - (1.0 - smoothstep(0.0, 0.12, UV.y)) * 0.5;
	float lines = noise(vec2(UV.x * 26.0, UV.y * 7.0));
	vec3 earth = mix(vec3(0.24, 0.16, 0.12), vec3(0.42, 0.29, 0.19), fine * 0.5 + lines * 0.5);
	vec3 rim = mix(vec3(0.52, 0.38, 0.24), vec3(0.68, 0.53, 0.34), fine);
	ALBEDO = mix(earth, rim, smoothstep(0.35, 0.62, x + (rough - 0.5) * 0.3));
	ROUGHNESS = 1.0;
	ALPHA = (1.0 - smoothstep(wide - 0.1, wide, x)) * (1.0 - smoothstep(open - 0.02, open, UV.y)) * strength;
}

void light() {
	float soft = smoothstep(-0.35, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += soft * mix(0.4, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
