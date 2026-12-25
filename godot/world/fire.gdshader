shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// One billow of an explosion or of a trail of smoke, always facing the camera.
// It is lumpy like a cauliflower, is eaten away from its rim while it ages and
// cools from white over orange to smoke. The instance colour carries the state:
// r = age 0..1, g = a number of its own, b = heat at birth, a = how dense.
uniform vec3 base : source_color = vec3(0.16, 0.145, 0.17);

varying vec4 state;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size,
		INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	state = COLOR;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float age = state.r;
	float turn = state.g * 6.28 + age * (state.g - 0.5) * 2.0;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float lumps = noise(q * 2.3 + state.g * 37.0) * 0.62 + noise(q * 5.6 + state.g * 91.0 - age * 1.5) * 0.38;
	float body = 1.0 - length(p) - (lumps - 0.35) * (0.45 + 0.7 * age);
	float dense = smoothstep(0.02, 0.3, body);
	// Lit from the upper left like everything else, darker in the folds.
	float light = clamp(0.62 + 0.42 * dot(p, vec2(-0.55, -0.75)) + (lumps - 0.5) * 0.9, 0.18, 1.35);
	float hot = state.b * (1.0 - age * 1.25) * 1.5 - (1.0 - lumps) * 0.55 + body * 0.35 * state.b;
	vec3 fire = mix(vec3(0.75, 0.09, 0.02), vec3(1.0, 0.45, 0.08), smoothstep(0.12, 0.45, hot));
	fire = mix(fire, vec3(1.0, 0.93, 0.66), smoothstep(0.45, 0.95, hot));
	ALBEDO = mix(base * light, fire, smoothstep(0.02, 0.22, hot));
	ALPHA = dense * state.a * (1.0 - smoothstep(0.55, 1.0, age));
}
