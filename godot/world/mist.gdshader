shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// The thin mist close to the ground over land that somebody has seen, and under
// the clouds of fog.gdshader.
#include "res://world/fog.gdshaderinc"
uniform vec3 pale = vec3(0.80, 0.78, 0.96);
varying vec3 at;

void vertex() {
	at = VERTEX;
	if (most_around(normalize(at), 0.05) < 0.004) {
		VERTEX *= 0.9; // under the ground, where it costs no picture point
	}
}

void fragment() {
	float wisp = puff(at * 1.9 + vec3(TIME * 0.012, TIME * 0.005, TIME * 0.008));
	ALBEDO = mix(pale, vec3(1.0), 0.35);
	ALPHA = smoothstep(0.02, 0.5, amount_at(normalize(at))) * (0.12 + 0.62 * wisp);
}
