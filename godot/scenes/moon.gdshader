shader_type spatial;
render_mode unshaded, shadows_disabled;
// A far moon, dark on dark: only a thin lit edge towards the sun.
uniform vec3 body : source_color = vec3(0.09, 0.12, 0.25);
uniform vec3 lit : source_color = vec3(0.3, 0.38, 0.62);

void fragment() {
	vec3 n = normalize(NORMAL);
	float sun = smoothstep(0.35, 1.0, dot(n, normalize(vec3(-0.75, 0.6, 0.1))));
	ALBEDO = mix(body, lit, sun * 0.75);
}
