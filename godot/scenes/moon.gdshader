shader_type spatial;
render_mode unshaded, shadows_disabled;
// A far moon: soft light from the sun's side, craters, and a haze that keeps
// it behind everything the player has to look at.
uniform vec3 body = vec3(0.3, 0.36, 0.62);
uniform vec3 haze = vec3(0.06, 0.08, 0.2);
varying vec3 at;

void vertex() {
	at = normalize(VERTEX);
}

float crater(vec3 where, float size) {
	float d = distance(at, normalize(where)) / size;
	return smoothstep(1.1, 0.95, d) * 0.6 - smoothstep(0.95, 0.8, d);
}

void fragment() {
	vec3 n = normalize(at);
	float sun = smoothstep(-0.25, 0.95, dot(n, normalize(vec3(-0.65, 0.6, 0.45))));
	float marks = crater(vec3(-0.3, 0.4, 0.85), 0.3) + crater(vec3(0.35, -0.1, 0.9), 0.2)
		+ crater(vec3(-0.5, -0.35, 0.8), 0.22) + crater(vec3(0.1, 0.75, 0.65), 0.16) + crater(vec3(0.0, -0.6, 0.8), 0.13);
	ALBEDO = mix(haze, body * (1.0 + marks * 0.16), 0.15 + 0.7 * sun);
}
