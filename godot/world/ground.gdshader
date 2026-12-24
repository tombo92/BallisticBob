shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The planet's surface. Vertex colour is the painted terrain, alpha below 1 a
// glowing pool.
uniform vec3 sky = vec3(0.45, 0.6, 1.0);
varying vec3 at;

void vertex() {
	at = VERTEX;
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
	float wave = noise(at * 30.0 + vec3(TIME * 0.35, TIME * 0.2, 0.0));
	ALBEDO = paint;
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = paint * pool * (0.7 + 1.1 * wave * wave) + sky * rim * 0.22;
}

void light() {
	float soft = smoothstep(-0.35, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += soft * mix(0.4, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
