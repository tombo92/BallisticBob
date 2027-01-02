shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// The clouds over land that nobody has seen. The mesh is only the hull around
// them, and lies flat where there are none (mist.gdshader does the rest). From it each ray goes on into the layer step by step and gathers what it meets, so
// the clouds have depth, round heads and soft edges, and no surface at all.
#include "res://world/fog.gdshaderinc"
uniform vec3 deep = vec3(0.20, 0.18, 0.36);
uniform vec3 pale = vec3(0.80, 0.78, 0.96);
const float HIGH = 0.25; // top of the highest clouds over the ground
const float FLOOR = 1.05; // below it nothing can be seen through the clouds
const float FAR = 0.45; // longest way through them
uniform int steps = 12; // fewer on a slow device, see Stage
const float DENSE = 30.0;
const vec3 GLOW = vec3(0.05, 0.13, 0.17);
const vec3 SUN = vec3(0.443, 0.695, 0.567); // as in stage.gd
// What flies in the clouds, see world/cloud_flyers.gd: where each is and how
// big, where it heads and how far its wings are down (-1..1).
uniform vec4 flyer[3];
uniform vec4 flyer_way[3];
uniform float flyers_seen = 0.0;
const float FLY = 1.2;
varying vec3 at;
varying vec3 eye;
varying vec3 sun;

void vertex() {
	vec3 up = normalize(VERTEX);
	// Wide enough for all that happens between two corners of the mesh.
	float shut = closed(most_around(up, 0.05));
	VERTEX = shut > 0.0 ? up * mix(length(VERTEX), 1.0 + HIGH, shut) : up * 0.9; // flat: under the ground
	at = VERTEX;
	mat4 back = inverse(MODEL_MATRIX);
	eye = (back * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	sun = normalize((back * vec4(SUN, 0.0)).xyz);
}

// How much of a flyer covers the point `p`, x ahead of its middle and y to its
// side, in spans of one wing: wings like a bat's, a long neck, a tail with a fin.
float flyer_shape(vec2 p, float beat) {
	float y = abs(p.y) / (0.86 - 0.16 * beat);
	float soft = 0.075;
	float front = 0.2 + 0.3 * y - 0.75 * y * y - 0.1 * beat * y;
	float back = -0.22 - 0.12 * y + 0.13 * abs(sin(y * 9.4)) - 0.12 * beat * y;
	float wing = smoothstep(-soft, soft, min(front - p.x, p.x - back)) * (1.0 - smoothstep(0.85, 1.05, y));
	float wide = 0.085 * smoothstep(-1.25, -0.1, p.x) * (1.0 - 0.6 * smoothstep(0.1, 0.35, p.x));
	wide += 0.05 * (1.0 - smoothstep(0.0, 0.13, abs(p.x - 0.68)));
	wide += 0.11 * smoothstep(-1.3, -1.12, p.x) * (1.0 - smoothstep(-1.12, -1.02, p.x));
	float body = (1.0 - smoothstep(-soft, soft, abs(p.y) - wide)) * smoothstep(-1.32, -1.22, p.x)
			* (1.0 - smoothstep(0.76, 0.84, p.x));
	return max(wing, body);
}

// The shadows that the ray from `at` meets, 0..1.
float flyers_on(vec3 ray, float b, float c, vec3 wind) {
	float meets = b * b - c + FLY * FLY;
	if (b >= 0.0 || meets <= 0.0) {
		return 0.0;
	}
	vec3 p = at + ray * (-b - sqrt(meets));
	float most = 0.0;
	for (int i = 0; i < 3; i++) {
		vec3 off = p - flyer[i].xyz;
		float size = flyer[i].w;
		if (size > 0.0 && dot(off, off) < size * size * 2.5) {
			vec3 side = normalize(cross(flyer_way[i].xyz, flyer[i].xyz));
			most = max(most, flyer_shape(vec2(dot(off, flyer_way[i].xyz), dot(off, side)) / size, flyer_way[i].w));
		}
	}
	if (most <= 0.0) {
		return 0.0;
	}
	// The heads of the clouds pass in front, the same ones as below.
	float heads = smoothstep(0.38, 0.68, puff(p * 1.15 + wind));
	return most * (0.8 - 0.62 * heads) * smoothstep(0.75, 0.95, closed(amount_at(normalize(p)))) * flyers_seen;
}

void fragment() {
	vec3 ray = normalize(at - eye);
	vec3 wind = vec3(TIME * 0.006, TIME * 0.0025, TIME * 0.004);
	// How far it goes: to the floor of the clouds, or out on the other side.
	float b = dot(at, ray);
	float c = dot(at, at);
	float deep_in = b * b - c + FLOOR * FLOOR;
	bool lands = b < 0.0 && deep_in > 0.0;
	float way = min(FAR, lands ? max(0.0, -b - sqrt(deep_in)) : max(0.02, -2.0 * b));
	float pace = way / float(steps);
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec3 light = vec3(0.0);
	float left = 1.0;
	for (int i = 0; i < steps; i++) {
		vec3 p = at + ray * pace * (float(i) + grain);
		float far = length(p);
		vec3 up = p / far;
		// Depth below the hull, 0 at its rim: there only the heads reach up.
		float amount = amount_at(up);
		float high = (far - 1.0) / HIGH;
		if (closed(amount) <= high) {
			continue;
		}
		vec3 q = p * 1.15 + wind;
		float n = puff(q);
		// Towards known land the layer frays.
		float below = closed(amount - (1.0 - n) * (1.0 - amount) * 1.1) - high;
		float body = smoothstep(0.0, 0.62, below);
		float thick = clamp((n + body * 1.7 - 1.05) * 3.2, 0.0, 1.0);
		if (thick <= 0.0) {
			continue;
		}
		// Bright towards the sun, dark in the folds.
		float lit = clamp(0.42 + (n - puff(q + sun * 0.05)) * 2.0, 0.0, 1.0);
		lit = clamp(lit * 0.85 + (1.0 - body) * 0.3 + n * 0.3 - 0.08, 0.0, 1.0) * (0.8 + 0.2 * dot(up, sun));
		float take = 1.0 - exp(-thick * DENSE * pace);
		// Deep in the folds something glows, drifts on and is gone.
		float glow = smoothstep(0.5, 0.9, puff(p * 0.37 - wind * 1.7)) * (1.0 - lit) * body;
		light += left * take * (mix(deep, pale, lit) + GLOW * glow);
		left *= 1.0 - take;
		if (left < 0.02) {
			break;
		}
	}
	float cover = 1.0 - left;
	vec3 color = light / max(cover, 0.001);
	if (lands) {
		// Whatever still shines through the closed layer ends in the dark below.
		float ground = closed(amount_at(normalize(at + ray * way)));
		float rest = left * smoothstep(0.35, 0.8, ground);
		color = mix(color, mix(deep, pale, 0.3), rest / max(cover + rest, 0.001));
		cover += rest;
	}
	if (flyers_seen > 0.0) {
		color = mix(color, deep * 0.35, flyers_on(ray, b, c, wind));
	}
	ALBEDO = color;
	ALPHA = cover;
}
