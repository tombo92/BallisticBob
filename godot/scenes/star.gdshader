shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// Stars and shooting stars: a soft point, twinkling in its own rhythm
// (instance colour: tint, alpha the rhythm).
varying float light;

void vertex() {
	light = 0.72 + 0.28 * sin(TIME * (0.8 + COLOR.a * 2.5) + COLOR.a * 60.0);
}

void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = COLOR.rgb * (pow(d, 5.0) * 1.6 + d * d * 0.18) * light;
}
