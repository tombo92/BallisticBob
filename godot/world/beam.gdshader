shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// A column of light: strong at its foot, gone at the top, softer at the sides.
uniform vec3 tint = vec3(1.0, 0.85, 0.4);

void fragment() {
	float side = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	float rise = 0.8 + 0.2 * sin(UV.y * 26.0 + TIME * 5.0);
	ALBEDO = tint * side * pow(clamp(UV.y * 2.0, 0.0, 1.0), 1.4) * 0.75 * rise;
}
