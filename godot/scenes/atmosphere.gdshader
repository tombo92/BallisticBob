shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_draw_never, shadows_disabled;
// A rim of air around the planet: the inside of a slightly larger ball,
// bright where it meets the planet and gone at its own edge.
uniform vec3 air : source_color = vec3(0.45, 0.68, 1.0);

void fragment() {
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = air * pow(smoothstep(0.0, 0.55, rim), 2.0) * 0.55;
}
