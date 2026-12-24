shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The night around the planet, a big ball: dark above, a glow in the
// level's own colour low on one side.
uniform vec3 night : source_color = vec3(0.045, 0.065, 0.16);
uniform vec3 glow : source_color = vec3(0.14, 0.22, 0.42);
varying vec3 dir;

void vertex() {
	dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(dir);
	float k = smoothstep(-0.55, 0.75, dot(d, normalize(vec3(-0.35, -0.45, -0.8))));
	ALBEDO = mix(night, glow, k * k);
}
