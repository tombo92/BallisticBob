shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The planet's surface. Vertex colour is the painted terrain, alpha below 1 a
// glowing pool.
uniform vec3 sky = vec3(0.45, 0.6, 1.0);
uniform float dug = 1.0;  // 0 before the ship falls, 1 when its crater is there (UV2: lift, burnt)
varying vec3 at;
varying vec2 mark;

void vertex() {
	mark = UV2 * dug;
	at = VERTEX;
	VERTEX -= normalize(VERTEX) * UV2.x * (1.0 - dug);
	NORMAL = normalize(mix(normalize(VERTEX), NORMAL, abs(UV2.x) > 0.0001 ? clamp(dug, 0.0, 1.0) : 1.0));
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

void fragment() {
	vec3 paint = COLOR.rgb;
	float pool = 1.0 - COLOR.a;
	float grain = 0.6 * noise(at * 70.0) + 0.4 * noise(at * 23.0);
	paint *= 0.86 + 0.28 * grain;
	float glow = 0.0;
	if (mark.y > 0.001) {
		// Torn earth in layers, ash in the middle, cracks that still glow.
		float high = length(at) + 0.012 * noise(at * 16.0);
		float layer = smoothstep(0.3, 0.7, noise(vec3(high * 170.0, 3.0, 7.0)));
		vec3 soil = mix(vec3(0.33, 0.21, 0.135), vec3(0.48, 0.325, 0.2), layer) * (0.75 + 0.5 * grain);
		float deep = smoothstep(-0.03, -0.062, mark.x);
		soil = mix(soil, vec3(0.15, 0.115, 0.12) * (0.7 + 0.8 * grain), deep * (0.6 + 0.4 * noise(at * 11.0)));
		float ridge = abs(noise(at * 15.0 + 4.0) - 0.5) + 0.35 * abs(noise(at * 37.0) - 0.5);
		float crack = 1.0 - smoothstep(0.012, 0.045, ridge);
		soil *= 1.0 - 0.65 * crack * deep;
		glow = (1.0 - smoothstep(0.004, 0.03, ridge)) * deep * smoothstep(0.42, 0.6, noise(at * 6.0 + 2.0));
		float torn = smoothstep(0.25, 0.6, mark.y + 0.45 * (noise(at * 34.0) - 0.5));
		paint = mix(paint, soil, torn);
	}
	float wave = noise(at * 30.0 + vec3(TIME * 0.35, TIME * 0.2, 0.0));
	ALBEDO = paint;
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = paint * pool * (0.7 + 1.1 * wave * wave) + sky * rim * 0.22
		+ vec3(1.0, 0.32, 0.08) * glow * 1.6 * (0.7 + 0.5 * sin(TIME * 1.3 + at.x * 30.0));
}

void light() {
	float soft = smoothstep(-0.35, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += soft * mix(0.4, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
