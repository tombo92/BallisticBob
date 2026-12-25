shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// The shock wave of an explosion, a thin shell seen from its side.

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size,
		INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float shell = smoothstep(0.6, 0.94, d) * (1.0 - smoothstep(0.95, 1.0, d));
	ALBEDO = COLOR.rgb * shell * shell * COLOR.a;
}
