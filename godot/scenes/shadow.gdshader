shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Soft contact shadow under everything that stands on the planet.

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.04, 0.08, 0.12);
	ALPHA = 0.5 * (1.0 - smoothstep(0.35, 1.0, d));
}
