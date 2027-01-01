shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The planet's surface. Vertex colour is the painted terrain, alpha below 1 a
// glowing pool. What grows or lies there comes from Grain.GROUND: CUSTOM0 says
// how much grass, forest floor, cliff and snow there is, the rest is earth. The
// pictures are laid on from the three sides, and the paint tints them.
#include "res://world/bump.gdshaderinc"
#include "res://world/snow.gdshaderinc"

uniform sampler2DArray grain : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable, hint_normal;
uniform bool bumpy = true;  // slow phones go without (Stage)
uniform vec3 mean[5];  // the average colour of each picture
const float SCALE = 6.5;  // repeats per planet radius
uniform vec3 sky = vec3(0.45, 0.6, 1.0);
uniform float dug = 1.0;  // 0 before the ship falls, 1 when its crater is there (UV2: lift, burnt)
varying vec3 at;
varying vec2 mark;
varying vec4 cover;
varying vec3 out_of;  // the direction of the surface on the planet

void vertex() {
	mark = UV2 * dug;
	cover = CUSTOM0;
	out_of = NORMAL;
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

// Adds one picture as seen from one side: rgb its colour against the average,
// a its brightness, which decides who wins where two kinds meet.
void lay(int layer, float share, vec2 uv, vec2 dx, vec2 dy, vec3 u, vec3 v, inout vec3 sum, inout vec3 slope,
		inout float total) {
	vec3 picture = textureGrad(grain, vec3(uv, float(layer)), dx, dy).rgb / mean[layer];
	float w = share * share * (0.15 + dot(picture, vec3(0.3)));
	sum += picture * w;
	if (bumpy) {
		vec3 b = textureGrad(bumps, vec3(uv, float(layer)), dx, dy).xyz * 2.0 - 1.0;
		slope += (u * b.x + v * b.y) * w;
	}
	total += w;
}

void fragment() {
	float pool = 1.0 - COLOR.a;
	vec3 side = pow(abs(normalize(out_of)), vec3(6.0));
	side /= side.x + side.y + side.z;
	vec3 p = at * SCALE;
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	float shares[5] = {cover.r, cover.g, cover.b, cover.a, max(0.0, 1.0 - dot(cover, vec4(1.0)))};
	vec3 sum = vec3(0.0);
	vec3 slope = vec3(0.0);
	float total = 0.0001;
	for (int i = 0; i < 5; i++) {
		if (shares[i] < 0.04) {
			continue;
		}
		if (side.x > 0.08) {
			lay(i, shares[i] * side.x, p.zy, px.zy, py.zy, vec3(0, 0, 1), vec3(0, 1, 0), sum, slope, total);
		}
		if (side.y > 0.08) {
			lay(i, shares[i] * side.y, p.xz, px.xz, py.xz, vec3(1, 0, 0), vec3(0, 0, 1), sum, slope, total);
		}
		if (side.z > 0.08) {
			lay(i, shares[i] * side.z, p.xy, px.xy, py.xy, vec3(1, 0, 0), vec3(0, 1, 0), sum, slope, total);
		}
	}
	// The same picture once more, large and faint, so nobody sees it repeat.
	vec2 far = side.x > side.y && side.x > side.z ? p.zy : (side.y > side.z ? p.xz : p.xy);
	float patches = textureLod(grain, vec3(far * 0.21, 4.0), 1.0).r / mean[4].r;
	vec3 paint = COLOR.rgb * (sum / total) * mix(1.0, patches, 0.3);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(slope / total, 0.0)).xyz * (1.0 - pool));
	float open = open_sky(NORMAL, VERTEX, VIEW_MATRIX);
	float glow = 0.0;
	if (mark.y > 0.001) {
		float speck = 0.6 * noise(at * 70.0) + 0.4 * noise(at * 23.0);
		// Torn earth in layers, ash in the middle, cracks that still glow.
		float high = length(at) + 0.012 * noise(at * 16.0);
		float band = smoothstep(0.3, 0.7, noise(vec3(high * 170.0, 3.0, 7.0)));
		vec3 soil = mix(vec3(0.33, 0.21, 0.135), vec3(0.48, 0.325, 0.2), band) * (0.45 + 0.4 * speck + 0.4 * dot(sum / total, vec3(0.33)));
		float deep = smoothstep(-0.03, -0.062, mark.x);
		soil = mix(soil, vec3(0.15, 0.115, 0.12) * (0.7 + 0.8 * speck), deep * (0.6 + 0.4 * noise(at * 11.0)));
		float ridge = abs(noise(at * 15.0 + 4.0) - 0.5) + 0.35 * abs(noise(at * 37.0) - 0.5);
		float crack = 1.0 - smoothstep(0.012, 0.045, ridge);
		soil *= 1.0 - 0.65 * crack * deep;
		glow = (1.0 - smoothstep(0.004, 0.03, ridge)) * deep * smoothstep(0.42, 0.6, noise(at * 6.0 + 2.0));
		float torn = smoothstep(0.25, 0.6, mark.y + 0.45 * (noise(at * 34.0) - 0.5));
		paint = mix(paint, soil, torn);
	}
	float white = 0.0;
	if (snowy > 0.5) {
		// Ragged at the edge, blown thin over what sticks out; wet where it just went.
		float rag = noise(at * 26.0) * 0.6 + noise(at * 61.0) * 0.4;
		float much = snow_at(normalize(at));
		white = smoothstep(0.42, 0.62, much + 0.36 * (rag - 0.5)) * (1.0 - 0.35 * cover.b * smoothstep(0.5, 0.8, rag));
		paint *= 1.0 - 0.3 * smoothstep(0.02, 0.4, much);
		paint = mix(paint, vec3(0.72, 0.8, 0.92) * (0.86 + 0.16 * rag), white);
	}
	float wave = pool > 0.01 ? noise(at * 30.0 + vec3(TIME * 0.35, TIME * 0.2, 0.0)) : 0.0;
	ALBEDO = paint;
	ROUGHNESS = 1.0 - 0.25 * cover.a;
	AO = 0.4 + 0.6 * open;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = paint * pool * (0.7 + 1.1 * wave * wave) + sky * rim * 0.2
		+ vec3(1.0, 0.32, 0.08) * glow * 1.6 * (0.7 + 0.5 * sin(TIME * 1.3 + at.x * 30.0));
}

void light() {
	float soft = smoothstep(-0.25, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += soft * mix(0.3, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 24.0);
	SPECULAR_LIGHT += shine * (1.0 - ROUGHNESS) * ATTENUATION * LIGHT_COLOR;
}
