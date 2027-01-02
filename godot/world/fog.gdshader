shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Fog over the land beyond the border. Light where somebody has been, and an
// endless sea of cloud where nobody has: there it rises over the highest
// mushrooms and hides all there is, with a glimmer deep inside now and then.
// How thick it is stands in a small picture with one dot for each tile, so a
// change rebuilds no mesh.
uniform sampler2D thickness : filter_nearest;
uniform vec3 deep = vec3(0.17, 0.15, 0.32);
uniform vec3 pale = vec3(0.50, 0.47, 0.72);
const float HIGH = 0.175;
varying vec3 at;
varying float amount;

float of_tile(float tile) {
	int i = int(tile + 0.5);
	return texelFetch(thickness, ivec2(i % 64, i / 64), 0).r;
}

void vertex() {
	vec3 each = vec3(of_tile(CUSTOM0.x), of_tile(CUSTOM0.y), of_tile(CUSTOM0.z));
	amount = dot(each, COLOR.rgb) / max(0.001, COLOR.r + COLOR.g + COLOR.b);
	at = VERTEX;
	float swell = 0.016 * sin(at.x * 11.0 + TIME * 0.31) * sin(at.y * 13.0 - TIME * 0.23) * sin(at.z * 12.0 + 1.0);
	// Over hills and valleys alike, so nobody reads the land from its cover.
	float high = length(at);
	VERTEX = normalize(at) * mix(high, max(high + 0.06, 1.0 + HIGH) + swell, smoothstep(0.5, 1.0, amount));
	if (each.x + each.y + each.z == 0.0) {
		VERTEX = vec3(0.0);  // nothing to see here: costs no picture point
	}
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
	float thick = smoothstep(0.55, 0.85, amount + (wisp - 0.5) * 0.12);
	vec3 light_mist = mix(vec3(0.72, 0.70, 0.95), vec3(0.93, 0.92, 1.0), wisp);
	float shape = 0.62 * cloud + 0.38 * wisp;
	vec3 sea = mix(deep, pale, smoothstep(0.25, 0.85, shape));
	// Somewhere inside something glows, drifts on and is gone.
	float glow = smoothstep(0.78, 0.95, noise(at * 3.1 + vec3(0.0, TIME * 0.11, TIME * 0.05)));
	sea += vec3(0.16, 0.34, 0.36) * glow * (0.5 + 0.5 * cloud);
	// The edge of the sea catches the light.
	sea = mix(sea, light_mist * 0.85, (1.0 - thick) * 0.7);
	float veil = smoothstep(0.0, 0.5, amount) * clamp(0.3 + 0.45 * cloud + 0.2 * wisp, 0.0, 0.85);
	ALBEDO = mix(light_mist, sea, thick);
	ALPHA = mix(veil, 1.0, thick);
}
