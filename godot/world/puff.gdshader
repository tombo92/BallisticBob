shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// A round soft cloudlet facing the camera, lit from the top left.

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size,
		INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	ALBEDO = COLOR.rgb * (0.82 + 0.25 * clamp(-p.y * 0.6 - p.x * 0.4 + 0.4, 0.0, 1.0));
	ALPHA = COLOR.a * (1.0 - smoothstep(0.3, 1.0, d));
}
